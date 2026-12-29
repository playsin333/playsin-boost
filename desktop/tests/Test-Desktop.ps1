# Both PowerShell hosts use the same offline .NET Framework compiler as the app.
# No WebView, privileged task or full diagnostic scan. Optional Win32 counters are read-only.
param([switch]$ReadPulse)
$ErrorActionPreference = 'Stop'
$desktop = Split-Path -Parent $PSScriptRoot
$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path -LiteralPath $compiler -PathType Leaf)) {
    throw "The x64 .NET Framework compiler was not found at $compiler"
}

$work = Join-Path ([IO.Path]::GetTempPath()) ('playsin-desktop-tests-' + [Guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
try {
    # Each test creates its own independent temporary directory. Nesting those
    # under the build folder can exceed the .NET Framework path limit.
    $common = @(
        '/nologo', '/utf8output', '/codepage:65001', '/target:exe', '/platform:x64',
        '/warn:4', '/warnaserror+', '/r:System.Web.Extensions.dll',
        (Join-Path $desktop 'InstalledGameMode.cs'),
        (Join-Path $desktop 'AutomaticMode.cs')
    )
    foreach ($suite in @('GameModeTests', 'LibraryTests','ReliabilityTests','Features34Tests')) {
        $binary = Join-Path $work ($suite + '.exe')
        $sources = @(('/out:' + $binary)) + $common + @((Join-Path $PSScriptRoot ($suite + '.cs')))
        if ($suite -ne 'GameModeTests') {
            $sources += @(
                '/r:System.Management.dll', '/r:System.Windows.Forms.dll',
                (Join-Path $desktop 'Library.cs'),
                (Join-Path $desktop 'Diagnostics.cs'),
                (Join-Path $desktop 'ModuleReadiness.cs'),
                (Join-Path $desktop 'Power33.cs'),
                (Join-Path $desktop 'TuneItem.cs'),
                (Join-Path $desktop 'TuneJournal.cs'),
                (Join-Path $desktop 'Graphics33.cs')
            )
        }
        if ($suite -eq 'LibraryTests') {
            $sources += '/define:WITH_PULSE'
            $sources += Join-Path $desktop 'Pulse.cs'
        }
        if ($suite -eq 'Features34Tests') {
            $sources += Join-Path $desktop 'GameDiscovery.cs'
            $sources += Join-Path $desktop 'SupportReport.cs'
        }
        try {
            & $compiler @sources
            if ($LASTEXITCODE -ne 0) { throw "$suite compilation failed with exit code $LASTEXITCODE" }
            if ($suite -eq 'ReliabilityTests') {
                & (Join-Path $PSScriptRoot 'StateFixtures.ps1') -Runner $binary
            } elseif ($suite -eq 'LibraryTests' -and $ReadPulse) { & $binary --read-pulse }
            else { & $binary }
            if ($LASTEXITCODE -ne 0) { throw "$suite failed with exit code $LASTEXITCODE" }
        } finally {
            if (Test-Path -LiteralPath $binary) { Remove-Item -LiteralPath $binary -Force }
        }
    }
} finally {
    [IO.Directory]::Delete($work, $false)
}
