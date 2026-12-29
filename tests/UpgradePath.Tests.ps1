# Reuse the shipped update readers. The transport only copies local files. No
# installer UI, application, shortcut, task, registry write or game is started.
param([string]$Manifest,[string]$Archive)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$repo=Split-Path -Parent $PSScriptRoot
if (!$Manifest) { $Manifest=Join-Path $repo 'boost-release.json' }
$release=ConvertFrom-Json ([IO.File]::ReadAllText($Manifest))
if (!$Archive) { $Archive=Join-Path $repo ('releases/v'+$release.Version+'/PLAYSIN-BOOST-'+$release.Version+'.zip') }
$origin=(ConvertFrom-Json ([IO.File]::ReadAllText((Join-Path $repo 'PLAYSIN-BOOST-update-source.json')))).ManifestUrl
$base=[IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')+'\'
$work=[IO.Path]::GetFullPath((Join-Path $base ('up-'+[guid]::NewGuid().ToString('N').Substring(0,12))))
if (!$work.StartsWith($base,[StringComparison]::OrdinalIgnoreCase) -or [IO.Directory]::Exists($work)) {throw 'Expected a fresh test directory'}
[void][IO.Directory]::CreateDirectory($work)
function Receive-BoostUpdateFile([string]$Url,[string]$Destination,[long]$Limit) {
    $from=if ($Url -ceq $origin) {$Manifest} elseif ($Url -ceq $release.ArchiveUrl) {$Archive} else { throw 'Unexpected request' }
    if ([IO.FileInfo]::new($from).Length -gt $Limit) {throw 'Download exceeds limit'}
    [IO.File]::Copy($from,$Destination)
}
function Test-ExistingClient([string]$P3Version) {
    $old=Join-Path $repo ('releases/v'+$P3Version+'/PLAYSIN-BOOST-'+$P3Version+'.zip')
    $zip=[IO.Compression.ZipFile]::OpenRead($old)
    try {
        $entry=@($zip.Entries|Where-Object {$_.Name -eq 'PLAYSIN BOOST 3.0.bat'})
        if ($entry.Count -ne 1) {throw 'Missing previous BAT'}
        $reader=[IO.StreamReader]::new($entry[0].Open(),[Text.Encoding]::UTF8)
        try { $text=$reader.ReadToEnd() } finally { $reader.Dispose() }
    } finally { $zip.Dispose() }
    $functions=@('Read-Json','Get-OnlineBoostRelease','Save-OnlineBoostRelease','Get-OnlineBoostUpdate','Get-BoostPackage','Install-BoostPackage')
    $common=[regex]::Match($text,"(?ms)^\x24CommonCode = @'\r?\n(.*?)^'@").Groups[1].Value
    $loaded=@()
    foreach ($src in @($common,$text)) {
        $tokens=$null; $errors=$null
        $ast=[Management.Automation.Language.Parser]::ParseInput($src,[ref]$tokens,[ref]$errors)
        if ($errors.Count) {throw $errors[0].Message}
        foreach ($fn in $ast.EndBlock.Statements) {
            if ($fn -is [Management.Automation.Language.FunctionDefinitionAst] -and $functions -contains $fn.Name) {
                . ([scriptblock]::Create($fn.Extent.Text))
                $loaded+=$fn.Name
            }
        }
    }
    foreach ($name in $functions) {if ($name -notin $loaded) {throw "Missing $name in $P3Version"}}
    $parent=Join-Path $work $P3Version
    [void][IO.Directory]::CreateDirectory($parent)
    $keep=Join-Path $parent 'previous.txt'
    [IO.File]::WriteAllText($keep,$P3Version)
    $local=Get-OnlineBoostUpdate $origin $parent
    if (!$local) {throw 'Expected an upgrade'}
    $bat=Install-BoostPackage $local $parent $P3Version
    $root=Split-Path -Parent $bat
    $exe=Join-Path $root 'playsin boost.exe'
    if ([IO.File]::ReadAllText($keep) -cne $P3Version) {throw 'Previous installation changed'}
    if ([Reflection.AssemblyName]::GetAssemblyName($exe).Version.ToString(3) -ne $release.Version) {throw 'Wrong executable version'}
    foreach ($file in @('playsin boost.exe','PLAYSIN BOOST 3.0.bat','BOOST-PACKAGE.json','SHA256SUMS.txt','PLAYSIN-BOOST-update-source.json')) {
        if ((Get-FileHash -LiteralPath (Join-Path $repo $file)).Hash -cne (Get-FileHash -LiteralPath (Join-Path $root $file)).Hash) {throw "Mismatch: $file"}
    }
    $count=@(Get-ChildItem -LiteralPath $root -File -Recurse).Count
    if ($count -ne (Get-BoostPackage $local).Hashes.Count+1) {throw 'Incomplete installation'}
    Write-Output ("PASS: "+$P3Version+" -> "+$release.Version+" via manifest and ZIP, "+$count+" files, isolated extraction.")
}
try {
    foreach ($version in @('3.0.18','3.1.0','3.2.0','3.3.0','3.4.0','3.4.1','3.4.2')) {Test-ExistingClient $version}
} finally {
    if ($work.StartsWith($base,[StringComparison]::OrdinalIgnoreCase) -and [IO.Path]::GetFileName($work) -match '^up-[0-9a-f]{12}$') {
        [IO.Directory]::Delete($work,$true)
    }
}
