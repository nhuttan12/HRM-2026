param([Parameter(Mandatory = $true)][string]$Password, [string]$BaseUrl = 'https://localhost:7207')
$ErrorActionPreference = 'Stop'
$suffix = [guid]::NewGuid().ToString('N')
$proposalCode = "TEST-P-$suffix"
$batchCode = "TEST-B-$suffix"
$directCode = "TEST-D-$suffix"
$session = New-Object Microsoft.PowerShell.Commands.WebRequestSession
function Request($method, $path, $body = $null, $token = $null) {
    $args = @{ Method = $method; Uri = "$BaseUrl$path"; WebSession = $session; SkipHttpErrorCheck = $true }
    if ($null -ne $body) { $args.Body = $body | ConvertTo-Json; $args.ContentType = 'application/json' }
    if ($token) { $args.Headers = @{ 'X-CSRF-TOKEN' = $token } }
    Invoke-WebRequest @args
}
function Expect($response, $status, $label) {
    if ($response.StatusCode -ne $status) { throw "$label returned $($response.StatusCode): $($response.Content)" }
    Write-Output "$label`: $status"
}
try {
    $token = ((Request GET '/api/auth/csrf').Content | ConvertFrom-Json).data.requestToken
    Expect (Request POST '/api/auth/login' @{ userName = 'admin'; password = $Password } $token) 204 'Login'
    $token = ((Request GET '/api/auth/csrf').Content | ConvertFrom-Json).data.requestToken
    $body = @{ code = $proposalCode; name = 'Workflow test'; position = 'Tester'; quantity = 2; startDate = '2026-12-01'; endDate = '2026-12-31'; experienceYears = 1 }
    $proposal = Request POST '/api/recruitment-batches/proposals' $body $token
    Expect $proposal 201 'Create proposal'
    $item = ($proposal.Content | ConvertFrom-Json).data
    if ($item.status -ne 'Chờ duyệt') { throw 'Proposal status is not pending.' }
    Expect (Request POST '/api/recruitment-batches/proposals' $body $token) 409 'Duplicate proposal'
    $body.code = $directCode
    Expect (Request POST '/api/recruitment-batches' $body $token) 201 'Direct batch'
    Expect (Request POST '/api/recruitment-batches/from-proposal' @{ proposalId = $item.id; code = $directCode } $token) 409 'Duplicate batch code'
    $pending = (Request GET '/api/recruitment-batches/proposals').Content | ConvertFrom-Json
    if (-not ($pending.data | Where-Object { $_.code -eq $proposalCode -and $_.status -eq 'Chờ duyệt' })) { throw 'Conflict changed proposal status.' }
    Expect (Request POST '/api/recruitment-batches/from-proposal' @{ proposalId = $item.id; code = $batchCode } $token) 204 'Open from proposal'
    Expect (Request POST '/api/recruitment-batches/from-proposal' @{ proposalId = $item.id; code = "$batchCode-2" } $token) 409 'Open proposal twice'
    $proposals = (Request GET '/api/recruitment-batches/proposals').Content | ConvertFrom-Json
    $batches = (Request GET '/api/recruitment-batches').Content | ConvertFrom-Json
    if (-not ($proposals.data | Where-Object { $_.code -eq $proposalCode -and $_.status -eq 'Đã duyệt' })) { throw 'Proposal not approved.' }
    if (-not ($batches.data | Where-Object { $_.code -eq $batchCode -and $_.name -eq 'Workflow test' -and $_.status -eq 'Đang mở' })) { throw 'Batch missing or incorrect.' }
    Write-Output 'List and status verification: passed'
} finally {
    $query = "DELETE FROM dbo.RecruitmentBatch WHERE Code IN (N'$batchCode', N'$directCode'); DELETE FROM dbo.RecruitmentProposal WHERE Code = N'$proposalCode';"
    sqlcmd -S localhost -d HRM_2026 -E -b -Q $query | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Could not clean up test records.' }
}
