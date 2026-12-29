param([Parameter(Mandatory=$true)][string]$Runner)
$ErrorActionPreference='Stop'
# Extract only file serializers and parsers. The BAT entry point is never run.
$project=Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$text=[IO.File]::ReadAllText((Join-Path $project 'PLAYSIN BOOST 3.0.bat'))
$common=[regex]::Match($text,"(?ms)^\x24CommonCode = @'\r?\n(.*?)^'@").Groups[1].Value
$nested=[regex]::Match($text,"(?ms)^\x24NestedCode = @'\r?\n(.*?)^'@").Groups[1].Value
$wanted=@('Get-GameDigest','Write-GameJournal','Read-StateDocument','Get-BoostPairPath','Get-BoostPairDigest','Read-BoostPair','Test-BoostPairView',
    'Test-InitialBoostPair','Write-BoostPair','Read-BoostState','Read-RegistryBackup','Write-JsonAtomic','Write-BoostTextAtomic','Read-Json')
$definitions=@{}
foreach($part in @($common,$nested,$text)){
    $tokens=$null
    $errors=$null
    $ast=[Management.Automation.Language.Parser]::ParseInput($part,[ref]$tokens,[ref]$errors)
    if($errors.Count){throw $errors[0].Message}
    foreach($fn in $ast.EndBlock.Statements){
        if($fn -is [Management.Automation.Language.FunctionDefinitionAst] -and $fn.Name -in $wanted){
            $definitions[$fn.Name]=$fn.Extent.Text
        }
    }
}
foreach ($name in $wanted) {
    if (!$definitions[$name]) {throw "Missing $name"}
    . ([scriptblock]::Create($definitions[$name]))
}
$Utf8NoBom=New-Object Text.UTF8Encoding($false)
$base=Join-Path ([IO.Path]::GetTempPath()) ('BoostState-'+[Guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($base)
try {
    $cases=@(
        @{key='Version';value='3.0';ok=$true},
        @{key='Version';value='3.0.18';ok=$true},
        @{key='Version';value='3.1.0';ok=$true},
        @{key='Version';value='3.2.0';ok=$true},
        @{key='Version';value='3.3.0';ok=$true},
        @{key='Version';value='3.4.0';ok=$true},
        @{key='Version';value='3.5.0';ok=$false},
        @{key='Version';value='4.0';ok=$false},
        @{key='Version';value='3.12.0';ok=$false},
        @{key='Version';value=$null;ok=$false},
        @{key='Product';value='boost';ok=$false},
        @{key='Created';value='bad date';ok=$false},
        @{key='Runs';value=@();ok=$false},
        @{key='Runs';value=@('2026-02-01','no date');ok=$false},
        @{key='Runs';value='2026-04-04';ok=$false},
        @{key='RolledBack';value='false';ok=$false},
        @{key='RolledBack';value=$true;ok=$true},
        @{key='Tasks';value='not an array';ok=$false},
        @{key='PowerDevs';value=@('x','y');ok=$true},
        @{key='LassoServices';value='not an array';ok=$false},
        @{key='LassoServices';value=@(@{Name='fake'});ok=$true},
        @{key='PendingDefExcl';value='relative';ok=$false},
        @{key='PendingDefExcl';value='D:\Synthetic';ok=$true}
    )
    $index=0
    foreach($case in $cases){
        $data=@{Product='BOOST';RolledBack=$false;Version='3.1.0';Created='2026-01-02T03:04:05.0000000+03:00';Runs=@('2026-02-01')}
        $data[$case.key]=$case.value
        $path=Join-Path $base (([string]$case.ok)+'-'+$index+'.json')
        [IO.File]::WriteAllText($path,($data|ConvertTo-Json -Compress -Depth 6))
        $accepted=$false
        try{[void](Read-StateDocument $path);$accepted=$true}catch{$reason=$_.Exception.Message}
        if($accepted -ne $case.ok){throw "BAT state case $index ($($case.key)) failed. $reason"}
        $index++
    }
    Write-Host "PASS: $index console compatibility cases, shared with the desktop reader."
    $pairs=@('off-valid','off-initial','off-legacy','error-digest','error-view','error-revision','error-entry','error-id',
        'error-missing','error-orphan','error-mixed','error-unpaired','missing-empty')
    foreach($case in $pairs) {
        $folder=Join-Path $base $case
        [void][IO.Directory]::CreateDirectory($folder)
        $StateFile=Join-Path $folder 'state.json'
        $RegFile=Join-Path $folder 'registry.json'
        $snapshot=Get-BoostPairPath
        $data=@{Product='BOOST';RolledBack=$false;Version='3.2.0';Created='2026-01-02';Runs=@('2026-01-02')}
        $entry=@{Path='HKCU\Dummy';Name='';Existed=$true;Kind='DWord';Value=0;NewKind='DWord';NewValue=1}
        $reg=@{Sign='fixture';Items=@($entry)}
        if ($case -eq 'missing-empty') {$reg.Items=@()}
        if ($case -eq 'error-entry') {$entry.Remove('Value')}
        if ($case -eq 'off-legacy') {
            Write-JsonAtomic $StateFile $data
            Write-JsonAtomic $RegFile $reg
        } else {
            Write-BoostPair $data $reg -NewRun
            if ($case -eq 'off-valid') {Write-BoostPair $data $null}
            if ($case -in @('error-revision','error-id','error-digest')) {
                $pair=Read-BoostPair
                if ($case -eq 'error-revision') {$pair.RegistryRevision++}
                if ($case -eq 'error-id') {$pair.OperationId=[guid]::NewGuid().ToString('N')}
                $pair.Digest=if ($case -eq 'error-digest') {'invalid'} else {Get-BoostPairDigest $pair}
                Write-JsonAtomic $snapshot $pair
            }
            if ($case -eq 'error-view') {[IO.File]::AppendAllText($RegFile,' ')}
            if ($case -eq 'error-missing') {[IO.File]::Delete($RegFile)}
            if ($case -eq 'missing-empty') {[IO.File]::Delete($StateFile)}
            if ($case -eq 'error-orphan') {[IO.File]::Move($snapshot,($snapshot+'.bak'))}
            if ($case -in @('error-mixed','error-unpaired')) {[IO.File]::Delete($snapshot)}
            if ($case -eq 'error-mixed') {
                $data.Remove('OperationId')
                Write-JsonAtomic $StateFile $data
            }
        }
        $status='error'
        try {$read=Read-BoostState; $status=if ($read) {'off'} else {'missing'}}catch{$reason=$_.Exception.Message}
        if ($status -ne $case.Split('-')[0]) {throw "BAT pair case $case returned $status. $reason"}
    }
    Write-Host "PASS: $($pairs.Count) BAT snapshot cases, shared with the desktop reader."
    # Give the C# reader a real current side copy written by the console serializer.
    $folder=Join-Path $base 'session'
    [void][IO.Directory]::CreateDirectory($folder)
    $StateFile=Join-Path $folder 'state.json'
    $GameFile=Join-Path $folder 'game.json'
    $scheme=[guid]::NewGuid().ToString()
    Write-JsonAtomic $StateFile @{Product='BOOST';RolledBack=$false;Version='3.2.0';Created='2026-01-02';Runs=@('2026-01-02');GameScheme=$scheme}
    $game=@{RecoverySchema=1;RecoveryRevision=0;On=$true;Phase='ready';SessionId=[guid]::NewGuid().ToString('N')
        OldScheme=[guid]::NewGuid().ToString();GameScheme=$scheme;RecoveryState=(Get-FileHash -LiteralPath $StateFile -Algorithm SHA256).Hash
        Eco=@(@{Id=5;Name='chrome';Created=133900000000000000L;Original=0})
        DownloadPolicy=@{Path='HKLM\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization';Name='DOPercentageMaxBackgroundBandwidth';Existed=$false;Applied=10}}
    Write-GameJournal $game
    Write-GameJournal $game
    [IO.File]::Delete($GameFile)
    & $Runner $base
    if($LASTEXITCODE){throw "Desktop reliability checks failed ($LASTEXITCODE)"}
} finally {
    $target=(Resolve-Path -LiteralPath $base).Path
    if((Split-Path -Parent $target).TrimEnd('\') -eq (Resolve-Path -LiteralPath ([IO.Path]::GetTempPath())).Path.TrimEnd('\') -and
       (Split-Path -Leaf $target) -match '^BoostState-[a-f0-9]{32}$'){
        Remove-Item -LiteralPath $target -Recurse -Force
    }
}
