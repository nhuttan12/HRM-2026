param(
    [string]$BaseUrl = 'https://localhost:7206',
    [string]$SqlServer = 'localhost\SQLEXPRESS',
    [string]$UserName = 'admin',
    [Parameter(Mandatory = $true)][string]$Password
)
$ErrorActionPreference = 'Stop'
$code = 'TEST-' + [guid]::NewGuid().ToString('N')
$session = New-Object Microsoft.PowerShell.Commands.WebRequestSession
function Request($Method, $Path, $Body, $Token) {
    $args = @{ Method = $Method; Uri = "$BaseUrl$Path"; WebSession = $session; SkipHttpErrorCheck = $true }
    if ($null -ne $Body) { $args.Body = ($Body | ConvertTo-Json); $args.ContentType = 'application/json' }
    if ($Token) { $args.Headers = @{ 'X-CSRF-TOKEN' = $Token } }
    Invoke-WebRequest @args
}
function Assert-Status($Response, $Expected, $Label) {
    if ($Response.StatusCode -ne $Expected) { throw "$Label returned $($Response.StatusCode), expected $Expected. $($Response.Content)" }
    Write-Output "$Label`: $Expected"
}
try {
    $token = (Request 'GET' '/api/auth/csrf' $null $null).Content | ConvertFrom-Json
    $login = Request 'POST' '/api/auth/login' @{ userName = $UserName; password = $Password } $token.data.requestToken
    Assert-Status $login 204 'Login'
    $token = ((Request 'GET' '/api/auth/csrf' $null $null).Content | ConvertFrom-Json).data.requestToken
    $body = @{ code = $code; name = 'API test'; position = 'Developer'; quantity = 2; startDate = '2026-12-01'; endDate = '2026-12-31'; experienceYears = 1.5 }
    Assert-Status (Request 'POST' '/api/recruitment-batches' $body $null) 400 'Missing CSRF'
    $invalid = $body.Clone(); $invalid.endDate = '2026-11-01'
    Assert-Status (Request 'POST' '/api/recruitment-batches' $invalid $token) 400 'Invalid date range'
    $created = Request 'POST' '/api/recruitment-batches' $body $token
    Assert-Status $created 201 'Create batch'
    $result = $created.Content | ConvertFrom-Json
    if ($result.data.code -ne $code -or $result.data.quantity -ne 2 -or $result.data.experienceYears -ne 1.5 -or $result.data.status -ne 'Đang mở') { throw 'Created batch response did not match the request.' }
    Assert-Status (Request 'POST' '/api/recruitment-batches' $body $token) 409 'Duplicate code'
}
finally {
    # The unique test record belongs only to this run.
    sqlcmd -S $SqlServer -E -C -b -d HRM_2026 -Q "DELETE dbo.RecruitmentBatch WHERE Code = N'$code'" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not clean up test batch $code." }
}
