# Runs in the regular desktop process. No console UI or installation commands.
param(
    [ValidateSet('check','install')][string]$Action,
    [string]$PackDir,[string]$P3Root,[string]$P3Version,[string]$Directory,
    [string]$LocalFile,[string]$TargetVersion,[string]$ArchiveUrl,[string]$Sha256,
    [string]$Destination,[string]$UserDestination
)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
# The .NET Framework host may inherit a PSModulePath from PowerShell 7.
# Get-FileHash in Windows PowerShell is provided by this system module.
if ($PSVersionTable.PSVersion.Major -eq 5) {
    Import-Module (Join-Path $PSHOME 'Modules\Microsoft.PowerShell.Utility\Microsoft.PowerShell.Utility.psd1') -Scope Local -ErrorAction Stop
}
$GameFile=Join-Path $P3Root 'game.json'
$GameFlag=Join-Path $P3Root 'game-off.flag'
$BR=@{Tag='PLAYSIN333'}
$DefaultSource='https://raw.githubusercontent.com/playsin333/playsin-boost/main/boost-release.json'
# <update-functions>

function Copy-LocalRelease {
    $item=Get-Item -LiteralPath $LocalFile -Force -ErrorAction Stop
    if ($item.PSIsContainer -or $item.Length -gt 32MB) {throw 'Выбери ZIP Boost размером до 32 МБ.'}
    $temp=Join-Path $Directory 'local.zip'
    [IO.File]::Copy($LocalFile,$temp)
    return $temp
}

function Confirm-DesktopRelease($Meta) {
    if (!$Meta.Hashes.ContainsKey('playsin boost.exe')) {throw 'В архиве отсутствует приложение Boost.'}
    if ([version]$Meta.Version -le [version]$P3Version) {throw 'В этом ZIP нет более новой версии Boost.'}
}

function Read-DesktopRelease {
    if ($LocalFile) {
        Assert-GameRepairIdle
        $copy=Copy-LocalRelease
        $meta=Get-BoostPackage $copy
        Confirm-DesktopRelease $meta
        return @{Version=$meta.Version;Sha256=(Get-FileHash -LiteralPath $copy -Algorithm SHA256).Hash;ArchiveUrl='';Source=''}
    }
    # Checking the manifest is read-only, even while a game is running.
    # Installation always rechecks the session before downloading and staging.
    $source=Get-BoostUpdateSource
    if (!$source) {$source=$DefaultSource}
    $release=Get-OnlineBoostRelease $source $Directory
    if (!$release) {return @{Version=$P3Version}}
    return @{Version=[string]$release.Version;Sha256=[string]$release.Sha256;ArchiveUrl=[string]$release.ArchiveUrl;Source=([uri]$source).Host}
}

