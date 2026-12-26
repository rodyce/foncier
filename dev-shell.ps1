# FONCIER project prompt: a PowerShell session with JDK 8 selected, ready to build.
#
#   .\dev-shell.ps1                      open an interactive session
#   .\dev-shell.ps1 mvn clean package    run one command with the same environment
#
# Set $env:FONCIER_JDK8 to choose a JDK 8 installation.
# Works with Windows PowerShell 5.1 and PowerShell 7.

function Test-Jdk8([string] $Dir) {
    if (-not $Dir) { return $false }
    $release = Join-Path $Dir 'release'
    $javac = @('javac.exe', 'javac') |
        ForEach-Object { Join-Path (Join-Path $Dir 'bin') $_ } |
        Where-Object { Test-Path $_ }
    if (-not $javac -or -not (Test-Path $release)) { return $false }
    return [bool](Select-String -Path $release -Pattern '^JAVA_VERSION="1\.8\.' -Quiet)
}

function Find-Jdk8 {
    # An explicit choice is never silently replaced by another JDK
    if ($env:FONCIER_JDK8) {
        if (Test-Jdk8 $env:FONCIER_JDK8) { return $env:FONCIER_JDK8 }
        return $null
    }
    if (Test-Jdk8 $env:JAVA_HOME) { return $env:JAVA_HOME }

    $patterns = @()
    foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
        if (-not $base) { continue }
        foreach ($vendor in 'Eclipse Adoptium', 'Java', 'Amazon Corretto', 'Zulu', 'BellSoft') {
            $patterns += Join-Path (Join-Path $base $vendor) '*'
        }
    }
    if ($env:USERPROFILE) { $patterns += Join-Path $env:USERPROFILE '.jdks\*' }
    $patterns += '/usr/lib/jvm/*'

    foreach ($pattern in $patterns) {
        $dirs = Get-Item -Path $pattern -ErrorAction SilentlyContinue | Sort-Object Name -Descending
        foreach ($dir in $dirs) {
            if (Test-Jdk8 $dir.FullName) { return $dir.FullName }
        }
    }
    return $null
}

$jdk = Find-Jdk8
if (-not $jdk) {
    Write-Error 'dev-shell: no JDK 8 found. Install one, or set $env:FONCIER_JDK8 to its directory.'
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
