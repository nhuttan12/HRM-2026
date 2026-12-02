-- Install after create-hrm-database.sql. Each operation exposes one result set or output value.
CREATE OR ALTER PROCEDURE dbo.Tracking_ListCandidates @BatchId BIGINT, @Exists BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @Exists = CASE WHEN EXISTS (SELECT 1 FROM dbo.RecruitmentBatch WHERE Id = @BatchId) THEN 1 ELSE 0 END;
    SELECT c.Id, c.CandidateCode, c.FullName, c.Email, c.Phone, c.Position, bc.StageCode, bc.RecruitmentStatus,
           COALESCE(ir.Interviewer, N''), ir.InterviewDate
    FROM dbo.BatchCandidate bc JOIN dbo.Candidate c ON c.Id = bc.CandidateId
    OUTER APPLY (
        SELECT TOP (1) r.Interviewer, r.InterviewDate
        FROM dbo.InterviewRound r WHERE r.BatchCandidateId = bc.Id
        ORDER BY CASE WHEN r.RoundCode = bc.StageCode THEN 0 ELSE 1 END,
                 CASE WHEN r.InterviewDate IS NULL AND r.Interviewer = N'' THEN 1 ELSE 0 END, r.Id DESC
    ) ir
    WHERE bc.BatchId = @BatchId ORDER BY c.Id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.Tracking_AddCandidates @BatchId BIGINT, @CandidateIds NVARCHAR(MAX), @Result INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Result = 0;
    DECLARE @Ids TABLE (Id BIGINT PRIMARY KEY);
    INSERT @Ids SELECT DISTINCT TRY_CONVERT(BIGINT, value) FROM OPENJSON(@CandidateIds) WHERE TRY_CONVERT(BIGINT, value) IS NOT NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.RecruitmentBatch WITH (UPDLOCK, HOLDLOCK) WHERE Id = @BatchId) SET @Result = 1;
        ELSE IF NOT EXISTS (SELECT 1 FROM dbo.RecruitmentBatch WHERE Id = @BatchId AND Status IN (N'Đang mở', N'Đang tuyển')) SET @Result = 2;
        ELSE IF EXISTS (SELECT 1 FROM @Ids i WHERE NOT EXISTS (SELECT 1 FROM dbo.Candidate c WHERE c.Id = i.Id)) SET @Result = 1;
        ELSE IF EXISTS (SELECT 1 FROM dbo.BatchCandidate WITH (UPDLOCK, HOLDLOCK) WHERE BatchId = @BatchId AND CandidateId IN (SELECT Id FROM @Ids)) SET @Result = 3;
        ELSE
        BEGIN
            DECLARE @Created TABLE (Id BIGINT);
            INSERT dbo.BatchCandidate (BatchId, CandidateId, StageCode, RecruitmentStatus)
                OUTPUT inserted.Id INTO @Created SELECT @BatchId, Id, N'new', N'Đang chờ duyệt' FROM @Ids;
            INSERT dbo.InterviewRound (BatchCandidateId, RoundCode, Name, Interviewer, InterviewDate, Status)
                SELECT c.Id, r.Code, r.Name, N'', NULL, N'Đang chờ duyệt' FROM @Created c
                CROSS JOIN (VALUES (N'screening', N'Sàng lọc'), (N'interview', N'Phỏng vấn')) r(Code, Name);
            SET @Result = 4;
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.Tracking_MoveCandidate @BatchId BIGINT, @CandidateId BIGINT,
    @PreviousStage NVARCHAR(255), @Stage NVARCHAR(255), @Result INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Result = 0;
    BEGIN TRANSACTION;
    IF NOT EXISTS (SELECT 1 FROM dbo.BatchCandidate WITH (UPDLOCK, HOLDLOCK) WHERE BatchId = @BatchId AND CandidateId = @CandidateId) SET @Result = 1;
    ELSE IF NOT EXISTS (SELECT 1 FROM dbo.RecruitmentBatch WHERE Id = @BatchId AND Status IN (N'Đang mở', N'Đang tuyển')) SET @Result = 2;
    ELSE IF NOT EXISTS (SELECT 1 FROM dbo.BatchCandidate WHERE BatchId = @BatchId AND CandidateId = @CandidateId AND StageCode = @PreviousStage) SET @Result = 3;
    ELSE BEGIN
        UPDATE dbo.BatchCandidate SET StageCode = @Stage WHERE BatchId = @BatchId AND CandidateId = @CandidateId;
        SET @Result = 4;
    END;
    COMMIT TRANSACTION;
END;
GO

CREATE OR ALTER PROCEDURE dbo.Tracking_ListRounds @BatchId BIGINT, @CandidateId BIGINT, @Exists BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @Exists = CASE WHEN EXISTS (SELECT 1 FROM dbo.BatchCandidate WHERE BatchId = @BatchId AND CandidateId = @CandidateId) THEN 1 ELSE 0 END;
    SELECT r.Id, r.Name, r.Interviewer, r.InterviewDate, r.Status FROM dbo.InterviewRound r
    JOIN dbo.BatchCandidate bc ON bc.Id = r.BatchCandidateId
    WHERE bc.BatchId = @BatchId AND bc.CandidateId = @CandidateId ORDER BY r.Id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.Tracking_UpdateRoundStatus @BatchId BIGINT, @CandidateId BIGINT,
    @RoundId BIGINT, @PreviousStatus NVARCHAR(255), @Status NVARCHAR(255), @Result INT OUTPUT,
    @UpdateSchedule BIT = 0, @Interviewer NVARCHAR(255) = NULL, @InterviewDate DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Result = 0;
    BEGIN TRANSACTION;
    IF NOT EXISTS (SELECT 1 FROM dbo.InterviewRound r WITH (UPDLOCK, HOLDLOCK) JOIN dbo.BatchCandidate bc ON bc.Id = r.BatchCandidateId WHERE r.Id = @RoundId AND bc.BatchId = @BatchId AND bc.CandidateId = @CandidateId) SET @Result = 1;
    ELSE IF NOT EXISTS (SELECT 1 FROM dbo.RecruitmentBatch WHERE Id = @BatchId AND Status IN (N'Đang mở', N'Đang tuyển')) SET @Result = 2;
    ELSE IF NOT EXISTS (SELECT 1 FROM dbo.InterviewRound WHERE Id = @RoundId AND Status = @PreviousStatus) SET @Result = 3;
    ELSE BEGIN
        UPDATE dbo.InterviewRound SET Status = @Status,
            Interviewer = CASE WHEN @UpdateSchedule = 1 THEN COALESCE(@Interviewer, N'') ELSE Interviewer END,
            InterviewDate = CASE WHEN @UpdateSchedule = 1 THEN @InterviewDate ELSE InterviewDate END
        WHERE Id = @RoundId;
        SET @Result = 4;
    END;
    COMMIT TRANSACTION;
END;
GO
