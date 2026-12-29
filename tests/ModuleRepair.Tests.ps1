# Item 18. Import only the functions under test, never a launcher or generated helper.
$ErrorActionPreference='Stop'
$sourcePath=Join-Path (Split-Path -Parent $PSScriptRoot) 'PLAYSIN BOOST 3.0.bat'
$source=[IO.File]::ReadAllText($sourcePath,[Text.Encoding]::UTF8)
$want=@(
    'Main','Show-GameRepair','Invoke-GameRepair','Get-GameRepairPlan','Assert-GameRepairIdle',
    'Get-GameRepairPower','Get-GameRepairFiles','Repair-GamePower','Get-GameRepairTasks','Get-GameTaskDefinitions',
    'Get-NestedText','Get-SignBlock','Q','Get-DesktopGameRevision','Get-GamePowerScheme',
    'Read-Json','Read-BoostState','Read-StateDocument','Read-RegistryBackup','Read-BoostPair','Test-BoostPairView',
    'Get-BoostPairPath','Get-BoostPairDigest','Test-InitialBoostPair','Write-BoostPair','Write-BoostTextAtomic',
    'Write-JsonAtomic','Initialize-Backup','Save-State','Save-StateObj','Set-StateProp','Enter-BoostLock','Exit-BoostLock','Add-BoostHistory'
)
$errors=$null
$ast=[Management.Automation.Language.Parser]::ParseInput($source,[ref]$null,[ref]$errors)
if ($errors.Count) {throw $errors[0].Message}
foreach ($name in 'CommonCode','NestedCode','GameBody','RollbackBody','CheckBody','NvCode') {
    $data=[regex]::Match($source,"(?ms)^\x24"+$name+" = @'\r?\n(.*?)^'@")
    if (-not $data.Success) {throw ('Missing script data: '+$name)}
    Set-Variable -Name $name -Value $data.Groups[1].Value
}
$loaded=@()
foreach ($unit in @($source,$CommonCode,$NestedCode)) {
    $tree=[Management.Automation.Language.Parser]::ParseInput($unit,[ref]$null,[ref]$errors)
    if ($errors.Count) {throw $errors[0].Message}
    foreach ($fn in $tree.EndBlock.Statements) {
        if ($fn -is [Management.Automation.Language.FunctionDefinitionAst] -and $fn.Name -in $want) {
            $definition=$fn.Extent.Text.Replace('$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value','$sid = ''S-1-0-0''')
            . ([scriptblock]::Create($definition))
            $loaded+=$fn.Name
        }
    }
}
if ($loaded.Count -ne $want.Count) {throw ('Wrong function set: '+(($want | Where-Object {$_ -notin $loaded}) -join ', '))}
$work=Join-Path ([IO.Path]::GetTempPath()) ('repair-module-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
$savedArg=$env:P3_ARG
$savedSelf=$env:P3_SELF
$env:P3_SELF=$sourcePath
$P3Version=[regex]::Match($source,"(?m)^\x24P3Version\s*=\s*'([^']+)'").Groups[1].Value
$BR=@{Tag='PLAYSIN333';Short='PLAYSIN';Pack='BOOST';Sign='; BOOST';Client=$false}
$OtherRoot=Join-Path $work 'other'
$Desktop=Join-Path $work 'desktop'
[void][IO.Directory]::CreateDirectory($Desktop)
$TaskAfter='PLAYSIN333_BOOST_after';$TaskGame='PLAYSIN333_BOOST_game';$TaskAuto='PLAYSIN333_BOOST_auto';$TaskReset='PLAYSIN333_BOOST_gamereset'
$RollbackName='rollback';$CheckName='check';$GameName='game'
$GameExeNames=@('example.exe');$IfeoGames=@('test.exe')
$GuidRx='[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}'
$Utf8NoBom=New-Object Text.UTF8Encoding($false)
$checks=0
function Check-Repair($ok,$label) {
    if (-not $ok) {throw ('FAIL: '+$label+' | '+($mock.messages -join ' // '))}
    $script:checks++
    [Console]::WriteLine('PASS: '+$label)
}
function Reset-Repair($name) {
    $script:P3Root=Join-Path $work $name
    $script:GameFile=Join-Path $P3Root 'game.json'
    $script:GameFlag=Join-Path $P3Root 'game-off.flag'
    $script:StateFile=Join-Path $P3Root 'state.json'
    $script:RegFile=Join-Path $P3Root 'registry.json'
    $script:scriptPath=Join-Path $P3Root 'game.bat'
    $script:DrsBackup=Join-Path $P3Root 'nvidia-drs'
    foreach ($path in 'LogName','LogPath','LogCopy','MeasureFile','NvDir','DrsDir','ProgDir') {
        Set-Variable -Name $path -Scope Script -Value (Join-Path $P3Root $path)
    }
    $script:mock=@{admin=$true;tasks=@{};messages=@();registered=@();schemes=@{};power=@();calls=0;ok=$true;protected=0}
    $mock.tasks[$TaskAfter]=[pscustomobject]@{TaskName=$TaskAfter;State='Disabled'}
}
function Test-Admin {return $mock.admin}
function Test-SameUser {return $true}
function Test-Unpacked {return $true}
function Test-NvidiaBackupFiles {return $false}
function Get-GameRoots {return @('X:\Games')}
function Test-RyzenX3d {return [bool]$mock.x3d}
function Test-GameRepairWorker {return [bool]$mock.worker}
function Get-GameRepairUser {return 'fixture'}
function Protect-BoostDirectory {$mock.protected++}
function Wait-Key {}
function Set-ConsoleLook {}
function Write-Host($message) {$mock.messages+=[string]$message}
function Ask($question,$hint,$yes,$no,$default) {
    if ($default -ne 2) {throw 'Expected cancellation as the default'}
    $mock.calls++
    if ($mock.onAsk) {& $mock.onAsk}
    return $mock.ok
}
function Test-SchemeExists($id) {return $mock.schemes.ContainsKey([string]$id)}
function Invoke-Native($exe,$params) {
    if ($exe -ne 'powercfg.exe' -or $params[0] -notin '/duplicatescheme','/changename') {throw 'Unexpected native call'}
    if ($params[0] -eq '/duplicatescheme') {
        $mock.power+=$params[1]
        if ((Read-BoostState).OwnedSchemes -notcontains $params[2]) {throw 'No ownership recorded before duplication'}
        if ($mock.failPower) {return @{Code=5}}
        $mock.schemes[$params[2]]=$true
    }
    return @{Code=0}
}
function Get-ScheduledTask($TaskPath) {
    if ($TaskPath -ne '\' -or $mock.denied) {throw 'Task scheduler unavailable'}
    return @($mock.tasks.Values)
}
function Register-P3Task($name,$exe,$arg,$atLogon,$delay,$description) {
    if ($name -notin @($TaskGame,$TaskAuto,$TaskReset)) {throw 'Unexpected task'}
    $mock.registered+=$name
    if ($mock.fail -eq $name) {throw 'Simulated task failure'}
    if ($mock.ignore -eq $name) {return}
    $triggers=@()
    if ($atLogon) { $triggers+=@{CimClass=@{CimClassName='MSFT_TaskLogonTrigger'};Enabled=$true;UserId='fixture'} }
    $mock.tasks[$name]=[pscustomobject]@{
        TaskName=$name;State='Ready';Triggers=$triggers
        Actions=@(@{Execute=$exe;Arguments=$arg;WorkingDirectory=$P3Root})
        Principal=@{UserId='fixture';RunLevel='Highest';LogonType='Interactive'}
    }
}
function Start-Process($FilePath,$ArgumentList,$Verb,[switch]$Wait,[switch]$PassThru) {
    if ($mock.admin -or $ArgumentList -ne '18' -or $Verb -ne 'RunAs' -or !$Wait -or !$PassThru) {throw 'Unexpected process launch'}
    return @{ExitCode=2}
}
function Run-Repair {
    $mock.messages=@()
    $env:P3_ARG='18'
    $code=Main
    if ($null -ne $script:BoostLock -or $code -isnot [int]) {throw 'Leaked lock or unexpected extra pipeline output'}
    return $code
}
try {
    Reset-Repair 'orphan'
    $mock.tasks[$TaskGame]=[pscustomobject]@{TaskName=$TaskGame;State='Ready';Actions=@(@{Execute='cmd';Arguments='wrong'})}
    $mock.ok=$false
    Check-Repair ((Run-Repair) -eq 2 -and !(Test-Path -LiteralPath $P3Root) -and !$mock.registered.Count -and $mock.calls -eq 1) 'orphan task and deleted installation: decline creates no directory'
    $mock.ok=$true
    Check-Repair ((Run-Repair) -eq 0 -and $mock.registered.Count -eq 3 -and $mock.protected -eq 1) 'orphan task and deleted installation: recover only three module tasks'
    $st=Read-BoostState
    Check-Repair ($st.RunStatus -eq 'Completed' -and $st.Preset -eq 'GameOnly' -and !$st.GamePowerEnabled -and !$st.GamePurge -and !$st.GameForceClose -and !$st.GameDownloadPercent -and !(Read-RegistryBackup).Items.Count) 'fresh journals, no tuning or aggressive defaults'
    Check-Repair ((Test-Path -LiteralPath $scriptPath) -and (Test-Path -LiteralPath (Join-Path $P3Root 'rollback.bat')) -and (Test-Path -LiteralPath (Join-Path $P3Root 'check.bat')) -and !(Get-ChildItem -LiteralPath $Desktop) -and $mock.tasks[$TaskAfter].State -eq 'Disabled') 'reachable rollback, no desktop or after-report changes'
    $saved=[IO.File]::ReadAllText($StateFile)
    $registry=[IO.File]::ReadAllText($RegFile)
    $mock.registered=@()
    Check-Repair ((Run-Repair) -eq 0 -and $mock.calls -eq 2 -and !$mock.registered.Count -and [IO.File]::ReadAllText($StateFile) -ceq $saved) 'repeat is read-only and skips confirmation'
    $mock.tasks[$TaskAuto].State='Disabled'
    $mock.ok=$false
    Check-Repair ((Run-Repair) -eq 2 -and !$mock.registered.Count -and $mock.tasks[$TaskAuto].State -eq 'Disabled') 'disabled tasks stay disabled without consent'
    $mock.ok=$true
    Check-Repair ((Run-Repair) -eq 0 -and ($mock.registered -join ',') -eq $TaskAuto) 'repair just the disabled task after consent'
    $mock.registered=@()
    $mock.tasks[$TaskReset].Triggers=@()
    $mock.tasks[$TaskGame].Actions[0].Arguments='stale'
    $mock.tasks[$TaskAuto].Principal.UserId='other'
    [IO.File]::WriteAllText($scriptPath,'broken')
    Check-Repair ((Run-Repair) -eq 0 -and $mock.registered.Count -eq 3 -and [IO.File]::ReadAllText($scriptPath+'.bak') -eq 'broken') 'wrong task action, owner, logon trigger and old worker repaired'
    $mock.registered=@()
    $mock.tasks[$TaskGame].State='Queued'
    Check-Repair ((Run-Repair) -eq 1 -and !$mock.registered.Count) 'queued worker blocks repair'
    $mock.tasks[$TaskGame].State='Disabled'
    foreach ($marker in @($GameFile,($GameFile+'.pending'),($GameFile+'.snapshot'),$GameFlag)) {
        [IO.File]::WriteAllText($marker,'pending')
        Check-Repair ((Run-Repair) -eq 1 -and !$mock.registered.Count) ('session blocks writes: '+[IO.Path]::GetFileName($marker))
        [IO.File]::Delete($marker)
    }
    $mock.worker=$true
    Check-Repair ((Run-Repair) -eq 1 -and !$mock.registered.Count) 'a live worker without a journal blocks writes'
    $mock.worker=$false
    $mock.onAsk={ $mock.tasks[$TaskAuto].State='Disabled' }
    Check-Repair ((Run-Repair) -eq 1 -and !$mock.registered.Count) 'changed task list invalidates confirmation'
    $mock.onAsk={ [IO.File]::WriteAllText(($GameFile+'.pending'),'1') }
    Check-Repair ((Run-Repair) -eq 1 -and !$mock.registered.Count) 'session started during consent blocks all changes'
    [IO.File]::Delete($GameFile+'.pending')
    $mock.onAsk=$null
    $mock.ignore=$TaskGame
    Check-Repair ((Run-Repair) -eq 1 -and $mock.registered.Count -eq 2) 'silent registration failure detected by post-check'
    $mock.ignore=''
    Check-Repair ((Run-Repair) -eq 0 -and $mock.registered.Count -eq 3) 'retry registers only the task still in need'
    $st=Read-BoostState
    $st.GameClose=@('Zoom');$st.GameForceClose=$false;$st.AfterReportEnabled=$true
    $st.Preset='Gaming';$st.GamePowerEnabled=$true
    $id=[guid]::NewGuid().ToString()
    Set-StateProp $st 'GameScheme' $id
    Set-StateProp $st 'OldScheme' 'oem'
    Save-StateObj $st
    $mock.schemes[$id]=$true
    $mock.tasks[$TaskAuto].State='Disabled'
    Check-Repair ((Run-Repair) -eq 0 -and !(Get-GameRepairPlan).Needed -and !$mock.power.Count -and (Read-BoostState).GameScheme -eq $id) 'valid plan is retained without duplication'
    [void]$mock.schemes.Remove($id)
    $mock.failPower=$true
    Check-Repair ((Run-Repair) -eq 1 -and (Read-BoostState).GameScheme -eq $id) 'missing plan replacement failure is reported'
    $mock.failPower=$false
    Check-Repair ((Run-Repair) -eq 0 -and $mock.power[-1] -eq '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c') 'deleted enabled plan replaced without activation'
    $mock.x3d=$true
    Check-Repair ((Run-Repair) -eq 0 -and $mock.power[-1] -eq '381b4222-f694-41f0-9685-ff5bb260df2e' -and (Read-BoostState).GameScheme -eq (Read-BoostState).X3dGameScheme) 'unsupported legacy X3D plan replaced with balanced copy'
    $st=Read-BoostState
    $st.GameScheme=$id
    Save-StateObj $st
    Check-Repair ((Run-Repair) -eq 0 -and $mock.power.Count -eq 3 -and (Read-BoostState).GameScheme -eq $st.X3dGameScheme) 'reconnect existing X3D scheme instead of duplicating'
    $st=Read-BoostState
    $st.GamePowerEnabled=$false
    $st.GameScheme=$id
    Save-StateObj $st
    [IO.File]::Delete($scriptPath)
    Check-Repair ((Run-Repair) -eq 0 -and $mock.power.Count -eq 3 -and !(Read-BoostState).GamePowerEnabled) 'explicitly disabled power is never enabled'
    $st=Read-BoostState
    Check-Repair ($st.GameClose[0] -eq 'Zoom' -and $st.OldScheme -eq 'oem' -and $st.AfterReportEnabled -and !$st.GameForceClose -and $st.Preset -eq 'Gaming' -and [IO.File]::ReadAllText($RegFile) -ceq $registry) 'preserves other options, original power baseline and registry image'
    $mock.registered=@()
    $mock.tasks[$TaskGame].State='Disabled'
    foreach ($bad in @($RegFile,($StateFile+'.pair'),$StateFile,($StateFile+'.bak'),($StateFile+'.pair.bak'))) {
        $text=[IO.File]::ReadAllText($bad)
        [IO.File]::WriteAllText($bad,'{}')
        Check-Repair ((Run-Repair) -eq 1 -and !$mock.registered.Count -and [IO.File]::ReadAllText($bad) -ceq '{}') ('damaged journal preserved: '+[IO.Path]::GetFileName($bad))
        [IO.File]::WriteAllText($bad,$text)
    }
    Reset-Repair 'partial'
    $mock.fail=$TaskAuto
    Check-Repair ((Run-Repair) -eq 1 -and (Read-BoostState).RunStatus -eq 'Prepared') 'partial install remains retriable'
    $mock.fail=''
    Check-Repair ((Run-Repair) -eq 0 -and (Read-BoostState).RunStatus -eq 'Completed' -and @($mock.registered|Where-Object {$_ -eq $TaskReset}).Count -eq 1) 'partial install completed without re-registering healthy task'
    Reset-Repair 'legacy'
    [void][IO.Directory]::CreateDirectory($P3Root)
    Write-JsonAtomic $StateFile @{Product='BOOST';Version='3.0.18';Runs=@('2026-11-27T15:00:00Z');Created='2026-11-27T15:00:00Z';RolledBack=$false;Preset='Keep';GameClose=@('Zoom')}
    Write-JsonAtomic $RegFile @{Items=@()}
    $legacy=[IO.File]::ReadAllText($StateFile)
    Check-Repair ((Run-Repair) -eq 0 -and $mock.registered.Count -eq 3 -and [IO.File]::ReadAllText($StateFile) -ceq $legacy -and (Test-Path -LiteralPath $scriptPath)) 'legacy non-paired state upgraded without rewriting the existing preset'
    Reset-Repair 'denied'
    $mock.denied=$true
    Check-Repair ((Run-Repair) -eq 1 -and !(Test-Path -LiteralPath $P3Root)) 'inaccessible scheduler is not an empty installation'
    $mock.admin=$false
    Check-Repair ((Run-Repair) -eq 2 -and !(Test-Path -LiteralPath $P3Root)) 'direct BAT call propagates the simulated elevated child result'
    Check-Repair ($source.Contains('if "%P3_ARG%"=="18" exit /b %P3_EXIT%') -and $source.IndexOf('if "%P3_ARG%"=="18"') -lt $source.IndexOf('if "%P3_EXIT%"=="2"')) 'batch wrapper preserves direct status codes before generic exit mapping'
    [Console]::WriteLine('SUCCESS: '+$checks+' game module repair checks, all system actions mocked')
} finally {
    Exit-BoostLock
    $env:P3_SELF=$savedSelf
    $env:P3_ARG=$savedArg
    $full=[IO.Path]::GetFullPath($work)
    if ([IO.Path]::GetDirectoryName($full).TrimEnd('\') -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($full) -match '^repair-module-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $full -Recurse -Force
    }
}