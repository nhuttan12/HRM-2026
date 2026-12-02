-- Apply after migrations/20261202-candidate-negotiation.sql.
CREATE OR ALTER PROCEDURE dbo.Negotiation_Get @BatchId BIGINT, @CandidateId BIGINT, @Exists BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @Exists = CASE WHEN EXISTS(SELECT 1 FROM dbo.BatchCandidate WHERE BatchId=@BatchId AND CandidateId=@CandidateId) THEN 1 ELSE 0 END;
    SELECT COALESCE(n.State, N'not_sent'), n.SentAtUtc, n.RespondedAtUtc, e.EmployeeCode,
           CONVERT(BIT, CASE WHEN bc.StageCode = N'hired' AND EXISTS (SELECT 1 FROM dbo.InterviewRound r WHERE r.BatchCandidateId=bc.Id)
                 AND NOT EXISTS (SELECT 1 FROM dbo.InterviewRound r WHERE r.BatchCandidateId=bc.Id AND r.Status <> N'Đã đậu') THEN 1 ELSE 0 END), n.ResponseSource, n.RespondedBy
    FROM dbo.BatchCandidate bc LEFT JOIN dbo.CandidateNegotiation n ON n.BatchCandidateId=bc.Id
    LEFT JOIN dbo.Employee e ON e.Id=n.EmployeeId WHERE bc.BatchId=@BatchId AND bc.CandidateId=@CandidateId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.Negotiation_Prepare @BatchId BIGINT, @CandidateId BIGINT,
    @TokenHash VARBINARY(32), @ExpiresAtUtc DATETIME2(0), @Result INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Result=0;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @Id BIGINT;
        SELECT @Id=Id FROM dbo.BatchCandidate WITH (UPDLOCK,HOLDLOCK) WHERE BatchId=@BatchId AND CandidateId=@CandidateId;
        IF @Id IS NULL SET @Result=1;
        ELSE IF NOT EXISTS(SELECT 1 FROM dbo.BatchCandidate bc JOIN dbo.RecruitmentBatch b ON b.Id=bc.BatchId WHERE bc.Id=@Id AND bc.StageCode=N'hired' AND b.Status IN (N'Đang mở', N'Đang tuyển'))
          OR NOT EXISTS(SELECT 1 FROM dbo.InterviewRound WHERE BatchCandidateId=@Id)
          OR EXISTS(SELECT 1 FROM dbo.InterviewRound WHERE BatchCandidateId=@Id AND Status<>N'Đã đậu') SET @Result=2;
        ELSE IF EXISTS(SELECT 1 FROM dbo.CandidateNegotiation WHERE BatchCandidateId=@Id AND State<>N'failed') SET @Result=3;
        ELSE BEGIN
            IF EXISTS(SELECT 1 FROM dbo.CandidateNegotiation WHERE BatchCandidateId=@Id)
                UPDATE dbo.CandidateNegotiation SET State=N'sending', TokenHash=@TokenHash, TokenExpiresAtUtc=@ExpiresAtUtc, SentAtUtc=NULL, RespondedAtUtc=NULL, ResponseSource=NULL, RespondedBy=NULL WHERE BatchCandidateId=@Id;
            ELSE INSERT dbo.CandidateNegotiation(BatchCandidateId, State, TokenHash, TokenExpiresAtUtc) VALUES(@Id,N'sending',@TokenHash,@ExpiresAtUtc);
            SET @Result=4;
        END;
        SELECT c.FullName, c.Email, b.Name FROM dbo.BatchCandidate bc JOIN dbo.Candidate c ON c.Id=bc.CandidateId JOIN dbo.RecruitmentBatch b ON b.Id=bc.BatchId WHERE bc.Id=@Id AND @Result=4;
        COMMIT TRANSACTION;
    END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK TRANSACTION; THROW; END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.Negotiation_FinishSend @BatchId BIGINT, @CandidateId BIGINT, @TokenHash VARBINARY(32), @Sent BIT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE n SET State=CASE WHEN @Sent=1 THEN N'sent' ELSE N'failed' END,
        SentAtUtc=CASE WHEN @Sent=1 THEN SYSUTCDATETIME() ELSE NULL END
    FROM dbo.CandidateNegotiation n JOIN dbo.BatchCandidate bc ON bc.Id=n.BatchCandidateId
    WHERE bc.BatchId=@BatchId AND bc.CandidateId=@CandidateId AND n.TokenHash=@TokenHash AND n.State=N'sending';
END;
GO

CREATE OR ALTER PROCEDURE dbo.Negotiation_Respond @TokenHash VARBINARY(32), @Accept BIT, @Result INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Result=0;
    UPDATE dbo.CandidateNegotiation SET State=CASE WHEN @Accept=1 THEN N'accepted' ELSE N'declined' END, RespondedAtUtc=SYSUTCDATETIME(), ResponseSource=N'link', RespondedBy=NULL
    WHERE TokenHash=@TokenHash AND State=N'sent' AND TokenExpiresAtUtc>SYSUTCDATETIME();
    IF @@ROWCOUNT=1 SET @Result=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.Negotiation_Preview @BatchId BIGINT, @CandidateId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT c.FullName, c.Email, b.Name FROM dbo.BatchCandidate bc JOIN dbo.Candidate c ON c.Id=bc.CandidateId
    JOIN dbo.RecruitmentBatch b ON b.Id=bc.BatchId WHERE bc.BatchId=@BatchId AND bc.CandidateId=@CandidateId;
