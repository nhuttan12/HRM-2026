-- Authentication stored procedures for SQL Server.
-- Run after the HRM schema has been created, using SSMS or sqlcmd.
USE [HRM_2026];
GO

-- Open a direct recruitment batch. The unique code check is protected against concurrent requests.
CREATE OR ALTER PROCEDURE dbo.RecruitmentBatch_CreateDirect
    @Code NVARCHAR(255), @Name NVARCHAR(255), @Position NVARCHAR(255),
    @Quantity INT, @StartDate DATE, @EndDate DATE, @ExperienceYears DECIMAL(9,2),
    @CreatedBy NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Id BIGINT;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.RecruitmentBatch WITH (UPDLOCK, HOLDLOCK) WHERE Code = @Code)
        BEGIN
            INSERT dbo.RecruitmentBatch (Code, Name, Position, Quantity, StartDate, EndDate, Status,
                ExperienceYears, OpenedBy, OpenedDate, CreatedBy)
            VALUES (@Code, @Name, @Position, @Quantity, @StartDate, @EndDate, N'Đang mở',
                @ExperienceYears, @CreatedBy, CONVERT(DATE, GETDATE()), @CreatedBy);
            SET @Id = SCOPE_IDENTITY();
        END;
        COMMIT TRANSACTION;
        SELECT Id, Code, Name, Position, Quantity, StartDate, EndDate, Status, ExperienceYears
        FROM dbo.RecruitmentBatch WHERE Id = @Id;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Recruitment lists share a common first result set.
CREATE OR ALTER PROCEDURE dbo.Recruitment_List @Proposals BIT
AS
BEGIN
    SET NOCOUNT ON;
    IF @Proposals = 1
        SELECT Id, Code, Name, Position, Quantity, StartDate, EndDate, Status, ExperienceYears FROM dbo.RecruitmentProposal ORDER BY Id DESC;
    ELSE
        SELECT Id, Code, Name, Position, Quantity, StartDate, EndDate, Status, ExperienceYears FROM dbo.RecruitmentBatch ORDER BY Id DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.RecruitmentProposal_Create
    @Code NVARCHAR(255), @Name NVARCHAR(255), @Position NVARCHAR(255), @Quantity INT,
    @StartDate DATE, @EndDate DATE, @ExperienceYears DECIMAL(9,2)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Id BIGINT;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.RecruitmentProposal WITH (UPDLOCK, HOLDLOCK) WHERE Code = @Code)
        BEGIN
            INSERT dbo.RecruitmentProposal (Code, Name, Position, Quantity, StartDate, EndDate, Status, ExperienceYears, ProposalDate)
            VALUES (@Code, @Name, @Position, @Quantity, @StartDate, @EndDate, N'Chờ duyệt', @ExperienceYears, CONVERT(DATE, GETDATE()));
            SET @Id = SCOPE_IDENTITY();
        END;
        COMMIT TRANSACTION;
        SELECT Id, Code, Name, Position, Quantity, StartDate, EndDate, Status, ExperienceYears FROM dbo.RecruitmentProposal WHERE Id = @Id;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.RecruitmentBatch_CreateFromProposal
    @ProposalId BIGINT, @Code NVARCHAR(255), @OpenedBy NVARCHAR(255), @Result INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Result = 0;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.RecruitmentProposal WITH (UPDLOCK, HOLDLOCK) WHERE Id = @ProposalId)
            SET @Result = 2;
        ELSE IF NOT EXISTS (SELECT 1 FROM dbo.RecruitmentProposal WHERE Id = @ProposalId AND Status = N'Chờ duyệt')
            SET @Result = 3;
        ELSE IF NOT EXISTS (SELECT 1 FROM dbo.RecruitmentBatch WITH (UPDLOCK, HOLDLOCK) WHERE Code = @Code)
        BEGIN
            INSERT dbo.RecruitmentBatch (Code, Name, Position, Quantity, StartDate, EndDate, Status, ExperienceYears,
                ProposalDate, ApprovedBy, ApprovedDate, OpenedBy, OpenedDate, CreatedBy, ProposalId)
            SELECT @Code, Name, Position, Quantity, StartDate, EndDate, N'Đang mở', ExperienceYears,
                ProposalDate, @OpenedBy, CONVERT(DATE, GETDATE()), @OpenedBy, CONVERT(DATE, GETDATE()), @OpenedBy, Id
            FROM dbo.RecruitmentProposal WHERE Id = @ProposalId;
            UPDATE dbo.RecruitmentProposal SET Status = N'Đã duyệt', ApprovedBy = @OpenedBy WHERE Id = @ProposalId;
            SET @Result = 1;
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Load grants for each authenticated request so changes take effect immediately.
CREATE OR ALTER PROCEDURE dbo.Auth_GetPermissions @UserId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT DISTINCT p.Code FROM dbo.AppUserRole ur
    JOIN dbo.AppRolePermission rp ON rp.RoleId = ur.RoleId
    JOIN dbo.AppPermission p ON p.Id = rp.PermissionId WHERE ur.UserId = @UserId;
