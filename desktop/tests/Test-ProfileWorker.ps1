# Exercise the exact build step and the PowerShell host contract from App.RunWorker.
# No console entry point, game, registry, RTSS or user profile is opened.
param([string]$WorkDirectory=[IO.Path]::GetTempPath())
$ErrorActionPreference='Stop'
$checks=0
function Assert-Worker([bool]$Ok,[string]$Label) {
    if (!$Ok) {throw "Profile worker failed: $Label"}
    $script:checks++
}
function Invoke-TestWorker([string]$Action='read',[string]$Kind='GPU',[long]$Expected=0,[long]$Target=0,[switch]$ExpectError) {
    $ps=[PowerShell]::Create()
    try {
        [void]$ps.AddScript($worker).AddParameter('GamePath',$game).AddParameter('Action',$Action).AddParameter('Kind',$Kind).AddParameter('Expected',$Expected).AddParameter('Target',$Target).AddParameter('Fixture',$fixture)
        try { $output=$ps.Invoke() }
        catch {if ($ExpectError) {return $_.Exception.Message}; throw}
        if ($ExpectError -and $ps.Streams.Error.Count) {return $ps.Streams.Error[0].ToString()}
        if ($ExpectError) {throw "Unexpected success for $Action $Kind"}
        # A caught per-field error sets HadErrors while the stream stays empty.
        # App.RunWorker must still pass the one valid JSON response to the UI.
        if ($ps.Streams.Error.Count) {throw "$Action $Kind returned errors: $($ps.Streams.Error)"}
        Assert-Worker ($output.Count -eq 1 -and $output[0] -is [string]) "$Action $Kind returns one JSON string"
        return ConvertFrom-Json -InputObject $output[0].ToString()
    } finally { $ps.Dispose() }
}
$WorkDirectory=(Resolve-Path -LiteralPath $WorkDirectory).Path
$base=Join-Path $WorkDirectory ('BoostWorker-'+[Guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($base)
try {
    $build=Join-Path (Split-Path -Parent $PSScriptRoot) 'build.py'
    & python -B -c "from pathlib import Path; import runpy,sys; runpy.run_path(sys.argv[1])['make_worker'](Path(sys.argv[2]))" $build $base
    if ($LASTEXITCODE) {throw 'Failed to generate profile.ps1'}
    $worker=[IO.File]::ReadAllText((Join-Path $base 'profile.ps1'))
    $tokens=$null
    $errors=$null
    $tree=[Management.Automation.Language.Parser]::ParseInput($worker,[ref]$tokens,[ref]$errors)
    if ($errors.Count) {throw $errors[0].Message}
    $functions=@($tree.EndBlock.Statements | Where-Object {$_ -is [Management.Automation.Language.FunctionDefinitionAst]})
    $commands=$tree.FindAll({param($n) $n -is [Management.Automation.Language.CommandAst]},$true)
    $builtins=@('Add-Type','ConvertFrom-Json','ConvertTo-Json','Get-Item','Join-Path','New-Object','Select-Object','Test-Path','Where-Object')
    foreach ($command in $commands) {
        $name=$command.GetCommandName()
        if (!$name -or ($name -notin $builtins -and $name -notin $functions.Name)) { throw "Missing embedded dependency: $name" }
    }
    Assert-Worker ('Get-SingleGameRestoreInfo' -in $functions.Name) 'restore metadata in build'
    # Replace platform adapters in memory only. Keep the actual profile conversion,
    # conflict checks, lock, backup, readback and restore functions in the worker.
    $adapters=@{
        'Open-RegBase'='{throw "Real registry disabled"}'
        'Get-RegValue'='{return $Fixture.Registry[$Name]}'
        'Set-RawReg'='{$Fixture.Registry[$Name]=@{Kind=$Kind;Value=$Value}}'
        'Remove-RawReg'='{$Fixture.Registry.Remove($Name)}'
        'Get-RtssDirectory'='{return $Fixture.Rtss}'
        'Initialize-BoostGraphicsNative'='{}'
    }
    foreach ($fn in ($functions | Sort-Object {$_.Body.Extent.StartOffset} -Descending)) {
        if (!$adapters.ContainsKey($fn.Name)) {continue}
        $body=$fn.Body.Extent
        $worker=$worker.Remove($body.StartOffset,$body.EndOffset-$body.StartOffset).Insert($body.StartOffset,$adapters[$fn.Name])
    }
    $worker=$worker.Replace('param([string]$GamePath','param([hashtable]$Fixture,[string]$GamePath')
    $worker=$worker.Replace('$env:LOCALAPPDATA','$Fixture.Root')
    $worker=$worker.Replace('[P3Graphics]::ReadGameLimit($Rtss,[IO.Path]::GetFileName($Exe))','[uint32]$Fixture.Fps')
    $worker=$worker.Replace('[P3Graphics]::WriteGameLimit($Rtss,[IO.Path]::GetFileName($Exe),[uint32]$Value)','$Fixture.Fps=[uint32]$Value')
    $worker=$worker.Replace('[Diagnostics.Process]::GetProcessesByName("RTSS")','@()')
    if ($worker -match 'RegistryKey|\[P3Graphics\]|Diagnostics\.Process|Add-Type|\$env:') {throw 'Unmocked platform access in worker'}
    Assert-Worker ($worker.Contains('Join-Path $Fixture.Root')) 'backup path isolated'
    $game=Join-Path $base 'Game.exe'
    [IO.File]::WriteAllText($game,'fixture')
    $fixture=@{Root=$base;Rtss=(Join-Path $base 'RTSS');Fps=144;Registry=@{}}
    $fixture.Registry[$game]=@{Kind='String';Value='Other=1;'}
    $r=Invoke-TestWorker
    Assert-Worker (!$r.missing -and !$r.rtssRunning -and $r.gpu -eq -1 -and $r.fps -eq 144) 'initial profile'
    Assert-Worker (!$r.gpuBackup -and !$r.fpsBackup -and !$r.gpuNote -and !$r.fpsNote) 'no backup yet'
    $r=Invoke-TestWorker save GPU -1 2
    Assert-Worker ($r.gpu -eq 2 -and $r.gpuBackup -and $r.gpuRestore.original -eq -1) 'GPU save and preview'
    Assert-Worker ($r.gpuRestore.scope -and $r.gpuRestore.target -and $r.gpuRestore.at) 'GPU metadata for the UI'
    $r=Invoke-TestWorker save GPU 2 1
    Assert-Worker ($r.gpuRestore.original -eq -1 -and $r.gpu -eq 1) 'retain first GPU backup'
    $reason=Invoke-TestWorker save GPU 2 0 -ExpectError
    Assert-Worker ($reason -and $fixture.Registry[$game].Value -eq 'Other=1;GpuPreference=1;') 'stale edit does not write'
    $r=Invoke-TestWorker save FPS 144 165
    Assert-Worker ($r.fps -eq 165 -and $r.fpsBackup -and $r.fpsRestore.original -eq 144) 'FPS save and preview'
    Assert-Worker ($r.fpsRestore.target -eq '144 FPS' -and $r.fpsRestore.scope.Contains('Game.exe') -and $r.fpsRestore.at) 'FPS metadata for the UI'
    $original=$game
    $game=Join-Path $base 'other\Game.exe'
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $game))
    [IO.File]::WriteAllText($game,'fixture')
    $r=Invoke-TestWorker
    Assert-Worker ($r.fpsBackup -and !$r.gpuBackup -and $r.gpu -eq -1) 'same filename shares only FPS'
    $reason=Invoke-TestWorker restore FPS 165 75 -ExpectError
    Assert-Worker ($reason -and $fixture.Fps -eq 165) 'stale restore preview cannot replace the shared FPS limit'
    $r=Invoke-TestWorker restore FPS 165 144
    Assert-Worker ($r.fps -eq 144 -and !$r.fpsBackup) 'FPS restored through shared profile'
    $game=$original
    $profiles=Join-Path $base 'PLAYSIN333\GameProfiles'
    $backup=(Get-ChildItem -LiteralPath $profiles -Filter 'GPU-*.json' -File).FullName
    [IO.File]::WriteAllText($backup,'{"Schema":1,"Kind":"GPU","Original":99}')
    $r=Invoke-TestWorker
    Assert-Worker ($r.gpu -eq 1 -and !$r.gpuBackup -and $r.gpuRestoreNote) 'bad backup reported without hiding live value'
    $reason=Invoke-TestWorker restore GPU 1 -ExpectError
    Assert-Worker ($reason -and [IO.File]::Exists($backup)) 'damaged backup retained'
    [IO.File]::WriteAllText($backup,'{"Schema":1,"Kind":"GPU","Original":-1}')
    [IO.File]::Delete($game)
    $r=Invoke-TestWorker
    Assert-Worker ($r.missing -and $r.gpuBackup -and !$r.gpuRestore.at -and $r.fpsNote) 'legacy GPU backup without date or EXE'
    $reason=Invoke-TestWorker restore GPU 1 0 -ExpectError
    Assert-Worker ($reason -and [IO.File]::Exists($backup) -and $fixture.Registry[$game].Value -eq 'Other=1;GpuPreference=1;') 'different GPU backup after preview leaves the profile and file intact'
    $r=Invoke-TestWorker restore GPU 1 -1
    Assert-Worker ($r.gpu -eq -1 -and !$r.gpuBackup -and $fixture.Registry[$game].Value -eq 'Other=1;') 'restore GPU without removing other tokens'
    $fixture.Rtss=$null
    $game=Join-Path $base 'other\Game.exe'
    $r=Invoke-TestWorker
    Assert-Worker (!$r.missing -and $r.fpsNote -and $null -eq $r.fps -and $r.gpu -eq -1) 'RTSS absent'
    $r=Invoke-TestWorker save GPU -1 0
    Assert-Worker ($r.fpsNote -and $null -eq $r.fps -and $r.gpu -eq 0 -and $r.gpuBackup) 'GPU save survives absent RTSS'
    $r=Invoke-TestWorker restore GPU 0 -1
    Assert-Worker ($r.fpsNote -and $r.gpu -eq -1 -and !$fixture.Registry.ContainsKey($game)) 'GPU restore survives absent RTSS'
    $fixture.Rtss=Join-Path $base 'RTSS'
    $fixture.Registry[$game]=@{Kind='String';Value='GpuPreference=unknown;'}
    $r=Invoke-TestWorker save FPS 144 0
    Assert-Worker ($r.gpuNote -and $null -eq $r.gpu -and $r.fps -eq 0 -and $r.fpsBackup) 'FPS save survives unknown GPU token'
    Write-Host "PASS: $checks embedded profile checks."
} finally {
    $target=(Resolve-Path -LiteralPath $base).Path
    if ((Split-Path -Parent $target).TrimEnd('\') -eq $WorkDirectory.TrimEnd('\') -and
        (Split-Path -Leaf $target) -match '^BoostWorker-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $target -Recurse -Force
    }
}
