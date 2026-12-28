# Creates the development keys for this checkout, under keys/ (never committed).
# The PowerShell form of generate-keys.sh; see there for what the files are.
#
#   .\generate-keys.ps1          create them if they are missing
#   .\generate-keys.ps1 -Force   replace them; then rebuild and recreate the server
param([switch] $Force)

$server = Join-Path $PSScriptRoot 'keys/server/keystore.jks'
$client = Join-Path $PSScriptRoot 'keys/client/cacerts.jks'
# The build and the server expect these two values
$alias = 'xws-security-server'
$password = 'changeit'

if ((Get-Command git -ErrorAction SilentlyContinue) -and -not (git -C $PSScriptRoot config --get core.hooksPath)) {
    git -C $PSScriptRoot config core.hooksPath .githooks
    Write-Host 'generate-keys: enabled the Git hooks in .githooks'
}

if (-not $Force -and (Test-Path $server) -and (Test-Path $client)) { exit 0 }

$keytool = if ($env:JAVA_HOME) { Join-Path $env:JAVA_HOME 'bin/keytool' } else { 'keytool' }
if (-not (Get-Command $keytool -ErrorAction SilentlyContinue)) {
    Write-Error 'generate-keys: keytool not found; set JAVA_HOME to a JDK'
    exit 1
}

# Both are replaced together, so that they always match
Remove-Item $server, $client -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force (Split-Path $server), (Split-Path $client) | Out-Null
$certificate = [IO.Path]::GetTempFileName()
Remove-Item $certificate

& $keytool -genkeypair -keystore $server -storetype JKS -storepass $password -keypass $password `
    -alias $alias -keyalg RSA -keysize 3072 -sigalg SHA256withRSA -validity 825 `
    -dname 'CN=localhost, O=Foncier development' 2>&1 | Out-Null
& $keytool -exportcert -keystore $server -storepass $password -alias $alias -file $certificate 2>&1 | Out-Null
& $keytool -importcert -noprompt -keystore $client -storetype JKS -storepass $password `
    -alias $alias -file $certificate 2>&1 | Out-Null
Remove-Item $certificate -ErrorAction SilentlyContinue

if (-not ((Test-Path $server) -and (Test-Path $client))) {
    Write-Error 'generate-keys: keytool failed'
    exit 1
}
Write-Host 'generate-keys: created keys/server/keystore.jks and keys/client/cacerts.jks'