END;
GO

-- Only expose capabilities enforced by the current API. Admin remains the recovery role.
CREATE OR ALTER PROCEDURE dbo.RolePermission_List
AS
BEGIN
    SET NOCOUNT ON;
    SELECT r.Id, r.Name, p.Id, p.Code, p.Description,
        CONVERT(BIT, CASE WHEN r.Name = N'Admin' OR rp.PermissionId IS NOT NULL THEN 1 ELSE 0 END),
        CONVERT(BIT, CASE WHEN r.Name = N'Admin' THEN 0 ELSE 1 END)
    FROM dbo.AppRole r CROSS JOIN dbo.AppPermission p
    LEFT JOIN dbo.AppRolePermission rp ON rp.RoleId = r.Id AND rp.PermissionId = p.Id
    WHERE p.Code IN (N'Candidates.Read.All', N'Candidates.Create', N'Candidates.Write.All', N'RecruitmentBatches.Read.All', N'RecruitmentBatches.Write.All', N'RecruitmentBatches.Create', N'Employees.Create')
    ORDER BY r.Name, p.Code;
END;
GO

CREATE OR ALTER PROCEDURE dbo.RolePermission_Set @RoleId INT, @PermissionId INT, @Granted BIT, @Result INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Result = 0;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF EXISTS (SELECT 1 FROM dbo.AppRole WHERE Id = @RoleId AND Name = N'Admin') SET @Result = 2;
        ELSE IF EXISTS (SELECT 1 FROM dbo.AppRole WHERE Id = @RoleId)
            AND EXISTS (SELECT 1 FROM dbo.AppPermission WHERE Id = @PermissionId AND Code IN (N'Candidates.Read.All', N'Candidates.Create', N'Candidates.Write.All', N'RecruitmentBatches.Read.All', N'RecruitmentBatches.Write.All', N'RecruitmentBatches.Create', N'Employees.Create'))
        BEGIN
            IF @Granted = 1 AND NOT EXISTS (SELECT 1 FROM dbo.AppRolePermission WITH (UPDLOCK, HOLDLOCK) WHERE RoleId = @RoleId AND PermissionId = @PermissionId)
                INSERT dbo.AppRolePermission (RoleId, PermissionId) VALUES (@RoleId, @PermissionId);
            IF @Granted = 0 DELETE dbo.AppRolePermission WHERE RoleId = @RoleId AND PermissionId = @PermissionId;
            SET @Result = 1;
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Look up account credentials and lockout state by normalized login name.
CREATE OR ALTER PROCEDURE dbo.Auth_FindUserByNormalizedName
    @NormalizedUserName NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, UserName, PasswordHash, IsActive, FailedLoginCount, LockoutEndUtc
    FROM dbo.AppUser
    WHERE NormalizedUserName = @NormalizedUserName;
END;
GO

-- Count failed logins and temporarily lock the account after five failures.
CREATE OR ALTER PROCEDURE dbo.Auth_RecordLoginFailure
    @UserId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.AppUser
    SET FailedLoginCount = CASE WHEN FailedLoginCount + 1 >= 5 THEN 0 ELSE FailedLoginCount + 1 END,
        LockoutEndUtc = CASE WHEN FailedLoginCount + 1 >= 5
            THEN DATEADD(minute, 15, SYSUTCDATETIME()) ELSE LockoutEndUtc END
    WHERE Id = @UserId;
END;
GO

