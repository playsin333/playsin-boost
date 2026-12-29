# Framework console harness. No COM writes, elevation, live network or Boost launch.
$ErrorActionPreference='Stop'
$desktop=Split-Path -Parent $PSScriptRoot
$root=Split-Path -Parent $desktop
$compiler=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$psDll=Get-ChildItem -LiteralPath (Join-Path $env:WINDIR 'Microsoft.NET\assembly\GAC_MSIL\System.Management.Automation') -Filter System.Management.Automation.dll -File -Recurse|Select-Object -First 1
if (!$psDll) {throw 'Expected Windows PowerShell'}
$version=(ConvertFrom-Json ([IO.File]::ReadAllText((Join-Path $root 'boost-release.json')))).Version
$base=[IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$work=Join-Path $base ('native-'+[guid]::NewGuid().ToString('N').Substring(0,12))
if ([IO.Directory]::Exists($work)) {throw 'Expected fresh test folder'}
[void][IO.Directory]::CreateDirectory($work)
try {
    $out=Join-Path $work 'test.exe'
    $files=@('Updates.cs','InstalledGameMode.cs','AutomaticMode.cs','tests\UpdateDesktopTests.cs') | ForEach-Object {Join-Path $desktop $_}
    & $compiler /nologo /utf8output /codepage:65001 /platform:x64 /target:exe /warnaserror+ /r:System.Windows.Forms.dll /r:System.Web.Extensions.dll ("/r:"+$psDll.FullName) ("/out:"+$out) @files
    if ($LASTEXITCODE) {throw 'Failed to compile updater tests'}
    # Keep the first GUI updater as an independent compatibility baseline.
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $previousZip=Join-Path $root 'releases/v3.4.1/PLAYSIN-BOOST-3.4.1.zip'
    if ((Get-FileHash -LiteralPath $previousZip).Hash -cne '3C4D232EE814A88BE064D9EF91252D94933939A7096DBA562691D7684B894983') {throw 'Unexpected 3.4.1 baseline'}
    $previous=Join-Path $work 'previous.bin'
    $zip=[IO.Compression.ZipFile]::OpenRead($previousZip)
    try { [IO.Compression.ZipFileExtensions]::ExtractToFile($zip.GetEntry('PLAYSIN BOOST 3.4.1/playsin boost.exe'),$previous) }
    finally { $zip.Dispose() }
    & $out (Join-Path $root 'playsin boost.exe') (Join-Path $root ('releases/v'+$version+'/PLAYSIN-BOOST-'+$version+'.zip')) $previous
    if ($LASTEXITCODE) {throw 'Native updater tests failed'}
} finally {
    $full=[IO.Path]::GetFullPath($work)
    if ($full.StartsWith($base,[StringComparison]::OrdinalIgnoreCase) -and [IO.Path]::GetFileName($full) -match '^native-[a-f0-9]{12}$') {
        # The second test process may still be releasing its image handle.
        for($n=0;$n -lt 12;$n++) {
            try {[IO.Directory]::Delete($full,$true);break}
            catch {if($n -eq 11) {throw};Start-Sleep -Milliseconds 100}
        }
    }
}
