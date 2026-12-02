param([Parameter(Mandatory = $true)][string]$AdminPassword, [string]$BaseUrl = 'https://localhost:7207')
$ErrorActionPreference = 'Stop'
$tag = [guid]::NewGuid().ToString('N')
$user = "testperm$tag"
$role = "testperm$tag"
$password = 'HrmTest@2026!'
$adminSession = New-Object Microsoft.PowerShell.Commands.WebRequestSession
$userSession = New-Object Microsoft.PowerShell.Commands.WebRequestSession
function Request($session, $method, $path, $body = $null, $token = $null) {
    $args = @{ Method = $method; Uri = "$BaseUrl$path"; WebSession = $session; SkipHttpErrorCheck = $true }
    if ($null -ne $body) { $args.Body = $body | ConvertTo-Json; $args.ContentType = 'application/json' }
    if ($token) { $args.Headers = @{ 'X-CSRF-TOKEN' = $token } }
    Invoke-WebRequest @args
}
function Expect($response, $expected, $label) {
    if ($response.StatusCode -ne $expected) { throw "$label expected $expected, got $($response.StatusCode): $($response.Content)" }
    Write-Output "$label`: $expected"
}
function Token($session) { ((Request $session GET '/api/auth/csrf').Content | ConvertFrom-Json).data.requestToken }
try {
    Expect (Request $userSession POST '/api/auth/register' @{ userName = $user; password = $password } (Token $userSession)) 201 'Register test user'
    $sql = "INSERT dbo.AppRole(Name) VALUES(N'$role'); INSERT dbo.AppUserRole(UserId,RoleId) SELECT u.Id,r.Id FROM dbo.AppUser u CROSS JOIN dbo.AppRole r WHERE u.UserName=N'$user' AND r.Name=N'$role';"
    sqlcmd -S localhost -d HRM_2026 -E -b -Q $sql | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Could not assign test role.' }
    Expect (Request $adminSession POST '/api/auth/login' @{ userName = 'admin'; password = $AdminPassword } (Token $adminSession)) 204 'Admin login'
    Expect (Request $userSession POST '/api/auth/login' @{ userName = $user; password = $password } (Token $userSession)) 204 'Test user login'
    Expect (Request $userSession GET '/api/role-permissions') 403 'Non-admin cannot manage grants'
    Expect (Request $userSession GET '/api/candidates') 403 'Initially denied'
    $grants = ((Request $adminSession GET '/api/role-permissions').Content | ConvertFrom-Json).data
    $grant = $grants | Where-Object { $_.roleName -eq $role -and $_.code -eq 'Candidates.Read.All' }
    if (-not $grant) { throw 'Test role missing from matrix.' }
    $adminGrant = $grants | Where-Object { $_.roleName -eq 'Admin' -and $_.code -eq 'Candidates.Read.All' }
    $adminToken = Token $adminSession
    $adminSession.Headers.Remove('X-CSRF-TOKEN')
    Expect (Request $adminSession PUT "/api/role-permissions/$($grant.roleId)" @{ permissionId = $grant.permissionId; granted = $true }) 400 'Missing CSRF'
    Expect (Request $adminSession PUT "/api/role-permissions/$($grant.roleId)" @{ permissionId = $grant.permissionId } $adminToken) 400 'Missing grant state'
    Expect (Request $adminSession PUT "/api/role-permissions/$($adminGrant.roleId)" @{ permissionId = $grant.permissionId; granted = $false } $adminToken) 409 'Admin protected'
    Expect (Request $adminSession PUT "/api/role-permissions/$($grant.roleId)" @{ permissionId = $grant.permissionId; granted = $true } $adminToken) 204 'Grant'
    Expect (Request $userSession GET '/api/candidates') 200 'Grant effective in existing session'
    Expect (Request $userSession POST '/api/candidates' @{} (Token $userSession)) 403 'Other action remains denied'
    Expect (Request $adminSession PUT "/api/role-permissions/$($grant.roleId)" @{ permissionId = $grant.permissionId; granted = $false } $adminToken) 204 'Revoke'
    Expect (Request $userSession GET '/api/candidates') 403 'Revocation effective in existing session'
} finally {
    $sql = "DELETE rp FROM dbo.AppRolePermission rp JOIN dbo.AppRole r ON r.Id=rp.RoleId WHERE r.Name=N'$role'; DELETE ur FROM dbo.AppUserRole ur JOIN dbo.AppUser u ON u.Id=ur.UserId WHERE u.UserName=N'$user'; DELETE s FROM dbo.AuthSession s JOIN dbo.AppUser u ON u.Id=s.UserId WHERE u.UserName=N'$user'; DELETE FROM dbo.AppRole WHERE Name=N'$role'; DELETE FROM dbo.AppUser WHERE UserName=N'$user';"
    sqlcmd -S localhost -d HRM_2026 -E -b -Q $sql | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Could not clean up permission test data.' }
}