-- Reset the failure counter and create the revocable session in one transaction.
CREATE OR ALTER PROCEDURE dbo.Auth_CreateSession
    @UserId BIGINT,
    @SessionId UNIQUEIDENTIFIER,
    @ExpiresAtUtc DATETIME2
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE dbo.AppUser
        SET FailedLoginCount = 0, LockoutEndUtc = NULL
        WHERE Id = @UserId;

        INSERT dbo.AuthSession (Id, UserId, ExpiresAtUtc)
        VALUES (@SessionId, @UserId, @ExpiresAtUtc);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- A valid session with no roles returns one NULL row; no rows means an invalid session.
-- Return current roles only when the session and account are still valid.
CREATE OR ALTER PROCEDURE dbo.Auth_GetSessionRoles
    @UserId BIGINT,
    @SessionId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT r.Name
    FROM dbo.AuthSession s
    JOIN dbo.AppUser u ON u.Id = s.UserId
    LEFT JOIN dbo.AppUserRole ur ON ur.UserId = u.Id
    LEFT JOIN dbo.AppRole r ON r.Id = ur.RoleId
    WHERE s.Id = @SessionId
      AND s.UserId = @UserId
      AND s.RevokedAtUtc IS NULL
      AND s.ExpiresAtUtc > SYSUTCDATETIME()
      AND u.IsActive = 1;
END;
GO

-- Revoke a specific user session without removing its audit record.
CREATE OR ALTER PROCEDURE dbo.Auth_RevokeSession
    @UserId BIGINT,
    @SessionId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.AuthSession
    SET RevokedAtUtc = SYSUTCDATETIME()
    WHERE Id = @SessionId AND UserId = @UserId AND RevokedAtUtc IS NULL;
END;
GO

-- New accounts have no roles; role assignment is performed separately.
-- Check the normalized name under a transaction and insert an account without roles.
CREATE OR ALTER PROCEDURE dbo.Auth_RegisterUser
    @UserName NVARCHAR(MAX),
    @NormalizedUserName NVARCHAR(MAX),
    @PasswordHash NVARCHAR(MAX),
    @Created BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Created = 0;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (
            SELECT 1 FROM dbo.AppUser WITH (UPDLOCK, HOLDLOCK)
            WHERE NormalizedUserName = @NormalizedUserName
        )
        BEGIN
            INSERT dbo.AppUser (UserName, NormalizedUserName, PasswordHash)
            VALUES (@UserName, @NormalizedUserName, @PasswordHash);
            SET @Created = 1;
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Candidate endpoints: one procedure per operation. Search treats the keyword as literal text.
CREATE OR ALTER PROCEDURE dbo.Candidate_Search
    @Keyword NVARCHAR(255), @Page INT, @PageSize INT, @Total BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Pattern NVARCHAR(520) = N'%' + REPLACE(REPLACE(REPLACE(REPLACE(@Keyword, N'~', N'~~'), N'%', N'~%'), N'_', N'~_'), N'[', N'~[') + N'%';
    SELECT @Total = COUNT_BIG(*) FROM dbo.Candidate
    WHERE CandidateCode LIKE @Pattern ESCAPE N'~' OR FullName LIKE @Pattern ESCAPE N'~' OR Email LIKE @Pattern ESCAPE N'~';
    SELECT Id, CandidateCode, FullName, Email, Phone, Position FROM dbo.Candidate
    WHERE CandidateCode LIKE @Pattern ESCAPE N'~' OR FullName LIKE @Pattern ESCAPE N'~' OR Email LIKE @Pattern ESCAPE N'~'
    ORDER BY Id DESC OFFSET (@Page - 1) * @PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;
END;
GO

