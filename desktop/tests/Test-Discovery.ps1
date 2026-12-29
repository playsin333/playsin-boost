# Run the app's embedded, read-only discovery pipeline entirely against fixtures.
$ErrorActionPreference='Stop'
$root=Join-Path ([IO.Path]::GetTempPath()) ('BoostFind-'+[Guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($root)
$checks=0
function Check-Search([bool]$Value,[string]$Label) {
    if (!$Value) { throw ('Discovery failed: '+$Label) }
    $script:checks++
}
function Search-Fixtures([bool]$Cancel) {
    $ps=[PowerShell]::Create()
    try {
        $token=[Threading.CancellationToken]::new($Cancel)
        [void]$ps.AddScript($worker).AddParameter('Drives',[string[]]@($root.Substring(0,2))).AddParameter('Token',$token).AddParameter('Root',$root)
        $out=$ps.Invoke()
        if ($ps.Streams.Error.Count) { throw ($ps.Streams.Error[0].ToString()) }
        Check-Search ($out.Count -eq 1 -and $out[0] -is [string]) 'one JSON payload from the native bridge'
        return ConvertFrom-Json -InputObject $out[0]
    } finally { $ps.Dispose() }
}
try {
    $build=Join-Path (Split-Path -Parent $PSScriptRoot) 'build.py'
    & python -B -c "from pathlib import Path; import runpy,sys; runpy.run_path(sys.argv[1])['make_worker'](Path(sys.argv[2]))" $build $root
    if ($LASTEXITCODE) {throw 'Failed to generate discovery.ps1'}
    $worker=[IO.File]::ReadAllText((Join-Path $root 'discovery.ps1'))
    $tokens=$null; $errors=$null
    $ast=[Management.Automation.Language.Parser]::ParseInput($worker,[ref]$tokens,[ref]$errors)
    if ($errors.Count) {throw $errors[0].Message}
    foreach ($fn in @($ast.EndBlock.Statements|Where-Object {$_ -is [Management.Automation.Language.FunctionDefinitionAst]}|Sort-Object {$_.Body.Extent.StartOffset} -Descending)) {
        $body=if ($fn.Name -eq 'Get-RegValue') { '{return @{Value=(Join-Path $Root "Steam")}}' }
            elseif ($fn.Name -in 'Split-RegPath','Open-RegBase') {'{throw "Unexpected registry access"}'} else { continue }
        $part=$fn.Body.Extent
        $worker=$worker.Remove($part.StartOffset,$part.EndOffset-$part.StartOffset).Insert($part.StartOffset,$body)
    }
    $worker=$worker.Replace('param([string[]]$Drives','param([string]$Root,[string[]]$Drives').Replace('$env:ProgramData','$Root')
    $worker=$worker.Replace('[string]$drv.DeviceID +','[string]$Root +')
    $worker=$worker.Replace("Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction Stop","throw 'Unexpected drive enumeration'")
    if ($worker -match '\$env:|\$drv\.DeviceID|RegistryKey|Get-CimInstance|Start-Process|Set-Item') {throw 'Unmocked platform access'}
    $steam=Join-Path $root 'Steam\steamapps'
    $second=Join-Path $root 'Steam library'
    $absent=Join-Path $root 'absent'
    $manifest=Join-Path $root 'Epic\EpicGamesLauncher\Data\Manifests'
    $game=Join-Path $root 'Epic\Example'
    foreach ($path in @((Join-Path $steam 'common\Dota 2'),(Join-Path $steam 'common\Steamworks Shared'),
        (Join-Path $second 'steamapps\common\Dota 2'),(Join-Path $root 'Riot Games\Riot Client'),(Join-Path $root 'Riot Games\VALORANT'),$manifest,$game)) {
        [void][IO.Directory]::CreateDirectory($path)
    }
    $libraries=@($second,$absent,$second,'\\offline\no-network\Steam')|ForEach-Object {'"path" "'+$_.Replace('\','\\')+'"'}
    [IO.File]::WriteAllLines((Join-Path $steam 'libraryfolders.vdf'),[string[]]$libraries)
    [IO.File]::WriteAllText((Join-Path $manifest 'broken.item'),'{')
    [IO.File]::WriteAllText((Join-Path $manifest 'ok.item'),(@{InstallLocation=$game;DisplayName='My game';LaunchExecutable='Bin/Example.exe'}|ConvertTo-Json))
    [IO.File]::WriteAllText((Join-Path $manifest 'incomplete.item'),(@{InstallLocation=$game;DisplayName='Pending';bIsIncompleteInstall=$true}|ConvertTo-Json))
    $result=Search-Fixtures $false
    Check-Search ($result.folders.Count -eq 4) 'two Steam libraries, Riot and Epic only'
    Check-Search (@($result.folders|Where-Object {$_.Source -eq 'Steam' -and $_.Title -eq 'Dota 2'}).Count -eq 2) 'identical games on different library paths'
    Check-Search ($result.folders.Title -contains 'VALORANT' -and $result.folders.Title -notcontains 'Riot Client') 'Riot launcher excluded'
    Check-Search (($result.folders|Where-Object Source -eq 'Epic').Launch -eq 'Bin/Example.exe') 'exact Epic relative path'
    Check-Search ($result.issues -eq 4) 'disconnected, nonlocal, damaged and incomplete libraries do not hide results'
    Check-Search ($result.names -contains 'dota2.exe' -and $result.names -contains 'cs2.exe') 'shared game list'
    $cancelled=Search-Fixtures $true
    Check-Search ($cancelled.folders.Count -eq 0) 'cancelled discovery does not return games'
    Write-Output "PASS: $checks library discovery checks."
} finally {
    $base=[IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')+'\'
    if ([IO.Path]::GetFullPath($root).StartsWith($base,[StringComparison]::OrdinalIgnoreCase) -and [IO.Path]::GetFileName($root) -match '^BoostFind-[0-9a-f]{32}$') {
        [IO.Directory]::Delete($root,$true)
    }
}
