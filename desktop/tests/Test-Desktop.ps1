# Both PowerShell hosts use the same offline .NET Framework compiler as the app.
# No WebView, privileged task or live diagnostic scan is started by these tests.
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
    foreach ($suite in @('GameModeTests', 'LibraryTests')) {
        $binary = Join-Path $work ($suite + '.exe')
        $sources = @(('/out:' + $binary)) + $common + @((Join-Path $PSScriptRoot ($suite + '.cs')))
        if ($suite -eq 'LibraryTests') {
            $sources += @(
                '/r:System.Management.dll', '/r:System.Windows.Forms.dll',
                (Join-Path $desktop 'Library.cs'),
                (Join-Path $desktop 'Diagnostics.cs')
            )
        }
        try {
            & $compiler @sources
            if ($LASTEXITCODE -ne 0) { throw "$suite compilation failed with exit code $LASTEXITCODE" }
            & $binary
            if ($LASTEXITCODE -ne 0) { throw "$suite failed with exit code $LASTEXITCODE" }
        } finally {
            if (Test-Path -LiteralPath $binary) { Remove-Item -LiteralPath $binary -Force }
        }
    }
} finally {
    [IO.Directory]::Delete($work, $false)
}
