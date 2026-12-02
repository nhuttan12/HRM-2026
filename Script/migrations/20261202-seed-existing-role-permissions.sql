-- One-time transition from the former hard-coded policies; do not rerun after managing grants.
-- Apply only when no grants have previously been configured.
SET XACT_ABORT ON;
BEGIN TRANSACTION;
IF EXISTS (SELECT 1 FROM dbo.AppRolePermission)
BEGIN
    ROLLBACK TRANSACTION;
    THROW 50001, 'Existing grants found; migrate existing policies manually.', 1;
END;
INSERT dbo.AppRolePermission (RoleId, PermissionId)
SELECT r.Id, p.Id FROM dbo.AppRole r JOIN dbo.AppPermission p ON
    (r.Name = N'HR' AND p.Code IN (N'Candidates.Read.All', N'Candidates.Create', N'Candidates.Write.All', N'RecruitmentBatches.Read.All', N'RecruitmentBatches.Create')) OR
    (r.Name = N'HiringManager' AND p.Code = N'Candidates.Read.All');
COMMIT TRANSACTION;
GO
