# Windows writes, hardware, driver imports, and process control are replaced by fixtures.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$work = Join-Path ([IO.Path]::GetTempPath()) ('boost31-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
$saved = @($env:P3_NOMAIN,$env:P3_SELF,$env:SystemDrive,$env:ProgramData,$env:TEMP)
$script:checks = 0
function Verify($ok,[string]$message) {
    if (-not $ok) { throw ('FAIL: ' + $message) }
    $script:checks++
    Write-Host ('PASS: ' + $message)
}
function Must-Reject([scriptblock]$action,[string]$message) {
    $caught = $false
    try { [void](& $action) } catch { $caught=$true }
    Verify $caught $message
}
function Import-Body($body,$names) {
    $tokens=$null; $errors=$null
    $tree=[Management.Automation.Language.Parser]::ParseInput($body,[ref]$tokens,[ref]$errors)
    if ($errors.Count) { throw $errors[0] }
    foreach ($fn in $tree.FindAll({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst]},$false)) {
        if ($names -contains $fn.Name) { . ([scriptblock]::Create(($fn.Extent.Text -replace '^function ', 'function script:'))) }
    }
}
try {
    $env:P3_NOMAIN='1'
    $env:P3_SELF=Join-Path $root 'PLAYSIN BOOST 3.0.bat'
    $env:SystemDrive=$work; $env:ProgramData=$work
    $raw=[IO.File]::ReadAllText($env:P3_SELF,[Text.Encoding]::UTF8)
    . ([scriptblock]::Create($raw.Replace("[Environment]::GetFolderPath('Desktop')",'$work')))
    $LogPath=$null; $LogCopy=$null
    $script:events=@()
    function Log($kind,$message) { $script:events+=($kind+' '+$message) }
    function Section {}
    function Start-Process { throw 'Real process launch is forbidden' }
    function Invoke-Native { throw 'Native calls are forbidden' }
    function Get-RegValue { return $null }
    function Get-GameDownloadPolicy { return $null }
    function Clear-Keys {}
    function Read-Host { throw 'no console' }
    Must-Reject { Ask-Opt 'Menu' '' @('Run','Exit') 1 } 'a closed or non-interactive console never accepts a default'
    & {
        # Emulate an attached terminal even under headless CI.
        $read = (Get-Command Read-Line).ScriptBlock.ToString().Replace('[Console]::IsInputRedirected','$false')
        function Read-Host { throw 'input failure' }
        Must-Reject { & ([scriptblock]::Create($read)) } 'an interactive read exception stops the prompt'
        function Read-Host { return $null }
        Must-Reject { & ([scriptblock]::Create($read)) } 'EOF and Enter are different inputs'
        function Read-Host { return '' }
        Verify ((& ([scriptblock]::Create($read))) -ceq '') 'explicit Enter is preserved'
    }
    Verify ($raw.Contains("'Начать', 'Изменить выбор и ответить заново', 'Отмена') 3") -and $RollbackBody.Contains("'Откатить' 'Отмена' 2") -and $RollbackBody.Contains("'Перезагрузить сейчас' 'Позже' 2")) 'setup, rollback and restart all default to cancellation'
    foreach ($pair in @(@('i7-1165G7',11),@('i5-1240P',12),@('i5-12400',12),@('i7-9700K',9),@('i5-2500K',2),@('i7-19000',0),@('Ultra 7 155H',0))) {
        Verify ((Get-IntelGen ('Intel Core '+$pair[0])) -eq $pair[1]) ('generation for ' + $pair[0])
    }
    foreach ($preset in @('Keep','Light','Gaming','Max')) {
        $chosen=@(Get-BoostPlan @{IsNvidia=$true; IsAmdGpu=$true} $preset | Where-Object { $_.Pre })
        Verify ($chosen.Id -notcontains 'security' -and $chosen.Id -notcontains 'cleanup' -and $chosen.Id -notcontains 'timer') ($preset+' skips security, boot timers and cleanup by default')
    }
    & {
        function Ask-Vbs($sys,$ctx,$a) { $a.UsesVbs=$false }
        function Select-FrameLimit { return $null }
        function Ask-Opt($q,$h,$o,$def) { return $def }
        foreach ($mode in @('Rec','Max','Manual')) {
            $a=Get-Answers @{} Strong @{} @{IntelGen=7; Vbs=@{Running=$true}; OneDrive=@{}; Closable=@()} $mode @('security')
            Verify (-not $a.VbsOff -and -not $a.Spectre) ($mode+' retains protections when security was manually added and defaults accepted')
        }
    }

    $stamp='2026-11-27T15:00:00Z'
    $valid=@{Product='BOOST';Version='3.0.18';Created=$stamp;Runs=@($stamp);RolledBack=$false;OldScheme='original';DefExcl=@('X:\Games')}
    [void][IO.Directory]::CreateDirectory($P3Root)
    Verify ($null -eq (Read-BoostState)) 'a fresh installation has no previous state'
    Write-JsonAtomic $RegFile @{Items=@()}
    Write-JsonAtomic ($StateFile+'.bak') $valid
    $backup=[IO.File]::ReadAllText($StateFile+'.bak')
    Must-Reject { Read-BoostState } 'missing state with a surviving backup is not a new installation'
    foreach ($bad in @('', '{}', 'null', '{broken', '[]', '{"Product":"BOOST"}', $backup.Replace('3.0.18','4.0.0'), $backup.Replace('BOOST','Unknown'))) {
        [IO.File]::WriteAllText($StateFile,$bad)
        Must-Reject { Initialize-Backup } 'invalid or incompatible state aborts backup initialization'
        Verify ([IO.File]::ReadAllText($StateFile) -ceq $bad -and [IO.File]::ReadAllText($StateFile+'.bak') -ceq $backup) 'failure preserves both state files'
    }
    & {
        function Ask {return $true}
        Must-Reject { Restore-BoostState } 'recovery does not downgrade a different product'
        [IO.File]::WriteAllText($StateFile,'{}')
        function Ask {return $false}
        Verify ($null -eq (Restore-BoostState) -and [IO.File]::ReadAllText($StateFile) -ceq '{}') 'declining recovery preserves damaged state'
        function Ask {return $true}
        $restored=Restore-BoostState
        $damaged=@(Get-ChildItem -LiteralPath $P3Root -Filter 'state.json.damaged-*')
        Verify ($restored.OldScheme -eq 'original' -and $restored.DefExcl[0] -eq 'X:\Games' -and $damaged.Count -eq 1 -and [IO.File]::ReadAllText($damaged[0].FullName) -ceq '{}' -and [IO.File]::ReadAllText($StateFile+'.bak') -ceq $backup) 'confirmed recovery validates the copy and keeps both originals'
    }
    Initialize-Backup
    Verify ((Read-BoostState).OldScheme -eq 'original' -and (Read-BoostState).Runs.Count -eq 2) 'legacy state survives reapplying setup'
    $script:State=@{}
    $RegBackup=New-Object Collections.ArrayList; $RegIndex=@{}
    [IO.File]::WriteAllText($StateFile,'{}')
    Import-Body $RollbackBody @('Main','Undo-Misc')
    & {
        function Test-Admin { return $true }
        function Show-Head {}
        function Set-NoQuickEdit {}
        $script:prompts=0
        function Ask { $script:prompts++; return $false }
        function Wait-Key {}
        Must-Reject { Main } 'rollback rejects a damaged state'
        Verify ($script:prompts -eq 0) 'rollback aborts before confirmation when state is invalid'
    }
    [IO.File]::WriteAllText($StateFile,$backup)

    Import-Body $CheckBody @('Show-DriftReport','Check-Nvidia')
    & {
        function Get-RtssFrameLimit { throw 'RTSS unavailable' }
        function Test-RegItem($entry) { if ($entry.Name -eq 'error') { throw 'unreadable' }; return $entry.Name -eq 'ok' }
        $items=@('ok','drift','error') | ForEach-Object { @{Path='HKCU\Test';Name=$_;NewKind='DWord';NewValue=1} }
        Show-DriftReport @{RtssFrameLimit=@{Directory='X:\RTSS';New=144}} @{Items=@($items)}
        Verify ($script:events[-1] -match 'Совпало 1, расхождений 1, не проверено 2') 'drift report counts unreadable, matching, and different values separately'
    }

    & {
        $State=@{DefExcl=@();DefenderOld=@{ScanAvgCPULoadFactor=50;EnableLowCpuPriority=$false}}
        $script:exclusions=@('X:\Existing'); $script:added=0
        function Get-MpPreference { return @{ScanAvgCPULoadFactor=25; EnableLowCpuPriority=$true; ExclusionPath=$script:exclusions} }
        function Set-MpPreference {}
        function Add-MpPreference($ExclusionPath) {
            $script:added++
            if ($script:journal -ne $ExclusionPath) { throw 'unrecorded exclusion' }
            $script:exclusions+=$ExclusionPath
        }
        function Save-State { if ($State.PendingDefExcl) { throw 'disk unavailable' } }
        $answers=@{DefExcl=@('X:\Existing','X:\Games')}
        Invoke-DefenderTweaks @{} $answers @{}
        Verify ($script:added -eq 0 -and -not $State.PendingDefExcl -and $script:events[-1] -match '^ERR') 'a failed exclusion journal prevents the write and is reported'
        function Save-State { $script:journal=$State.PendingDefExcl }
        Invoke-DefenderTweaks @{} $answers @{}
        Verify ($script:added -eq 1 -and $State.DefExcl.Count -eq 1 -and $State.DefExcl[0] -eq 'X:\Games' -and -not $State.PendingDefExcl) 'new exclusions are journaled before adding and verified afterwards'
        function Remove-MpPreference($ExclusionPath) { $script:exclusions=@($script:exclusions | Where-Object { $ExclusionPath -notcontains $_ }) }
        function Undo-MemoryCompression {}
        Undo-Misc @{PendingDefExcl='X:\Games'}
        Verify ($script:exclusions.Count -eq 1 -and $script:exclusions[0] -eq 'X:\Existing') 'an interrupted exclusion is removed without touching prior choices'
    }
    & {
        $State=@{}; $script:hz=60; $script:id='monitor-A'
        function Get-RefreshRate { return @{Current=$script:hz; Max=144; W=1920; H=1080; DisplayId=$script:id} }
        function Set-RefreshRate($hz) { $script:hz=$hz; return $true }
        function Save-State { throw 'disk full' }
        function Undo-MemoryCompression {}
        Invoke-MouseMonitor @{Refresh=(Get-RefreshRate)} @{Monitor=$true}
        Verify ($script:hz -eq 60 -and -not $State.Monitor -and $script:events[-1] -match '^ERR') 'unable to back up display leaves it unchanged'
        $State=@{}
        function Save-State {}
        Invoke-MouseMonitor @{Refresh=(Get-RefreshRate)} @{Monitor=$true}
        $script:hz=120
        Invoke-MouseMonitor @{Refresh=(Get-RefreshRate)} @{Monitor=$true}
        Verify ($script:hz -eq 144 -and $State.Monitor.Old -eq 60) 'second setup retains the first display baseline'
        $script:id='monitor-B'
        Undo-Misc $State
        Verify ($script:hz -eq 144 -and $script:events[-1] -match '^ERR') 'rollback refuses to modify a different display'
        $script:id='monitor-A'
        Undo-Misc $State
        Verify ($script:hz -eq 60) 'the original display returns to 60 Hz'
    }
    & {
        $NvDir=Join-Path $work 'nv'
        $DrsDir=$work; $NpiSrc=Join-Path $work 'fixture'
        [void][IO.Directory]::CreateDirectory($NpiSrc)
        [IO.File]::WriteAllText((Join-Path $NpiSrc 'nvidiaProfileInspector.exe'),'fixture')
        $State=@{NvDrs=$true; NvDriver='fixture'}
        function Test-NvidiaBackupFiles { return $true }
        function Get-CimInstance { return @{Name='NVIDIA fixture';DriverVersion='fixture'} }
        function Save-State {}
        function Save-NvidiaBackup {}
        function Import-NvAndCheck($npi,$nip,$set) { $script:delta=Get-NvBase $nip; return @{Checked=$true;Bad=@()} }
        $gpu=@{IsNvidia=$true; Main=@{DriverVer='fixture'}}
        [void](Invoke-Nvidia $gpu @{Video=$false} @{ChangeQuality=$false; NvUltra=$false})
        Invoke-FrameLimit $gpu @{Value=144;Backend='Nvidia'}
        $full=Join-Path $NvDir ($BR.Tag+' BOOST.nip')
        Verify ($script:delta.Count -eq 1 -and $State.NvSet.Count -eq 5 -and (Get-NvBase $full).Count -eq 5) 'NVIDIA applies just the FPS limiter and saves five settings for recovery'
        [IO.File]::WriteAllText($full,'obsolete')
        $script:profile=@{}
        function Add-Check($kind) { $script:result=$kind }
        function Test-NvSet {
            if ($script:profile.Count -eq 5) { return @{Checked=$true;Bad=@()} }
            return @{Checked=$true;Bad=@('limiter')}
        }
        function Import-NvNip($npi,$nip) { $script:profile=Get-NvBase $nip }
        Check-Nvidia $State
        Verify ($script:profile.Count -eq 5 -and $script:result -eq 'fixed') 'manual repair rebuilds a stale NVIDIA profile from state'
    }
    & {
        $testRoot=Join-Path $work 'Temp'
        [void][IO.Directory]::CreateDirectory($testRoot)
        $env:TEMP='X:\Work'
        function Get-Service { throw 'offline' }
        Verify (@(Get-CleanupRoots) -notcontains $env:TEMP) 'a nonstandard TEMP is not accepted as a cleanup root'
        Verify (-not (Test-CleanupDirectory ([IO.Path]::GetPathRoot($work)))) 'drive roots are not cleanup candidates'
        function Get-CleanupRoots {return $testRoot}
        $old=Join-Path $testRoot 'old.tmp'
        $fresh=Join-Path $testRoot 'new.docx'
        $changed=Join-Path $testRoot 'changed.tmp'
        foreach ($file in @($old,$changed,$fresh)) {
            [IO.File]::WriteAllText($file,'test')
            if ($file -ne $fresh) {
                [IO.File]::SetCreationTimeUtc($file,[datetime]::UtcNow.AddDays(-12))
                [IO.File]::SetLastWriteTimeUtc($file,[datetime]::UtcNow.AddDays(-12))
            }
        }
        $preview=@(Get-CleanupPreview)
        Verify ($preview.Count -eq 1 -and $preview[0].Files.Count -eq 2 -and $preview[0].Files.Path -notcontains $fresh) 'cleanup skips fresh files'
        function Read-Line {return ''}
        Verify (-not (Confirm-Cleanup $preview)) 'Enter cannot authorize cleanup'
        function Read-Line {return 'ОЧИСТИТЬ'}
        Verify (Confirm-Cleanup $preview) 'cleanup needs a separate explicit confirmation'
        [IO.File]::AppendAllText($changed,'changed')
        $script:removed=@()
        function Remove-Item ($LiteralPath,[switch]$Recurse) { if ($Recurse) { throw 'recursive deletion is forbidden' }; $script:removed+=$LiteralPath }
        Invoke-Cleanup $preview
        Verify ($script:removed.Count -eq 1 -and $script:removed[0] -eq $old) 'only a previewed, unchanged old file is submitted for deletion'
    }
    Write-Host ('SUCCESS: ' + $script:checks + ' safety checks, mocked system operations.')
} finally {
    $env:P3_NOMAIN=$saved[0]; $env:P3_SELF=$saved[1]; $env:SystemDrive=$saved[2]; $env:ProgramData=$saved[3]; $env:TEMP=$saved[4]
    if ($script:BoostLock) { Exit-BoostLock }
    if ([IO.Path]::GetDirectoryName($work).TrimEnd('\') -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($work) -match '^boost31-[a-f0-9]{32}$') {
        [IO.Directory]::Delete($work,$true)
    }
}