END;
GO

-- An authorized recruiter records an external response; it is labeled separately from a link response.
CREATE OR ALTER PROCEDURE dbo.Negotiation_RecordResponse @BatchId BIGINT, @CandidateId BIGINT,
    @PreviousState NVARCHAR(30), @Accept BIT, @Actor NVARCHAR(256), @Result INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON; SET @Result=0;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @Id BIGINT, @State NVARCHAR(30);
        SELECT @Id=bc.Id, @State=COALESCE(n.State,N'not_sent') FROM dbo.BatchCandidate bc WITH (UPDLOCK,HOLDLOCK)
        LEFT JOIN dbo.CandidateNegotiation n WITH (UPDLOCK,HOLDLOCK) ON n.BatchCandidateId=bc.Id
        WHERE bc.BatchId=@BatchId AND bc.CandidateId=@CandidateId;
        IF @Id IS NULL SET @Result=1;
        ELSE IF @State<>@PreviousState OR @State NOT IN (N'not_sent',N'sent',N'failed',N'accepted',N'declined')
          OR NOT EXISTS(SELECT 1 FROM dbo.BatchCandidate WHERE Id=@Id AND StageCode=N'hired')
          OR NOT EXISTS(SELECT 1 FROM dbo.InterviewRound WHERE BatchCandidateId=@Id)
          OR EXISTS(SELECT 1 FROM dbo.InterviewRound WHERE BatchCandidateId=@Id AND Status<>N'Đã đậu') SET @Result=2;
        ELSE BEGIN
            IF @State=N'not_sent'
                INSERT dbo.CandidateNegotiation(BatchCandidateId,State,TokenHash,RespondedAtUtc,ResponseSource,RespondedBy)
                VALUES(@Id,CASE WHEN @Accept=1 THEN N'accepted' ELSE N'declined' END,HASHBYTES('SHA2_256',CONVERT(NVARCHAR(36),NEWID())),SYSUTCDATETIME(),N'manual',@Actor);
            ELSE UPDATE dbo.CandidateNegotiation SET State=CASE WHEN @Accept=1 THEN N'accepted' ELSE N'declined' END,
                RespondedAtUtc=SYSUTCDATETIME(), ResponseSource=N'manual', RespondedBy=@Actor WHERE BatchCandidateId=@Id;
            SET @Result=4;
        END;
        COMMIT TRANSACTION;
    END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK TRANSACTION; THROW; END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.Negotiation_Onboard @BatchId BIGINT, @CandidateId BIGINT, @CreatedBy NVARCHAR(256), @Result INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON; SET @Result=0;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @Id BIGINT, @State NVARCHAR(30), @EmployeeId BIGINT;
        SELECT @Id=bc.Id, @State=n.State FROM dbo.BatchCandidate bc WITH (UPDLOCK,HOLDLOCK)
        LEFT JOIN dbo.CandidateNegotiation n WITH (UPDLOCK,HOLDLOCK) ON n.BatchCandidateId=bc.Id
        WHERE bc.BatchId=@BatchId AND bc.CandidateId=@CandidateId;
        IF @Id IS NULL SET @Result=1;
        ELSE IF @State IS NULL OR @State<>N'accepted' OR NOT EXISTS(SELECT 1 FROM dbo.BatchCandidate WHERE Id=@Id AND StageCode=N'hired')
          OR NOT EXISTS(SELECT 1 FROM dbo.InterviewRound WHERE BatchCandidateId=@Id)
          OR EXISTS(SELECT 1 FROM dbo.InterviewRound WHERE BatchCandidateId=@Id AND Status<>N'Đã đậu') SET @Result=2;
        ELSE IF EXISTS(SELECT 1 FROM dbo.Employee WITH (UPDLOCK,HOLDLOCK) WHERE CandidateId=@CandidateId) SET @Result=3;
        ELSE BEGIN
            INSERT dbo.Employee(EmployeeCode,CandidateId,FullName,Email,Phone,Position,CreatedBy)
            SELECT N'NV-' + CONVERT(NVARCHAR(30),Id), Id, FullName, Email, Phone, Position, @CreatedBy FROM dbo.Candidate WHERE Id=@CandidateId;
            SET @EmployeeId=SCOPE_IDENTITY();
            UPDATE dbo.CandidateNegotiation SET State=N'onboarded', EmployeeId=@EmployeeId WHERE BatchCandidateId=@Id;
            UPDATE dbo.BatchCandidate SET RecruitmentStatus=N'Đã đậu' WHERE Id=@Id;
            SET @Result=4;
        END;
        COMMIT TRANSACTION;
    END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK TRANSACTION; THROW; END CATCH;
END;
GO
