param([string]$GamePath,[string]$Action,[string]$Kind,[long]$Expected,[long]$Target)
$ErrorActionPreference = 'Stop'
$Utf8NoBom = New-Object Text.UTF8Encoding($false)
# The build inserts the same profile functions used by the console edition.
# <profile-functions>
if (-not (Test-Path -LiteralPath $GamePath -PathType Leaf) -or [IO.Path]::GetExtension($GamePath) -ine '.exe') {
    throw 'Файл игры не найден. Выбери её EXE ещё раз.'
}
$rtss = Get-RtssDirectory
if ($Action -ne 'read') {
    if ($Action -notin @('save','restore') -or $Kind -notin @('GPU','FPS')) {throw 'Неизвестная операция.'}
    Save-SingleGameValue $GamePath $Kind $rtss $Expected $Target ($Action -eq 'restore')
}
$result = @{ gpu=$null; fps=$null; gpuBackup=$false; fpsBackup=$false; gpuNote=''; fpsNote='' }
foreach ($field in @('GPU','FPS')) {
    $key=$field.ToLowerInvariant()
    try {
        if ($field -eq 'FPS' -and -not $rtss) {throw 'Для лимита кадров нужен RivaTuner Statistics Server (RTSS).'}
        $result[$key]=Get-SingleGameValue $GamePath $field $rtss
        $result[$key+'Backup']=Test-Path -LiteralPath (Get-SingleGameBackup $GamePath $field $rtss) -PathType Leaf
    } catch { $result[$key+'Note']=$_.Exception.Message }
}
$result | ConvertTo-Json -Compress
