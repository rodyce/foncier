# Starts a desktop client from the build output, without Web Start.
#
#   .\run-client.ps1 [desktop|admin|bulk] [server-url]
#
# The default is the desktop client against http://localhost:8080.
# Build first: mvn clean package '-DskipTests' -P Runnable
param(
    [ValidateSet('desktop', 'admin', 'bulk')] [string] $App = 'desktop',
    [string] $Server = 'http://localhost:8080'
)

$pattern = @{
    desktop = 'swing-desktop/target/sola-desktop-[0-9]*.jar'
    admin   = 'swing-admin/target/sola-desktop-admin-*.jar'
    bulk    = 'swing-bulk-operations/target/sola-bulk-operations.jar'
}[$App]

$jar = Get-Item -Path (Join-Path $PSScriptRoot $pattern) -ErrorAction SilentlyContinue |
    Select-Object -First 1
if (-not $jar -or -not (Test-Path (Join-Path $jar.DirectoryName 'lib'))) {
    Write-Error "run-client: not built. Run: mvn clean package '-DskipTests' -P Runnable"
    exit 1
}

$services = @{
    CASE_MANAGEMENT_SERVICE = 'casemanagement'; REFERENCE_DATA_SERVICE = 'referencedata'
    ADMIN_SERVICE = 'admin'; CADASTRE_SERVICE = 'cadastre'; SEARCH_SERVICE = 'search'
    DIGITAL_ARCHIVE = 'digitalarchive'; SPATIAL_SERVICE = 'spatial'
    ADMINISTRATIVE_SERVICE = 'administrative'; FILE_STREAMING_SERVICE = 'filestreaming'
}
$base = $Server.TrimEnd('/') + '/sola/webservices'
$options = foreach ($s in $services.GetEnumerator()) {
    "-Djnlp.SOLA_WS_$($s.Key)_URL=$base/$($s.Value)-service?wsdl"
}

# dev-shell.ps1 selects the JDK
& (Join-Path $PSScriptRoot 'dev-shell.ps1') java @options -jar $jar.FullName
exit $LASTEXITCODE
