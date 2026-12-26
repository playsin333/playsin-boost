# Windows commands are intercepted. The private fixture contains only generated files.
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$work=Join-Path ([IO.Path]::GetTempPath()) ('p3g-'+[guid]::NewGuid().ToString('N').Substring(0,12))
[void][IO.Directory]::CreateDirectory($work)
$saved=@($env:P3_NOMAIN,$env:P3_SELF,$env:SystemDrive,$env:ProgramData,$env:LOCALAPPDATA,$env:P3_ARG)
$script:checks=0
function Check($condition,$text) {
    if (-not $condition) { throw ('FAIL: '+$text) }
    $script:checks++
    Write-Host ('PASS: '+$text)
}
function Expect-GameError($action,$text) {
    $caught=$false
    try { [void](& $action) } catch { $caught=$true }
    Check $caught $text
}
try {
    $env:P3_NOMAIN='1'
    $env:P3_SELF=Join-Path $root 'PLAYSIN BOOST 3.0.bat'
    $env:SystemDrive=$work; $env:ProgramData=$work; $env:LOCALAPPDATA=$work
    $source=[IO.File]::ReadAllText($env:P3_SELF)
    . ([scriptblock]::Create($source.Replace("[Environment]::GetFolderPath('Desktop')",'$work')))
    [void][IO.Directory]::CreateDirectory($P3Root)
    $errors=$null
    $tree=[Management.Automation.Language.Parser]::ParseInput($GameBody,[ref]$null,[ref]$errors)
    if ($errors.Count) {throw $errors[0].Message}
    foreach ($fn in $tree.EndBlock.Statements) {
        if ($fn -is [Management.Automation.Language.FunctionDefinitionAst]) {. ([scriptblock]::Create($fn.Extent.Text))}
    }
    function Start-Process {throw 'No game or other executable may be launched'}
    function Invoke-Native($Exe,$ArgList) {
        if ($Exe -ne 'powercfg.exe' -or $ArgList[0] -ne '/setactive') {throw 'Unexpected native call'}
        $script:active=$ArgList[1];$script:switches++
        return @{Code=0;Out=''}
    }
    function Get-ActiveScheme {return $script:active}
    function Test-SchemeExists {return $true}
    function Test-OnAc {return $true}
    function Get-GameDownloadPolicy {return $null}
    function Test-Admin {return $true}
    function Set-NoQuickEdit {}
    function Section {}
    function Log {}
    function Apply-Reg {}
    function Get-HagsCapability {return @{Known=$false}}
    function Get-GameExes {return @('C:\Games\cs2.exe','C:\Games\dota2.exe')}
    function Select-FrameLimit {return $null}
    function Get-RegValue($key,$name) {
        if ($script:registry.ContainsKey($name)) {return @{Kind='String';Value=$script:registry[$name]}}
    }
    function Set-Reg($key,$name,$kind,$value) {$script:registry[$name]=$value; $script:writes++}
    function Set-RawReg($key,$name,$kind,$value) {Set-Reg $key $name $kind $value}
    function Remove-RawReg($key,$name) {$script:registry.Remove($name)}
    function Ask-Multi {return $script:pick}
    function Ask($question) {return ($script:yes -and ($question -like 'Предпочитать*' -or $question -like 'Вернуть исходное предпочтение*'))}
    $hw=@{HasDGpu=$true;IsLaptop=$true;MultiGpu=$true;IsWin11=$false}
    $script:registry=@{'C:\Games\cs2.exe'='Other=keep;GpuPreference=1;';'C:\Games\dota2.exe'='GpuPreference=0;'}
    $script:writes=0
    foreach ($scenario in @('empty','decline','accept')) {
        $script:pick=@()
        if ($scenario -ne 'empty') {$script:pick=@(1)}
        $script:yes=($scenario -eq 'accept')
        $profiles=@(Select-GameProfiles $hw)
        Invoke-VideoTweaks $hw 'Laptop' @{} @{KeepCapture=$true;GameProfiles=$profiles}
        Invoke-GameProfiles $profiles
        Check ($script:registry['C:\Games\dota2.exe'] -eq 'GpuPreference=0;') ($scenario+' keeps the second game unchanged')
        if ($script:yes) {
            Check ($script:writes -eq 1 -and $script:registry['C:\Games\cs2.exe'] -eq 'Other=keep;GpuPreference=2;') 'only the confirmed GPU entry changes'
        } else {Check ($script:writes -eq 0) ($scenario+' means zero GPU writes')}
    }
    $ctx=@{GameClose=@('Spotify');GameForceClose=$true;Closable=@('Telegram');OneDrive=@{}}
    $auto=Get-Answers $hw 'Laptop' @{} $ctx 'Rec' @('interface')
    $report=@(Show-Answers $hw 'Laptop' @{} $ctx $auto)
    Check ($auto.GameForceClose -and ($report -join ' ') -match 'Spotify.*Принудительное.*да') 'automatic preview reflects the existing manual closure rules'
    $manual=Get-Answers $hw 'Laptop' @{} $ctx 'Manual' @('interface')
    Check (($manual.GameClose -join ',') -eq 'Telegram' -and -not $manual.GameForceClose) 'editing the app list resets force-close permission'

    $script:oldExe=Join-Path $work 'former.exe'
    function Read-Line {return $script:oldExe}
    $script:registry[$script:oldExe]='AutoHDREnable=1;GpuPreference=1;'
    Save-SingleGameValue $script:oldExe GPU '' 1 2 $false
    $script:yes=$false
    Show-SingleGame
    Check ((Get-SingleGameGpu $script:oldExe) -eq 2) 'declining recovery of a missing game leaves the current GPU value untouched'
    $script:yes=$true
    Show-SingleGame
    Check ($script:registry[$script:oldExe] -eq 'AutoHDREnable=1;GpuPreference=1;') 'an old path can restore just its original GPU setting'
    Expect-GameError {Show-SingleGame} 'missing EXE without a backup cannot create or edit a profile'

    $st=@{Product='BOOST';Version='3.1.0';Created='2026-11-27T15:00:00Z';Runs=@('2026-11-27T15:00:00Z');RolledBack=$false;
        GamePowerEnabled=$true;GameScheme='game';NewScheme='daily';GameDownloadPercent=10;GameClose=@('Telegram');GameForceClose=$true;
        GameRoots=@('C:\Steam\steamapps\common');GameProcs=@('cs2.exe','javaw.exe');GameProfiles=@(@{Path='D:\Custom\game.exe'})}
    Write-JsonAtomic $StateFile $st
    $lib=Join-Path $work 'playsin boost'
    [void][IO.Directory]::CreateDirectory($lib)
    [IO.File]::WriteAllText((Join-Path $lib 'library.json'),'["C:\\Games\\extra.exe"]')
    $paths=@(Get-GameLibrary $st)
    Check ($paths.Count -eq 2 -and $paths -contains 'C:\Games\extra.exe' -and $paths -contains 'D:\Custom\game.exe') 'desktop and manual profile paths are both recognized'
    $extra=[pscustomobject]@{Id=77;ProcessName='extra';Path='C:\Games\extra.exe'}
    $other=[pscustomobject]@{Id=78;ProcessName='extra';Path='D:\Apps\extra.exe'}
    $cs2=[pscustomobject]@{Id=79;ProcessName='cs2';Path='C:\Games\cs2.exe';MainWindowHandle=1}
    $java=[pscustomobject]@{Id=80;ProcessName='javaw';Path='C:\Tools\javaw.exe';MainWindowHandle=1}
    $wall=[pscustomobject]@{Id=81;ProcessName='wallpaper64';Path='C:\Steam\steamapps\common\wallpaper_engine\wallpaper64.exe';MainWindowHandle=1}
    $helper=[pscustomobject]@{Id=83;ProcessName='unrelated_service';Path='C:\Steam\steamapps\common\tools\unrelated_service.exe';MainWindowHandle=[IntPtr]::Zero}
    $tg=[pscustomobject]@{Id=82;ProcessName='Telegram';HasExited=$false}
    $tg | Add-Member ScriptMethod CloseMainWindow {$script:asked++;return $false}
    $script:asked=0; $script:killed=0; $script:elapsed=0; $script:switches=0
    $script:active='daily'; $script:processes=@($extra,$other,$cs2,$java,$wall,$tg,$helper)
    function Get-Process {return $script:processes}
    function Stop-Process {$script:killed++}
    function Start-Sleep([int]$Seconds) {
        $script:elapsed+=$Seconds
        if ($script:elapsed -gt 620) {throw 'No timeout in game watch'}
        if ($script:elapsed -ge 5) { $script:processes=@($java,$wall,$other) }
        if ($script:elapsed -eq 3 -or $script:elapsed -eq 1) { $script:snapshot=Read-Json $GameFile }
    }
    Check ((@(Get-GameProcs $st '' $paths).Id -join ',') -eq '77,79') 'unrelated Java, wallpaper and same-name processes cannot keep a session alive'
    Check ((@(Get-GameProcs $st $extra.Path).Id -join ',') -eq '77') 'auto matches only its exact full path'
    $request=@{Schema=1;Path=$extra.Path;Power=$true;Downloads=$true;Close=$true}
    $file=Join-Path $P3Root 'auto-request.json'
    function Publish-Fixture($obj) { [IO.File]::WriteAllText($file,($obj|ConvertTo-Json -Compress)) }
    Publish-Fixture $request
    [IO.File]::SetLastWriteTimeUtc($file,[datetime]::UtcNow.AddMinutes(-2))
    Expect-GameError {Receive-AutoGameRequest} 'expired request rejected'
    Check (-not [IO.File]::Exists($file)) 'expired request consumed'
    foreach ($bad in @(@{Path='extra.exe'},@{Close='true'},@{Schema=0})) {
        $incorrect=$request.Clone()
        foreach ($k in $bad.Keys) {$incorrect[$k]=$bad[$k]}
        Publish-Fixture $incorrect
        Expect-GameError {Receive-AutoGameRequest} 'invalid request cannot launch a session'
    }
    Publish-Fixture $request
    $valid=Receive-AutoGameRequest
    Expect-GameError {Receive-AutoGameRequest} 'request consumed exactly once'
    $off=Get-AutoGameOptions $st @{Power=$false;Downloads=$false;Close=$false}
    Check (-not $off.GameScheme -and -not $off.GameDownloadPercent -and -not $off.GameClose.Count -and -not $off.GameForceClose) 'disabled options never inherit configured actions'
    $enabled=Get-AutoGameOptions $st $valid
    Check ($enabled.GameScheme -eq 'game' -and $enabled.GameDownloadPercent -eq 10 -and $enabled.GameClose[0] -eq 'Telegram' -and -not $enabled.GameForceClose) 'automation can only use configured power, download and normal closure'
    $unconfigured=Get-AutoGameOptions @{} $valid
    Check (-not $unconfigured.GameScheme -and -not $unconfigured.GameDownloadPercent -and -not $unconfigured.GameClose.Count) 'requests cannot create options missing from the installation'
    $script:processes=@($other)
    Expect-GameError {Start-GameSession $valid} 'same filename in another directory is not sufficient'
    Check (-not (Test-Path -LiteralPath $GameFile) -and $script:switches -eq 0) 'no journal or changes for a missing process'
    $script:processes=@($extra,$other,$cs2,$java,$wall,$tg)
    $result=Start-GameSession $valid
    Check ($result -eq 0 -and $script:snapshot.AutoPath -eq $extra.Path -and $script:snapshot.ProcessId -eq 77 -and $script:snapshot.ProcessName -eq 'extra') 'automatic session journals the selected executable and PID'
    Check ($script:switches -eq 2 -and $script:active -eq 'daily' -and -not (Test-Path -LiteralPath $GameFile) -and $script:elapsed -lt 12) 'worker returns power after that executable exits, without the desktop app'
    Check ($script:asked -eq 1 -and $script:killed -eq 0) 'auto never force-closes processes, even with manual permission'
    $history=Read-Json (Join-Path $P3Root 'history.json')
    Check ($history.items[0].category -eq 'game' -and $history.items[0].game -eq $extra.Path -and $history.items[0].detail -match 'питания восстановлена') 'session history includes the game path and actual restoration result'
    $script:elapsed=0; $script:processes=@($extra,$wall,$java)
    Write-JsonAtomic $GameFile @{OldScheme='daily';GameScheme=''}
    $reason=Watch-Game $st
    Check ($script:snapshot.GamePath -eq $extra.Path -and $script:snapshot.ProcessId -eq 77 -and $script:elapsed -eq 30) 'manual desktop-library game exits despite remaining background processes'
    $script:elapsed=0
    $reason=Watch-Game $st
    Check ($script:elapsed -eq 600 -and $reason -match '10') 'manual mode times out after ten minutes without a game'
    Write-JsonAtomic $GameFile @{OldScheme='daily';GameScheme='game'}
    $script:active=$null
    Expect-GameError {Game-Off $st} 'unknown active scheme cannot report success'
    Check ([IO.File]::Exists($GameFile)) 'failed power read retains the journal'
    $script:active='game';$before=$script:switches
    $result=Start-GameSession $null
    Check ($result -eq 0 -and $script:active -eq 'daily' -and $script:switches -eq $before+1 -and -not [IO.File]::Exists($GameFile)) 'recovery does not immediately turn the session back on'
    Write-JsonAtomic $GameFile @{OldScheme='daily';GameScheme='game'}
    $script:active='manual';$env:P3_ARG='reset'
    $result=Main
    Check ($result -eq 0 -and $script:active -eq 'manual' -and -not [IO.File]::Exists($GameFile)) 'explicit reset preserves a later manual power choice'
    $script:registered=@()
    function New-ScheduledTaskAction($Execute,$Argument,$WorkingDirectory) {return @{argument=$Argument}}
    function New-ScheduledTaskPrincipal {return @{}}
    function New-ScheduledTaskSettingsSet($MultipleInstances) {return @{mode=$MultipleInstances}}
    function New-ScheduledTaskTrigger {return @{}}
    function Register-ScheduledTask($TaskName,$Action,$Settings,$Trigger) {
        $text=[Text.Encoding]::Unicode.GetString([Convert]::FromBase64String(($Action.argument -split ' ')[-1]))
        $script:registered+=@{name=$TaskName;mode=$Settings.mode;command=$text;login=($null -ne $Trigger)}
    }
    Register-GameRecoveryTask $st
    $resetTask=$script:registered[0];$autoTask=$script:registered[1]
    Check ($resetTask.name -eq 'PLAYSIN333_BOOST_gamereset' -and $resetTask.login -and $resetTask.command.Contains("P3_ARG='reset'")) 'reset is installed and runs on login'
    Check ($autoTask.name -eq 'PLAYSIN333_BOOST_auto' -and -not $autoTask.login -and $autoTask.mode -eq 'IgnoreNew' -and $autoTask.command.Contains("P3_ARG='auto'")) 'auto is on demand and cannot toggle in parallel'
    Check ($RollbackBody.Contains('$TaskAuto') -and $GameBody.Contains('# BOOST_AUTO_V1')) 'new tasks are covered by rollback and desktop detection'
    Write-Host ('SUCCESS: '+$script:checks+' game checks with isolated system commands')
} finally {
    if (Get-Command Exit-BoostLock -ErrorAction SilentlyContinue) {Exit-BoostLock}
    $env:P3_NOMAIN=$saved[0];$env:P3_SELF=$saved[1];$env:SystemDrive=$saved[2];$env:ProgramData=$saved[3];$env:LOCALAPPDATA=$saved[4];$env:P3_ARG=$saved[5]
    if ([IO.Path]::GetDirectoryName($work).TrimEnd('\') -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($work) -match '^p3g-[a-f0-9]{12}$') {
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    }
}
