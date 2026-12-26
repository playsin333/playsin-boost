$ErrorActionPreference='Stop'
function Parse-Text([string]$Text) {
    $errors=$null
    $tree=[Management.Automation.Language.Parser]::ParseInput($Text,[ref]$null,[ref]$errors)
    if ($errors.Count) { throw $errors[0] }
    return $tree
}
$raw=[IO.File]::ReadAllText((Join-Path (Split-Path -Parent $PSScriptRoot) 'PLAYSIN BOOST 3.0.bat'))
$ast=Parse-Text $raw
foreach ($node in $ast.EndBlock.Statements) {
    if ($node -is [Management.Automation.Language.AssignmentStatementAst] -and $node.Left.Extent.Text -in @('$GameBody','$CommonCode','$CheckBody')) {
        $tree=Parse-Text $node.Right.Expression.Value
        foreach ($fn in $tree.EndBlock.Statements) {
            if ($fn -is [Management.Automation.Language.FunctionDefinitionAst] -and $fn.Name -in @('Get-GameProcs','Get-Snapshot','Format-Measurement','Format-Boot','Write-Measure','Get-AutoGameOptions')) {
                $s=$fn.Extent.Text.Replace('[Diagnostics.Process]::GetCurrentProcess().SessionId','17')
                . ([scriptblock]::Create($s))
            }
        }
    }
}
$script:checks=0
function Check-Result($ok,$msg) {
    if (-not $ok) { throw $msg }
    $script:checks++; Write-Host ('PASS '+$msg)
}
function Get-Process { return }
function Get-CimInstance { return @{TotalVisibleMemorySize=16777216} }
function Get-Service { return }
function Get-BootMs { return $null }
function Read-Json { return @{Before=@{RamUsedMB=5500;Procs=250;Services=88;BootMs=25000}} }
function Section {}
$script:messages=@()
function Log($Level,$Message) { $script:messages+=$Message }
$script:mockProcs=@()
$snap=Get-Snapshot $null
Write-Host ($snap | ConvertTo-Json -Compress)
Write-Measure @{}
Check-Result ($null -eq $snap.RamUsedMB -and $null -eq $snap.Procs -and $null -eq $snap.Services) 'missing samples stay unknown'
Check-Result (@($script:messages|Where-Object {$_ -like '*нет данных*'}).Count -eq 4) 'comparison discloses all unavailable readings'
function Get-CimInstance { return @{TotalVisibleMemorySize=2048;FreePhysicalMemory=1024} }
function Get-Service { return @{Status='Stopped'} }
function Get-Process { return @{Id=2} }
$snap=Get-Snapshot $null
Check-Result ($snap.Procs -eq 1 -and $snap.Services -eq 0 -and $snap.RamUsedMB -eq 1) 'complete samples preserve a real zero'
function Get-CimInstance { throw 'unavailable' }
function Get-Service { throw 'unavailable' }
$snap=Get-Snapshot $null
Check-Result ($snap.Procs -eq 1 -and $null -eq $snap.RamUsedMB -and $null -eq $snap.Services) 'independent probes survive failure'
foreach ($node in $ast.EndBlock.Statements) {
    if (($node -is [Management.Automation.Language.AssignmentStatementAst] -and $node.Left.Extent.Text -eq '$IfeoGames') -or
        ($node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -in @('Get-DefaultPriorityGames','Invoke-SystemTweaks','Invoke-GameProfiles'))) {
        . ([scriptblock]::Create($node.Extent.Text))
    }
}
$IFEO='mock'
$script:specs=@()
function Apply-Reg($Title,$Values) { $script:specs+=$Values }
function Log {}
$choice=@{LegacySystem=$true;GameProfiles=@(@{Path='D:\Custom\cs2.exe';HighPriority=$false;PreferGpu=$false})}
Invoke-SystemTweaks @{} 'Strong' @{} $choice
Invoke-GameProfiles $choice.GameProfiles
$priority=@($script:specs | Where-Object { $_ -like '*CpuPriorityClass*' })
Check-Result ($priority.Count -eq 6 -and -not ($priority -like '*cs2.exe*')) 'explicit keep wins over system priorities'
$choice.GameProfiles[0].HighPriority=$true
$script:specs=@()
Invoke-SystemTweaks @{} 'Strong' @{} $choice
Invoke-GameProfiles $choice.GameProfiles
Check-Result (@($script:specs | Where-Object {$_ -like '*cs2.exe*CpuPriorityClass*'}).Count -eq 1) 'explicit priority handled once'
Check-Result (@(Get-DefaultPriorityGames @{GameProfiles=@(@{Path='D:\Tools\CS2.EXE'})}).Count -eq 6) 'case-insensitive executable name'
Check-Result (@(Get-DefaultPriorityGames @{}).Count -eq 7) 'unmodified fallback list without profiles'
Write-Host ('Passed '+$script:checks)
