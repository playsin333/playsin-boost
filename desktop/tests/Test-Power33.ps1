# Only AST function definitions are loaded. The hybrid entry point and real
# system commands are never run. -ReadOnly adds optional native AC queries.
param([switch]$ReadOnly,[string]$Bat=(Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'PLAYSIN BOOST 3.0.bat'))
$ErrorActionPreference='Stop'
$desktop=Split-Path -Parent $PSScriptRoot
$compiler=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$work=Join-Path ([IO.Path]::GetTempPath()) ('power33-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
$exe=Join-Path $work 'Power33Tests.exe'
try {
    & $compiler /nologo /utf8output /codepage:65001 /target:exe /warn:4 /warnaserror+ /platform:x64 "/out:$exe" (Join-Path $desktop 'TuneItem.cs') (Join-Path $desktop 'Power33.cs') (Join-Path $PSScriptRoot 'Power33Tests.cs')
    if ($LASTEXITCODE) {throw 'Compile Power33'}
    if ($ReadOnly) { & $exe --read-only } else { & $exe }
    if ($LASTEXITCODE) {throw 'Power33 test failed'}
    $raw=[IO.File]::ReadAllText((Resolve-Path -LiteralPath $Bat).ProviderPath)
    $all=@{}
    foreach($part in @('','CommonCode','NestedCode','GameBody')) {
        $body=if ($part) {[regex]::Match($raw,"(?ms)^\x24"+$part+" = @'\r?\n(.*?)^'@").Groups[1].Value} else {$raw}
        $errors=$null
        $root=[Management.Automation.Language.Parser]::ParseInput($body,[ref]$null,[ref]$errors)
        if ($errors.Count){throw $errors[0].Message}
        foreach ($entry in $root.EndBlock.Statements) {
            if ($entry -is [Management.Automation.Language.FunctionDefinitionAst]) { $all[$entry.Name]=$entry.Extent.Text }
        }
    }
    foreach ($functionName in 'Test-RyzenX3d','Set-SchemeAc','Invoke-Power','Get-GamePowerScheme','Get-AutoGameOptions','Install-GameModule') {
        if (!$all[$functionName]) {throw "Missing $functionName"}
        . ([scriptblock]::Create($all[$functionName]))
    }
    $checks=0
    function Verify([bool]$ok,[string]$label) {if (!$ok){throw $label};$script:checks++}
    $PwrSub=@{Cpu='cpu';Cores='0cc5b647-c1df-4637-891a-dec35c318583';MinCpu='minimum';Epp='epp'}
    $BR=@{Tag='test'}
    $chip='AMD Ryzen 9 7950X3D 16-Core Processor'
    $balanced='381b4222-f694-41f0-9685-ff5bb260df2e'
    $plan='user'
    $writes=@()
    $bases=@()
    function Get-RegValue($Path,$Name) { if ($Name -ne 'ProcessorNameString') {throw $Name};return @{Value=$chip} }
    function Get-ActiveScheme {return $script:plan}
    function Test-SchemeExists($id) {return [bool]$id}
    function Section {}
    function Save-State { $script:lastState=$State.Clone() }
    function Log {}
    function Add-StateList($key,$value) {$State[$key]=@($State[$key]) + @($value)}
    function New-OurScheme($Bases,$Name,$About) {
        $script:bases+=$Bases[0]
        return ('new-'+$script:bases.Count)
    }
    function Invoke-Native($Exe,$ArgList) {
        if ($Exe -ne 'powercfg.exe'){throw $Exe}
        switch ($ArgList[0]) {
            '/setactive' { $script:plan=$ArgList[1] }
            '/setacvalueindex' { $script:writes+=@{Id=$ArgList[3];Value=$ArgList[4]} }
            '/duplicatescheme' { $script:bases+=$ArgList[1] }
            '/changename' {}
            default {throw 'No DC or other operations expected'}
        }
        return @{Code=0}
    }
    Verify (Test-RyzenX3d) 'hardware lookup'
    Verify (Test-RyzenX3d 'AMD Ryzen 9 7945HX3D') 'mobile'
    Verify (Test-RyzenX3d 'AMD Ryzen 9 9950X3D2 Dual Edition') 'dual'
    Verify (!(Test-RyzenX3d 'AMD Ryzen 9 9950X')) 'non-X3D'
    [void](Set-SchemeAc 'test' @(,@('cpu',$PwrSub.Cores,100)))
    Verify ($writes.Count -eq 0) 'direct legacy write skipped'
    foreach ($profile in 'Laptop','Strong','Weak') {
        foreach ($style in 'Adaptive','Legacy') {
            $plan='old'
            $writes=@()
            $bases=@()
            $State=@{OldScheme='user';NewScheme='old';LegacyScheme='old';AdaptiveScheme='old';AdaptiveGameScheme='legacy';GameScheme='legacy';GamePowerEnabled=$true}
            Verify (!(Get-GamePowerScheme $State)) 'never reuse a 3.2 game plan on X3D'
            $answers=@{PowerStyle=$style;MaxPerf=$true;GamePower=$true}
            Invoke-Power @{Cpu=$chip} $profile $answers
            Verify ($bases.Count -eq 2 -and $bases[0] -eq 'user' -and $bases[1] -eq $balanced) 'copy original daily and balanced game scheme'
            Verify ($writes.Count -eq 2 -and @($writes|Where-Object {$_.Id -ne 'minimum' -or $_.Value -ne 5}).Count -eq 0) 'no unpark, EPP or CPU floor 100'
            Verify ($State.X3dDailyScheme -eq 'new-1' -and $plan -eq 'new-1' -and (Get-GamePowerScheme $State) -eq 'new-2') 'game plan ready but inactive'
            $auto=Get-AutoGameOptions $State @{Power=$true}
            Verify ((Get-GamePowerScheme $auto) -eq 'new-2') 'auto can use the new X3D plan'
            Invoke-Power @{Cpu=$chip} $profile $answers
            Verify ($bases.Count -eq 2) 'repeat keeps scheme GUIDs'
        }
    }
    function Read-BoostState {return [pscustomobject]@{RolledBack=$false;Created='1';GameScheme='old';GamePowerEnabled=$true}}
    function Read-RegistryBackup {return @{}}
    function Test-Admin {return $true}
    function Test-SameUser {return $true}
    function Test-Unpacked {return $true}
    function Protect-BoostDirectory {}
    function Enter-BoostLock {}
    function Exit-BoostLock {}
    function Ask {return $true}
    function Wait-Key {}
    function Install-Nested {param([switch]$SkipLinks); return $true}
    function Register-P3Task {}
    function Register-GameRecoveryTask {}
    function New-GameLink {}
    function Add-BoostHistory {}
    $GameFile=Join-Path $work 'missing.json'
    $P3Root=$work
    $bases=@()
    $plan='user'
    Install-GameModule 6>$null
    Verify ($bases.Count -eq 1 -and $bases[0] -eq $balanced -and $plan -eq 'user') 'standalone X3D installation'
    Verify ($lastState.GameScheme -eq $lastState.X3dGameScheme -and $lastState.GamePowerEnabled) 'compatible standalone plan'
    Write-Host "PASS: $checks X3D launcher checks."
} finally {
    if (Test-Path -LiteralPath $exe) {Remove-Item -LiteralPath $exe -Force}
    [IO.Directory]::Delete($work,$false)
}
