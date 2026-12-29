# Integration scenarios run the real setup coordinator with Windows I/O replaced.
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$text=[IO.File]::ReadAllText((Join-Path $root 'PLAYSIN BOOST 3.0.bat'),[Text.Encoding]::UTF8)
$loadText=$text.Replace("[Environment]::GetFolderPath('Desktop')", '$work')
. ([scriptblock]::Create($loadText))
$script:ScenarioChecks=0
function Check($Condition,$Message) {
    if (-not $Condition) { throw ('FAIL: '+$Message) }
    $script:ScenarioChecks++;Write-Host ('PASS: '+$Message)
}
function Run-Scenario([bool]$RecoveryFailure,[bool]$ModuleFailure,[bool]$Cancel,[bool]$Empty,[bool]$WithFps=$false,[hashtable]$Options=@{}) {
    $script:Questions=@();$script:OneDriveReads=0
    $script:Trace=@();$script:SaveCount=0;$script:LockCount=0
    $script:Count=@{OK=0;SKIP=0;ERR=0;INFO=0}
    $script:State=@{}
    function Set-ConsoleLook {}
    function Test-Admin {return $true}
    function Test-SameUser {return $true}
    function Test-Unpacked {return $true}
    function Get-SystemInfo {return @{IsNvidia=$true;IsAmdGpu=$true;IsLaptop=$false;IsSSD=$true;RamGB=16;Cpu=$Options.Cpu;Name='Windows';Build=22631;Refresh=@{DisplayId='monitor';Current=60;Max=144}}}
    function Ask-Profile {return @{Prof='Strong';Flags=@{Video=$true;System=[bool]$Options.Limited};Manual=$false}}
    function Get-Context {return @{GameRoots=@();Closable=@();MonitorLow=$true}}
    function Test-Path($LiteralPath) { return ($LiteralPath -like '*nvidiaProfileInspector.exe' -and -not $Options.MissingInspector) }
    function Get-OneDriveInfo {$script:OneDriveReads++; return @{Block=$false}}
    function Get-StartupItems {return @()}
    function Select-Startup {return @()}
    function Ask-Services {return @(1,2,3,4,5,6,7,8)}
    function Ask-Vbs {}
    function Get-GameDownloadPolicy {return $null}
    function Select-GameProfiles {if (-not $Options.NoGames) {return @{Path='C:\Games\Demo.exe';HighPriority=$false;PreferGpu=$true}}}
    function Select-FrameLimit {if ($WithFps) {return @{Value=144;Backend='Nvidia'}}}
    function Ask($Question,$Hint,$Yes,$No,$Default) {
        $script:Questions+=$Question
        if ($Question -like 'Изменить предложенный*') {return [bool]$Options.Pick}
        if ($Question -like 'Изменить общий лимит*') {return (-not $Options.SkipFps)}
        if ($Question -like 'Применить для всей Windows*') {return [bool]$Options.ConfirmExtras}
        if ($Question -like 'Изменить планировщик*' -or $Question -like 'Менять качество*') {return [bool]$Options.ManualChanges}
        return ($Default -eq 1)
    }
    function Ask-Opt($Question,$Hint,$Items,$Default) {
        $script:Questions+=$Question
        if ($Question -eq 'Начинаем?') {if ($Cancel) {return 3};return 1}
        if ($Options.ManualChanges) {
            if ($Question -like 'Как настраивать питание*' -or $Question -like 'Режим низкой задержки*') {return 2}
            if ($Question -like 'Монитор работает*') {return 1}
        }
        return $Default
    }
    function Ask-Multi { return @($script:BoostCatalog | Where-Object { $Options.Pick -contains $_.Id } | ForEach-Object { $_.N }) }
    function Stop-Nothing($Message) {return 2}
    function Enter-BoostLock {$script:LockCount++}
    function Protect-BoostDirectory {}
    function Test-OldBackups {return 'fresh'}
    function Initialize-Backup {}
    function Save-State {$script:SaveCount++}
    function Install-Nested {return (-not $RecoveryFailure)}
    function Write-MeasureBefore {return @{}}
    function New-P3RestorePoint {return $true}
    function Write-HardwareLog {}
    function Write-LogFile {}
    function Log($Kind,$Message) {$script:Count[$Kind]++}
    function Invoke-SystemTweaks {$script:Trace+='system';if ($ModuleFailure) {Log 'ERR' 'simulated write rejected'}}
    function Invoke-Power {$script:Trace+='power'}
    function Invoke-FrameLimit {$script:Trace+='fps'}
    function Invoke-InterfaceTweaks {$script:Trace+='interface';if ($ModuleFailure) {Log 'ERR' 'simulated write rejected'}}
    function Invoke-AppearanceTweaks {$script:Trace+='appearance'}
    function Invoke-BrowserMemoryTweaks {$script:Trace+='browser-memory'}
    function Invoke-MemoryTweaks {$script:Trace+='memory'}
    function Invoke-KeyboardTweaks {$script:Trace+='keyboard'}
    function Invoke-BackgroundTweaks {$script:Trace+='privacy'}
    function Invoke-StartupTweaks {$script:Trace+='startup'}
    function Invoke-MouseMonitor {$script:Trace+='input'}
    function Invoke-GlobalTimerTweaks {$script:Trace+='global-timer'}
    function Invoke-TaskTweaks {$script:Trace+='tasks'}
    function Invoke-ServiceTweaks {$script:Trace+='services'}
    function Invoke-DefenderTweaks {$script:Trace+='defender'}
    function Invoke-GameProfiles {$script:Trace+='game-profiles'}
    function Invoke-Nvidia {$script:Trace+='nvidia';return 'ok'}
    function Apply-AmdProfile {$script:Trace+='amd'}
    function Invoke-VideoTweaks {$script:Trace+='video'}
    function Invoke-StorageTweaks {throw 'unselected storage'}
    function Invoke-GroupingTweaks {throw 'unselected grouping'}
    function Invoke-Apps {throw 'unselected applications'}
    function Invoke-Programs {throw 'unselected programs'}
    function Invoke-Timer {throw 'unselected boot timer'}
    function Add-BoostHistory {}
    function Invoke-NetTweaks {throw 'unselected module must never run'}
    function Invoke-SecurityTweaks {throw 'unselected module must never run'}
    function Invoke-Cleanup {throw 'unselected module must never run'}
    function Install-Tasks {$script:Trace+='infrastructure'}
    function Get-LagState {return @{}}
    function Show-BeforeAfter {}
    function Show-List {}
    function Get-ManualNotes {return @()}
    function Get-Hints {return @()}
    function Show-Final {}
    $P3Root=Join-Path $work ('setup-'+[guid]::NewGuid().ToString('N'))
    $LogPath=Join-Path $P3Root 'log.txt'
    $preset='Keep';if ($Options.Preset) {$preset=$Options.Preset}
    $mode='Rec';if ($preset -eq 'Max') {$mode='Max'};if ($Empty -or $Options.Manual) {$mode='Manual'}
    $thrown=$false;$result=$null
    try {$result=Invoke-Setup $mode $preset} catch {if (-not $RecoveryFailure) {throw};$thrown=$true}
    return @{Thrown=$thrown;Result=$result;Trace=@($script:Trace);Saves=$script:SaveCount;Locks=$script:LockCount;State=$script:State;Questions=$script:Questions;OneDriveReads=$script:OneDriveReads}
}
$r=Run-Scenario $true $false $false $false
Check ($r.Thrown -and $r.Trace.Count -eq 0) 'missing recovery script blocks every tuning module'
$r=Run-Scenario $false $true $false $false
Check (-not $r.Thrown -and ($r.Trace -join ',') -eq 'interface,infrastructure') 'failed module stops later tuning modules'
Check ($r.State.RunStatus -eq 'Failed' -and $r.State.Results[0].Status -eq 'Failed') 'partial failure is persisted without a success claim'
$r=Run-Scenario $false $false $true $false
Check ($r.Result -eq 2 -and $r.Locks -eq 0 -and $r.Saves -eq 0 -and $r.Trace.Count -eq 0) 'cancel at preview makes no backup or settings changes'
$r=Run-Scenario $false $false $false $true
Check ($r.Result -eq 2 -and $r.Locks -eq 0 -and $r.Saves -eq 0) 'empty manual plan never starts setup'
$r=Run-Scenario $false $false $false $false
Check (-not $r.Thrown -and ($r.Trace -join ',') -eq 'interface,privacy,infrastructure') 'coordinator runs exactly the selected preset blocks'
Check ($r.State.RunStatus -eq 'Completed' -and $r.State.Results.Count -eq 2) 'completed run contains all selected module results'
Check ($r.State.Plan.Count -eq 2 -and $r.State.Preset -eq 'Keep') 'saved plan matches the reviewed preset'
$r=Run-Scenario $false $false $true $false $true
Check ($r.Result -eq 2 -and $r.Trace.Count -eq 0 -and $r.Saves -eq 0) 'cancelled FPS preview writes neither cap nor backup'
$r=Run-Scenario $false $false $false $false $true
Check (($r.Trace -join ',') -eq 'interface,privacy,fps,infrastructure' -and $r.State.Plan[-1] -eq 'frame-limit') 'confirmed explicit FPS cap appears in saved plan and executes exactly once'
# Use the actual plan picker, questions, previews, coordinator and state projection.
$r=Run-Scenario -Options @{Preset='Gaming';Limited=$true;MissingInspector=$true}
Check (($r.Trace -join ',') -eq 'game-profiles,infrastructure' -and $r.State.GameProfiles.Count -eq 1) 'gaming does not run other tuning blocks, even on limited hardware without Inspector'
Check ($r.OneDriveReads -eq 0 -and $r.State.Answers.KeepCapture -and -not ($r.Questions -like 'Сохранять запись*')) 'gaming skips sync-folder inspection and Windows capture choices'
$r=Run-Scenario -Options @{Preset='Gaming';NoGames=$true}
Check ($r.Result -eq 2 -and $r.Locks -eq 0 -and $r.Saves -eq 0 -and -not $r.Trace.Count) 'empty gaming selection starts neither a backup nor a module installation'
$r=Run-Scenario -WithFps $true -Options @{Preset='Gaming';NoGames=$true}
Check (($r.Trace -join ',') -eq 'fps,infrastructure' -and ($r.State.Answers.Blocks -join ',') -eq 'frame-limit') 'a confirmed global cap alone does not run other driver or game actions'
$r=Run-Scenario -Options @{Preset='Max';MissingInspector=$true}
Check (($r.Trace -join ',') -eq 'interface,memory,privacy,startup,tasks,services,defender,game-profiles,infrastructure' -and $r.OneDriveReads -eq 1) 'maximum runs only reviewed Windows, background and game blocks'
$a=$r.State.Answers
Check ($a.PowerStyle -eq 'Adaptive' -and $a.MemoryCompression -eq 'Keep' -and -not ($a.DisableSysMain -or $a.LegacySystem -or $a.ChangeQuality -or $a.NvUltra -or $a.RestrictBackground -or $a.MsiTweaks) -and $a.KeepCapture) 'maximum does not force any legacy answers'
$extra=@('system','global-timer','power','network','video','game-profiles','nvidia','amd','input')
$r=Run-Scenario -WithFps $true -Options @{Preset='Max';Pick=$extra;SkipFps=$true;MissingInspector=$true}
Check (($r.Trace -join ',') -eq 'game-profiles,infrastructure' -and ($r.State.Answers.Blocks -join ',') -eq 'game-profiles' -and -not $r.State.Answers.FrameLimit) 'declined extras and global cap are absent from actual calls and saved answers'
$r=Run-Scenario -Options @{Preset='Max';Pick=@('power','nvidia','video','amd');ConfirmExtras=$true}
$a=$r.State.Answers
Check (($r.Trace -join ',') -eq 'power,video,nvidia,amd,infrastructure' -and $a.PowerStyle -eq 'Adaptive' -and $a.KeepCapture -and -not $a.ChangeQuality -and -not $a.NvUltra) 'edited maximum honors approved blocks without forcing legacy options or disabling clips'
$r=Run-Scenario -Options @{Manual=$true;ManualChanges=$true;Pick=@('system','global-timer','power','input','nvidia');ConfirmExtras=$true;Cpu='ordinary'}
$a=$r.State.Answers
Check (($r.Trace -join ',') -eq 'system,global-timer,power,nvidia,input,infrastructure' -and $a.PowerStyle -eq 'Legacy' -and $a.LegacySystem -and $a.ChangeQuality -and $a.NvUltra) 'manual mode keeps the explicit legacy alternatives and global timer'
Check ($a.Monitor -and -not $a.NoAccel) 'refresh consent is independent from mouse acceleration'
$r=Run-Scenario -Options @{Manual=$true;ManualChanges=$true;Pick=@('power');ConfirmExtras=$true;Cpu='AMD Ryzen 7 9800X3D'}
Check ($r.State.Answers.PowerStyle -eq 'Adaptive' -and -not ($r.Questions -like 'Как настраивать питание*')) 'X3D bypasses the legacy power question even in manual setup'
$r=Run-Scenario -Options @{Preset='Gaming';Pick=@('nvidia');ConfirmExtras=$true;MissingInspector=$true}
Check ($r.Result -eq 2 -and $r.Locks -eq 0 -and -not $r.Trace.Count) 'a requested NVIDIA profile still requires Inspector before any changes'
# The default preview/report path must not call any mutating coordinator.
function Get-SystemInfo {return @{}}
function Get-AutoProfile {return 'Strong'}
function Get-Flags {return @{}}
function Show-Profile {}
function Get-CimInstance {return @()}
function Get-SchemeName {return 'Balanced'}
function Get-StartupItems {return @()}
function Wait-Key {}
function Set-Reg {throw 'diagnostics attempted a write'}
function Save-State {throw 'diagnostics attempted a backup write'}
function Enter-BoostLock {throw 'diagnostics attempted a write lock'}
Show-PcReport
Check $true 'PC report completes without calling mutation helpers'
return $script:ScenarioChecks
