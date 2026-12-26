# Run the shipping module installer, script generator and rollback in an isolated folder.
# Native commands, registry, scheduled tasks, power, shortcuts and interactive prompts are mocked.
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$work=Join-Path ([IO.Path]::GetTempPath()) ('m31-'+[guid]::NewGuid().ToString('N').Substring(0,12))
[void][IO.Directory]::CreateDirectory($work)
$saved=@($env:P3_NOMAIN,$env:P3_SELF,$env:SystemDrive,$env:ProgramData,$env:LOCALAPPDATA)
$script:checks=0
function Verify-Module($ok,[string]$message) {
    if (-not $ok) { throw ('FAIL: '+$message) }
    $script:checks++
    Write-Host ('PASS: '+$message)
}
function Expect-ModuleError([scriptblock]$action,[string]$message) {
    $caught=$false
    try { [void](& $action) } catch { $caught=$true }
    Verify-Module $caught $message
}
function Set-ModuleFixture([string]$Name) {
    $script:P3Root=Join-Path $work $Name
    $script:Desktop=Join-Path $work ($Name+'-desktop')
    [void][IO.Directory]::CreateDirectory($Desktop)
    $script:gameLink=Join-Path $Desktop ($GameName+'.lnk')
    $script:rollbackLink=Join-Path $Desktop ($RollbackName+'.lnk')
    $script:StateFile=Join-Path $P3Root 'state.json'
    $script:RegFile=Join-Path $P3Root 'registry.json'
    $script:GameFile=Join-Path $P3Root 'game.json'
    $script:GameFlag=Join-Path $P3Root 'game-off.flag'
    $script:history=Join-Path $P3Root 'history.json'
    $script:tasks=@{other=@{TaskName='other'}}
    $script:schemes=@{user=1}
    $script:active='user'
    $script:calls=@()
    $script:accept=$true
    $script:power=$true
    $script:duplicateFails=$false
    $script:registrationFails=$false
    $script:deletionFails=$false
    $script:Count=@{ERR=0;INFO=0;OK=0;SKIP=0}
}
function Invoke-ModuleRollback {
    $script:Count.ERR=0
    try {return (Main | Select-Object -Last 1)} finally {Exit-BoostLock}
}
try {
    $env:P3_NOMAIN='1'
    $env:P3_SELF=Join-Path $root 'PLAYSIN BOOST 3.0.bat'
    $env:SystemDrive=$work; $env:ProgramData=$work; $env:LOCALAPPDATA=$work
    $source=[IO.File]::ReadAllText($env:P3_SELF,[Text.Encoding]::UTF8)
    $source=$source.Replace("[Environment]::GetFolderPath('Desktop')",'$work')
    $source=$source.Replace('$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value', '$sid = ''S-1-0-0''')
    . ([scriptblock]::Create($source))
    if ($Desktop -ne $work -or $OtherRoot -ne (Join-Path $work $BR.Other)) {throw 'Failed to isolate the module fixture'}
    $errors=$null
    $ast=[Management.Automation.Language.Parser]::ParseInput($RollbackBody,[ref]$null,[ref]$errors)
    if ($errors.Count) {throw $errors[0].Message}
    foreach ($fn in $ast.EndBlock.Statements) {
        if ($fn -is [Management.Automation.Language.FunctionDefinitionAst] -and $fn.Name -in @('Main','Undo-Power')) {
            . ([scriptblock]::Create($fn.Extent.Text))
        }
    }
    function Test-Admin {return $true}
    function Test-SameUser {return $true}
    function Test-Unpacked {return $true}
    function Set-NoQuickEdit {}
    function Protect-BoostDirectory {}
    function Get-GameRoots {return @('C:\Games')}
    function Wait-Key {}
    function Section {}
    function Show-Head {}
    function Write-LogFile {}
    function Log($kind,$message) { $script:Count[$kind]++ }
    function Ask($question,$hint,$yes,$no,$default) {
        if ($default -ne 2) {throw 'Module installation, power, reboot and rollback must default to no'}
        if ($question -like 'Подготовить игровую*') {return $script:power}
        if ($question -like 'Установить игровой модуль*') {return $script:accept}
        if ($question -like 'Откатываем*') {return $true}
        if ($question -like 'Перезагрузить*') {return $false}
        throw ('Unexpected prompt: '+$question)
    }
    function Start-Process {throw 'Process launch forbidden'}
    function Get-CimInstance {throw 'WMI access forbidden'}
    function Set-RawReg {throw 'Registry writes forbidden'}
    function Set-Reg {throw 'Registry writes forbidden'}
    function Get-RegValue {throw 'Registry access forbidden'}
    function Invoke-Setup {throw 'Module installation cannot invoke a preset'}
    function Register-ScheduledTask {throw 'Real task registration forbidden'}
    function Register-P3Task($Name,$Exe,$Arg,$AtLogon) {
        if ($script:registrationFails -and $Name -eq $TaskAuto) {throw 'mock task failure'}
        $script:tasks[$Name]=@{TaskName=$Name;Command=$Arg;Login=$AtLogon}
    }
    function Get-ScheduledTask {return @($script:tasks.Values)}
    function Unregister-ScheduledTask($TaskName) {
        if ($script:deletionFails -and $TaskName -eq $TaskAuto) {throw 'mock task removal failure'}
        [void]$script:tasks.Remove($TaskName)
    }
    function New-Shortcut($link,$target) {
        if ([IO.Path]::GetDirectoryName($link) -ne $Desktop -or [IO.Path]::GetDirectoryName($Desktop) -ne $work) {throw 'Unexpected shortcut path'}
        [IO.File]::WriteAllText($link,$target)
    }
    function Get-ActiveScheme {return $script:active}
    function Test-SchemeExists($id) {return $script:schemes.ContainsKey([string]$id)}
    function Invoke-Native($Exe,$ArgList) {
        if ($Exe -ne 'powercfg.exe') {throw ('Unexpected native call: '+$Exe)}
        $script:calls+=($ArgList -join ' ')
        switch ($ArgList[0]) {
            '/duplicatescheme' {
                $journal=Read-BoostState
                if ($journal.OwnedSchemes -notcontains $ArgList[2]) {throw 'Ownership was not persisted before creating the power scheme'}
                if ($script:duplicateFails) {return @{Code=1;Out='unavailable'}}
                $script:schemes[$ArgList[2]]=1
            }
            '/changename' {}
            '/delete' {[void]$script:schemes.Remove($ArgList[1])}
            '/setactive' {$script:active=$ArgList[1]}
            default {throw 'Unexpected power operation'}
        }
        return @{Code=0;Out='ok'}
    }
    function Undo-Registry {throw 'A standalone module should have no registry changes'}
    function Undo-Tasks {}
    function Undo-Bcd {}
    function Undo-Nvidia {}
    function Undo-RtssFrameLimit {}
    function Undo-Misc {}
    function Undo-Info {}

    Set-ModuleFixture 'fresh'
    $script:accept=$false
    Install-GameModule
    Verify-Module (-not [IO.Directory]::Exists($P3Root) -and $script:tasks.Count -eq 1 -and $script:calls.Count -eq 0) 'declining installation creates neither backup files, scheduled tasks nor power schemes'
    $script:accept=$true
    Install-GameModule
    $first=Read-BoostState
    $registry=[IO.File]::ReadAllText($RegFile)
    Verify-Module ($first.RunStatus -eq 'Completed' -and $first.Preset -eq 'GameOnly' -and ($first.Plan -join ',') -eq 'game-mode' -and (Read-RegistryBackup).Items.Count -eq 0) 'fresh install records only the module and an empty registry journal'
    Verify-Module (-not $first.GamePurge -and -not $first.GameForceClose -and -not $first.GameDownloadPercent -and -not $first.AfterReportEnabled) 'module-only defaults are conservative'
    Verify-Module ($first.GameRoots -contains 'C:\Games' -and $first.GameProcs -contains 'cs2.exe') 'standalone mode receives discovery data'
    Verify-Module ($first.GameScheme -and $first.GamePowerEnabled -and $script:schemes.ContainsKey($first.GameScheme) -and $script:active -eq 'user' -and -not ($script:calls -match '/setactive')) 'optional scheme is journalled and created without switching power'
    Verify-Module ($script:tasks.Count -eq 4 -and $script:tasks[$TaskReset].Login -and $script:tasks[$TaskAuto] -and $script:tasks[$TaskGame] -and -not $script:tasks[$TaskAfter]) 'only game, reset and auto are registered'
    Verify-Module ([IO.File]::Exists($gameLink) -and [IO.File]::Exists($rollbackLink) -and $null -eq $script:BoostLock) 'game and rollback are reachable and lock is released'
    foreach ($tool in @($RollbackName,$GameName,$CheckName)) {
        $raw=[IO.File]::ReadAllText((Join-Path $P3Root ($tool+'.bat')))
        Verify-Module ($raw.Contains($TaskAuto) -and $raw.Contains('function Add-BoostHistory') -and ($tool -ne $GameName -or $raw.Contains('# BOOST_AUTO_V1'))) ('generated helper has the shared context: '+$tool)
    }
    Verify-Module ((Read-Json $history).items[0].title -match 'модуль установлен') 'successful install is visible in the history'
    $before=$script:calls.Count
    Install-GameModule
    $second=Read-BoostState
    Verify-Module ($second.Created -eq $first.Created -and $second.GameScheme -eq $first.GameScheme -and $before -eq $script:calls.Count -and [IO.File]::ReadAllText($RegFile) -ceq $registry) 'repeat install preserves the first backup and reuses the power scheme'
    [void]$script:schemes.Remove($first.GameScheme)
    $script:power=$false
    Install-GameModule
    Verify-Module (-not (Get-GamePowerScheme (Read-BoostState)) -and $script:schemes.Count -eq 1) 'a deleted game power plan is marked unavailable when replacement is declined'
    $script:power=$true
    Install-GameModule
    $replacement=(Read-BoostState).GameScheme
    Verify-Module ($replacement -and $replacement -ne $first.GameScheme -and $script:schemes.ContainsKey($replacement) -and $script:active -eq 'user') 'a confirmed reinstall recreates the missing power plan without activating it'
    Write-JsonAtomic $GameFile @{OldScheme='user';GameScheme=$replacement}
    Expect-ModuleError {Install-GameModule} 'a pending game journal blocks installation'
    [IO.File]::Delete($GameFile)
    $script:deletionFails=$true
    $result=Invoke-ModuleRollback
    Verify-Module ($result -eq 1 -and -not (Read-BoostState).RolledBack -and [IO.File]::Exists($rollbackLink) -and (Read-Json $history).items[0].outcome -eq 'error') 'failed task removal retains recovery and records a failed rollback'
    $script:deletionFails=$false
    $result=Invoke-ModuleRollback
    Verify-Module ($result -eq 0 -and (Read-BoostState).RolledBack -and $script:tasks.Count -eq 1 -and $script:tasks.ContainsKey('other')) 'retry removes just the module tasks and finalizes rollback'
    Verify-Module ($script:schemes.Count -eq 1 -and $script:active -eq 'user' -and -not [IO.File]::Exists($gameLink) -and -not [IO.File]::Exists($rollbackLink)) 'rollback keeps the original power plan and removes both shortcuts'
    Verify-Module ((Read-Json $history).items[0].title -match 'Выполнен откат') 'completed rollback is recorded'
    $script:power=$false
    Install-GameModule
    $reinstalled=Read-BoostState
    Verify-Module (-not $reinstalled.RolledBack -and -not $reinstalled.GameScheme -and $reinstalled.RunStatus -eq 'Completed' -and @(Get-ChildItem -LiteralPath $P3Root -Filter 'state-откачен-*.json').Count -eq 1) 'install after rollback archives the previous backup and supports no power changes'
    $reinstalled.Preset='Gaming'; $reinstalled.Plan=@('video','game-profiles'); $reinstalled.GameClose=@('Telegram')
    Set-StateProp $reinstalled 'OldScheme' 'oem'
    Save-StateObj $reinstalled
    $registered=@{Items=@(@{Path='HKCU\Test';Name='A';Existed=$true;Kind='DWord';Value=3;NewKind='DWord';NewValue=5})}
    # Simulate the registry writer through the paired transaction. Out-of-band edits must fail.
    Write-BoostPair $null $registered
    $before=[IO.File]::ReadAllText($RegFile)
    $script:power=$true
    Install-GameModule
    $upgraded=Read-BoostState
    Verify-Module ($upgraded.Preset -eq 'Gaming' -and $upgraded.Plan[1] -eq 'game-profiles' -and $upgraded.GameClose[0] -eq 'Telegram' -and $upgraded.OldScheme -eq 'oem' -and $upgraded.GameScheme -and $before -ceq [IO.File]::ReadAllText($RegFile)) 'adding the module to an earlier preset preserves registry, options and old power scheme'

    $prior=[IO.File]::ReadAllText($StateFile)
    Add-BoostHistory 'profile' 'game change' 'selected GPU' 'X:\Games\first.exe'
    $profileHistory=Read-Json (Join-Path $work 'playsin boost\console-history.json')
    Verify-Module ($profileHistory.items[0].game -eq 'X:\Games\first.exe' -and (Read-Json $history).items[0].category -eq 'system') 'profile history is separate from the module and recovery data'
    $list=@(1..300 | ForEach-Object {[pscustomobject]@{title="item $_";at=$_}})
    Write-JsonAtomic $history @{schema=1;items=$list}
    Add-BoostHistory 'game' 'new' ('x'*1536) 'C:\Games\one.exe' 'error'
    $events=(Read-Json $history).items
    Verify-Module ($events.Count -eq 300 -and $events[0].title -eq 'new' -and $events[0].detail.Length -eq 1024 -and $events[0].outcome -eq 'error' -and $events[299].title -eq 'item 299') 'newest-first history keeps 300 entries and bounds detail length'
    $lock=[IO.File]::Open($history+'.lock',[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::Write,[IO.FileShare]::None)
    try {Add-BoostHistory 'game' 'blocked' 'locked'} finally {$lock.Dispose()}
    Verify-Module ((Read-Json $history).items[0].title -eq 'new') 'busy history is skipped instead of overwritten'
    [IO.File]::WriteAllText($history,'{"schema":1,"items":{}}')
    Add-BoostHistory 'game' 'bad' 'invalid'
    Verify-Module ([IO.File]::ReadAllText($history) -ceq '{"schema":1,"items":{}}' -and [IO.File]::ReadAllText($StateFile) -ceq $prior) 'invalid history is preserved without touching recovery state'

    Set-ModuleFixture 'no-scripts'
    & {
        function Install-Nested {return $false}
        Expect-ModuleError {Install-GameModule} 'a broken recovery helper aborts installation'
    }
    Verify-Module ($script:calls.Count -eq 0 -and $script:tasks.Count -eq 1 -and $null -eq $script:BoostLock) 'helper failure prevents power and task changes'
    Set-ModuleFixture 'bad-state'
    [void][IO.Directory]::CreateDirectory($P3Root)
    [IO.File]::WriteAllText($StateFile,'{}')
    Expect-ModuleError {Install-GameModule} 'invalid state is never treated as an empty install'
    Verify-Module ([IO.File]::ReadAllText($StateFile) -ceq '{}' -and -not [IO.File]::Exists($RegFile) -and $script:calls.Count -eq 0) 'bad state is preserved without reinitializing the registry backup'
    Set-ModuleFixture 'unsupported'
    $script:duplicateFails=$true
    Install-GameModule
    Verify-Module (-not (Get-GamePowerScheme (Read-BoostState)) -and $script:schemes.Count -eq 1 -and $script:active -eq 'user') 'unavailable high performance scheme does not enable power switching'
    Set-ModuleFixture 'interrupted'
    $script:registrationFails=$true
    Expect-ModuleError {Install-GameModule} 'failed task registration interrupts the installation'
    $failureHistory=Read-Json $history
    Verify-Module ((-not $failureHistory -or $failureHistory.items[0].outcome -eq 'error') -and $null -eq $script:BoostLock -and [IO.File]::Exists($rollbackLink)) 'interrupted install cannot claim success and keeps rollback available'
    $script:registrationFails=$false
    $staged=Read-BoostState
    Install-GameModule
    $repaired=Read-BoostState
    Verify-Module ($repaired.RunStatus -eq 'Completed' -and $repaired.Finished -and $repaired.GameScheme -eq $staged.GameScheme -and $script:schemes.Count -eq 2) 'retry completes an interrupted module install without duplicating power'
    Write-Host ('SUCCESS: '+$script:checks+' module checks, system commands mocked')
} finally {
    if (Get-Command Exit-BoostLock -ErrorAction SilentlyContinue) {Exit-BoostLock}
    $env:P3_NOMAIN=$saved[0];$env:P3_SELF=$saved[1];$env:SystemDrive=$saved[2];$env:ProgramData=$saved[3];$env:LOCALAPPDATA=$saved[4]
    if ([IO.Path]::GetDirectoryName($work).TrimEnd('\') -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($work) -match '^m31-[a-f0-9]{12}$') {
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    }
}
