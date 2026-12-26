param([string]$Bat=(Join-Path $PSScriptRoot '..\PLAYSIN BOOST 3.0.bat'))
# Windows PowerShell 5.1. Import a small allow-list of function definitions only.
# No launcher entry points, real registry objects, processes, services, tasks or devices.
$ErrorActionPreference='Stop'
$raw=[IO.File]::ReadAllText((Resolve-Path -LiteralPath $Bat).ProviderPath,[Text.Encoding]::UTF8)
function Import-SelectedFunctions([string]$src,[string[]]$names) {
    $tokens=$null; $errors=$null
    $root=[Management.Automation.Language.Parser]::ParseInput($src,[ref]$tokens,[ref]$errors)
    if ($errors.Count) { throw $errors[0] }
    foreach ($name in $names) {
        $node=$root.Find({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name},$false)
        if (-not $node) {throw ('Missing function '+$name)}
        . ([scriptblock]::Create(($node.Extent.Text -replace '^function ','function script:')))
    }
}
function Get-EmbeddedSource([string]$name) {
    $snippet=[regex]::Match($raw,"(?ms)^\x24"+$name+" = @'\r?\n(.*?)^'@")
    if (-not $snippet.Success) {throw ('Missing section '+$name)}
    return $snippet.Groups[1].Value
}
Import-SelectedFunctions $raw @('Backup-RegValue','Add-StateList','New-OurScheme','Stop-Lasso','New-P3RestorePoint')
Import-SelectedFunctions (Get-EmbeddedSource 'CommonCode') @('Read-RegistryBackup','Resume-BoostRestorePoint','Format-RegData','Convert-RegData','Write-LogFile')
Import-SelectedFunctions (Get-EmbeddedSource 'NestedCode') @('Restore-RegItem','Test-RegOriginal','Test-RegItem')
Import-SelectedFunctions (Get-EmbeddedSource 'RollbackBody') @('Undo-Registry','Undo-Tasks','Undo-Power')
foreach ($block in @('NvCode','GameBody','CheckBody')) {Import-SelectedFunctions (Get-EmbeddedSource $block) @()}

