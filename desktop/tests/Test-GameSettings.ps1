# Isolated game settings contract. No launcher, registry, scheduler, process
# enumeration, EcoQoS API, Windows configuration or shortcut is executed.
param([string]$Bat=(Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'PLAYSIN BOOST 3.0.bat'))
$ErrorActionPreference='Stop'
$source=[IO.File]::ReadAllText((Resolve-Path -LiteralPath $Bat).ProviderPath)
$all=@{}
foreach($name in 'NestedCode','GameBody','') {
    $text=if ($name) {[regex]::Match($source,"(?ms)^\x24"+$name+" = @'\r?\n(.*?)^'@").Groups[1].Value} else {$source}
    $tokens=$null;$errors=$null
    $ast=[Management.Automation.Language.Parser]::ParseInput($text,[ref]$tokens,[ref]$errors)
    if($errors.Count){throw $errors[0].Message}
    foreach($fn in $ast.EndBlock.Statements){
        if ($fn -is [Management.Automation.Language.FunctionDefinitionAst]){$all[$fn.Name]=$fn.Extent.Text}
    }
}
foreach($name in 'Install-GameModule','Test-DesktopGameOptions','Get-DesktopGameRevision','Get-AutoGameOptions',
    'Write-GameJournal','Get-GamePrograms','Test-GamePrograms','Start-GameEco','Restore-GameEco','Game-Off') {
    if(!$all[$name]){throw "Missing $name"}
    . ([scriptblock]::Create($all[$name]))
}
$checks=0
function Verify($ok,$label) {
    if(!$ok){throw $label}
    $script:checks++
}
function Refuses([scriptblock]$code) { try {[void](& $code); return $false} catch {return $true} }
function Test-Admin {return $true}
function Test-SameUser {return $true}
function Test-Unpacked {return $true}
function Ask {throw 'unexpected prompt'}
function Ask-Opt {throw 'unexpected prompt'}
function Wait-Key {throw 'unexpected prompt'}
function Test-OldBackups {return 'fresh'}
function Read-BoostState {return $script:existing}
function Read-RegistryBackup {return @{}}
function Protect-BoostDirectory {}
function Enter-BoostLock {$script:locked=$true}
function Exit-BoostLock {$script:locked=$false}
function Initialize-Backup {$State.Created='2026-04-05';$State.RolledBack=$false}
function Install-Nested([switch]$SkipLinks) { if(!$SkipLinks){throw 'shortcut'}; $script:installed++;return $true }
function New-GameLink {throw 'game link is not allowed'}
function Register-GameRecoveryTask($St) {$script:reset++}
function Register-P3Task { $script:registered++ }
function Get-GameRoots {return @()}
function Test-SchemeExists {return $false}
function Test-RyzenX3d {return $false}
function Get-GamePowerScheme {return $null}
function Add-BoostHistory {}
function Invoke-Native {throw 'no system commands'}
function Get-GameDownloadPolicy {return $script:policy}
function Get-RegValue {return @{Value='22631'}}
function Get-CimInstance {return @{TotalPhysicalMemory=$script:memory}}
function Save-State {
    if(!$script:locked){throw 'write outside lock'}
    $script:saved=$State.Clone()
    [IO.File]::WriteAllText($StateFile,($State|ConvertTo-Json -Depth 6))
}
function Get-GameLibrary { return @('C:\Games\Example.exe') }
function Initialize-GameEco {}
function Read-GameEcoTargets {
    foreach($number in 1..4){
        $path=if($number -eq 4){'C:\Games\Example.exe'}else{'C:\Browser\chrome.exe'}
        [pscustomobject]@{Name='chrome';Id=$number;Created=$stamp;Path=$path}
    }
}
function Get-Process([int]$Id) {
    if($Id -eq 99){return $null}
    $obj=[pscustomobject]@{Id=$Id;ProcessName='chrome';StartTime=$started}
    $obj|Add-Member -MemberType ScriptMethod -Name Dispose -Value {}
    return $obj
}
function Invoke-GameEcoPolicy($Entry,[int]$Expected,[int]$Target) {
    $id=[int]$Entry.Id
    if($Target -eq -1){return $script:qos[$id]}
    if(!$script:durable){throw 'no snapshot'}
    if($Target -ne 2 -and $script:denyRestore){throw 'busy'}
    if($script:qos[$id] -ne $Expected){return -2}
    $script:qos[$id]=$Target
    return $Target
}
function Write-JsonAtomic($path,$data) {
    if($script:denyJournal){throw 'read only'}
    $script:durable=$true
    [IO.File]::WriteAllText($path,($data|ConvertTo-Json -Depth 6))
}
function Read-Json($path) {return (ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($path)))}
function Restore-GameDownloads {$script:downloads++;return 'restored'}
$P3Root=Join-Path ([IO.Path]::GetTempPath()) ('BoostOptions-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($P3Root)
try {
    $GameName='Game';$P3Version='3.3.0';$BR=@{Pack='BOOST'}
    $StateFile=Join-Path $P3Root 'state.json'
    $GameFile=Join-Path $P3Root 'game.json'
    $policy=$true;$memory=16GB
    $request=ConvertFrom-Json '{"programs":["Telegram"],"ecoPrograms":["chrome"],"downloads":10,"preparePower":false,"force":true,"purge":true,"revision":"missing"}'
    Verify ((Test-DesktopGameOptions $request) -eq 16) 'memory verification after opt-in'
    $memory=32GB
    Verify (Refuses {Test-DesktopGameOptions $request}) 'large system refuses standby purge'
    $request.purge=$false
    $policy=$false
    Verify (Refuses {Test-DesktopGameOptions $request}) 'unavailable policy'
    $request.downloads=0
    $request.ecoPrograms=@('obs64')
    Verify (Refuses {Test-DesktopGameOptions $request}) 'exclude recorder'
    $request.ecoPrograms=@('OneDrive');$request.programs=@('OneDrive')
    Verify (Refuses {Test-DesktopGameOptions $request}) 'no overlap between backgrounds and closure'
    $request.ecoPrograms=@('chrome');$request.programs=@('Telegram')
    Verify (!(Test-GamePrograms @('chrome','chrome') 'eco')) 'reject duplicates'
    Verify (!(Test-GamePrograms @('cs2') 'close')) 'game not a close target'
    Verify (!(Test-GamePrograms @('Discord') 'eco')) 'voice app not throttled'
    Install-GameModule -DesktopOptions $request
    Verify ($installed -eq 1 -and $registered -eq 1 -and $reset -eq 1 -and !$locked) 'silent module install without links, tasks mocked'
    Verify ($saved.GameClose[0] -eq 'Telegram' -and $saved.GameEco[0] -eq 'chrome' -and $saved.GameForceClose) 'settings preserved at install'
    $existing=Read-Json $StateFile
    Verify (Refuses {Install-GameModule -DesktopOptions $request}) 'stale write rejected under the lock'
    Verify ($installed -eq 1 -and !$locked) 'no install after revision mismatch'
    $request.revision=Get-DesktopGameRevision
    Verify ($request.revision -match '^[A-F0-9]{64}$') 'state revision format matches GUI'
    $request.programs=@();$request.ecoPrograms=@()
    Install-GameModule -DesktopOptions $request
    Verify ($saved.GameClose.Count -eq 0 -and !$saved.GameForceClose -and !$saved.GameEco.Count) 'clear lists and force flag'
    $base=@{GameClose=@('Telegram');GameEco=@('chrome');GameForceClose=$true}
    $normal=Get-AutoGameOptions $base @{Close=$true}
    Verify ($normal.GameClose[0] -eq 'Telegram' -and !$normal.GameEco -and !$normal.GameForceClose) 'legacy profile inherits without force or EcoQoS'
    $single=Get-AutoGameOptions $base @{Close=$true;ClosePrograms=@('Spotify');Eco=$true}
    Verify ($single.GameClose[0] -eq 'Spotify' -and $single.GameEco[0] -eq 'chrome' -and !$single.GameForceClose) 'individual close list and eco'
    Verify (Refuses {Get-AutoGameOptions $base @{Close=$true;ClosePrograms=@('cmd')}}) 'no arbitrary process'
    $started=[datetime]::UtcNow;$stamp=$started.ToFileTimeUtc()
    $qos=@{1=0;2=1;3=2;4=0}
    $game=[ordered]@{OldScheme='';GameScheme='';Actions=@{}}
    $denyJournal=$true
    Verify (Refuses {Start-GameEco $single $game}) 'no policy change if journal fails'
    Verify ($qos[1] -eq 0 -and $qos[2] -eq 1) 'modes untouched on journal failure'
    $denyJournal=$false
    Start-GameEco $single $game
    Verify ($game.Eco.Count -eq 2 -and $qos[1] -eq 2 -and $qos[2] -eq 2) 'applied with previous modes recorded'
    Verify ($qos[4] -eq 0) 'library game excluded'
    $denyRestore=$true
    Verify (Refuses {Game-Off $base}) 'failed restore reported'
    Verify ([IO.File]::Exists($GameFile) -and $downloads -eq 1) 'journal remains, downloads restored independently'
    $denyRestore=$false
    [void](Game-Off $base)
    Verify ($qos[1] -eq 0 -and $qos[2] -eq 1 -and $qos[3] -eq 2 -and ![IO.File]::Exists($GameFile)) 'exact restoration and clean journal'
    $qos[1]=2
    Restore-GameEco @(@{Id=1;Name='chrome';Created=$stamp-1;Original=0})
    Verify ($qos[1] -eq 2) 'reused PID untouched'
    $qos[1]=1
    Restore-GameEco @(@{Id=1;Name='chrome';Created=$stamp;Original=0})
    Verify ($qos[1] -eq 1) 'subsequent user change retained'
    Write-Host "PASS: $checks settings, personal lists and EcoQoS checks."
} finally {
    $target=(Resolve-Path -LiteralPath $P3Root).Path
    if((Split-Path -Parent $target).TrimEnd('\') -eq (Resolve-Path -LiteralPath ([IO.Path]::GetTempPath())).Path.TrimEnd('\') -and
       (Split-Path -Leaf $target) -match '^BoostOptions-[a-f0-9]{32}$'){
        Remove-Item -LiteralPath $target -Recurse -Force
    }
}
