$ErrorActionPreference = 'Stop'
$cacheDirectory = Join-Path $PSScriptRoot '..\.angular'
New-Item -ItemType Directory -Force -Path $cacheDirectory | Out-Null
$certificate = Join-Path $cacheDirectory 'local-dev-cert.pem'
dotnet dev-certs https --export-path $certificate --format PEM
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
$env:NODE_EXTRA_CA_CERTS = $certificate
& npx ng serve @args
exit $LASTEXITCODE
