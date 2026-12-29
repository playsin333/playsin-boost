# Isolated Windows profiles. No game, RTSS process or registry key is opened.
$ErrorActionPreference = 'Stop'
$source = [IO.File]::ReadAllText((Join-Path (Split-Path -Parent $PSScriptRoot) 'PLAYSIN BOOST 3.0.bat'))
$tokens = $null; $errors = $null
$ast = [Management.Automation.Language.Parser]::ParseInput($source,[ref]$tokens,[ref]$errors)
if ($errors.Count) { throw ($errors[0].Message) }
function Import-TestFunctions($Tree,$Names) {
    foreach ($fn in $Tree.FindAll({param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst]},$false)) {
        if ($fn.Name -in $Names) { . ([scriptblock]::Create(($fn.Extent.Text -replace '^function ', 'function script:'))) }
    }
}
Import-TestFunctions $ast @('Get-GpuPreference','Get-SingleGameGpu','Set-SingleGameGpu','Get-SingleGameBackup','Get-SingleGameRestoreInfo','Get-SingleGameValue','Save-SingleGameValue','Show-SingleGame')
$common = [regex]::Match($source,"(?ms)^\x24CommonCode = @'\r?\n(.*?)^'@").Groups[1].Value
$shared = [Management.Automation.Language.Parser]::ParseInput($common,[ref]$tokens,[ref]$errors)
Import-TestFunctions $shared @('Read-Json','Write-JsonAtomic','Write-BoostTextAtomic','Add-BoostHistory')
$Utf8NoBom = New-Object Text.UTF8Encoding($false)
$oldLocal = $env:LOCALAPPDATA
$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$work = [IO.Path]::Combine($tempRoot,('p3g-'+[guid]::NewGuid().ToString('N').Substring(0,16)))
$script:profiles = @{}
function Get-RegValue($Key,$Name) { return $script:profiles[$Name] }
function Set-RawReg($Key,$Name,$Kind,$Value) { $script:profiles[$Name] = @{Kind=$Kind;Value=$Value} }
function Remove-RawReg($Key,$Name) { $script:profiles.Remove($Name) }
function Initialize-BoostGraphicsNative {}
Add-Type @'
public static class P3Graphics {
    public static uint Value = 75;
    public static string Name;
    public static uint ReadGameLimit(string dir,string name){Name=name;return Value;}
    public static void WriteGameLimit(string dir,string name,uint value){Name=name;Value=value;}
}
'@
function Check($Condition,$Message) { if (-not $Condition) {throw $Message}; Write-Host ('PASS: '+$Message) }
try {
    $env:LOCALAPPDATA=$work
    [void][IO.Directory]::CreateDirectory($work)
    $game=Join-Path $work "Игра O'Brien & (1).exe"
    $other=Join-Path $work 'second.exe'
    [IO.File]::WriteAllText($game,'fixture')
    $script:profiles[$other]=@{Kind='String';Value='GpuPreference=1;'}
    Save-SingleGameValue $game GPU '' -1 2 $false
    Check ((Get-SingleGameGpu $game) -eq 2) 'preference applied only to selected path'
    Save-SingleGameValue $game GPU '' 2 1 $false
    $script:profiles[$game].Value += 'AutoHDREnable=1;'
    $caught=$false
    try { Save-SingleGameValue $game GPU '' 1 0 $true } catch { $caught=$true }
    Check ($caught -and (Get-SingleGameGpu $game) -eq 1) 'changed original GPU value needs a new confirmation'
    Save-SingleGameValue $game GPU '' 1 -1 $true
    Check ($script:profiles[$game].Value -ceq 'AutoHDREnable=1;' -and (Get-SingleGameGpu $other) -eq 1) 'restore keeps other graphics fields and independent games'
    $caught=$false
    try { Save-SingleGameValue $game GPU '' 2 1 $false } catch { $caught=$true }
    Check ($caught -and (Get-SingleGameGpu $game) -eq -1) 'stale selection leaves profile untouched'
    Save-SingleGameValue $game FPS $work 75 120 $false
    Check ([P3Graphics]::Value -eq 120 -and [P3Graphics]::Name -ceq [IO.Path]::GetFileName($game)) 'RTSS uses named profile'
    Save-SingleGameValue $game FPS $work 120 75 $true
    Check ([P3Graphics]::Value -eq 75) 'RTSS restores its first limit'
    function Get-RtssDirectory { return $null }
    function Read-Line { return $game }
    $responses=New-Object 'System.Collections.Generic.Queue[int]'
    function Ask-Opt { return $responses.Dequeue() }
    function Ask { return $false }
    foreach ($answer in @(2,4,1)) { $responses.Enqueue($answer) }
    Show-SingleGame
    Check ((Get-SingleGameGpu $game) -eq -1 -and $responses.Count -eq 0) 'cancelling an edit from the actual menu leaves the game unchanged'
    function Ask { return $true }
    foreach ($answer in @(2,4,1)) { $responses.Enqueue($answer) }
    Show-SingleGame
    Check ((Get-SingleGameGpu $game) -eq 2) 'confirmed menu action changes the selected game without RTSS'
} finally {
    $env:LOCALAPPDATA=$oldLocal
    if ([IO.Path]::GetDirectoryName($work).TrimEnd('\') -eq $tempRoot.TrimEnd('\') -and [IO.Path]::GetFileName($work) -match '^p3g-[a-f0-9]{16}$' -and [IO.Directory]::Exists($work)) {
        [IO.Directory]::Delete($work,$true)
    }
}
