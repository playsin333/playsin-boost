param([string]$Bat=(Join-Path $PSScriptRoot '..\PLAYSIN BOOST 3.0.bat'))
# Only named function definitions are imported. No entry point, native process,
# registry, provider, service or task operations run outside of these mocks.
$ErrorActionPreference='Stop'
$raw=[IO.File]::ReadAllText((Resolve-Path -LiteralPath $Bat).ProviderPath,[Text.Encoding]::UTF8)
function Import-TestBlock([string]$block,[string[]]$names) {
    $src=$raw
    if ($block) {
        $src=[regex]::Match($raw,"(?ms)^\x24"+$block+" = @'\r?\n(.*?)^'@").Groups[1].Value
    }
    $errors=$null
    $tree=[Management.Automation.Language.Parser]::ParseInput($src,[ref]$null,[ref]$errors)
    if ($errors.Count) { throw $errors[0] }
    foreach ($name in $names) {
        $fn=$tree.Find({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name},$false)
        if (-not $fn) {throw ('Missing function '+$name)}
        . ([scriptblock]::Create(($fn.Extent.Text -replace '^function ','function script:')))
    }
}
Import-TestBlock '' @('Initialize-Backup','Save-State','Save-RegBackup','Add-StateList','Restore-BoostState','Restore-BoostPair','Stop-Lasso','Invoke-TaskTweaks','Disable-DevicePowerOff','New-P3RestorePoint','Invoke-Cleanup','Show-BoostPlan')
Import-TestBlock 'CommonCode' @('Read-Json','Read-StateDocument','Read-BoostState','Read-RegistryBackup','Write-BoostTextAtomic','Write-JsonAtomic','Get-BoostPairPath','Get-BoostPairDigest','Read-BoostPair','Test-InitialBoostPair','Test-BoostPairView','Write-BoostPair','Enter-BoostLock','Exit-BoostLock','Resume-BoostRestorePoint','Get-FailedStep','Show-BoostLog','Write-LogFile','Test-SchemeExists','Test-NvidiaBackupFiles')
Import-TestBlock 'NestedCode' @('Save-StateObj')
Import-TestBlock 'RollbackBody' @('Install-NvidiaDbFile','Undo-Nvidia','Undo-LassoServices','Undo-Power')
function Assert-Case($ok,$label) {
    if (-not $ok) {throw ('FAIL: '+$label)}
    $script:checks++
    Write-Host ('PASS: '+$label)
}
function Fails([scriptblock]$body) {try { $null=& $body;return $false } catch {return $true}}
function Section {}
function Log($kind,$message) { $script:events+=($kind+' '+$message) }
function Ask {return $script:accept}
function Get-FrameLimitText {return 'sample'}
function Get-RegValue {return $script:regValue}
function Set-RawReg($path,$name,$kind,$value) {
    if ($value -eq 0) { $script:sawPending=[bool](Read-BoostState).PendingRestorePoint }
    $script:regValue=@{Kind=$kind;Value=$value}
}
function Remove-RawReg { $script:regValue=$null }
function Enable-ComputerRestore { $script:enabled=$true }
function Checkpoint-Computer($Description) { $script:point=$Description }
function Get-ComputerRestorePoint {return @{Description=$script:point}}
function Ask-Opt {return 2}
function Get-Process {}
function Stop-Process {throw 'unexpected process'}
function Get-StartupItems {}
function Get-ScheduledTask { return $script:task }
function Disable-ScheduledTask { if ($script:deny) { throw 'denied' }; $script:task.State='Disabled' }
function Get-CimInstance { return $script:cim }
function Set-CimInstance { if ($script:deny) {throw 'denied'} }
function Set-Reg($path,$name,$kind,$value) { $script:regValue=@{Kind=$kind;Value=$value} }
function Get-Service { return $script:svc }
function Start-Service { $script:starts++; $script:svc.Status='Running' }
function Stop-Service {
    if ($script:deny) {throw 'stop denied'}
    $script:stops++; $script:svc.Status='Stopped'
}
function Get-ActiveScheme {return $script:active}
function Invoke-Native($exe,$argv) {
    if ($exe -ne 'powercfg.exe') {throw 'unexpected native command'}
    if ($argv[0] -eq '/list') {return @{Code=$script:powerCode;Out=($script:schemes -join ' ')}}
    $script:powerWrites++
    if ($argv[0] -eq '/setactive') {$script:active=$argv[1]}
    if ($argv[0] -eq '/delete') {$script:schemes=@($script:schemes | Where-Object { $_ -ne $argv[1] })}
    return @{Code=0;Out=''}
}
function Reset-Memory {
    $script:State=@{}
    $script:RegIndex=@{}
    $script:RegBackup=New-Object Collections.ArrayList
    $script:events=@()
}
function Reset-Folder($name) {
    Reset-Memory
    $script:P3Root=Join-Path $work $name
    [void][IO.Directory]::CreateDirectory($P3Root)
    $script:StateFile=Join-Path $P3Root 'state.json'
    $script:RegFile=Join-Path $P3Root 'registry.json'
}
$Utf8NoBom=[Text.UTF8Encoding]::new($false)
$Utf8Bom=[Text.UTF8Encoding]::new($true)
$BR=@{Sign='test';Pack='test'}
$P3Version=[regex]::Match($raw, "(?m)^\x24P3Version\s*=\s*'(\d+\.\d+\.\d+)'").Groups[1].Value
if (!$P3Version) { throw 'Missing launcher version' }
$script:checks=0
$work=Join-Path ([IO.Path]::GetTempPath()) ('boost-tx-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
try {
    # Simulate interruption after committing only the pair or after materializing
    # the registry view. Neither case may overwrite a previous installation.
    $write=(Get-Command Write-BoostTextAtomic).ScriptBlock
    foreach ($missing in @('registry.json','state.json')) {
        Reset-Folder $missing
        & {
            function Write-BoostTextAtomic($Path,$Text) {
                if ([IO.Path]::GetFileName($Path) -eq $missing) {throw 'simulated interruption'}
                & $write $Path $Text
            }
            Assert-Case (Fails {Initialize-Backup}) ('interrupted before '+$missing)
        }
        Reset-Memory
        Assert-Case ($null -eq (Read-BoostState)) ('only the proven empty initialization is retryable before '+$missing)
        Initialize-Backup
        $fresh=Read-BoostState
        Assert-Case ($fresh.OperationId -and $fresh.OperationId -eq (Read-RegistryBackup).OperationId -and (Read-RegistryBackup).Items.Count -eq 0) ('retry completes both views after interruption at '+$missing)
    }
    Reset-Folder 'cannot-assume-empty'
    Write-JsonAtomic $RegFile @{Items=@()}
    Assert-Case (Fails {Initialize-Backup}) 'untagged orphan never starts a new installation'
    Reset-Folder 'journal'
    Initialize-Backup
    Add-StateList 'Tasks' 'old'
    $oldText=[IO.File]::ReadAllText($StateFile)
    Add-StateList 'PowerDevs' 'USB1'
    [void]$RegBackup.Add(@{Path='HKCU\Test';Name='A';Existed=$false;NewKind='DWord';NewValue=5})
    Save-RegBackup
    $goodState=[IO.File]::ReadAllText($StateFile)
    $goodRegistry=[IO.File]::ReadAllText($RegFile)
    $pair=Read-BoostPair
    Assert-Case ($pair.RegistryRevision -eq 2 -and $pair.StateRevision -eq 3) 'state and registry use independent monotonic revisions'
    [IO.File]::WriteAllText($StateFile,$oldText)
    Assert-Case (Fails {Read-BoostState}) 'an old state view cannot be mixed with a newer registry'
    $script:accept=$false
    Assert-Case ($null -eq (Restore-BoostState) -and [IO.File]::ReadAllText($StateFile) -ceq $oldText) 'declining paired repair has no effect'
    $script:accept=$true
    $repaired=Restore-BoostState
    Assert-Case ($repaired.PowerDevs[0] -eq 'USB1' -and [IO.File]::ReadAllText($StateFile) -ceq $goodState -and [IO.File]::ReadAllText($RegFile) -ceq $goodRegistry) 'repair restores the exact latest state, including devices'
    Assert-Case (@(Get-ChildItem $P3Root -Filter 'state.json.damaged-*').Count -eq 1) 'previous divergent file is preserved'
    [IO.File]::WriteAllText($RegFile,'{broken')
    [void](Restore-BoostState)
    Assert-Case ([IO.File]::ReadAllText($RegFile) -ceq $goodRegistry) 'registry repair uses the latest image'
    $foreign=Read-RegistryBackup
    $foreign.OperationId=[guid]::NewGuid().ToString('N')
    Write-JsonAtomic $RegFile $foreign
    Assert-Case (Fails {Restore-BoostState}) 'a different run cannot be silently replaced'
    [IO.File]::WriteAllText($RegFile,$goodRegistry)
    $stale=Read-BoostState
    Add-StateList 'Tasks' 'new'
    Assert-Case (Fails {Save-StateObj $stale}) 'a stale writer cannot undo a more recent state save'
    & {
        function Write-BoostTextAtomic($Path,$Text) {
            if ($Path -eq $StateFile) {throw 'simulated interruption'}
            & $write $Path $Text
        }
        Assert-Case (Fails {Add-StateList 'PowerDevs' 'USB2'}) 'interrupted state publication stops the caller'
    }
    Assert-Case (Fails {Read-BoostState}) 'an incomplete publication cannot appear valid'
    $repaired=Restore-BoostState
    Assert-Case ($repaired.PowerDevs -contains 'USB2' -and $repaired.Tasks -contains 'new') 'repair replays a complete transaction after interruption'
    $corrupt=Read-BoostPair
    $corrupt.StateText=$corrupt.StateText.Replace('USB2','USB3')
    Write-JsonAtomic (Get-BoostPairPath) $corrupt
    Assert-Case (Fails {Restore-BoostState}) 'damaged snapshot data cannot replace sound views even if the embedded JSON is valid'
    Reset-Folder 'restore-point'
    Initialize-Backup
    $script:regValue=@{Kind='DWord';Value=24}
    $script:enabled=$false
    $script:sawPending=$false
    Assert-Case ((New-P3RestorePoint) -and $script:sawPending -and -not $script:enabled -and $script:regValue.Value -eq 24 -and -not (Read-BoostState).PendingRestorePoint) 'frequency is journalled before mutation and protection is left alone'
    $State.PendingRestorePoint=@{Schema=1;Existed=$true;Original=@{Kind='DWord';Value=24}}
    Save-State
    $script:regValue=@{Kind='DWord';Value=0}
    Reset-Memory
    Resume-BoostRestorePoint (Read-BoostState)
    Assert-Case ($script:regValue.Value -eq 24 -and -not (Read-BoostState).PendingRestorePoint) 'restart restores a pending frequency and commits completion'
    $st=Read-BoostState
    $st.PendingRestorePoint=@{Schema=1;Existed=$false;Original=$null}
    Save-StateObj $st
    $script:regValue=@{Kind='DWord';Value=0}
    Resume-BoostRestorePoint (Read-BoostState)
    Assert-Case ($null -eq $script:regValue) 'an originally absent frequency is removed'
    $st=Read-BoostState
    $st.PendingRestorePoint=@{Schema=1;Existed=$true;Original=@{Kind='DWord';Value=24}}
    Save-StateObj $st
    $script:regValue=@{Kind='DWord';Value=47}
    Resume-BoostRestorePoint (Read-BoostState)
    Assert-Case ($script:regValue.Value -eq 47) 'a subsequent external frequency is preserved'

    Reset-Folder 'graphics'
    $DrsDir=Join-Path $P3Root 'active'
    $DrsBackup=Join-Path $P3Root 'original'
    [void][IO.Directory]::CreateDirectory($DrsDir)
    [void][IO.Directory]::CreateDirectory($DrsBackup)
    foreach ($file in @('a.bin','b.bin')) {
        [IO.File]::WriteAllText((Join-Path $DrsDir $file),'current-'+$file)
        [IO.File]::WriteAllText((Join-Path $DrsBackup $file),'original-'+$file)
    }
    $script:svc=@{Status='Running'}
    $script:cim=@{Name='NVIDIA';DriverVersion='1.0'}
    $script:deny=$false
    $script:starts=0; $script:stops=0
    $install=(Get-Command Install-NvidiaDbFile).ScriptBlock
    $script:installs=0
    & {
        function Install-NvidiaDbFile($entry) {
            $script:installs++
            if ($script:installs -eq 2) {throw 'second target unavailable'}
            & $install $entry
        }
        Undo-Nvidia @{NvDrs=$true;NvDriver='1.0'}
    }
    Assert-Case ($script:installs -eq 2 -and $script:events -match '^ERR' -and [IO.File]::ReadAllText((Join-Path $DrsDir 'a.bin')) -eq 'current-a.bin' -and [IO.File]::ReadAllText((Join-Path $DrsDir 'b.bin')) -eq 'current-b.bin') 'failed second NVIDIA replacement restores the first file'
    Assert-Case ($script:starts -eq 1 -and $script:stops -eq 1 -and $script:svc.Status -eq 'Running') 'running NVIDIA service is restarted after a failed transaction'
    $script:svc.Status='Stopped'
    Undo-Nvidia @{NvDrs=$true;NvDriver='1.0'}
    Assert-Case ($script:starts -eq 1 -and $script:stops -eq 1 -and $script:svc.Status -eq 'Stopped' -and [IO.File]::ReadAllText((Join-Path $DrsDir 'b.bin')) -eq 'original-b.bin') 'stopped NVIDIA service remains stopped after a successful retry'
    Assert-Case (@(Get-ChildItem $DrsDir -Directory -Force).Count -eq 0) 'successful recovery leaves no NVIDIA staging directories'

    Reset-Folder 'services'
    Initialize-Backup
    $script:task=@{State='Ready'}
    $script:cim=@{InstanceName='USB\test';Enable=$true}
    $script:deny=$true
    Assert-Case (Fails {Disable-DevicePowerOff @('USB\')}) 'device access denial reaches the setup failure handler'
    Assert-Case (Fails {Invoke-TaskTweaks @{} @{} @{}}) 'task access denial reaches the setup failure handler'
    $script:deny=$false
    Assert-Case (Fails {Disable-DevicePowerOff @('USB\')}) 'device write is checked by a second read'
    $script:svc=@{Name='ProcessGovernor';Status='Running'}
    $script:regValue=@{Kind='DWord';Value=2}
    $script:deny=$true
    Assert-Case (Fails {Stop-Lasso}) 'failure to stop Process Lasso propagates to setup'
    Assert-Case ((Read-BoostState).LassoServices[0].WasRunning -and (Read-BoostState).LassoServices[0].Start -eq 2) 'service start type and original running state survive failure'
    $script:deny=$false
    $script:svc.Status='Stopped'; $script:regValue.Value=2
    Undo-LassoServices (Read-BoostState)
    Assert-Case ($script:svc.Status -eq 'Running') 'rollback restarts a previously running governor after startup restoration'
    $preview=Show-BoostPlan @(@{Id='programs'}) @{Progs=@(1)} 6>&1 | Out-String
    Assert-Case ($preview -match 'Process Lasso') 'plan discloses interference with an existing Process Lasso installation'

    $balanced='381b4222-f694-41f0-9685-ff5bb260df2e'
    $owned=[guid]::NewGuid().ToString()
    $script:active=$owned
    $script:schemes=@($owned,$balanced)
    $script:powerCode=5; $script:powerWrites=0; $script:events=@()
    $savedPower=@{OldScheme=[guid]::NewGuid().ToString();NewScheme=$owned}
    Undo-Power $savedPower
    Assert-Case ($script:events -match '^ERR' -and $script:powerWrites -eq 0) 'powercfg list error cannot trigger a fallback or deletion'
    $script:powerCode=0; $script:events=@()
    Undo-Power $savedPower
    Assert-Case ($script:active -eq $balanced -and $script:events -match ('^INFO.*'+$balanced)) 'missing old plan identifies the actual balanced fallback'
    $LogPath=Join-Path $P3Root 'absent\one.log'
    $LogCopy=Join-Path $P3Root 'absent\two.log'
    $script:LogStatus=@{}
    Write-LogFile 'test'
    $output=Show-BoostLog 6>&1 | Out-String -Width 2048
    Assert-Case ($output -and $output -notmatch 'one.log|two.log') 'unwritable log paths are not advertised'
    $LogCopy=Join-Path $P3Root 'saved.log'
    Write-LogFile 'test'
    Assert-Case ((Show-BoostLog 6>&1 | Out-String -Width 2048) -match 'saved.log') 'usable fallback log is shown'
    Assert-Case ((Get-FailedStep @{Results=@(@{Status='Failed';Title='tasks'})}) -eq 'tasks') 'failed result remains visible after active step was cleared'

    & {
        function Get-CleanupRoots {return $P3Root}
        function Test-CleanupDirectory {return $true}
        function Remove-Item {throw 'locked file'}
        $sample=Join-Path $P3Root 'locked.tmp'
        [IO.File]::WriteAllText($sample,'fixture')
        $item=Get-Item -LiteralPath $sample
        $files=@(@{Path=$sample;Bytes=$item.Length;Created=$item.CreationTimeUtc;Modified=$item.LastWriteTimeUtc},@{Path=$sample;Bytes=1})
        $script:events=@()
        Invoke-Cleanup @(@{Root=$P3Root;Files=$files;Cutoff=[datetime]::UtcNow.AddDays(1)})
        Assert-Case ($script:events -match '^SKIP.* 1\..* 1\.' -and [IO.File]::Exists($sample)) 'changed and locked files get separate counters without a success claim'
    }
    Write-Host ('SUCCESS: '+$script:checks+' recovery transaction checks')
} finally {
    Exit-BoostLock
    if ([IO.Path]::GetDirectoryName($work).TrimEnd('\') -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($work) -match '^boost-tx-[a-f0-9]{32}$') {
        [IO.Directory]::Delete($work,$true)
    }
}
