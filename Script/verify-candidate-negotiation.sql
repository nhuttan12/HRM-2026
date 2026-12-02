-- Runs with an outer rollback: no candidate, employee or invitation is retained.
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @Suffix NVARCHAR(36)=CONVERT(NVARCHAR(36),NEWID());
    INSERT dbo.Candidate(CandidateCode,FullName,Email,Phone,Position,ApplicationDate,EducationLevel)
        VALUES(N'TEST-NEG-'+@Suffix,N'Test candidate',N'test@example.invalid',N'0',N'Tester','2026-01-01',N'Test');
    DECLARE @CandidateId BIGINT=SCOPE_IDENTITY();
    INSERT dbo.RecruitmentBatch(Code,Name,Position,Quantity,StartDate,EndDate,Status)
        VALUES(N'TEST-NEG-'+@Suffix,N'Test',N'Tester',1,'2026-01-01','2026-12-31',N'Đang mở');
    DECLARE @BatchId BIGINT=SCOPE_IDENTITY(), @Result INT;
    DECLARE @Ids NVARCHAR(MAX)=N'['+CONVERT(NVARCHAR(30),@CandidateId)+N']';
    EXEC dbo.Tracking_AddCandidates @BatchId,@Ids,@Result OUTPUT;
    IF @Result<>4 THROW 50001,'Unable to create application.',1;
    EXEC dbo.Negotiation_Onboard @BatchId,@CandidateId,N'Test',@Result OUTPUT;
    IF @Result<>2 THROW 50001,'Onboard before response should be rejected.',1;
    EXEC dbo.Negotiation_RecordResponse @BatchId,@CandidateId,N'not_sent',1,N'Test',@Result OUTPUT;
    IF @Result<>2 THROW 50001,'Manual response for ineligible candidate should be rejected.',1;
    DECLARE @Hash VARBINARY(32)=HASHBYTES('SHA2_256',CONVERT(VARBINARY(MAX),@Suffix)), @Expiry DATETIME2(0)=DATEADD(DAY,1,SYSUTCDATETIME());
    EXEC dbo.Negotiation_Prepare @BatchId,@CandidateId,@Hash,@Expiry,@Result OUTPUT;
    IF @Result<>2 THROW 50001,'Invitation before passed rounds should be rejected.',1;
    UPDATE r SET Status=N'Đã đậu' FROM dbo.InterviewRound r JOIN dbo.BatchCandidate bc ON bc.Id=r.BatchCandidateId WHERE bc.BatchId=@BatchId AND bc.CandidateId=@CandidateId;
    UPDATE dbo.BatchCandidate SET StageCode=N'hired' WHERE BatchId=@BatchId AND CandidateId=@CandidateId;
    EXEC dbo.Negotiation_RecordResponse @BatchId,@CandidateId,N'not_sent',1,N'Test',@Result OUTPUT;
    IF @Result<>4 OR NOT EXISTS(SELECT 1 FROM dbo.CandidateNegotiation n JOIN dbo.BatchCandidate bc ON bc.Id=n.BatchCandidateId WHERE bc.BatchId=@BatchId AND bc.CandidateId=@CandidateId AND n.State=N'accepted' AND n.ResponseSource=N'manual' AND n.RespondedBy=N'Test' AND n.SentAtUtc IS NULL) THROW 50001,'Manual acceptance audit or sent status incorrect.',1;
    EXEC dbo.Negotiation_RecordResponse @BatchId,@CandidateId,N'not_sent',0,N'Test',@Result OUTPUT;
    IF @Result<>2 THROW 50001,'Stale manual response should be rejected.',1;
    EXEC dbo.Negotiation_RecordResponse @BatchId,@CandidateId,N'accepted',0,N'Test',@Result OUTPUT;
    IF @Result<>4 OR NOT EXISTS(SELECT 1 FROM dbo.CandidateNegotiation n JOIN dbo.BatchCandidate bc ON bc.Id=n.BatchCandidateId WHERE bc.BatchId=@BatchId AND bc.CandidateId=@CandidateId AND n.State=N'declined') THROW 50001,'Manual decline failed.',1;
    DELETE n FROM dbo.CandidateNegotiation n JOIN dbo.BatchCandidate bc ON bc.Id=n.BatchCandidateId WHERE bc.BatchId=@BatchId AND bc.CandidateId=@CandidateId;
    EXEC dbo.Negotiation_Prepare @BatchId,@CandidateId,@Hash,@Expiry,@Result OUTPUT;
    IF @Result<>4 THROW 50001,'Eligible invitation should be prepared.',1;
    EXEC dbo.Negotiation_Prepare @BatchId,@CandidateId,@Hash,@Expiry,@Result OUTPUT;
    IF @Result<>3 THROW 50001,'Duplicate invitation should be rejected.',1;
    EXEC dbo.Negotiation_FinishSend @BatchId,@CandidateId,@Hash,1;
    EXEC dbo.Negotiation_Onboard @BatchId,@CandidateId,N'Test',@Result OUTPUT;
    IF @Result<>2 THROW 50001,'Onboard without acceptance should be rejected.',1;
    EXEC dbo.Negotiation_Respond @Hash,1,@Result OUTPUT;
    IF @Result<>1 THROW 50001,'Response should be accepted.',1;
    EXEC dbo.Negotiation_Respond @Hash,1,@Result OUTPUT;
    IF @Result<>0 THROW 50001,'Repeated response should be rejected.',1;
    EXEC dbo.Negotiation_Onboard @BatchId,@CandidateId,N'Test',@Result OUTPUT;
    IF @Result<>4 OR NOT EXISTS(SELECT 1 FROM dbo.Employee WHERE CandidateId=@CandidateId AND CreatedBy=N'Test') THROW 50001,'Employee was not created.',1;
    EXEC dbo.Negotiation_Onboard @BatchId,@CandidateId,N'Test',@Result OUTPUT;
    IF @Result<>2 THROW 50001,'Repeated onboarding should be rejected.',1;
    ROLLBACK TRANSACTION;
    PRINT 'Candidate negotiation and onboarding verification passed.';
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
