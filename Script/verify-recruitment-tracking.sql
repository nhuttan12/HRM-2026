-- Self-contained integration check: all test rows are rolled back, including on failure.
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @Suffix NVARCHAR(36) = CONVERT(NVARCHAR(36), NEWID());
    INSERT dbo.Candidate (CandidateCode, FullName, Email, Phone, Position, ApplicationDate, EducationLevel)
    VALUES (N'TEST-' + @Suffix, N'Test candidate', N'test@example.invalid', N'0', N'Tester', '2026-01-01', N'Test');
    DECLARE @CandidateId BIGINT = SCOPE_IDENTITY();
    INSERT dbo.RecruitmentBatch (Code, Name, Position, Quantity, StartDate, EndDate, Status)
    VALUES (N'TEST-' + @Suffix, N'Test batch', N'Tester', 1, '2026-01-01', '2026-12-31', N'Đang mở');
    DECLARE @BatchId BIGINT = SCOPE_IDENTITY(), @Result INT, @Exists BIT;
    DECLARE @Ids NVARCHAR(MAX) = N'[' + CONVERT(NVARCHAR(30), @CandidateId) + N']';
    EXEC dbo.Tracking_AddCandidates @BatchId, @Ids, @Result OUTPUT;
    IF @Result <> 4 THROW 50000, 'Add failed.', 1;
    IF (SELECT COUNT(*) FROM dbo.InterviewRound r JOIN dbo.BatchCandidate bc ON bc.Id = r.BatchCandidateId WHERE bc.BatchId = @BatchId AND bc.CandidateId = @CandidateId) <> 2 THROW 50000, 'Default rounds missing.', 1;
    EXEC dbo.Tracking_AddCandidates @BatchId, @Ids, @Result OUTPUT;
    IF @Result <> 3 THROW 50000, 'Duplicate not rejected.', 1;
    EXEC dbo.Tracking_MoveCandidate @BatchId, @CandidateId, N'new', N'screening', @Result OUTPUT;
    IF @Result <> 4 THROW 50000, 'Move failed.', 1;
    EXEC dbo.Tracking_MoveCandidate @BatchId, @CandidateId, N'new', N'interview', @Result OUTPUT;
    IF @Result <> 3 THROW 50000, 'Stale move not rejected.', 1;
    DECLARE @RoundId BIGINT = (SELECT TOP 1 r.Id FROM dbo.InterviewRound r JOIN dbo.BatchCandidate bc ON bc.Id = r.BatchCandidateId WHERE bc.BatchId = @BatchId AND bc.CandidateId = @CandidateId ORDER BY r.Id);
    EXEC dbo.Tracking_UpdateRoundStatus @BatchId, @CandidateId, @RoundId, N'Đang chờ duyệt', N'Đã đậu', @Result OUTPUT;
    IF @Result <> 4 THROW 50000, 'Round status update failed.', 1;
    EXEC dbo.Tracking_UpdateRoundStatus @BatchId, @CandidateId, @RoundId, N'Đang chờ duyệt', N'Đã rớt', @Result OUTPUT;
    IF @Result <> 3 THROW 50000, 'Stale round update not rejected.', 1;
    UPDATE dbo.RecruitmentBatch SET Status = N'Đã kết thúc' WHERE Id = @BatchId;
    EXEC dbo.Tracking_MoveCandidate @BatchId, @CandidateId, N'screening', N'interview', @Result OUTPUT;
    IF @Result <> 2 THROW 50000, 'Closed batch was modified.', 1;
    ROLLBACK TRANSACTION;
    PRINT 'Recruitment tracking SQL verification passed.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
