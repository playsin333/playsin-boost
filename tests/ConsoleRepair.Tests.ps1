# Run the console coordinator and individual operations with all Windows I/O replaced.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$raw = [IO.File]::ReadAllText((Join-Path $root 'PLAYSIN BOOST 3.0.bat'))
function Parse-Source([string]$Source) {
    $errs=$null
    $tree=[Management.Automation.Language.Parser]::ParseInput($Source,[ref]$null,[ref]$errs)
    if ($errs.Count) { throw $errs[0] }
    $tree.EndBlock.Statements
}
$functions = @('Test-RemovalAllUsers','Get-NvSettings','Test-NvSet','ConvertFrom-NvState','Test-RyzenX3d',
    'Get-Flags','Get-BoostPlan','Ask-Profile','Get-Answers','Set-SchemeAc','Invoke-MemoryTweaks','Add-StateList',
    'Remove-JunkApp','Invoke-NetTweaks','Invoke-StartupTweaks','Select-Startup','Get-StartupDescription',
    'Test-ProtectedStartup','Undo-Bcd','Test-BcdEqual','Convert-BcdWord','Undo-Misc')
$chunks = @(Parse-Source $raw)
foreach ($node in $chunks) {
    if ($node -is [Management.Automation.Language.AssignmentStatementAst] -and
        $node.Left.Extent.Text -in @('$CommonCode','$NestedCode','$RollbackBody','$NvCode','$CheckBody')) {
        $chunks += @(Parse-Source $node.Right.Expression.Value | Where-Object {
            $_ -is [Management.Automation.Language.FunctionDefinitionAst] -and
            ($node.Left.Extent.Text -eq '$CheckBody' -or $functions -contains $_.Name)
        })
    }
}
foreach ($node in $chunks) {
    if ($node -is [Management.Automation.Language.FunctionDefinitionAst] -and
        ($functions -contains $node.Name -or $node.Name -in @('Check-Registry','Check-Apps','Check-Nvidia','Check-Tasks',
        'Check-Power','Show-DriftReport','Get-AppRepairPlan','Get-TrackedPowerSettings','Add-Check','Get-FailWhy'))) {
        . ([scriptblock]::Create($node.Extent.Text))
    }
}
$checkMain = @($chunks | Where-Object {$_ -is [Management.Automation.Language.FunctionDefinitionAst] -and $_.Name -eq 'Main' -and $_.Extent.Text.Contains('Show-DriftReport')})
if ($checkMain.Count -ne 1) { throw 'Expected a single self-check dispatcher.' }
. ([scriptblock]::Create(($checkMain[0].Extent.Text -replace '^function Main','function Invoke-CheckFixture')))
$checks = 0
function Verify-Console($condition, [string]$label) {
    if (-not $condition) { throw ('FAIL: ' + $label) }
    $script:checks++
    Write-Host ('PASS: ' + $label)
}
function Reset-Fixture {
    $script:Chk=@{Total=0;Fixed=0;Boot=0;Kept=0;Failed=@()}
    $script:Count=@{OK=0;ERR=0;SKIP=0;INFO=0}
    $script:State=@{OperationId='reviewed';Revision=1;RemovalScopeVersion=1}
    $script:mock=@{writes=@();log=@();scheme='other';minimum=5;driver='v1';cpu='AMD Ryzen 7 9800X3D';tasks='Ready';packages=@()}
}
function Section {}
function Log($kind,$line) { $Count[$kind]++; $mock.log+=$line }
function Test-Admin { $true }
function Set-NoQuickEdit {}
function Show-Head {}
function Wait-Key {}
function Enter-BoostLock {}
function Exit-BoostLock {}
function Save-StateObj {}
function Set-StateProp {}
function Read-BoostState { $State }
function Read-RegistryBackup { [pscustomobject]@{Items=@()} }
function Read-Json { Read-RegistryBackup }
function Ask-Multi { $mock.pick }
function Ask { $true }
function Read-Line { 'УДАЛИТЬ' }
function Save-State { if ($mock.diskFull) {throw 'fixture: disk unavailable'} }
function Add-BoostHistory($Category,$Title,$Detail,$Game,$Outcome) { $mock.history=$Outcome }
function Test-Path { $true }
function Get-RegValue($path,$name) {
    if ($name -eq 'ProcessorNameString') { return @{Value=$mock.cpu} }
    if ($name -eq 'PagingFiles') { return @{Value=@('D:\pagefile.sys 2048 2048')} }
}
function Test-RegItem { $false }
function Set-RegItemNew { $mock.writes+='registry' }
function Apply-Reg { $mock.writes+='registry' }
function Get-PhysicalNics { @{Desc='Wi-Fi';Wifi=$true} }
function Disable-StartupItem($item) { $mock.writes+=$item.Name }
function Get-CimInstance { @{Name='Test NVIDIA'; DriverVersion=$mock.driver} }
function Test-NvidiaBackupFiles { -not $mock.corrupt }
function Export-NvCustom { if (-not $mock.unreadable) { 'fixture' } }
function Get-NvBase { @{'274197361'='1'} }
function Remove-Item { if ($args -notcontains 'fixture') {throw 'unexpected file'} }
function Write-NvNip {}
function Import-NvNip { $mock.writes+='driver' }
function Get-MMAgent { @{MemoryCompression=$true} }
function Disable-MMAgent { $mock.writes+='compression';throw 'fixture: denied' }
function Enable-MMAgent { throw 'unexpected' }
function Get-ScheduledTask { @{State=$mock.tasks} }
function Disable-ScheduledTask { $mock.writes+='task';if ($mock.denied) { throw 'fixture: denied' } }
function Get-AppPackages { $mock.packages }
function Get-AppxProvisionedPackage {}
function Remove-AppxPackage([string]$Package,[switch]$AllUsers) {
    $mock.writes+=($Package+'|'+[bool]$AllUsers)
    if ($mock.denied) { throw 'fixture: denied' }
    if ($mock.allowRemoval) { $mock.packages=@() }
}
function Remove-AppxProvisionedPackage { throw 'unexpected' }
function Get-MpPreference { @{ScanAvgCPULoadFactor=25;EnableLowCpuPriority=$false} }
function Add-MpPreference { throw 'unexpected' }
function Remove-MpPreference { throw 'unexpected' }
function Set-MpPreference { $mock.writes+='defender' }
function Undo-MemoryCompression {}
function Test-SchemeExists { $true }
function Get-ActiveScheme { $mock.scheme }
function Get-PowerAcAny { $mock.minimum }
function Invoke-Native($exe,$params) {
    $mock.writes+=($params -join ' ')
    if ($params[0] -eq '/setactive') { $mock.scheme=$params[1] }
    if ($params[0] -eq '/setacvalueindex') { $mock.minimum=[int]$params[4] }
    @{Code=0}
}
$Auto=$false; $NvDir='mock'; $DrsDir='mock'
Reset-Fixture
$settings=@('MSISupported','HwSchMode') | ForEach-Object { @{Path='mock';Name=$_;Note='device';NewKind='DWord';Fix=$true} }
Check-Registry @{Items=$settings}
Verify-Console (!$mock.writes.Count -and $Chk.Kept -eq 2) 'registry repair never recreates missing MSI or HAGS values'
Reset-Fixture
$legacy=@('GPU Priority','SFIO Priority') | ForEach-Object { @{Path='HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games';Name=$_;Note='legacy MMCSS';NewKind='DWord';Fix=$true} }
Check-Registry @{Items=$legacy}
Verify-Console (!$mock.writes.Count -and $Chk.Kept -eq 2) 'repair never recreates retired MMCSS values from an old backup'
Reset-Fixture
$nv=Get-NvSettings $false $false
$res=Test-NvSet 'mock' $nv
Verify-Console (!$res.Checked -and $res.Unknown.Count -eq 8) 'one exported value cannot confirm a nine-setting NVIDIA profile'
foreach ($fault in @('unreadable','corrupt','changed')) {
    Reset-Fixture
    $mock[$fault]=$true
    if ($fault -eq 'changed') { $mock.driver='v2' }
    Check-Nvidia @{NvSet=@('274197361|0|Power management mode'); NvDrs=$true; NvDriver='v1'}
    Verify-Console (!$mock.writes.Count -and $Chk.Failed.Count -eq 1) ('NVIDIA import blocked for '+$fault)
}
Reset-Fixture
$coreKey='0cc5b647-c1df-4637-891a-dec35c318583'
$minKey='893dee8e-2bef-41e0-89c6-b55d0929964c'
$State.NewScheme='old'
$State.PowerSet=@("old|CPU|$coreKey|100")
Check-Power $State
Verify-Console (!$mock.writes.Count -and $Chk.Failed.Count -eq 1) 'X3D refuses old power scheme before activation'
Reset-Fixture
$State.NewScheme='new';$State.X3dDailyScheme='new'
$State.PowerSet=@("old|CPU|$coreKey|100","new|CPU|$minKey|5")
Check-Power $State
Verify-Console ($mock.scheme -eq 'new' -and $mock.writes.Count -eq 1 -and $Chk.Failed.Count -eq 0) 'X3D accepts a verified daily scheme and ignores obsolete plans'
Reset-Fixture
$State.NewScheme='same'; $mock.cpu='fixture Intel'
foreach ($goal in @(100,5,100)) { $null=Set-SchemeAc 'same' @(,@('CPU',$minKey,$goal)) }
Check-Power $State
Verify-Console ($State.PowerSet.Count -eq 1 -and $mock.minimum -eq 100) 'setting changes 100 -> 5 -> 100 retain the most recent target'
$State.PowerSet+="same|CPU|$minKey|5";$mock.writes=@()
Check-Power $State
Verify-Console (!$mock.writes.Count -and $Chk.Failed.Count) 'ambiguous legacy AC history is never replayed'
Reset-Fixture
$State.Tasks=@('\|test');$mock.pick=2;$mock.denied=$true
$code=Invoke-CheckFixture
Verify-Console ($code -eq 1 -and $mock.history -eq 'error' -and $Chk.Failed.Count) 'denied task repair returns failure and records it'
Reset-Fixture
Check-Tasks @{Tasks=@('\|test')}
Verify-Console (!$Chk.Fixed -and $Chk.Failed.Count -eq 1) 'unchanged Ready task cannot be reported repaired'
Reset-Fixture
Show-DriftReport @{NewScheme='other';PowerSet=@("other|CPU|$minKey|100");DefenderSet=$true} @{Items=@()}
Verify-Console ($mock.log[-1] -match 'Совпало 2, расхождений 2, не проверено 0') 'report counts AC and Defender low priority drift'
foreach ($diskFull in @($false,$true)) {
    Reset-Fixture
    $mock.diskFull=$diskFull
    Invoke-MemoryTweaks @{} 'Strong' @{} @{MemoryCompression='Off'}
    Verify-Console ($Count.ERR -eq 1 -and $mock.writes -notcontains 'registry') ('compression failure stops before paging file, save failure='+$diskFull)
    if ($diskFull) { Verify-Console (!$mock.writes.Count -and !$State.Mmc -and !$State.ContainsKey('MemoryCompressionOriginal')) 'failed save leaves memory state unchanged' }
}
Reset-Fixture
Invoke-NetTweaks @{} @{}
Verify-Console (!$mock.writes.Count) 'Wi-Fi only does not authorize global network or update policies'
$od=@{Name='OneDrive';Title='OneDrive';Command='OneDrive.exe'}
$mock.pick=1
Verify-Console (@(Select-Startup @($od) $true).Count -eq 0) 'redirected folders exclude OneDrive from startup choices'
Invoke-StartupTweaks @{} @{Startup=@($od);RestrictBackground=$false} @{OneDrive=@{Block='redirected'}}
Verify-Console (!$mock.writes.Count) 'protected OneDrive entry remains enabled'
function Get-SuggestedStartup {throw 'absent choices must not trigger old automatic lists'}
Invoke-StartupTweaks @{} @{} @{}
Verify-Console (!$mock.writes.Count) 'missing startup answers never fall back to automatic disabling'
Reset-Fixture
$mock.packages=@([pscustomobject]@{PackageFullName='Mock.pkg'})
$mock.denied=$true
$pkg=@{Name='Mock';Title='Example';AllUsers=$true}
$ok=Remove-JunkApp $pkg
Verify-Console (!$ok -and !$State.RemovedApps -and !$State.RemovedPkgs -and $State.PendingAppRemovals.Count) 'failed app removal only records an unconfirmed intent'
$mock.denied=$false;$mock.allowRemoval=$true
$ok=Remove-JunkApp $pkg
Verify-Console ($ok -and !$State.PendingAppRemovals.Count -and $State.RemovedAllUsersPkgs -contains 'Mock') 'confirmed app removal records scope and clears intent'
$mock.packages=@([pscustomobject]@{PackageFullName='Mock.pkg'})
$mock.allowRemoval=$false;$mock.pick=9
$code=Invoke-CheckFixture
Verify-Console ($code -eq 1 -and $Chk.Failed.Count -eq 1 -and !$Chk.Fixed -and $mock.writes[-1] -eq 'Mock.pkg|True') 'still-present Appx is not counted as repaired'
foreach ($change in @('state','package')) {
    Reset-Fixture
    $mock.packages=@([pscustomobject]@{PackageFullName='Mock.pkg'})
    $State.RemovedPkgs=@('Mock');$mock.pick=9
    & {
        function Ask {
            if ($change -eq 'state') { $State.OperationId='later' }
            else { $mock.packages=@([pscustomobject]@{PackageFullName='Mock.new'}) }
            $true
        }
        $caught=$false
        try { $null=Invoke-CheckFixture } catch { $caught=$_.Exception.Message -match 'изменил' }
        Verify-Console ($caught -and !$mock.writes.Count) ('change after confirmation blocks repair: '+$change)
    }
}
Reset-Fixture
function Suspend-BitLockerOnce { $mock.writes+='pause';$true }
function Get-BcdValue { 'No' }
function Set-BcdItem { $mock.writes+='boot'; $true }
Undo-Bcd @{Bcd=[pscustomobject]@{disabledynamictick=@{Old='No';New='Yes'}}}
Verify-Console (!$mock.writes.Count) 'already restored boot settings require neither a write nor a protection suspension'
Undo-Misc @{DefenderOld=@{ScanAvgCPULoadFactor=50;EnableLowCpuPriority=$false};DefenderSet=$true}
Verify-Console ($mock.writes -contains 'defender' -and !$Count.OK -and $Count.ERR -eq 1) 'unconfirmed Defender workload restoration remains retryable'
Reset-Fixture
function Show-Profile {}
function Ask-Opt { $mock.questions++;if ($mock.questions -eq 1) {return 2};return 1 }
$hw=@{WeakGpu=@{Weak=$true};WeakCpu=@{Weak=$false};WeakRam=$false}
$answer=Ask-Profile $hw 'Weak'
Verify-Console ($answer.Manual -and $answer.Flags.System) 'explicit choice of the same adaptive profile is honored'
$plan=@(Get-BoostPlan $hw 'Keep' $answer.Flags | Where-Object { $_.Pre })
Verify-Console ($plan.Id -contains 'appearance' -and $plan.Id -contains 'browser-memory') 'recommended plan uses explicit adaptation flags'
function Select-FrameLimit { return $null }
function Get-GameDownloadPolicy { return $null }
$answer=Get-Answers $hw 'Strong' @{} @{OneDrive=@{}} 'Rec' @('system')
Verify-Console $answer.LegacySystem 'editing a normal preset offers explicit consent for the legacy system block'
Write-Host ('SUCCESS: '+$checks+' isolated console checks.')
