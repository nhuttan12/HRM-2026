param([Parameter(Mandatory = $true)][string]$Password, [string]$BaseUrl = 'https://localhost:7206')
$ErrorActionPreference = 'Stop'
$session = New-Object Microsoft.PowerShell.Commands.WebRequestSession
$code = 'TEST-' + [guid]::NewGuid().ToString('N')
$id = $null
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
    Expect (Request GET '/api/candidates') 401 'Anonymous list'
    $token = ((Request GET '/api/auth/csrf').Content | ConvertFrom-Json).data.requestToken
    Expect (Request POST '/api/auth/login' @{ userName = 'admin'; password = $Password } $token) 204 'Login'
    $token = ((Request GET '/api/auth/csrf').Content | ConvertFrom-Json).data.requestToken
    $body = @{ candidateCode = $code; fullName = "Test $code"; email = "$code@example.com"; phone = '0901234567'; position = 'Developer'; applicationDate = '2026-12-01'; educationLevel = 'University' }
    $created = Request POST '/api/candidates' $body $token
    Expect $created 201 'Create'
    $id = ($created.Content | ConvertFrom-Json).data.id
    Expect (Request POST '/api/candidates' $body $token) 409 'Duplicate'
    foreach ($keyword in @($code, "Test $code", "$code@example.com")) {
        $query = [uri]::EscapeDataString($keyword)
        $found = Request GET "/api/candidates?keyword=$query"
        Expect $found 200 'Search'
        if (-not (($found.Content | ConvertFrom-Json).data | Where-Object candidateCode -eq $code)) { throw 'Search did not return the candidate.' }
    }
    $detail = Request GET "/api/candidates/$code"
    Expect $detail 200 'Detail'
    $profile = ($detail.Content | ConvertFrom-Json).data
    if ($profile.candidateCode -ne $code) { throw 'Detail did not match the candidate.' }
    foreach ($section in @('skills', 'workHistories', 'degrees', 'certificates', 'relatives')) {
        if ($null -eq $profile.$section -or $profile.$section -isnot [array]) { throw "Detail section $section must be an array." }
    }
    $body.fullName = "Updated $code"
    $body.position = 'Tester'
    Expect (Request PUT "/api/candidates/$code" $body $token) 204 'Update'
    $updated = (Request GET "/api/candidates/$code").Content | ConvertFrom-Json
    if ($updated.data.fullName -ne $body.fullName -or $updated.data.position -ne $body.position) { throw 'Updated fields did not persist.' }
    Expect (Request PUT '/api/candidates/does-not-exist' $body $token) 404 'Update missing'
    Expect (Request DELETE "/api/candidates/$id" $null $token) 204 'Delete'
    $id = $null
    Expect (Request GET "/api/candidates/$code") 404 'Deleted detail'
} finally {
    if ($id) { Expect (Request DELETE "/api/candidates/$id" $null $token) 204 'Cleanup' }
}
