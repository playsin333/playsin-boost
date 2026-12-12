# Exercise the shipped functions using temporary files and simulated Windows results.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$source = [IO.File]::ReadAllText((Join-Path $repo 'PLAYSIN BOOST 3.0.bat'))
function Import-FixtureFunctions($Text, $Names) {
    $tokens=$null; $errors=$null
    $tree=[Management.Automation.Language.Parser]::ParseInput($Text,[ref]$tokens,[ref]$errors)
    if ($errors.Count) { throw $errors[0] }
    foreach ($fn in $tree.FindAll({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst]},$false)) {
        if ($Names -contains $fn.Name) { . ([scriptblock]::Create(($fn.Extent.Text -replace '^function ', 'function script:'))) }
    }
}
function Verify($Value,$Message) { if (-not $Value) { throw $Message }; Write-Host ('PASS: '+$Message) }
function MustFail($Action,$Pattern) {
    try { & $Action } catch { Verify ($_.Exception.Message -match $Pattern) $_.Exception.Message; return }
    throw 'Expected operation to stop'
}
Import-FixtureFunctions $source @('Test-SameUser','Install-Program','Get-OneDriveInfo','Select-FrameLimit')
$common=[regex]::Match($source,"(?ms)^\x24CommonCode = @'\r?\n(.*?)^'@").Groups[1].Value
Import-FixtureFunctions $common @('Read-Json','Read-BoostState','Read-StateDocument','Read-RegistryBackup','Write-BoostTextAtomic')
$rollback=[regex]::Match($source,"(?ms)^\x24RollbackBody = @'\r?\n(.*?)^'@").Groups[1].Value
Import-FixtureFunctions $rollback @('Main')
$work=[IO.Path]::Combine([IO.Path]::GetTempPath(),('p3r-'+[guid]::NewGuid().ToString('N')))
[void][IO.Directory]::CreateDirectory($work)
try {
    $Utf8NoBom=[Text.UTF8Encoding]::new($false)
    $scriptFile=Join-Path $work 'rollback.bat'
    Write-BoostTextAtomic $scriptFile 'first'
    Write-BoostTextAtomic $scriptFile 'second'
    Verify (([IO.File]::ReadAllText($scriptFile) -ceq 'second') -and ([IO.File]::ReadAllText($scriptFile+'.bak') -ceq 'first')) 'atomic replacement keeps prior helper'
    $StateFile=Join-Path $work 'state.json'; $RegFile=Join-Path $work 'registry.json'
    Write-BoostTextAtomic $StateFile '{"Product":"BOOST","Version":"3.0.18","Created":"2026-11-27T15:00:00Z","Runs":["2026-11-27T15:00:00Z"],"RolledBack":false}'
    function Test-Admin { return $true }
    function Enter-BoostLock {}
    function Ask($question) { return $question -like 'Откатываем*' }
    function Set-NoQuickEdit {}
    function Show-Head {}
    function Section {}
    function Wait-Key {}
    function Write-LogFile {}
    function Add-BoostHistory {}
    function Log($kind,$message) { if ($kind -eq 'ERR') { $script:Count.ERR++ } }
    $script:Count=@{ERR=0}
    MustFail { Main } 'бэкап реестра'
    Write-BoostTextAtomic $RegFile '{"Items":{}}'
    MustFail { Main } 'бэкап реестра'
    Write-BoostTextAtomic $RegFile '{"Items":[]}'
    $Desktop=$work; $GameFile=Join-Path $work 'game'; $GameFlag=Join-Path $work 'flag'
    $GameName='game';$RollbackName='undo'; $TaskGame='fixture'; $TaskAfter='after';$TaskReset='reset'
    function Get-ScheduledTask { return @{TaskName='fixture'} }
    function Unregister-ScheduledTask { throw 'denied' }
    function Undo-Tasks {}; function Undo-Power {}; function Undo-Bcd {}; function Undo-Nvidia {}
    function Undo-RtssFrameLimit {}; function Undo-Misc {}; function Undo-Info {}
    function Save-StateObj { throw 'Partial recovery must not be finalized' }
    $link=Join-Path $Desktop 'undo.lnk'
    [IO.File]::WriteAllText($link,'fixture')
    Verify (((Main) -eq 1) -and [IO.File]::Exists($link)) 'failed task removal leaves recovery available'
    function Get-CimInstance { throw 'fixture unavailable' }
    Verify (-not (Test-SameUser)) 'unknown account blocks setup'
    function Read-Line { return '' }
    Verify ($null -eq (Select-FrameLimit @{} $false)) 'Enter keeps the current FPS limit'
    $ProgDir=$work
    function Find-DownloadUrl { return 'https://example.invalid/fixture.exe' }
    function Save-Download { return 'fixture.exe' }
    function Get-AuthenticodeSignature { return @{Status='Valid'} }
    function Start-Process {
        $p=[pscustomobject]@{ExitCode=$script:exitStatus}
        $p | Add-Member ScriptMethod WaitForExit {param($timeout) return $script:finished}
        $p | Add-Member ScriptMethod Dispose {}
        return $p
    }
    $program=@{Title='fixture'; Site='fixture'; Id='fixture'}
    $script:finished=$false; $script:exitStatus=0
    MustFail { Install-Program $program '' } 'ожидания'
    $script:finished=$true; $script:exitStatus=123
    MustFail { Install-Program $program '' } '123'
    function Get-RegValue($path,$name) { if ($name -eq 'UserFolder') { return @{Value=$work} } }
    function Get-RegSubKeys { return 'fixture' }
    function Get-ChildItem($LiteralPath) {
        if ($LiteralPath -eq $work) {
            if ($script:denied) { throw 'denied' }
            for ($i=0;$i -lt 2000;$i++) { [pscustomobject]@{Attributes=0} }
            [pscustomobject]@{Attributes=0x400000}
        }
    }
    Verify ((Get-OneDriveInfo).Block -match 'по запросу') 'cloud data after the first 2000 files blocks removal'
    $script:denied=$true
    Verify ((Get-OneDriveInfo).Block -match 'проверить') 'incomplete OneDrive scan blocks removal'
    # The installer can exit successfully before removal is actually visible.
    Import-FixtureFunctions $source @('Invoke-Apps')
    function Get-OneDriveInfo { @{Block='';Setups=@('fixture.exe');Installed=$script:stillInstalled} }
    function Get-Process {}
    function Save-State {}
    $State=@{}; $script:Count.ERR=0; $script:finished=$true; $script:exitStatus=0; $script:stillInstalled=$true
    $answers=@{Junk=@();OneDrive=$true}
    Invoke-Apps @{} $answers @{}
    Verify (-not $State.OneDriveRemoved -and $script:Count.ERR -eq 1) 'OneDrive still present is not reported as removed'
    $script:stillInstalled=$false
    Invoke-Apps @{} $answers @{}
    Verify $State.OneDriveRemoved 'removal is recorded after successful exit and post-check'

    Import-FixtureFunctions $rollback @('Undo-Misc')
    function Undo-MemoryCompression {}
    function Get-RegValue { return @{Kind='String';Value=''} }
    $script:defaultRemoved=$false; $script:keyDeleted=$false
    function Remove-RawReg($path,$name) {
        if (($path -notlike '*\InprocServer32') -or $name -cne '') { throw 'Unexpected registry target' }
        $script:defaultRemoved=$true
    }
    $leaf=[pscustomobject]@{SubKeyCount=0; ValueCount=1}
    $leaf | Add-Member ScriptMethod Close {}
    $parent=[pscustomobject]@{}
    $parent | Add-Member ScriptMethod OpenSubKey {param($name) return $leaf}
    $parent | Add-Member ScriptMethod DeleteSubKey {param($name,$throw) if ($name -cne 'InprocServer32') {throw 'unexpected key'}; $script:keyDeleted=$true}
    $parent | Add-Member ScriptMethod Close {}
    $base=[pscustomobject]@{}
    $base | Add-Member ScriptMethod OpenSubKey {param($name,$writable) return $parent}
    $base | Add-Member ScriptMethod Close {}
    function Open-RegBase { return $base }
    $script:Count.ERR=0
    Undo-Misc @{ClassicMenu=$true}
    Verify ($script:defaultRemoved -and -not $script:keyDeleted -and $script:Count.ERR -eq 0) 'menu rollback keeps unrelated registry values'
    $leaf.ValueCount=0
    Undo-Misc @{ClassicMenu=$true}
    Verify $script:keyDeleted 'only the empty InprocServer32 leaf is removed'

} finally {
    if ([IO.Path]::GetDirectoryName($work).TrimEnd('\') -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($work) -match '^p3r-[a-f0-9]{32}$') {
        [IO.Directory]::Delete($work,$true)
    }
}
