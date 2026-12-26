# No BAT entry point or generated helper runs. Only the listed functions and isolated
# statements are evaluated. Native calls, registry, recovery files and RAM are in memory.
param([string]$Root = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
$checks=0
$failed=@()
function Assert-Probe($Condition,[string]$Message) {
    $script:checks++
    if (-not $Condition) { $script:failed += $Message; Microsoft.PowerShell.Utility\Write-Host ('FAIL '+$Message) }
    else { Microsoft.PowerShell.Utility\Write-Host ('PASS '+$Message) }
}
function Parse-Text([string]$Text) {
    $errors=$null
    $tree=[Management.Automation.Language.Parser]::ParseInput($Text,[ref]$null,[ref]$errors)
    if ($errors.Count) { throw $errors[0] }
    return $tree
}
function Read-Body($Tree,[string]$Name) {
    $item=@($Tree.EndBlock.Statements | Where-Object { $_ -is [Management.Automation.Language.AssignmentStatementAst] -and $_.Left.Extent.Text -eq ('$'+$Name) })
    if ($item.Count -ne 1) { throw ('Missing body '+$Name) }
    return Parse-Text $item[0].Right.Expression.Value
}
function Get-FixtureFunction($Tree,[string]$Name) {
    $fn=@($Tree.EndBlock.Statements | Where-Object { $_ -is [Management.Automation.Language.FunctionDefinitionAst] -and $_.Name -eq $Name })
    if ($fn.Count -ne 1) { throw ('Missing function '+$Name) }
    return $fn[0]
}
$rootPath=(Resolve-Path -LiteralPath $Root).ProviderPath
$boost=Parse-Text ([IO.File]::ReadAllText((Join-Path $rootPath 'PLAYSIN BOOST 3.0.bat')))
$nested=Read-Body $boost NestedCode
$game=Read-Body $boost GameBody
foreach ($name in @('Get-GpuPreference','Get-SingleGameGpu','Invoke-GameProfiles')) {
    . ([scriptblock]::Create((Get-FixtureFunction $boost $name).Extent.Text))
}
. ([scriptblock]::Create((Get-FixtureFunction $nested 'Game-Off').Extent.Text))
function Apply-Reg { $script:priority++ }
function Get-RegValue { $script:reads++; return $script:gpu }
function Set-Reg($Path,$Name,$Kind,$Value) {
    $script:writes++
    $script:gpu=@{Kind=$Kind;Value=$Value}
    if ($script:wrongKind) { $script:gpu.Kind='ExpandString' }
}
$profile=@{Path='D:\Custom\game.exe';HighPriority=$true;PreferGpu=$true}
$script:wrongKind=$false
foreach ($invalid in @(
    @{Kind='DWord';Value=42},
    @{Kind='String';Value='AutoHDR=1;GpuPreference =1;'},
    @{Kind='String';Value='GpuPreference=1;GpuPreference=2;'},
    @{Kind='String';Value='GpuPreference=7;'}
)) {
    $script:gpu=$invalid
    $script:priority=0; $script:writes=0
    $rejected=$false
    try { Invoke-GameProfiles @($profile) } catch { $rejected=$true }
    Assert-Probe ($rejected -and $script:writes -eq 0 -and $script:priority -eq 0) ('No writes for unknown GPU entry '+$invalid.Value)
}
$script:gpu=@{Kind='String';Value='AutoHDR=1;GpuPreference=1;Other=keep;'}
$script:priority=0; $script:writes=0; $script:reads=0
Invoke-GameProfiles @($profile)
Assert-Probe ($script:gpu.Value -ceq 'AutoHDR=1;Other=keep;GpuPreference=2;' -and $script:priority -eq 1 -and $script:writes -eq 1 -and $script:reads -eq 2) 'Valid GPU entry preserves other fields with one read and one read-back'
Assert-Probe ((Get-SingleGameGpu $profile.Path) -eq 2) 'Single-game path keeps its original calling convention'
$script:gpu=$null; $script:reads=0
Invoke-GameProfiles @($profile)
Assert-Probe ($script:gpu.Value -ceq 'GpuPreference=2;' -and $script:reads -eq 2) 'Missing GPU entry may be created'
$script:wrongKind=$true; $rejected=$false
try { Invoke-GameProfiles @($profile) } catch { $rejected=$true }
Assert-Probe ($rejected -and -not $script:RegNote) 'Wrong read-back type fails and releases RegNote'

# Extract just the statement updating the library. Never execute Invoke-Setup.
$setup=(Get-FixtureFunction $boost 'Invoke-Setup').Body.EndBlock.Statements
$library=@($setup | Where-Object { $_.Extent.Text -match '\$State\.GameProfiles\s*=' })
if ($library.Count -ne 1 -or $library[0].Extent.Text.Length -gt 300) { throw 'Check library assignment before running' }
$updateLibrary=[scriptblock]::Create($library[0].Extent.Text)
$State=@{GameProfiles=@($profile)}
$A=@{GameProfiles=@()}
& $updateLibrary
Assert-Probe ($State.GameProfiles.Count -eq 1 -and $State.GameProfiles[0].Path -eq $profile.Path) 'Unrelated plan or empty selection keeps previous manual game path'
$State=@{}
& $updateLibrary
Assert-Probe ($State.ContainsKey('GameProfiles') -and $State.GameProfiles.Count -eq 0) 'First install creates empty library'
$A.GameProfiles=@(@{Path='D:\New\other.exe'})
& $updateLibrary
Assert-Probe ($State.GameProfiles.Count -eq 1 -and $State.GameProfiles[0].Path -eq 'D:\New\other.exe') 'Explicit replacement still works'

# No filesystem calls are allowed beyond this point in the recovery scenarios.
& {
    $GameFile='mock-game-journal'
    function Test-Path { return $script:journal }
    function Read-Json { return [pscustomobject]@{OldScheme='daily';GameScheme='game';GamePath='D:\Custom\game.exe'} }
    function Restore-GameDownloads { if ($script:failDownload) { throw 'mock download failure' }; return 'mock success' }
    function Get-ActiveScheme { return $script:active }
    function Test-SchemeExists { return $true }
    function Invoke-Native($Name,$Params) {
        if ($Name -ne 'powercfg.exe' -or $Params[0] -ne '/setactive') { throw 'Unexpected mocked call' }
        $script:switches++
        if ($script:failPower) { throw 'mock power failure' }
        $script:active=$Params[1]
        return @{Code=0}
    }
    function Remove-Item($LiteralPath,[switch]$Force,$ErrorAction) {
        if ($LiteralPath -ne $GameFile) { throw 'Unexpected mocked path' }
        $script:journal=$false
    }
    $st=@{GameScheme='game';NewScheme='boost'}
    $script:active='game'; $script:journal=$true; $script:failDownload=$true
    $script:failPower=$false; $script:switches=0
    $msg=''
    try { [void](Game-Off $st) } catch { $msg=$_.Exception.Message }
    Assert-Probe ($msg -match 'mock download' -and $script:journal -and $script:active -eq 'daily' -and $script:switches -eq 1) 'Failed bandwidth recovery still restores power and keeps journal'
    $script:failDownload=$false
    $report=@{}
    $ok=Game-Off $st $report
    Assert-Probe ($ok -and -not $script:journal -and $script:switches -eq 1 -and $report.GamePath -eq $profile.Path) 'Retry completes once without repeating successful power restoration'
    $script:active='manual'; $script:journal=$true
    [void](Game-Off $st)
    Assert-Probe (-not $script:journal -and $script:active -eq 'manual' -and $script:switches -eq 1) 'Manual power selection is retained'
    $script:active='game'; $script:journal=$true; $script:failDownload=$true; $script:failPower=$true
    $msg=''
    try { [void](Game-Off $st) } catch { $msg=$_.Exception.Message }
    Assert-Probe ($msg -match 'mock download' -and $msg -match 'mock power' -and $script:journal) 'Both failures are reported without deleting recovery state'
}

# Inspect the two guarded option statements only. No UI, state file, or memory cleaner.
& {
    $body=(Get-FixtureFunction $boost 'Set-GameOptions').Body.EndBlock.Statements
    $change=@($body | Where-Object { $_ -is [Management.Automation.Language.TryStatementAst] })[0].Body.Statements
    $selected=@($change | Where-Object { $_.Extent.Text.StartsWith('if ($purge)') -or $_.Extent.Text -eq 'Set-StateProp $st ''GamePurge'' $purge' })
    if (-not $selected.Count -or $selected.Count -gt 2) { throw 'Check option statements' }
    $save=[scriptblock]::Create(($selected.Extent.Text -join [Environment]::NewLine))
    function Set-StateProp($Object,$Key,$Value) { $Object[$Key]=$Value }
    function Get-CimInstance {
        $script:queries++
        if (-not $script:ramGB) { throw 'mock WMI failure' }
        return @{TotalPhysicalMemory=($script:ramGB * 1GB)}
    }
    function Write-Host($Message,$ForegroundColor) { $script:notice=$Message }
    foreach ($capacity in @(0,8,16,32)) {
        $script:queries=0; $script:ramGB=$capacity; $purge=$true; $st=@{}
        & $save
        $expected=($capacity -gt 0 -and $capacity -le 16)
        Assert-Probe ($script:queries -eq 1 -and $st.GamePurge -eq $expected -and [double]$st.RamGB -eq $capacity) ('Manual option checks RAM after consent, GB '+$capacity)
    }
    $script:queries=0; $purge=$false; $st=@{RamGB=16}
    & $save
    Assert-Probe (-not $script:queries -and -not $st.GamePurge -and $st.RamGB -eq 16) 'Disabled option does not query hardware'
    $msg=@((Get-FixtureFunction $game 'Game-On').Body.FindAll({param($n) $n -is [Management.Automation.Language.IfStatementAst] -and $n.Extent.Text.StartsWith('if (-not $St.GamePurge)')},$true))
    if ($msg.Count -ne 1) { throw 'Check game status statement' }
    function Test-Islc { return $false }
    $st=@{GamePurge=$true}
    . ([scriptblock]::Create($msg[0].Extent.Text))
    Assert-Probe ($memoryStatus -match 'неизвестен') 'Legacy state with unknown RAM reports that cleanup is skipped'
}
if ($failed.Count) { throw ('Game profile checks failed: '+$failed.Count+' / '+$checks) }
return $checks
