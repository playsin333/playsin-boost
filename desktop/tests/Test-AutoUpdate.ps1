# Run the two embedded workers on real release files, with no network, task
# scheduler, registry writes, shortcuts or actual application launch.
$ErrorActionPreference='Stop'
$root=Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$base=[IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$work=Join-Path $base ('au-'+[guid]::NewGuid().ToString('N').Substring(0,12))
if ([IO.Directory]::Exists($work)) {throw 'Expected fresh test folder'}
[void][IO.Directory]::CreateDirectory($work)
$checks=0
function Confirm-Auto($ok,[string]$message) {
    if (!$ok) {throw "FAIL $message"}
    $script:checks++
}
function Expect-Failure([scriptblock]$body,[string]$message) {
    $caught=$false
    try {& $body | Out-Null} catch {$caught=$true}
    Confirm-Auto $caught $message
}
function Put-File($path,$text) {[IO.File]::WriteAllText($path,$text,[Text.UTF8Encoding]::new($false))}
function Fingerprint($path) {(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash}
function Run-Worker($scriptText,$parameters) {
    $shell=[PowerShell]::Create()
    try {
        [void]$shell.AddScript($scriptText).AddParameters($parameters)
        $result=$shell.Invoke()
        if ($shell.Streams.Error.Count) {throw $shell.Streams.Error[0]}
        if ($result.Count -ne 1) {throw "Expected a single worker result, got $($result.Count)"}
        return $result[0].ToString()
    } finally {$shell.Dispose()}
}
function Old-Worker([string]$version) {
    $archive=Join-Path $root ('releases/v'+$version+'/PLAYSIN-BOOST-'+$version+'.zip')
    $zip=[IO.Compression.ZipFile]::OpenRead($archive)
    try {
        $entry=@($zip.Entries|Where-Object {$_.Name -eq 'PLAYSIN BOOST 3.0.bat'})[0]
        $reader=[IO.StreamReader]::new($entry.Open(),[Text.Encoding]::UTF8)
        try {$text=$reader.ReadToEnd()} finally {$reader.Dispose()}
    } finally {$zip.Dispose()}
    # Use the shipped declarations only, never invoke the old entry point.
    $header=[regex]::Match($text,'(?ms)^# @brand-begin.*?^\$GuidRx[^\r\n]+').Value
    $header=$header.Replace('Split-Path -Parent $env:P3_SELF','$root').Replace('Join-Path $env:SystemDrive $BR.Tag','$install')
    . ([scriptblock]::Create($header))
    foreach ($name in 'CommonCode','NestedCode','GameBody') {
        $block=[regex]::Match($text,"(?ms)^\x24"+$name+"\s*=\s*@'\r?\n(.*?)\r?\n'@")
        if (!$block.Success) {throw "Missing $name in $version"}
        Set-Variable -Name $name -Value $block.Groups[1].Value
    }
    $functions=[Management.Automation.Language.Parser]::ParseInput($text,[ref]$null,[ref]$null).EndBlock.Statements
    foreach ($fn in $functions) {
        if ($fn -is [Management.Automation.Language.FunctionDefinitionAst] -and $fn.Name -in @('Q','Get-NestedText')) {
            . ([scriptblock]::Create($fn.Extent.Text))
        }
    }
    function Get-SignBlock {return @()}
    return Get-NestedText 'Game' $GameBody $false
}
function Run-Sync([string]$from='3.4.2',[string]$expected='') {
    if (!$expected -and (Test-Path -LiteralPath $state)) {$expected=Fingerprint $state}
    Run-Worker $module @{ImageDirectory=$work;InstallRoot=$install;ExpectedState=$expected;ExpectedVersion=$from}
}
function Read-Update($params) {
    $request=@{Action='check';PackDir=$current;P3Root=$install;P3Version='3.4.0';Directory=$temp;Destination=$destination}
    foreach ($k in $params.Keys) {$request[$k]=$params[$k]}
    [void][IO.Directory]::CreateDirectory($temp)
    foreach ($file in 'release.json','update.zip','local.zip') {[IO.File]::Delete((Join-Path $temp $file))}
    return ConvertFrom-Json (Run-Worker $delivery $request)
}
try {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $build=Join-Path (Split-Path -Parent $PSScriptRoot) 'build.py'
    & python -B -c "from pathlib import Path; import runpy,sys; runpy.run_path(sys.argv[1])['make_worker'](Path(sys.argv[2]))" $build $work
    if ($LASTEXITCODE) {throw 'Worker generation failed'}
    $module=[IO.File]::ReadAllText((Join-Path $work 'module-update.ps1'))
    $delivery=[IO.File]::ReadAllText((Join-Path $work 'updater.ps1'))
    $manifestPath=Join-Path $root 'boost-release.json'
    $release=ConvertFrom-Json ([IO.File]::ReadAllText($manifestPath))
    $v=$release.Version
    $archivePath=Join-Path $root ('releases/v'+$v+'/PLAYSIN-BOOST-'+$v+'.zip')
    $install=Join-Path $work 'module'
    $state=Join-Path $install 'state.json'
    $reg=Join-Path $install 'registry.json'
    $game=Join-Path $install (([regex]::Match($module,"(?m)^\x24GameName\s*=\s*'([^']+)'").Groups[1].Value)+'PLAYSIN.bat')
    $taskMarker=Join-Path $install 'scheduled'
    $stub=@'
function Test-Admin {return $true}
function Test-SameUser {return $true}
function Test-GameRepairWorker {return [IO.File]::Exists((Join-Path $P3Root 'worker'))}
function Get-ScheduledTask {
    if ([IO.File]::Exists((Join-Path $P3Root 'scheduled'))) {
        $auto=@(Get-GameTaskDefinitions | Where-Object Name -eq $TaskAuto)[0]
        [pscustomobject]@{
            TaskName=$TaskAuto;State='Ready';Triggers=@()
            Actions=@([pscustomobject]@{Execute=$auto.Exe;Arguments=$auto.Arg;WorkingDirectory=$P3Root})
            Principal=[pscustomobject]@{UserId=@(Get-GameRepairUser)[0];RunLevel='Highest';LogonType='Interactive'}
        }
    }
}
function Register-P3Task($Name) {
    if ([IO.File]::Exists((Join-Path $P3Root 'fail-task'))) {throw 'Task registration failed'}
    [IO.File]::WriteAllText((Join-Path $P3Root 'scheduled'),$Name)
}
function Register-ScheduledTask {throw 'Unexpected Windows access'}
function Set-ScheduledTask {throw 'Unexpected Windows access'}
function Start-Process {throw 'Unexpected launch'}
function Wait-Key {throw 'No prompts allowed'}
'@
    $entry='Sync-BoostGameModule $ExpectedState $ExpectedVersion'
    if (!$module.Contains($entry)) {throw 'Missing sync entry'}
    $module=$module.Replace($entry,$stub+[Environment]::NewLine+$entry)
    Confirm-Auto ((Run-Sync) -eq 'missing' -and !(Test-Path -LiteralPath $install)) 'no installation on a clean PC'
    [void][IO.Directory]::CreateDirectory($install)
    $stateText='{"Product":"BOOST","Version":"3.0.18","Created":"2026-11-27T15:00:00Z","Runs":["2026-11-27T15:00:00Z"],"RolledBack":false,"GameClose":["Telegram"],"GamePowerEnabled":false,"RunStatus":"Completed"}'
    Put-File $state $stateText
    Put-File $reg '{"Items":[]}'
    $stateHash=Fingerprint $state
    $registryHash=Fingerprint $reg
    Confirm-Auto ((Run-Sync) -eq 'missing' -and !(Test-Path -LiteralPath $game)) 'no creation of a missing worker'
    foreach ($from in '3.0.18','3.1.0','3.2.0','3.3.0','3.4.0','3.4.1','3.4.2') {
        [IO.File]::Delete($taskMarker)
        $old=Old-Worker $from
        Put-File $game $old
        $oldHash=Fingerprint $game
        Confirm-Auto ((Run-Sync $from) -eq 'updated') "upgrade from $from"
        $fresh=[IO.File]::ReadAllText($game)
        Confirm-Auto ($fresh.Contains(('$P3Version = '''+$v+'''')) -and $fresh.Contains('# BOOST_GAME_RECOVERY_V1') -and $fresh.Contains('# BOOST_KEEP_BROWSERS_V1')) "verified worker payload $from"
        Confirm-Auto ((Fingerprint ($game+'.bak')) -eq $oldHash) "preserved original worker $from"
        Confirm-Auto ((Fingerprint $state) -eq $stateHash -and (Fingerprint $reg) -eq $registryHash) "settings and recovery unchanged $from"
        Confirm-Auto ((Test-Path -LiteralPath $taskMarker) -eq ($from -eq '3.0.18')) "only pre-auto workers need task migration $from"
        $time=[IO.File]::GetLastWriteTimeUtc($game)
        Confirm-Auto ((Run-Sync) -eq 'current' -and $time -eq [IO.File]::GetLastWriteTimeUtc($game)) "same version is a no-op $from"
    }
    Put-File $game $old.Replace("3.4.2","3.4.99")
    $newer=Fingerprint $game
    Confirm-Auto ((Run-Sync) -eq 'current' -and (Fingerprint $game) -eq $newer) 'no downgrade'
    Put-File $game $old
    Put-File $state ($stateText.Replace('"RolledBack":false','"RolledBack":true'))
    Confirm-Auto ((Run-Sync) -eq 'missing' -and (Fingerprint $game) -eq $oldHash) 'no reinstallation after rollback'
    Put-File $state ($stateText.Replace('"Completed"','"Applying"'))
    Expect-Failure {Run-Sync} 'unfinished setup'
    Put-File $state $stateText
    Expect-Failure {Run-Sync '3.3.0'} 'stale version after elevation'
    Expect-Failure {Run-Sync '3.4.2' ('B'*64)} 'changed settings after elevation'
    foreach ($name in 'game.json','game.json.pending','game.json.snapshot','game-off.flag','worker') {
        $path=Join-Path $install $name
        Put-File $path 'busy'
        Expect-Failure {Run-Sync} "blocked by $name"
        Confirm-Auto ((Fingerprint $game) -ceq $oldHash) "untouched during $name"
        [IO.File]::Delete($path)
    }
    $lock=[IO.File]::Open((Join-Path $install 'operation.lock'),'OpenOrCreate','ReadWrite','None')
    try {Expect-Failure {Run-Sync} 'concurrent write'} finally {$lock.Dispose()}
    Put-File $reg 'invalid'
    Expect-Failure {Run-Sync} 'damaged registry copy'
    Put-File $reg '{"Items":[]}'
    $legacy=Old-Worker '3.0.18'
    [IO.File]::WriteAllText($game,$legacy,[Text.UTF8Encoding]::new($true))
    $legacyHash=Fingerprint $game
    Put-File (Join-Path $install 'fail-task') 'fail'
    Expect-Failure {Run-Sync '3.0.18'} 'legacy task could not be added'
    Confirm-Auto ((Fingerprint $game) -ceq $legacyHash) 'prior module restored byte-for-byte, including original BOM'
    [IO.File]::Delete((Join-Path $install 'fail-task'))
    Put-File $game $old

    # The 3.4.0 updater launches the new BAT with argument 9. Execute only
    # its entry function with the same isolated game directory and fixtures.
    $bat=[IO.File]::ReadAllText((Join-Path $root 'PLAYSIN BOOST 3.0.bat'))
    $ast=[Management.Automation.Language.Parser]::ParseInput($bat,[ref]$null,[ref]$null)
    $main=@($ast.EndBlock.Statements|Where-Object {$_ -is [Management.Automation.Language.FunctionDefinitionAst] -and $_.Name -eq 'Main'})[0]
    $handoff=$module.Replace('Sync-BoostGameModule $ExpectedState $ExpectedVersion',$main.Extent.Text+
        [Environment]::NewLine+'function Set-ConsoleLook {throw ''Unexpected menu''}'+[Environment]::NewLine+'Main')
    $previousArg=$env:P3_ARG
    try {
        $env:P3_ARG='9'
        $options=@{ImageDirectory=$work;InstallRoot=$install}
        Confirm-Auto ((Run-Worker $handoff $options) -eq '0') 'legacy automatic hand-off returns without opening menu'
        Confirm-Auto ([IO.File]::ReadAllText($game).Contains(('$P3Version = '''+$v+''''))) 'legacy automatic hand-off updates the game file'
        Put-File $game $old
        $flag=Join-Path $install 'game.json.snapshot'
        Put-File $flag 'unfinished'
        Confirm-Auto ((Run-Worker $handoff $options) -eq '1' -and (Fingerprint $game) -eq $oldHash) 'legacy automatic hand-off blocks pending recovery'
        [IO.File]::Delete($flag)
    } finally {$env:P3_ARG=$previousArg}

    # Execute both update entry points with the release transport replaced by
    # local copies, including the native source resolver and original ZIP checks.
    $temp=Join-Path $work 'network'
    $destination=Join-Path $work 'dest'
    $current=Join-Path $destination 'current'
    [void][IO.Directory]::CreateDirectory($current)
    $fixture=@'
function Test-GameRepairWorker {return $false}
function Receive-BoostUpdateFile([string]$Url,[string]$Destination,[long]$Limit) {
    $from=if ($Url -ceq 'https://raw.githubusercontent.com/playsin333/playsin-boost/main/boost-release.json') {$FixtureManifest}
          elseif ($Url -ceq $FixtureUrl) {$ArchivePath} else {throw 'Unexpected URL'}
    if ([IO.FileInfo]::new($from).Length -gt $Limit) {throw 'Unexpected release size'}
    [IO.File]::Copy($from,$Destination)
}
'@
    $entry='if ($Action -eq ''check'')'
    if (!$delivery.Contains($entry)) {throw 'Missing update action'}
    $delivery=$delivery.Replace($entry,$fixture+[Environment]::NewLine+$entry)
    $delivery=$delivery.Insert($delivery.IndexOf('param(')+6,'[string]$FixtureManifest,[string]$ArchivePath,[string]$FixtureUrl,')
    $transport=@{FixtureManifest=$manifestPath;ArchivePath=$archivePath;FixtureUrl=$release.ArchiveUrl}
    $on=Read-Update $transport
    Confirm-Auto ($on.Version -eq $v -and $on.Sha256 -ieq $release.Sha256 -and !(Test-Path -LiteralPath (Join-Path $temp 'update.zip'))) 'check downloads only metadata'
    $transport.P3Version=$v
    Confirm-Auto ((Read-Update $transport).Version -eq $v) 'already current'
    [void]$transport.Remove('P3Version')
    $local=Read-Update @{LocalFile=$archivePath}
    Confirm-Auto ($local.Version -eq $v -and $local.Sha256 -ieq $release.Sha256) 'offline preview'
    $onlineInstall=$transport.Clone()
    $onlineInstall.Action='install';$onlineInstall.ArchiveUrl=$on.ArchiveUrl
    $onlineInstall.TargetVersion=$on.Version;$onlineInstall.Sha256=$on.Sha256
    $localInstall=@{Action='install';LocalFile=$archivePath;TargetVersion=$v;Sha256=$local.Sha256}
    $bad=$localInstall.Clone();$bad.Sha256='0'*64
    Expect-Failure {Read-Update $bad} 'file changed between preview and install'
    $bad=$onlineInstall.Clone();$bad.Sha256='0'*64
    Expect-Failure {Read-Update $bad} 'manifest mismatch'
    Expect-Failure {Read-Update @{LocalFile=$archivePath;P3Version=$v}} 'not newer'
    $pending=Join-Path $install 'game.json.pending'
    Put-File $pending 'interrupted'
    $background=Read-Update $transport
    Confirm-Auto ($background.Version -eq $v -and $background.Sha256 -ieq $release.Sha256) 'read-only startup lookup during recovery'
    Confirm-Auto (!(Test-Path -LiteralPath (Join-Path $temp 'update.zip')) -and [IO.File]::ReadAllText($pending) -ceq 'interrupted') 'no archive or recovery changes on startup'
    Expect-Failure {Read-Update @{LocalFile=$archivePath}} 'local preview blocked during recovery'
    Expect-Failure {Read-Update $localInstall} 'session interrupted after offline preview'
    Expect-Failure {Read-Update $onlineInstall} 'session interrupted after online preview'
    [IO.File]::Delete($pending)
    # A read-only staging lock reproduces an actual Windows access denial.
    # Never modify the ACL of a real directory or touch the current user's data.
    $readonly=Join-Path $work 'readonly'
    $userDir=Join-Path $work 'userdata'
    [void][IO.Directory]::CreateDirectory($readonly)
    $denied=Join-Path $readonly '.boost-update.lock'
    Put-File $denied 'keep'
    $redirect=$onlineInstall.Clone()
    $redirect.Destination=$readonly
    $redirect.UserDestination=$userDir
    $config=Join-Path $current 'PLAYSIN-BOOST-update-source.json'
    $override=Join-Path $userDir 'PLAYSIN-BOOST-update-source.json'
    try {
        [IO.File]::SetAttributes($denied,[IO.FileAttributes]::ReadOnly)
        Put-File $config '{"ManifestUrl":"https://example.invalid/custom.json"}'
        Expect-Failure {Read-Update $redirect} 'custom source must not be relocated'
        Confirm-Auto (!(Test-Path -LiteralPath $userDir)) 'no fallback on custom source'
        [IO.File]::Delete($config)
        [void][IO.Directory]::CreateDirectory($userDir)
        Put-File $override '{"ManifestUrl":"https://example.invalid/user.json"}'
        Expect-Failure {Read-Update $redirect} 'no switch to user directory with override'
        [IO.File]::Delete($override)
        $moved=Read-Update $redirect
        $userExe=Join-Path $userDir ('PLAYSIN BOOST '+$v+'\playsin boost.exe')
        Confirm-Auto ($moved.Executable -ceq $userExe -and $moved.Sha256 -ieq (Fingerprint $userExe)) 'fallback staged and validated'
        Confirm-Auto ((Read-Update $redirect).Executable -ceq $userExe) 'fallback can resume after interruption'
        $myFile=Join-Path (Split-Path -Parent $userExe) 'personal.txt'
        Put-File $myFile 'unchanged'
        Expect-Failure {Read-Update $redirect} 'preserve changed folder in fallback'
        Confirm-Auto ([IO.File]::ReadAllText($myFile) -ceq 'unchanged' -and [IO.File]::ReadAllText($denied) -ceq 'keep') 'both paths preserved'
    } finally {[IO.File]::SetAttributes($denied,[IO.FileAttributes]::Normal)}
    $installed=Read-Update $onlineInstall
    Confirm-Auto ((Fingerprint $installed.Executable) -ceq (Fingerprint (Join-Path $root 'playsin boost.exe'))) 'online package contains the shipped executable'
    $second=Read-Update $localInstall
    Confirm-Auto ($second.Executable -ceq $installed.Executable) 'staged folder can be retried'
    $folder=Split-Path -Parent $installed.Executable
    $personal=Join-Path $folder 'my-notes.txt'
    Put-File $personal 'keep'
    Expect-Failure {Read-Update $localInstall} 'staged folder has extra personal files'
    Confirm-Auto ([IO.File]::ReadAllText($personal) -ceq 'keep') 'personal file kept'
    [IO.File]::Delete($personal)
    $sums=Join-Path $folder 'SHA256SUMS.txt'
    $bytes=[IO.File]::ReadAllBytes($sums)
    Put-File $sums 'changed'
    Expect-Failure {Read-Update $localInstall} 'checksum listing changed'
    [IO.File]::WriteAllBytes($sums,$bytes)
    Put-File $installed.Executable 'do not overwrite'
    Expect-Failure {Read-Update $onlineInstall} 'different existing folder'
    Confirm-Auto ([IO.File]::ReadAllText($installed.Executable) -ceq 'do not overwrite') 'existing files preserved'
    $destination=Join-Path $work 'offline'
    [void][IO.Directory]::CreateDirectory($destination)
    Put-File (Join-Path $current 'PLAYSIN-BOOST-update-source.json') 'invalid'
    $extracted=Read-Update $localInstall
    Confirm-Auto ($extracted.Sha256 -ieq (Fingerprint $extracted.Executable)) 'offline install never touches update server'
    Confirm-Auto ((Fingerprint $game) -ceq $oldHash -and (Fingerprint $state) -ceq $stateHash -and
        (Fingerprint $reg) -ceq $registryHash) 'unprivileged stage cannot replace worker or settings'
    Write-Output "PASS: $checks automatic module and package checks."
} finally {
    $full=[IO.Path]::GetFullPath($work)
    if ($full.StartsWith($base,[StringComparison]::OrdinalIgnoreCase) -and [IO.Path]::GetFileName($full) -match '^au-[a-f0-9]{12}$') {
        [IO.Directory]::Delete($full,$true)
    }
}
