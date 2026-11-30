param([string]$OpenApiUrl = 'https://localhost:7206/openapi/v1.json')

$ErrorActionPreference = 'Stop'
$cacheDirectory = Join-Path $PSScriptRoot '..\.angular'
New-Item -ItemType Directory -Force -Path $cacheDirectory | Out-Null
$specPath = Join-Path $cacheDirectory 'openapi-v1.json'
Invoke-WebRequest -Uri $OpenApiUrl -OutFile $specPath
# The generator treats application/*+json as the same variant as application/json
# and otherwise emits the wildcard as a request Content-Type, which is invalid.
$document = Get-Content -Raw -Encoding UTF8 $specPath | ConvertFrom-Json
foreach ($server in $document.servers) {
    $server.url = $server.url.TrimEnd('/')
}
foreach ($path in $document.paths.PSObject.Properties) {
    foreach ($operation in $path.Value.PSObject.Properties) {
        $content = $operation.Value.requestBody.content
        if ($null -ne $content) { $content.PSObject.Properties.Remove('application/*+json') }
    }
}
$document | ConvertTo-Json -Depth 100 | Set-Content -Encoding UTF8 $specPath
& npx ng-openapi-gen
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& npx prettier --write src/app/apis
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
