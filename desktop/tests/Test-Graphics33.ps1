param([switch]$ReadDevices)
$ErrorActionPreference='Stop'
$desktop=Split-Path -Parent $PSScriptRoot
$out=Join-Path ([IO.Path]::GetTempPath()) ('BoostGraphics-'+[Guid]::NewGuid().ToString('N')+'.exe')
try {
    $compiler=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
    $sources=@((Join-Path $desktop 'TuneItem.cs'),(Join-Path $desktop 'Graphics33.cs'),(Join-Path $PSScriptRoot 'Graphics33Tests.cs'))
    & $compiler /nologo /langversion:5 /codepage:65001 /utf8output /warn:4 /warnaserror+ /target:exe /platform:x64 /r:System.Windows.Forms.dll /r:System.Management.dll /r:System.Web.Extensions.dll "/out:$out" @sources
    if ($LASTEXITCODE) {throw 'Could not build graphics tests'}
    if ($ReadDevices) { & $out --read-devices } else { & $out }
    if ($LASTEXITCODE) {throw 'Graphics tests failed'}
} finally {
    if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force }
}
