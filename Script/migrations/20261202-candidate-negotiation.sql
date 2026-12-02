-- New records only; does not alter existing applicant or employee data.
SET XACT_ABORT ON;
BEGIN TRANSACTION;
IF OBJECT_ID(N'dbo.Employee', N'U') IS NULL
    CREATE TABLE dbo.Employee (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Employee PRIMARY KEY,
        EmployeeCode NVARCHAR(40) NOT NULL CONSTRAINT UQ_Employee_Code UNIQUE,
        CandidateId BIGINT NOT NULL CONSTRAINT UQ_Employee_Candidate UNIQUE,
        FullName NVARCHAR(255) NOT NULL, Email NVARCHAR(255) NOT NULL,
        Phone NVARCHAR(255) NOT NULL, Position NVARCHAR(255) NOT NULL, CreatedBy NVARCHAR(256) NOT NULL,
        CreatedAtUtc DATETIME2(0) NOT NULL CONSTRAINT DF_Employee_Created DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_Employee_Candidate FOREIGN KEY (CandidateId) REFERENCES dbo.Candidate(Id)
    );
IF NOT EXISTS (SELECT 1 FROM dbo.AppPermission WHERE Code=N'Employees.Create')
    INSERT dbo.AppPermission(Code, Description) VALUES (N'Employees.Create', N'Create employee records through onboarding');
IF OBJECT_ID(N'dbo.CandidateNegotiation', N'U') IS NULL
    CREATE TABLE dbo.CandidateNegotiation (
        BatchCandidateId BIGINT NOT NULL CONSTRAINT PK_CandidateNegotiation PRIMARY KEY,
        State NVARCHAR(30) NOT NULL,
        TokenHash VARBINARY(32) NULL,
        TokenExpiresAtUtc DATETIME2(0) NULL,
        SentAtUtc DATETIME2(0) NULL,
        RespondedAtUtc DATETIME2(0) NULL,
        EmployeeId BIGINT NULL,
        CONSTRAINT UQ_CandidateNegotiation_TokenHash UNIQUE (TokenHash),
        CONSTRAINT FK_CandidateNegotiation_BatchCandidate FOREIGN KEY (BatchCandidateId) REFERENCES dbo.BatchCandidate(Id),
        CONSTRAINT FK_CandidateNegotiation_Employee FOREIGN KEY (EmployeeId) REFERENCES dbo.Employee(Id),
        CONSTRAINT CK_CandidateNegotiation_State CHECK (State IN (N'sending', N'sent', N'accepted', N'declined', N'failed', N'onboarded'))
    );
COMMIT TRANSACTION;
GO
