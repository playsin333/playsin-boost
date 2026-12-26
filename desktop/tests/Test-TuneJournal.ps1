param([switch]$ReadSettings)
$ErrorActionPreference='Stop'
$desktop=Split-Path -Parent $PSScriptRoot
$binary=Join-Path ([IO.Path]::GetTempPath()) ('Boost-Journal-'+[guid]::NewGuid().ToString('N')+'.exe')
try {
    $compiler=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
    $sources=@('TuneItem.cs','UserSettings.cs','TuneJournal.cs','Library.cs','AutomaticMode.cs','InstalledGameMode.cs','tests\TuneJournalTests.cs')|ForEach-Object { Join-Path $desktop $_ }
    & $compiler /nologo /langversion:5 /codepage:65001 /utf8output /warn:4 /warnaserror+ /target:exe /platform:x64 /r:System.Windows.Forms.dll /r:System.Management.dll /r:System.Web.Extensions.dll "/out:$binary" @sources
    if ($LASTEXITCODE){throw 'Compile failed'}
    if ($ReadSettings){ & $binary --read } else { & $binary }
    if ($LASTEXITCODE){throw 'Journal tests failed'}
} finally {
    if(Test-Path -LiteralPath $binary){ Remove-Item -LiteralPath $binary -Force }
}
