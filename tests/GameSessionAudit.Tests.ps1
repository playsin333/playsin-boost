# No BAT entry point, process or Windows setting is opened. Generated files stay in a private fixture.
param([string]$Root = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
$checks=0
function Verify-Game($Value,[string]$Message) {
    if (-not $Value) { throw ('FAIL: '+$Message) }
    $script:checks++
    Write-Host ('PASS: '+$Message)
}
function Parse-Fixture([string]$Text) {
    $errors=$null
    $tree=[Management.Automation.Language.Parser]::ParseInput($Text,[ref]$null,[ref]$errors)
    if ($errors.Count) { throw $errors[0] }
    return $tree
}
$raw=[IO.File]::ReadAllText((Join-Path (Resolve-Path -LiteralPath $Root).ProviderPath 'PLAYSIN BOOST 3.0.bat'))
$mainTree=Parse-Fixture $raw
$trees=@($mainTree)
foreach ($node in $mainTree.EndBlock.Statements) {
    if ($node -is [Management.Automation.Language.AssignmentStatementAst] -and $node.Left.Extent.Text -in @('$CommonCode','$NestedCode','$GameBody','$RollbackBody')) {
        $trees+=Parse-Fixture $node.Right.Expression.Value
    }
}
$names=@(
    'Add-BoostHistory','Read-Json','Write-BoostTextAtomic','Set-StateProp','Test-RyzenX3d','Get-GamePowerScheme','Start-GameDownloads','Restore-GameDownloads',
    'Game-On','Game-Off','Watch-Game','Get-GameProcs','Get-AutoGameOptions','Save-ObservedGame','Complete-GameSession','Start-GameSession','Restore-InterruptedGame',
    'Get-GameFolders','Get-GameExes','Select-GameProfiles','Get-GpuList','Test-WeakGpu',
    'Get-GpuPreference','Get-SingleGameGpu','Set-SingleGameGpu','Get-SingleGameBackup','Get-SingleGameRestoreInfo','Get-SingleGameValue','Save-SingleGameValue',
    'Set-Reg','Backup-RegValue','Invoke-GameProfiles','Get-GpuRollbackPreview'
)
foreach ($tree in $trees) {
    foreach ($fn in $tree.FindAll({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst]},$true)) {
        if ($fn.Name -notin $names) { continue }
        $source=$fn.Extent.Text.Replace('[Diagnostics.Process]::GetCurrentProcess().SessionId','17')
        $source=$source.Replace('$env:LOCALAPPDATA','$fixtureRoot').Replace('$env:ProgramData','$fixtureRoot')
        . ([scriptblock]::Create($source))
    }
}
$sys=@($mainTree.EndBlock.Statements | Where-Object { $_ -is [Management.Automation.Language.FunctionDefinitionAst] -and $_.Name -eq 'Get-SystemInfo' })[0]
$gpuLogic=@($sys.Body.EndBlock.Statements | Where-Object { $_.Extent.Text -match '^(\$(gpus|dgpu|main|wg) =|if \(\$dgpu.Count|if \(\$main\) \{ \$wg)' })
if ($gpuLogic.Count -lt 6) { throw 'Review the GPU classification fixture' }
$detect=[scriptblock]::Create(($gpuLogic.Extent.Text -join [Environment]::NewLine))
$fixtureRoot=Join-Path $PSScriptRoot ('game-fixture-'+[guid]::NewGuid().ToString('N'))
$P3Root=$fixtureRoot
$GameFile=Join-Path $fixtureRoot 'game.json'
$GameFlag=Join-Path $fixtureRoot 'game.off'
$HistoryPath=Join-Path $fixtureRoot 'history.json'
$Utf8NoBom=[Text.UTF8Encoding]::new($false)
$BR=@{Sign='fixture'}
$script:writes=@()
function Write-JsonAtomic($Path,$Object,[int]$Depth=12) {
    if (-not $Path.StartsWith($fixtureRoot+'\',[StringComparison]::OrdinalIgnoreCase)) { throw 'Unexpected fixture write' }
    $json=ConvertTo-Json -InputObject $Object -Depth $Depth
    if ($Path -eq $GameFile) { $script:writes+=ConvertFrom-Json $json }
    Write-BoostTextAtomic $Path $json
}
function Get-CimInstance($ClassName) {
    if ($ClassName -eq 'Win32_VideoController') {
        if ($script:unavailable) { throw 'mock device failure' }
        return $script:controllers
    }
    if ($ClassName -eq 'Win32_LogicalDisk') { return @() }
    throw 'Unexpected device query'
}
function Get-GpuVram { return 8 }
function Get-RegValue($Path,$Name) {
    if ($Name -eq 'SteamPath') { return $null }
    return $script:registry[$Name]
}
function Set-RawReg($Path,$Name,$Kind,$Value) { $script:registry[$Name]=@{Kind=$Kind;Value=$Value} }
function Remove-RawReg($Path,$Name) { $script:registry.Remove($Name) }
function Apply-Reg { throw 'Unexpected IFEO change' }
function Save-RegBackup {}
function Get-GameDownloadPolicy { return $null }
function Write-GameLog {}
function Get-GameLibrary { return $script:library }
function Test-Islc { return $false }
function Enter-BoostLock {}
function Get-Process { return $script:processes }
function Get-ActiveScheme { return $script:active }
function Test-SchemeExists { return $true }
function Test-OnAc { return $script:ac }
function Start-Process { throw 'Process launch forbidden' }
function Stop-Process { throw 'Process termination forbidden' }
function Get-MemState { throw 'Memory access forbidden' }
function Clear-Standby { throw 'Memory cleanup forbidden' }
function Invoke-Native($Name,$Params) {
    if ($Name -ne 'powercfg.exe' -or $Params[0] -ne '/setactive') { throw 'Unexpected native command' }
    if ($script:failSwitch -and $Params[1] -eq 'game') { throw 'simulated power switch failure' }
    $script:active=$Params[1]
    return @{Code=0}
}
function Read-GameHotkey { return $script:keys[$script:clock] }
function Start-Sleep([int]$Seconds) {
    $script:clock+=$Seconds
    if ($script:clock -gt 605) { throw 'Watcher did not terminate' }
    if ($script:sequence.ContainsKey($script:clock)) { $script:processes=$script:sequence[$script:clock] }
}
function Read-BoostState { return $script:state }
function New-FixtureProcess($Id,$Path,$Window=1) {
    return [pscustomobject]@{Id=$Id;Path=$Path;SessionId=17;ProcessName=[IO.Path]::GetFileNameWithoutExtension($Path);MainWindowHandle=$Window}
}
function Reset-Watcher {
    $script:clock=0; $script:keys=@{}; $script:sequence=@{}; $script:writes=@()
    Write-JsonAtomic $GameFile @{OldScheme='daily';GameScheme=''}
}
$script:active='daily'; $script:ac=$true; $script:registry=@{}
$script:state=@{GamePowerEnabled=$true;GameScheme='game';GameDownloadPercent=10;GameClose=@('ChatApp');GameForceClose=$true}
$script:clock=0; $script:keys=@{}; $script:sequence=@{}
$st=@{GameProcs=@('cs2.exe');GameRoots=@('C:\Steam\steamapps\common')}
$GameExeNames=@('cs2.exe')
$known=New-FixtureProcess 1 'D:\Real\game.exe' 0
$known2=New-FixtureProcess 2 'D:\Real\second.exe'
$restarted=New-FixtureProcess 3 $known.Path
$editor=New-FixtureProcess 4 'C:\Steam\steamapps\common\SomeGame\Tools\LevelEditor.exe'
$fake=New-FixtureProcess 5 'D:\Tools\cs2.exe' 0
$helper=New-FixtureProcess 6 'D:\Tools\FiveMHelper.exe' 0
$visible=New-FixtureProcess 7 'C:\Steam\steamapps\common\Game\cs2.exe'
$foreign=New-FixtureProcess 8 $known.Path
$foreign.SessionId=42
$script:library=@($known.Path,$known2.Path)
[void][IO.Directory]::CreateDirectory($fixtureRoot)
try {
    $script:processes=@($editor,$fake,$helper,$visible,$foreign,$known)
    $candidates=New-Object Collections.ArrayList
    $games=@(Get-GameProcs $st '' $script:library $candidates)
    Verify-Game (($games.Id -join ',') -eq '1,7' -and $candidates.Count -eq 3) 'B16 library path takes priority and three uncertain matches need confirmation'
    Verify-Game ((@(Get-GameProcs $st $known.Path).Id -join ',') -eq '1') 'B16 automatic selection is exact and session-scoped'
    Reset-Watcher
    $script:processes=@($known,$editor)
    $script:sequence=@{5=@($editor)}
    $reason=Watch-Game $st
    Verify-Game ($script:clock -eq 30 -and $reason -match 'выхода' -and (Read-Json $GameFile).DetectionReason -match 'библиотеки') 'B16 editor left open cannot hold the session'
    Reset-Watcher
    $script:processes=@($known,$known2)
    $script:sequence=@{5=@($restarted,$known2);10=@($known2);15=@()}
    $reason=Watch-Game $st
    Verify-Game ($script:clock -eq 40 -and ($script:writes.ProcessId -join ',') -match '1,3,2$') 'B16 process replacement and two simultaneous games stay tracked until both exit'
    Reset-Watcher
    $script:processes=@($editor,$fake)
    $script:keys=@{1='2';6='3'}
    $script:sequence=@{15=@($editor)}
    $reason=Watch-Game $st
    Verify-Game ($script:clock -eq 40 -and (Read-Json $GameFile).ProcessId -eq $fake.Id -and (Read-Json $GameFile).DetectionReason -match 'вручную') 'B16 dismissal and confirmation work for an unknown or windowless game'
    Reset-Watcher
    $script:processes=@($helper)
    $script:keys=@{1='1'}
    $reason=Watch-Game $st
    Verify-Game ($script:clock -eq 1 -and $reason -match 'кнопкой') 'B16 user can stop while a candidate is pending'
    [IO.File]::Delete($GameFile)
    $chat=[pscustomobject]@{Id=33;SessionId=17;ProcessName='ChatApp';HasExited=$false}
    $chat | Add-Member ScriptMethod CloseMainWindow { $script:phaseAtClose=(Read-Json $GameFile).Phase; return $false }
    $script:processes=@($known,$chat)
    $script:clock=0; $script:keys=@{}; $script:writes=@(); $script:sequence=@{5=@()}
    $request=@{Path=$known.Path;Power=$true;Close=$true;Downloads=$true}
    $result=Start-GameSession $request
    $ready=$script:writes[-1]
    Verify-Game ($result -eq 0 -and $script:writes[0].Phase -eq 'starting' -and $script:phaseAtClose -eq 'starting' -and $ready.Phase -eq 'ready') 'B24 journal exists for recovery before the desktop may report readiness'
    Verify-Game ($ready.Partial -and $ready.Actions.Downloads -match 'пропущен' -and $ready.Actions.Power -match 'включена' -and $ready.Actions.Close -match 'ChatApp') 'B24 partial action report includes reasons and actual closure outcome'
    $history=Read-Json $HistoryPath
    $last=$history.items[0]
    Verify-Game ($history.items.Count -eq 1 -and $last.stage -eq 'end' -and $last.sessionId -eq $ready.SessionId -and $last.sessionId -match '^[a-f0-9]{32}$' -and $null -ne $last.durationSeconds -and $last.detail -match 'восстановлена' -and $last.outcome -eq 'ok') 'B43 one worker completion has a stable ID, duration and recovery result'
    $script:processes=@($known); $script:failSwitch=$true; $script:writes=@(); $failed=$false
    try { [void](Start-GameSession $request) } catch { $failed=$true }
    $last=(Read-Json $HistoryPath).items[0]
    Verify-Game ($failed -and $script:writes[-1].Phase -eq 'failed' -and $script:writes.Phase -notcontains 'ready' -and $last.outcome -eq 'error' -and $last.sessionId -eq $script:writes[0].SessionId -and $last.detail -match 'simulated' -and -not [IO.File]::Exists($GameFile)) 'B24/B43 late failure never reports ready and recovery has one correlated error'
    $script:ac=$false; $script:failSwitch=$false
    Game-On $script:state
    $record=Read-Json $GameFile
    Verify-Game ($record.Phase -eq 'ready' -and $record.Partial -and $record.Actions.Power -match 'от сети' -and $script:active -eq 'daily') 'B24 power skip on battery is explicit'
    $record.At=[datetime]::UtcNow.AddMinutes(-3).ToString('o')
    Write-JsonAtomic $GameFile $record
    [void](Restore-InterruptedGame $script:state)
    $last=(Read-Json $HistoryPath).items[0]
    Verify-Game ($last.durationSeconds -ge 180 -and $last.sessionId -eq $record.SessionId -and $last.stage -eq 'end') 'B43 interrupted recovery keeps the original session identity and start time'
    $scan=@{}
    [void](Get-GameExes $scan)
    Verify-Game ($scan.Result -eq 'empty') 'B45 no libraries is distinct from an unavailable source'
    $man=Join-Path $fixtureRoot 'Epic\EpicGamesLauncher\Data\Manifests'
    $dir=Join-Path $fixtureRoot 'EpicGame'
    [void][IO.Directory]::CreateDirectory($man)
    [void][IO.Directory]::CreateDirectory($dir)
    [IO.File]::WriteAllText((Join-Path $man 'valid.item'),(@{DisplayName='Fixture';InstallLocation=$dir} | ConvertTo-Json))
    $scan=@{}
    [void](Get-GameExes $scan)
    Verify-Game ($scan.Folders -eq 1 -and $scan.Result -eq 'unrecognized') 'B45 existing game directory without a recognized executable'
    [IO.File]::WriteAllText((Join-Path $man 'missing.item'),(@{InstallLocation=($dir+'-gone')} | ConvertTo-Json))
    [IO.File]::WriteAllText((Join-Path $man 'malformed.item'),'{')
    $locked=Join-Path $man 'locked.item'
    $lock=[IO.File]::Open($locked,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
    try {
        $scan=@{}; [void](Get-GameExes $scan)
        Verify-Game ($scan.Result -eq 'unavailable' -and $scan.Folders -eq 1 -and $scan.Issues.Count -eq 3) 'B45 stale, damaged and locked Epic manifests do not count as installed games'
        [IO.File]::WriteAllText((Join-Path $dir 'cs2.exe'),'inert fixture')
        $scan=@{}; $exes=@(Get-GameExes $scan)
        Verify-Game ($scan.Result -eq 'found' -and $exes.Count -eq 1 -and $scan.Issues.Count -eq 3) 'B45 one readable game is retained when other sources fail'
    } finally { $lock.Dispose() }
    $script:custom=Join-Path $fixtureRoot 'Manual.exe'
    [IO.File]::WriteAllText($script:custom,'inert fixture')
    function Ask { return $false }
    function Ask-Multi($Question,$Hint,$Items) { return @($Items | Where-Object { $_.Text -eq $script:custom } | ForEach-Object { $_.N }) }
    $selection=@(Select-GameProfiles @{} @(@{Path=$script:custom}))
    Verify-Game ($selection.Count -eq 1 -and $selection[0].Path -eq $script:custom) 'B45 prior manual executable remains selectable'
    foreach ($pair in @(@('',$false,$false),@('Microsoft Basic Display Adapter',$false,$false),@('Intel UHD Graphics',$true,$true),@('NVIDIA GeForce RTX 4070',$true,$false))) {
        $script:controllers=@()
        if ($pair[0]) { $script:controllers=@(@{Name=$pair[0]}) }
        . $detect
        Verify-Game ($wg.Known -eq $pair[1] -and $wg.Weak -eq $pair[2]) ('B46 GPU classification for '+$(if ($pair[0]) {$pair[0]} else {'empty query'}))
    }
    $script:unavailable=$true
    . $detect
    Verify-Game (-not $wg.Weak -and -not $wg.Known) 'B46 device query failure does not imply a weak integrated GPU'
    $exe=$script:custom
    $RegBackup=New-Object Collections.ArrayList
    $RegIndex=@{}
    $script:registry[$exe]=@{Kind='String';Value='Other=keep;GpuPreference=0;'}
    Save-SingleGameValue $exe GPU '' 0 1 $false
    $personal=Get-SingleGameRestoreInfo $exe GPU ''
    Invoke-GameProfiles @(@{Path=$exe;PreferGpu=$true;HighPriority=$false})
    $general=@(Get-GpuRollbackPreview @{Items=$RegBackup.ToArray()})
    Verify-Game ($personal.original -eq 0 -and $personal.at -and $personal.target -match '\(0\)' -and $personal.scope -match 'GPU' -and $RegBackup[0].CapturedAt -and $general[0] -match 'Other=keep;GpuPreference=1;' -and (Get-SingleGameGpu $exe) -eq 2) 'B47 personal and batch backups preserve separate dated baselines after interleaved writes'
    $script:registry[$exe].Value+='AutoHDR=1;'
    Save-SingleGameValue $exe GPU '' 2 0 $true
    Verify-Game ($script:registry[$exe].Value -eq 'Other=keep;AutoHDR=1;GpuPreference=0;' -and $null -eq (Get-SingleGameRestoreInfo $exe GPU '')) 'B47 personal restore preserves unrelated fields and removes only its own backup'
    $file=Get-SingleGameBackup $exe GPU ''
    Write-JsonAtomic $file @{Schema=1;Kind='GPU';Original=-1}
    $old=Get-SingleGameRestoreInfo $exe GPU ''
    Verify-Game ($old.original -eq -1 -and -not $old.at) 'B47 legacy backups do not acquire a fictional timestamp'
    Write-JsonAtomic $file @{Schema=1;Kind='GPU';Original=37}
    $failed=$false
    try { [void](Get-SingleGameRestoreInfo $exe GPU '') } catch { $failed=$true }
    Verify-Game ($failed -and (Get-SingleGameGpu $exe) -eq 0) 'B47 invalid backup leaves the live GPU reading intact'
    $file=Get-SingleGameBackup $exe FPS $dir
    Write-JsonAtomic $file @{Schema=1;Kind='FPS';Original=144}
    $fps=Get-SingleGameRestoreInfo $exe FPS $dir
    Verify-Game ($fps.target -eq '144 FPS' -and $fps.scope -match 'Manual.exe') 'B47 shared RTSS profile explains the executable name and exact value'
    return $checks
} finally {
    if ([IO.Path]::GetDirectoryName($fixtureRoot) -eq $PSScriptRoot -and [IO.Path]::GetFileName($fixtureRoot) -match '^game-fixture-[0-9a-f]{32}$') {
        [IO.Directory]::Delete($fixtureRoot,$true)
    }
}
