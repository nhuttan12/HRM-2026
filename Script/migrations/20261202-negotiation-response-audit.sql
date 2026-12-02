-- Retain the origin of a candidate's response; existing responses used the confirmation link.
SET XACT_ABORT ON;
BEGIN TRANSACTION;
IF COL_LENGTH(N'dbo.CandidateNegotiation', N'ResponseSource') IS NULL
    ALTER TABLE dbo.CandidateNegotiation ADD ResponseSource NVARCHAR(20) NULL;
IF COL_LENGTH(N'dbo.CandidateNegotiation', N'RespondedBy') IS NULL
    ALTER TABLE dbo.CandidateNegotiation ADD RespondedBy NVARCHAR(256) NULL;
COMMIT TRANSACTION;
GO
UPDATE dbo.CandidateNegotiation SET ResponseSource=N'link'
WHERE ResponseSource IS NULL AND RespondedAtUtc IS NOT NULL AND State IN (N'accepted',N'declined',N'onboarded');
GO
