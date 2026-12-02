param([Parameter(Mandatory = $true)][string]$Password)
$ErrorActionPreference = 'Stop'
$BaseUrl = 'https://localhost:7206'
$suffix = [guid]::NewGuid().ToString('N')
$candidateCode = "TRACK-TEST-C-$suffix"
$batchCode = "TRACK-TEST-B-$suffix"
$session = New-Object Microsoft.PowerShell.Commands.WebRequestSession
function Request($method, $path, $body = $null, $token = $null) {
    $session.Headers.Remove('X-CSRF-TOKEN')
    $args = @{ Method = $method; Uri = "$BaseUrl$path"; WebSession = $session; SkipHttpErrorCheck = $true }
    if ($null -ne $body) { $args.Body = $body | ConvertTo-Json -Depth 8 -Compress; $args.ContentType = 'application/json' }
    if ($token) { $args.Headers = @{ 'X-CSRF-TOKEN' = $token } }
    Invoke-WebRequest @args
}
function Expect($response, $status, $label) {
    if ($response.StatusCode -ne $status) { throw "$label returned HTTP $($response.StatusCode)." }
    Write-Output "$label`: $status"
}
try {
    Expect (Request GET '/api/recruitment-batches/1/tracking/candidates') 401 'Anonymous read'
    $token = ((Request GET '/api/auth/csrf').Content | ConvertFrom-Json).data.requestToken
    Expect (Request POST '/api/auth/login' @{ userName = 'admin'; password = $Password } $token) 204 'Login'
    $token = ((Request GET '/api/auth/csrf').Content | ConvertFrom-Json).data.requestToken
    $candidate = Request POST '/api/candidates' @{ candidateCode = $candidateCode; fullName = 'Tracking Test'; email = 'tracking@example.invalid'; phone = '0'; position = 'Tester'; applicationDate = '2026-01-01'; educationLevel = 'Test' } $token
    Expect $candidate 201 'Create test candidate'
    $candidateId = ($candidate.Content | ConvertFrom-Json).data.id
    $batch = Request POST '/api/recruitment-batches' @{ code = $batchCode; name = 'Tracking Test'; position = 'Tester'; quantity = 1; startDate = '2026-01-01'; endDate = '2026-12-31' } $token
    Expect $batch 201 'Create test batch'
    $batchId = ($batch.Content | ConvertFrom-Json).data.id
    $base = "/api/recruitment-batches/$batchId/tracking"
    Expect (Request POST "$base/candidates" @{ candidateIds = @($candidateId) }) 400 'Missing CSRF'
    Expect (Request POST "$base/candidates" @{ candidateIds = @($candidateId) } $token) 204 'Add candidate'
    Expect (Request POST "$base/candidates" @{ candidateIds = @($candidateId) } $token) 409 'Duplicate candidate'
    $list = Request GET "$base/candidates"
    Expect $list 200 'List candidates'
    if (-not (($list.Content | ConvertFrom-Json).data | Where-Object { $_.id -eq $candidateId -and $_.stageCode -eq 'new' })) { throw 'Candidate missing from board.' }
    Expect (Request PUT "$base/candidates/$candidateId/stage" @{ previousStage = 'new'; stage = 'screening' } $token) 204 'Move candidate'
    Expect (Request PUT "$base/candidates/$candidateId/stage" @{ previousStage = 'new'; stage = 'offer' } $token) 409 'Stale move'
    $rounds = Request GET "$base/candidates/$candidateId/rounds"
    Expect $rounds 200 'List rounds'
    $round = (($rounds.Content | ConvertFrom-Json).data | Select-Object -First 1)
    if ($null -eq $round) { throw 'Default rounds missing.' }
    $schedule = @{ previousStatus = $round.status; status = $round.status; updateSchedule = $true; interviewer = 'Test Interviewer'; interviewDate = '2026-12-15T09:30:00' }
    Expect (Request PUT "$base/candidates/$candidateId/rounds/$($round.id)" $schedule $token) 204 'Set interview schedule'
    $rounds = (Request GET "$base/candidates/$candidateId/rounds").Content | ConvertFrom-Json
    $scheduled = $rounds.data | Where-Object { $_.id -eq $round.id }
    if ($scheduled.interviewer -ne 'Test Interviewer' -or ([datetime]$scheduled.interviewDate).ToString('yyyy-MM-ddTHH:mm') -ne '2026-12-15T09:30') { throw 'Interview schedule not saved.' }
    $board = (Request GET "$base/candidates").Content | ConvertFrom-Json
    if (-not ($board.data | Where-Object { $_.id -eq $candidateId -and $_.interviewer -eq 'Test Interviewer' })) { throw 'Interview schedule missing on board.' }
    $status = @{ previousStatus = $round.status; status = 'Đã đậu' }
    Expect (Request PUT "$base/candidates/$candidateId/rounds/$($round.id)" $status $token) 204 'Update round'
    Expect (Request PUT "$base/candidates/$candidateId/rounds/$($round.id)" $status $token) 409 'Stale round'
    $negotiation = Request GET "$base/candidates/$candidateId/negotiation"
    Expect $negotiation 200 'Negotiation status'
    if (($negotiation.Content | ConvertFrom-Json).data.state -ne 'not_sent') { throw 'Unexpected negotiation status.' }
    $preview = Request GET "$base/candidates/$candidateId/negotiation/email-preview"
    Expect $preview 200 'Email preview'
    $mail = ($preview.Content | ConvertFrom-Json).data
    if ($mail.recipient -ne 'tracking@example.invalid' -or $mail.body -notlike '*Tracking Test*') { throw 'Email preview did not contain the intended recipient and name.' }
    Expect (Request POST "$base/candidates/$candidateId/negotiation/onboard" @{} $token) 409 'Onboard before acceptance'
    $rounds = (Request GET "$base/candidates/$candidateId/rounds").Content | ConvertFrom-Json
    foreach ($pending in $rounds.data | Where-Object { $_.status -ne 'Đã đậu' }) {
        Expect (Request PUT "$base/candidates/$candidateId/rounds/$($pending.id)" @{ previousStatus = $pending.status; status = 'Đã đậu' } $token) 204 'Pass round'
    }
    Expect (Request PUT "$base/candidates/$candidateId/stage" @{ previousStage = 'screening'; stage = 'hired' } $token) 204 'Move to hired'
    # Simulate an already-sent invitation in the local test database; no email is sent.
    $rawToken = [Security.Cryptography.RandomNumberGenerator]::GetBytes(32)
    $responseToken = [Convert]::ToBase64String($rawToken).TrimEnd('=').Replace('+', '-').Replace('/', '_')
    $hashHex = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($rawToken))
    $seed = "INSERT dbo.CandidateNegotiation(BatchCandidateId, State, TokenHash, TokenExpiresAtUtc, SentAtUtc) SELECT Id, N'sent', 0x$hashHex, DATEADD(day,1,SYSUTCDATETIME()), SYSUTCDATETIME() FROM dbo.BatchCandidate WHERE BatchId=$([long]$batchId) AND CandidateId=$([long]$candidateId);"
    sqlcmd -S '.\SQLEXPRESS' -d HRM_2026 -E -b -Q $seed | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Could not prepare simulated invitation.' }
    $adminSession = $session
    $session = New-Object Microsoft.PowerShell.Commands.WebRequestSession
    $anonymousToken = ((Request GET '/api/auth/csrf').Content | ConvertFrom-Json).data.requestToken
    Expect (Request POST '/api/offer-response' @{ token = $responseToken; accept = $true } $anonymousToken) 204 'Anonymous acceptance'
    Expect (Request POST '/api/offer-response' @{ token = $responseToken; accept = $true } $anonymousToken) 400 'Reject response replay'
    $session = $adminSession
    Expect (Request PUT "$base/candidates/$candidateId/negotiation/response" @{ previousState = 'accepted'; accept = $false } $token) 204 'Record manual refusal'
    $manual = (Request GET "$base/candidates/$candidateId/negotiation").Content | ConvertFrom-Json
    if ($manual.data.state -ne 'declined' -or $manual.data.responseSource -ne 'manual' -or $manual.data.respondedBy -ne 'admin') { throw 'Manual refusal or audit information missing.' }
    Expect (Request PUT "$base/candidates/$candidateId/negotiation/response" @{ previousState = 'accepted'; accept = $true } $token) 409 'Reject stale manual response'
    Expect (Request PUT "$base/candidates/$candidateId/negotiation/response" @{ previousState = 'declined'; accept = $true } $token) 204 'Record manual acceptance'
    Expect (Request POST "$base/candidates/$candidateId/negotiation/onboard" @{} $token) 204 'Onboard accepted candidate'
    $negotiation = (Request GET "$base/candidates/$candidateId/negotiation").Content | ConvertFrom-Json
    if ($negotiation.data.state -ne 'onboarded' -or -not $negotiation.data.employeeCode) { throw 'Employee record not reported.' }
    Expect (Request POST "$base/candidates/$candidateId/negotiation/onboard" @{} $token) 409 'Reject duplicate onboarding'
    $token = ((Request GET '/api/auth/csrf').Content | ConvertFrom-Json).data.requestToken
    Expect (Request POST '/api/auth/logout' $null $token) 204 'Logout'
} finally {
    # Only this run's randomly named records are removed; dependent rows are scoped to that batch.
    $query = "DELETE n FROM dbo.CandidateNegotiation n JOIN dbo.BatchCandidate bc ON bc.Id=n.BatchCandidateId JOIN dbo.RecruitmentBatch b ON b.Id=bc.BatchId WHERE b.Code=N'$batchCode'; DELETE e FROM dbo.Employee e JOIN dbo.Candidate c ON c.Id=e.CandidateId WHERE c.CandidateCode=N'$candidateCode'; DELETE r FROM dbo.InterviewRound r JOIN dbo.BatchCandidate bc ON bc.Id = r.BatchCandidateId JOIN dbo.RecruitmentBatch b ON b.Id = bc.BatchId WHERE b.Code = N'$batchCode'; DELETE bc FROM dbo.BatchCandidate bc JOIN dbo.RecruitmentBatch b ON b.Id = bc.BatchId WHERE b.Code = N'$batchCode'; DELETE FROM dbo.RecruitmentBatch WHERE Code = N'$batchCode'; DELETE FROM dbo.Candidate WHERE CandidateCode = N'$candidateCode';"
    sqlcmd -S '.\SQLEXPRESS' -d HRM_2026 -E -b -Q $query | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Could not clean up test records.' }
}