function Test-StagedDesktopRelease([string]$Root,$Meta,[string]$ZipFile) {
    # A previous attempt can leave an intact directory after a restart error.
    # Compare every file, including the checksum list which cannot hash itself.
    $remaining=$Meta.Hashes.Clone()
    $zip=[IO.Compression.ZipFile]::OpenRead($ZipFile)
    try {
        $entry=@($zip.Entries|Where-Object { $_.FullName.Replace('\','/') -ceq ($Meta.Prefix+'SHA256SUMS.txt') })
        if ($entry.Count -ne 1) {return $false}
        $stream=$entry[0].Open()
        $sha=[Security.Cryptography.SHA256]::Create()
        try {$remaining['SHA256SUMS.txt']=([BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-','')}
        finally {$sha.Dispose();$stream.Dispose()}
    } finally {$zip.Dispose()}
    $queue=[Collections.Generic.Queue[string]]::new()
    $queue.Enqueue($Root)
    while ($queue.Count) {
        $dir=Get-Item -LiteralPath $queue.Dequeue() -Force -ErrorAction Stop
        if (!$dir.PSIsContainer -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)) {return $false}
        foreach ($item in (Get-ChildItem -LiteralPath $dir.FullName -Force -ErrorAction Stop)) {
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {return $false}
            $name=$item.FullName.Substring($Root.Length+1).Replace('\','/')
            if ($item.PSIsContainer) {
                if (!@($remaining.Keys | Where-Object { $_.StartsWith($name+'/',[StringComparison]::OrdinalIgnoreCase) }).Count) {return $false}
                $queue.Enqueue($item.FullName)
            } else {
                if (!$remaining.ContainsKey($name) -or $item.Length -gt 16MB -or
                    (Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash -ine $remaining[$name]) {return $false}
                $remaining.Remove($name)
            }
        }
    }
    return ($remaining.Count -eq 0)
}

function Stage-DesktopRelease([string]$Parent,$Meta,[string]$ZipFile) {
    $target=Join-Path $Parent ('PLAYSIN BOOST '+$TargetVersion)
    if (Test-Path -LiteralPath $target -ErrorAction Stop) {
        if (!(Test-StagedDesktopRelease $target $Meta $ZipFile)) {
            throw ('Папка этой версии отличается от архива и сохранена без изменений. Проверь её перед повторной попыткой. '+$target)
        }
    } else {
        [void](Install-BoostPackage $ZipFile $Parent $P3Version)
    }
    return $target
}

function Install-DesktopRelease {
    Assert-GameRepairIdle
    if (!$TargetVersion -or [version]$TargetVersion -le [version]$P3Version -or $Sha256 -notmatch '^[0-9a-f]{64}$') {
        throw 'Сначала проверь новую версию Boost.'
    }
    if ($LocalFile) {
        $copy=Copy-LocalRelease
        if ((Get-FileHash -LiteralPath $copy -Algorithm SHA256).Hash -ine $Sha256) {
            throw 'Выбранный архив изменился. Выбери его заново.'
        }
    } else {
        $copy=Save-OnlineBoostRelease ([pscustomobject]@{Version=$TargetVersion;ArchiveUrl=$ArchiveUrl;Sha256=$Sha256}) $Directory
    }
    $meta=Get-BoostPackage $copy
    Confirm-DesktopRelease $meta
    if ($meta.Version -cne $TargetVersion) {throw 'Версия комплекта изменилась. Повтори проверку.'}
    $locked=$false
    try {
        if (Test-Path -LiteralPath $P3Root -PathType Container -ErrorAction Stop) {
            Enter-BoostLock
            $locked=$true
        }
        Assert-GameRepairIdle
        try {
            $root=Stage-DesktopRelease $Destination $meta $copy
        } catch [UnauthorizedAccessException] {
            # Retain the old installation. Never relocate a custom feed or
            # accept a different parent override just to avoid a permissions error.
            if (!$UserDestination -or $UserDestination -eq $Destination) {throw}
            $source=Get-BoostUpdateSource
            if ($source -and $source -cne $DefaultSource) {
                throw 'Сохрани свой источник обновлений. Перенеси Boost и файл источника в доступную для записи папку и повтори.'
            }
            Assert-GameRepairIdle
            [void][IO.Directory]::CreateDirectory($UserDestination)
            $userFolder=Get-Item -LiteralPath $UserDestination -Force -ErrorAction Stop
            if (($userFolder.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
                (Test-Path -LiteralPath (Join-Path $UserDestination 'PLAYSIN-BOOST-update-source.json') -ErrorAction Stop)) {
                throw 'Проверь папку версий Boost в профиле Windows. Она содержит ссылку или собственный источник обновлений.'
            }
            $root=Stage-DesktopRelease $UserDestination $meta $copy
        }
        Assert-GameRepairIdle
        return @{Executable=(Join-Path $root 'playsin boost.exe');Sha256=$meta.Hashes['playsin boost.exe']}
    } finally {if ($locked) {Exit-BoostLock}}
}

if ($Action -eq 'check') {$result=Read-DesktopRelease}
else {$result=Install-DesktopRelease}
ConvertTo-Json -InputObject $result -Depth 3 -Compress
