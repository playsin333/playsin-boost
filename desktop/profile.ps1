param([string]$GamePath,[string]$Action,[string]$Kind,[long]$Expected,[long]$Target)
$ErrorActionPreference = 'Stop'
$Utf8NoBom = New-Object Text.UTF8Encoding($false)
# The build inserts the same profile functions used by the console edition.
# <profile-functions>
$missing = -not (Test-Path -LiteralPath $GamePath -PathType Leaf)
if ([IO.Path]::GetExtension($GamePath) -ine '.exe' -or ($missing -and $Action -ne 'read' -and -not ($Action -eq 'restore' -and $Kind -eq 'GPU'))) {
    throw 'Файл игры не найден. Можно вернуть GPU для старого пути или выбрать новый EXE.'
}
$rtss = Get-RtssDirectory
if ($Action -ne 'read') {
    if ($Action -notin @('save','restore') -or $Kind -notin @('GPU','FPS')) {throw 'Неизвестная операция.'}
    Save-SingleGameValue $GamePath $Kind $rtss $Expected $Target ($Action -eq 'restore')
}
$rtssProcesses = [Diagnostics.Process]::GetProcessesByName("RTSS")
foreach ($process in $rtssProcesses) { $process.Dispose() }
$result = @{ missing=$missing; rtssRunning=($rtssProcesses.Length -gt 0); gpu=$null; fps=$null; gpuBackup=$false; fpsBackup=$false; gpuNote=''; fpsNote='' }
foreach ($field in @('GPU','FPS')) {
    $key=$field.ToLowerInvariant()
    try {
        if ($field -eq 'FPS' -and $missing) {throw 'Файл игры не найден.'}
        if ($field -eq 'FPS' -and -not $rtss) {throw 'Для лимита кадров нужен RivaTuner Statistics Server (RTSS).'}
        $result[$key]=Get-SingleGameValue $GamePath $field $rtss
        try {
            $info=Get-SingleGameRestoreInfo $GamePath $field $rtss
            $result[$key+'Restore']=$info
            $result[$key+'Backup']=($null -ne $info)
        } catch { $result[$key+'RestoreNote']=$_.Exception.Message }
    } catch { $result[$key+'Note']=$_.Exception.Message }
}
$result | ConvertTo-Json -Depth 4 -Compress
