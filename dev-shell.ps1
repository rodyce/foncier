# FONCIER project prompt: a PowerShell session with JDK 21 or later selected, ready to build.
#
#   .\dev-shell.ps1                      open an interactive session
#   .\dev-shell.ps1 mvn clean package    run one command with the same environment
#
# Set $env:FONCIER_JDK to choose a JDK installation.
# Works with Windows PowerShell 5.1 and PowerShell 7.

# Major version of the JDK in a directory, or 0
function Get-JdkMajor([string] $Dir) {
    if (-not $Dir) { return 0 }
    $release = Join-Path $Dir 'release'
    $javac = @('javac.exe', 'javac') |
        ForEach-Object { Join-Path (Join-Path $Dir 'bin') $_ } |
        Where-Object { Test-Path $_ }
    if (-not $javac -or -not (Test-Path $release)) { return 0 }
    $line = Select-String -Path $release -Pattern '^JAVA_VERSION="(\d+)' | Select-Object -First 1
    if ($line) { return [int] $line.Matches[0].Groups[1].Value }
    return 0
}

function Find-Jdk {
    # An explicit choice is never silently replaced by another JDK
    if ($env:FONCIER_JDK) {
        if ((Get-JdkMajor $env:FONCIER_JDK) -ge 21) { return $env:FONCIER_JDK }
        return $null
    }

    $patterns = @()
    foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
        if (-not $base) { continue }
        foreach ($vendor in 'Eclipse Adoptium', 'Java', 'Amazon Corretto', 'Zulu', 'BellSoft', 'Microsoft') {
            $patterns += Join-Path (Join-Path $base $vendor) '*'
        }
    }
    if ($env:USERPROFILE) { $patterns += Join-Path $env:USERPROFILE '.jdks\*' }
    $patterns += '/usr/lib/jvm/*'

    $candidates = @($env:JAVA_HOME)
    foreach ($pattern in $patterns) {
        $candidates += Get-Item -Path $pattern -ErrorAction SilentlyContinue |
            ForEach-Object { $_.FullName }
    }
    # Java 21 is the version this project is tested with
    foreach ($dir in $candidates) { if ((Get-JdkMajor $dir) -eq 21) { return $dir } }
    foreach ($dir in $candidates) { if ((Get-JdkMajor $dir) -ge 21) { return $dir } }
    return $null
}

$jdk = Find-Jdk
if (-not $jdk) {
    Write-Error 'dev-shell: no JDK 21 or later found. Install one, or set $env:FONCIER_JDK to its directory.'
    exit 1
}

if (-not (Get-Command mvn -ErrorAction SilentlyContinue)) {
    Write-Warning 'mvn is not on the PATH'
}

# Child processes inherit these; the caller's session is restored afterwards.
$oldJavaHome = $env:JAVA_HOME
$oldPath = $env:PATH
$oldFoncierHome = $env:FONCIER_HOME
$code = 0
try {
    $env:JAVA_HOME = $jdk
    $env:PATH = (Join-Path $jdk 'bin') + [IO.Path]::PathSeparator + $env:PATH
    $env:FONCIER_HOME = $PSScriptRoot

    & (Join-Path $PSScriptRoot 'generate-keys.ps1')

    if ($args.Count -gt 0) {
        $command = $args[0]
        $rest = @($args | Select-Object -Skip 1)
        & $command @rest
        $code = $LASTEXITCODE
    }
    else {
        # Runs after the user's profile, so that it cannot override the JDK.
        $init = {
            $env:JAVA_HOME = '__JDK__'
            $env:PATH = (Join-Path $env:JAVA_HOME 'bin') + [IO.Path]::PathSeparator + $env:PATH
            Set-Location -LiteralPath $env:FONCIER_HOME
            $global:FoncierPrompt = $function:prompt
            function global:prompt { '(foncier) ' + (& $global:FoncierPrompt) }
            Write-Host "FONCIER shell: JAVA_HOME=$env:JAVA_HOME"
            Write-Host "Build with: mvn clean package '-DskipTests'    (leave with: exit)"
        }.ToString().Replace('__JDK__', $jdk.Replace("'", "''"))

        $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($init))
        $self = (Get-Process -Id $PID).Path
        & $self -NoLogo -NoExit -OutputFormat Text -EncodedCommand $encoded
    }
}
finally {
    $env:JAVA_HOME = $oldJavaHome
    $env:PATH = $oldPath
    $env:FONCIER_HOME = $oldFoncierHome
}
exit $code