function Section {}
function Log($Kind,$Message) { $script:events+=$Kind; if ($Kind -eq 'ERR') {$script:issues++} }
function Assert-Test($value,$label) {
    $script:total++
    if ($value) {Write-Host ('PASS '+$label)}
    else {Write-Host ('FAIL '+$label); $script:failed++}
}
function Test-Throws([scriptblock]$body) {try { $null=& $body;return $false } catch {return $true}}
function Reset-Events { $script:issues=0; $script:events=@(); $script:writes=@(); $script:denied=''; $script:consent=$false; $script:onAsk=$null }
function Ask { if ($script:onAsk) {& $script:onAsk}; return $script:consent }
function Read-Json { return $script:record }
function Save-RegBackup { if ($script:diskFull) {throw 'cannot write'} }
function Save-StateObj { if ($script:diskFull) {throw 'cannot write'} }
function Save-State { if ($script:diskFull) {throw 'cannot write'} }
function New-Record($name) {return [pscustomobject]@{Path='HKCU\Fixture';Name=$name;Kind='DWord';Value=2;NewKind='DWord';NewValue=5;Existed=$true;Note='test'}}
function Get-RegValue($Path,$Name) {
    if ($Name -eq $script:denied) { throw 'unreadable' }
    return $script:values[$Name]
}
function Set-RawReg($Path,$Name,$Kind,$Value) {
    if ($Name -eq 'SystemRestorePointCreationFrequency' -and [int]$Value -eq 24) {throw 'restore failed'}
    $script:writes+=$Name
    $script:values[$Name]=[pscustomobject]@{Kind=$Kind;Value=$Value}
}
function Remove-RawReg($Path,$Name) { $script:writes+=$Name; $script:values.Remove($Name) }
function Get-Process {}
function Stop-Process {throw 'unexpected process'}
function Get-StartupItems {}
function Get-Service {}
function Stop-Service {throw 'unexpected service'}
function Get-ScheduledTask {
    if ($script:scheduler -eq 'unreadable') { return }
    return [pscustomobject]@{TaskName='ProcessLasso';TaskPath='\Fixture\';State=$script:scheduler}
}
function Disable-ScheduledTask { $script:writes+='disable';$script:scheduler='Disabled' }
function Enable-ScheduledTask {
    if ($script:scheduler -eq 'unreadable') {throw 'no reply'}
    $script:writes+='enable'
    if ($script:confirmTask) {$script:scheduler='Ready'}
}
function Get-CimInstance {
    if ($script:cimDown) {throw 'unavailable'}
    return $script:devices
}
function Set-CimInstance($InputObject,$Property) {
    $script:writes+=$InputObject.InstanceName
    if ($script:confirmDevice) {$InputObject.Enable=$Property.Enable}
}
function Get-ActiveScheme {return 'external'}
function Test-SchemeExists($id) {return $script:plans -contains $id}
function Invoke-Native($Exe,$ArgList) {
    if ($Exe -ne 'powercfg.exe') {throw 'unexpected tool'}
    $script:writes+=$ArgList[0]
    if ($ArgList[0] -eq '/duplicatescheme') {
        $script:planned=($ArgList[2] -and $State.OwnedSchemes -contains $ArgList[2])
        $script:plans+=$ArgList[2]
    }
    return @{Code=0;Out='no localized identifier in response'}
}
function Enable-ComputerRestore { throw 'must not enable protection' }
function Checkpoint-Computer($Description) { $script:point=$Description }
function Get-ComputerRestorePoint {return @{Description=$script:point}}
function Ask-Opt {return 2}

$script:total=0;$script:failed=0
Reset-Events
$a=New-Record 'a'
$b=New-Record 'b'
$script:record=@{Items=@($a,$b)}
Assert-Test (-not (Test-Throws {Read-RegistryBackup})) 'normal typed registry records accepted'
$a.Existed='false'
Assert-Test (Test-Throws {Read-RegistryBackup}) 'reject a string in place of boolean Existed'
$a.Existed=$true
$a.Value=$null
Assert-Test (Test-Throws {Read-RegistryBackup}) 'reject a missing original value'
$a.Value=2
$a.NewValue=$null
Assert-Test (Test-Throws {Read-RegistryBackup}) 'reject a missing target value'
$a.NewValue=5
$script:values=@{a=@{Kind='DWord';Value=5};b=@{Kind='DWord';Value=5}}
$script:denied='a'
$abort=Test-Throws {Undo-Registry $script:record}
Assert-Test (-not $abort -and $script:issues -gt 0 -and $script:values['b'].Value -eq 2) 'one unreadable key keeps retry available and does not stop independent entries'
Reset-Events
$script:values=@{a=@{Kind='DWord';Value=9};b=@{Kind='DWord';Value=5}}
$script:consent=$true
$script:onAsk={ $script:values['b'].Value=17 }
Undo-Registry $script:record
Assert-Test ($script:values['a'].Value -eq 2 -and $script:values['b'].Value -eq 17 -and $script:issues -gt 0) 'confirmation only covers the original conflict list'
Reset-Events
$script:values=@{a=@{Kind='DWord';Value=9};b=@{Kind='DWord';Value=5}}
$script:consent=$true
$script:onAsk={ $script:values['a'].Value=15 }
Undo-Registry $script:record
Assert-Test ($script:values['a'].Value -eq 15 -and $script:values['b'].Value -eq 2 -and $script:issues -gt 0) 'do not overwrite a new edit to a previously listed conflict'
Reset-Events
$script:values=@{a=@{Kind='String';Value='HIGH'}}
$a.Kind='String';$a.NewKind='String';$a.Value='old';$a.NewValue='High'
Undo-Registry @{Items=@($a)}
Assert-Test ($script:values['a'].Value -ceq 'HIGH' -and $script:issues -gt 0) 'case-only user edits are real conflicts'

Reset-Events
$script:diskFull=$true
$script:values=@{a=@{Kind='DWord';Value=7}}
$RegIndex=@{};$RegBackup=New-Object Collections.ArrayList
$caught=Test-Throws {Backup-RegValue 'HKCU\Fixture' 'a' 'DWord' 12}
Assert-Test ($caught -and $RegBackup.Count -eq 0 -and $RegIndex.Count -eq 0) 'failed first save does not leave a phantom registry entry'
$script:diskFull=$false
Backup-RegValue 'HKCU\Fixture' 'a' 'DWord' 12
$script:diskFull=$true
$caught=Test-Throws {Backup-RegValue 'HKCU\Fixture' 'a' 'DWord' 17}
Assert-Test ($caught -and $RegBackup.Count -eq 1 -and $RegBackup[0].NewValue -eq 12 -and $RegBackup[0].Value -eq 7) 'failed repeat save keeps original baseline and previous target'
$State=@{Tasks=@('old')}
$caught=Test-Throws {Add-StateList 'Tasks' 'later'}
Assert-Test ($caught -and ($State.Tasks -join ',') -eq 'old') 'failed list save leaves no pending phantom task'
$script:scheduler='Ready';$State=@{Tasks=@()}
$caught=Test-Throws {Stop-Lasso}
Assert-Test ($script:writes.Count -eq 0 -and $script:scheduler -eq 'Ready' -and ($caught -or $script:issues -gt 0)) 'Process Lasso task cannot be disabled before its backup is durable'
Reset-Events
$State=@{}
$GuidRx='[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'
$script:plans=@(); $script:planned=$false
$caught=Test-Throws {New-OurScheme @('original') 'name' 'about'}
Assert-Test ($caught -and $script:writes.Count -eq 0) 'an unavailable journal prevents creating a new power scheme'
$script:diskFull=$false;$State=@{}
$caught=Test-Throws {$null=New-OurScheme @('original') 'name' 'about'}
Assert-Test (-not $caught -and $script:planned) 'a generated scheme ID is durable before copy and independent of localized output'

Reset-Events
$taskState=@{Tasks=@('\Fixture\|ProcessLasso')}
$script:scheduler='unreadable'
Undo-Tasks $taskState
Assert-Test ($script:issues -gt 0) 'scheduler failure is not successful rollback'
Reset-Events
$script:scheduler='Disabled'; $script:confirmTask=$false
Undo-Tasks $taskState
Assert-Test ($script:issues -gt 0) 'task must actually become enabled'
Reset-Events
$script:confirmTask=$true
Undo-Tasks $taskState
Assert-Test ($script:issues -eq 0 -and $script:scheduler -eq 'Ready') 'confirmed task restoration succeeds'
Reset-Events
$devState=@{PowerDevs=@('USB\Fixture')}
$script:devices=@()
Undo-Power $devState
Assert-Test ($script:issues -gt 0) 'a missing device cannot be reported as restored'
Reset-Events
$script:cimDown=$true
$caught=Test-Throws {Undo-Power $devState}
Assert-Test (-not $caught -and $script:issues -gt 0) 'WMI failure is recorded without aborting other rollback blocks'
Reset-Events
$script:cimDown=$false; $script:devices=@([pscustomobject]@{InstanceName='USB\Fixture';Enable=$false})
$script:confirmDevice=$false
Undo-Power $devState
Assert-Test ($script:issues -gt 0) 'device write is verified on readback'
Reset-Events
$script:confirmDevice=$true
Undo-Power $devState
Assert-Test ($script:issues -eq 0 -and $script:devices[0].Enable) 'confirmed device restoration succeeds'
Reset-Events
$script:values=@{SystemRestorePointCreationFrequency=@{Kind='DWord';Value=24}}
$BR=@{Pack='fixture'}
$caught=Test-Throws {$script:continued=New-P3RestorePoint}
Assert-Test ($caught -or (-not $script:continued -and $script:issues -gt 0)) 'a failed temporary setting restoration cannot be reported as successful'
Write-Host ('Checks '+$script:total+' / failures '+$script:failed)
if ($script:failed) {throw ('Failed checks: '+$script:failed)}
