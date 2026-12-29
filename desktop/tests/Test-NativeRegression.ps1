param(
    [string]$Source = (Split-Path -Parent $PSScriptRoot),
    [switch]$Baseline
)
$ErrorActionPreference = 'Stop'
$directory = Join-Path ([IO.Path]::GetTempPath()) ('BoostLogic-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $directory -ErrorAction Stop | Out-Null
$exe = Join-Path $directory 'NativeRegressionTests.exe'
try {
    $argsList = @('/nologo','/target:exe','/platform:x64','/optimize+','/utf8output','/codepage:65001','/r:System.Windows.Forms.dll','/r:System.Management.dll','/r:System.Web.Extensions.dll',"/out:$exe")
    if ($Baseline) { $argsList += '/define:BASELINE' }
    foreach ($src in 'AutomaticMode.cs','InstalledGameMode.cs','Library.cs','Diagnostics.cs','ModuleReadiness.cs','Power33.cs','TuneItem.cs','TuneJournal.cs','Graphics33.cs') {
        $argsList += Join-Path $Source $src
    }
    $argsList += Join-Path $PSScriptRoot 'NativeRegressionTests.cs'
    & "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" @argsList
    if ($LASTEXITCODE) {throw 'Regression test compilation failed'}
    & $exe
    if ($LASTEXITCODE) {throw 'Regression tests failed'}
} finally {
    $target = (Resolve-Path -LiteralPath $directory).Path
    $parent = (Resolve-Path -LiteralPath ([IO.Path]::GetTempPath())).Path.TrimEnd('\')
    if ((Split-Path -Parent $target).TrimEnd('\') -eq $parent -and (Split-Path -Leaf $target) -match '^BoostLogic-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $target -Recurse -Force
    }
}