-- A single JSON document keeps related profile sections in one result set.
CREATE OR ALTER PROCEDURE dbo.Candidate_GetByCode @Code NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT (SELECT c.CandidateCode AS candidateCode, c.FullName AS fullName, c.Email AS email,
        c.Phone AS phone, c.Position AS position, c.ApplicationDate AS applicationDate,
        c.DateOfBirth AS dateOfBirth, c.Gender AS gender, c.Address AS address,
        c.EducationLevel AS educationLevel, c.ExperienceYears AS experienceYears,
        c.CurrentCompany AS currentCompany, c.ExpectedSalary AS expectedSalary,
        c.NoticePeriod AS noticePeriod, c.CvUrl AS cvUrl, c.Note AS note,
        JSON_QUERY(COALESCE((SELECT Skill AS skill, YearsOfExperience AS yearsOfExperience, CompanyName AS companyName FROM dbo.CandidateSkill WHERE CandidateId = c.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS skills,
        JSON_QUERY(COALESCE((SELECT JobTitle AS jobTitle, CompanyName AS companyName, StartDate AS startDate, EndDate AS endDate, Description AS description FROM dbo.CandidateWorkHistory WHERE CandidateId = c.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS workHistories,
        JSON_QUERY(COALESCE((SELECT SchoolName AS schoolName, GraduationType AS graduationType, StudyYear AS studyYear, GraduationYear AS graduationYear, Major AS major FROM dbo.CandidateDegree WHERE CandidateId = c.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS degrees,
        JSON_QUERY(COALESCE((SELECT CertificateName AS certificateName, CertificateType AS certificateType, IssueDate AS issueDate, ExpiryDate AS expiryDate, IssuingOrganization AS issuingOrganization FROM dbo.CandidateCertificate WHERE CandidateId = c.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS certificates,
        JSON_QUERY(COALESCE((SELECT FullName AS fullName, Relationship AS relationship, BirthYear AS birthYear, CurrentOccupation AS currentOccupation FROM dbo.CandidateRelative WHERE CandidateId = c.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS relatives,
        JSON_QUERY((SELECT Facebook AS facebook, Linkedin AS linkedin, Github AS github, Portfolio AS portfolio FROM dbo.CandidateSocialLink WHERE CandidateId = c.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS socialLinks
        FROM dbo.Candidate c WHERE c.CandidateCode = @Code FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS ProfileJson;
END;
GO

-- Direct creation stores the basic profile; additional sections are maintained separately.
CREATE OR ALTER PROCEDURE dbo.Candidate_Create
    @CandidateCode NVARCHAR(255), @FullName NVARCHAR(255), @Email NVARCHAR(255),
    @Phone NVARCHAR(255), @Position NVARCHAR(255), @ApplicationDate DATE, @EducationLevel NVARCHAR(255), @Id BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Id = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.Candidate WITH (UPDLOCK, HOLDLOCK) WHERE CandidateCode = @CandidateCode)
        BEGIN
            INSERT dbo.Candidate (CandidateCode, FullName, Email, Phone, Position, ApplicationDate, EducationLevel)
            VALUES (@CandidateCode, @FullName, @Email, @Phone, @Position, @ApplicationDate, @EducationLevel);
            SET @Id = SCOPE_IDENTITY();
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Update basic profile fields without changing related sections or the candidate code.
CREATE OR ALTER PROCEDURE dbo.Candidate_Update
    @Code NVARCHAR(255), @FullName NVARCHAR(255), @Email NVARCHAR(255),
    @Phone NVARCHAR(255), @Position NVARCHAR(255), @ApplicationDate DATE,
    @EducationLevel NVARCHAR(255), @Updated BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Candidate SET FullName = @FullName, Email = @Email, Phone = @Phone,
        Position = @Position, ApplicationDate = @ApplicationDate, EducationLevel = @EducationLevel
    WHERE CandidateCode = @Code;
    SET @Updated = CASE WHEN @@ROWCOUNT = 0 THEN 0 ELSE 1 END;
END;
GO

-- Preserve recruitment history: candidates linked to a batch cannot be deleted.
CREATE OR ALTER PROCEDURE dbo.Candidate_Delete @Id BIGINT, @Result INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Result = 0; -- 0 not found, 1 deleted, 2 linked to recruitment.
    BEGIN TRY
        BEGIN TRANSACTION;
        IF EXISTS (SELECT 1 FROM dbo.Candidate WITH (UPDLOCK, HOLDLOCK) WHERE Id = @Id)
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.BatchCandidate WITH (UPDLOCK, HOLDLOCK) WHERE CandidateId = @Id)
                SET @Result = 2;
            ELSE
            BEGIN
                DELETE dbo.CandidateSkill WHERE CandidateId = @Id;
                DELETE dbo.CandidateWorkHistory WHERE CandidateId = @Id;
                DELETE dbo.CandidateDegree WHERE CandidateId = @Id;
                DELETE dbo.CandidateCertificate WHERE CandidateId = @Id;
                DELETE dbo.CandidateRelative WHERE CandidateId = @Id;
                DELETE dbo.CandidateSocialLink WHERE CandidateId = @Id;
                DELETE dbo.CandidateAssignment WHERE CandidateId = @Id;
                DELETE dbo.Candidate WHERE Id = @Id;
                SET @Result = 1;
            END;
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
