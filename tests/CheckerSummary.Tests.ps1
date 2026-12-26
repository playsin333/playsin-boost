# No Windows checks or checker entry point are executed.
param([string]$Root = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
$checks=0
$failedChecks=@()
function Assert-Probe($Condition,[string]$Message) {
    $script:checks++
    if (-not $Condition) { $script:failedChecks += $Message; Write-Host ('FAIL '+$Message) }
    else { Write-Host ('PASS '+$Message) }
}
$rootPath=(Resolve-Path -LiteralPath $Root).ProviderPath
$path=Join-Path $rootPath 'checker/PLAYSIN TWEAK CHECK.bat'
$source=[IO.File]::ReadAllText((Join-Path $rootPath 'checker/SOURCE.json')) | ConvertFrom-Json
$errors=$null
$tree=[Management.Automation.Language.Parser]::ParseInput([IO.File]::ReadAllText($path),[ref]$null,[ref]$errors)
if ($errors.Count) { throw $errors[0] }
$names=@('Add-Check','Add-Info','Add-Trace','Out-Rep','Write-Summary','Write-Sections','Get-Rank','Test-RegGroup','Get-RegText','Format-Shown','Format-RegData','Test-Apps')
foreach ($node in $tree.EndBlock.Statements) {
    if (($node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -in $names) -or
        ($node -is [Management.Automation.Language.AssignmentStatementAst] -and $node.Left.Extent.Text -in @('$VD','$VerdictOrder','$TraceSection','$TcVersion'))) {
        . ([scriptblock]::Create($node.Extent.Text))
    }
}
Assert-Probe ($source.Version -eq $TcVersion) 'Displayed checker version matches metadata'
Assert-Probe ($source.Sha256 -eq (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash) 'Bundled checksum matches checker'
$script:Items=New-Object Collections.ArrayList
$script:Report=New-Object Collections.ArrayList
$script:Cat='Fixture'
$Sections=@($script:Cat)
function Get-ReportFixture {
    $Report.Clear()
    $summary=Write-Summary
    Write-Sections
    return @{Text=($Report -join [Environment]::NewLine); Summary=$summary}
}
function Get-RegValue($Path,$Name) {
    if ($Name -eq 'Unread') { throw 'Mock read failure' }
    if ($Name -eq 'Different') { return @{Kind='DWord';Value=3} }
    return $null
}
function Get-AppxPackage { throw 'Mock package query failure' }
function Section($Title) { $script:Cat='Fixture' }
Add-Check Error Error 'Mock step failed' $true 'unreadable'
$result=Get-ReportFixture
Assert-Probe ($result.Summary.Errors -eq 1 -and $result.Text -match 'Проверка неполная' -and $result.Text -notmatch 'чистой Windows|систему не оптимизировали') 'Exception-only result cannot be reported as a clean Windows installation'
$Items.Clear()
Test-RegGroup Tweak Mixed 'Group' @('fake|Unread|1') 'note'
$result=Get-ReportFixture
Assert-Probe ($result.Summary.Errors -eq 1 -and $result.Text -notmatch '\[СТОК\]' -and $result.Text -match 'Unread') 'Unreadable group is not stock'
$Items.Clear()
Test-RegGroup Tweak Mixed 'Group' @('fake|Unread|1','fake|Different|1') 'note'
$result=Get-ReportFixture
Assert-Probe ($result.Summary.Errors -eq 1 -and $result.Summary.N.Mixed -eq 1 -and $result.Text -match 'Different') 'A partial group keeps both the finding and the failed read'
$Items.Clear()
Test-RegGroup Tweak Mixed 'Group' @('fake|Absent|1') 'note'
$result=Get-ReportFixture
Assert-Probe (-not $result.Summary.Errors -and $result.Text -match '\[СТОК\]') 'Absent optional registry value still follows normal default semantics'
$Items.Clear()
Test-Apps @{EditionId='Professional'}
$result=Get-ReportFixture
Assert-Probe ($result.Summary.Errors -eq 1 -and $result.Text -notmatch 'чистой Windows|систему не оптимизировали') 'Unreadable package list marks the report incomplete'
$Items.Clear()
Add-Trace 'D:\Downloads\boost-notes.txt'
$result=Get-ReportFixture
Assert-Probe ($result.Summary.Traces -eq 1 -and $result.Text -notmatch 'оптимизаторы на этом ПК были') 'A filename on its own does not prove a tweak was applied'
if ($failedChecks.Count) { throw ('Checker checks failed: '+$failedChecks.Count+' / '+$checks) }
return $checks
