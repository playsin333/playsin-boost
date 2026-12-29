<# :
@echo off
chcp 65001 >nul
set "P3_SELF=%~f0"
set "P3_ARG=%~1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false); [Console]::InputEncoding = [Console]::OutputEncoding; $OutputEncoding = [Console]::OutputEncoding; iex ([IO.File]::ReadAllText($env:P3_SELF,[Text.Encoding]::UTF8)) } catch { $r=$_; $d=[IO.Path]::Combine([IO.Path]::GetTempPath(),'PLAYSIN-BOOST-error.txt'); $m=$r.ToString()+[Environment]::NewLine+$r.InvocationInfo.PositionMessage+[Environment]::NewLine+$r.ScriptStackTrace; try { [IO.File]::WriteAllText($d,$m,[Text.Encoding]::UTF8) } catch {}; Write-Host $m -ForegroundColor Red; Write-Host ('Error details: '+$d); exit 1 }"
set "P3_EXIT=%errorlevel%"
if "%P3_ARG%"=="18" exit /b %P3_EXIT%
if "%P3_ARG%"=="9" exit /b %P3_EXIT%
if "%P3_EXIT%"=="0" exit /b 0
if "%P3_EXIT%"=="2" exit /b 0
if "%P3_EXIT%"=="3" exit /b 0
echo.
echo BOOST could not finish. Please send the error text shown above.
echo Error details are shown above and saved in TEMP as PLAYSIN-BOOST-error.txt.
pause
exit /b %P3_EXIT%
:: ============================================================
::  PLAYSIN BOOST 3.0 · by playsin333
::  Бесплатный инструмент · автор playsin333
::  https://funpay.com/users/21612506/
::  YouTube: www.youtube.com/@plays1n
::  TikTok: tiktok.com/@playsin333
::  Telegram: t.me/playsin333tgk
::  Бесплатный пак. Индивидуальная настройка ПК — отдельная услуга.
::  (c) playsin333, 2026
:: ============================================================
#>
# =====================================================================
#  Гибридный BAT/PowerShell: проверка ПК, автоматические наборы и ручной
#  выбор блоков. План показывается перед подтверждением применения.
#  Исходные значения отслеживаемых настроек сохраняются для отката;
#  удаление файлов и приложений автоматически не отменяется.
#  Верхние строки запускают этот же файл через штатный PowerShell.
#  Исходный BAT сохраняется после работы.
# =====================================================================

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}

# @brand-begin
$BR = @{
    Tag    = 'PLAYSIN333'
    Short  = 'PLAYSIN'
    Pack   = 'PLAYSIN BOOST 3.0'
    Title  = 'PLAYSIN BOOST 3.0 · by playsin333'
    Sign   = '; PLAYSIN BOOST 3.0 · playsin333'
    Client = $false
    Other  = 'PRIVATE'
    Shop   = 'https://funpay.com/users/21612506/'
    Seller = 'Бесплатный PLAYSIN BOOST · индивидуальная настройка — по желанию'
    Social = 'youtube.com/@plays1n · t.me/playsin333tgk · discord.gg/brMD3VYUAu'
    Plus   = ''
    Head   = @(
        'PLAYSIN BOOST 3.0 | 2026 | BY PLAYSIN333',
        'НАСТРОЙКА WINDOWS ПОД ТВОИ ЗАДАЧИ',
        'БЕСПЛАТНЫЙ ПАК · АВТОНАСТРОЙКА И РУЧНОЙ ВЫБОР',
        'ПРОВЕРКА ПК · ПОНЯТНЫЙ ПЛАН · БЭКАП И ОТКАТ'
    )
    Art    = @(
        '██████████████████████████████████████████████████████████████████████████████████████████████████████████',
        '███      ████  ██████████    ████  ██████  ████      ██      ██  ██████  ██      ████      ████      █████',
        '███  ████  ██  ████████  ████  ████  ██  ████  ██████████  ████    ████  ████████  ████████  ████████  ███',
        '███      ████  ████████        ██████  ████████    ██████  ████  ██  ██  ████    ██████    ██████    █████',
        '███  ████████  ████████  ████  ██████  ████████████  ████  ████  ████    ████████  ████████  ████████  ███',
        '███  ████████        ██  ████  ██████  ██████      ████      ██  ██████  ██      ████      ████      █████',
        '██████████████████████████████████████████████████████████████████████████████████████████████████████████'
    )
}
# @brand-end

# PLAYSIN BOOST 3.0 · playsin333
$P3Version   = '3.4.2'
$P3Root      = Join-Path $env:SystemDrive $BR.Tag
$OtherRoot   = Join-Path $env:SystemDrive $BR.Other
$Desktop     = [Environment]::GetFolderPath('Desktop')
# A redirected or missing Desktop must not prevent the menu from loading.
if ([string]::IsNullOrWhiteSpace($Desktop)) { $Desktop = [Environment]::GetFolderPath('UserProfile') }
if ([string]::IsNullOrWhiteSpace($Desktop)) { $Desktop = [IO.Path]::GetTempPath() }
$LogName     = $BR.Pack + ' лог.txt'
$LogPath     = Join-Path $Desktop $LogName
$LogCopy     = Join-Path $P3Root $LogName
$RegFile     = Join-Path $P3Root 'registry.json'
$StateFile   = Join-Path $P3Root 'state.json'
$MeasureFile = Join-Path $P3Root 'measure-before.json'
$DrsBackup   = Join-Path $P3Root 'nvidia-drs'
$NvDir       = Join-Path $P3Root 'nvidia'
$P3Point     = $BR.Pack
$PackDir     = Split-Path -Parent $env:P3_SELF
$NpiSrc      = Join-Path $PackDir 'nvidia'
$DrsDir      = Join-Path $env:ProgramData 'NVIDIA Corporation\Drs'
$RollbackName = 'Откат ' + $BR.Tag
$GameName    = 'Игровой режим ' + $BR.Short
$CheckName   = 'Самопроверка ' + $BR.Tag
$ProgDir     = Join-Path $Desktop ('Программы ' + $BR.Short)
$TaskAfter   = $BR.Tag + '_BOOST_after'
$TaskGame    = $BR.Tag + '_BOOST_game'
$TaskAuto    = $BR.Tag + '_BOOST_auto'
$TaskReset   = $BR.Tag + '_BOOST_gamereset'
$GpuClass    = 'HKLM\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'
$NetClass    = 'HKLM\SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}'
$GuidRx      = '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}'

# Игры с высоким приоритетом через IFEO. Список можно дополнять
$IfeoGames = @('cs2.exe', 'FortniteClient-Win64-Shipping.exe', 'RustClient.exe', 'TslGame.exe', 'dota2.exe', 'GTA5.exe', 'GTA5_Enhanced.exe')
# exe известных игр: для привязки к дискретной видеокарте и для игрового режима
$GameExeNames = @('cs2.exe', 'FortniteClient-Win64-Shipping.exe', 'RustClient.exe', 'TslGame.exe', 'VALORANT-Win64-Shipping.exe', 'r5apex.exe', 'r5apex_dx12.exe', 'dota2.exe', 'GTA5.exe', 'GTA5_Enhanced.exe', 'cod.exe', 'RainbowSix.exe', 'RobloxPlayerBeta.exe', 'Overwatch.exe', 'League of Legends.exe', 'DeadByDaylight-Win64-Shipping.exe', 'EscapeFromTarkov.exe', 'Marvel-Win64-Shipping.exe', 'deadlock.exe', 'Minecraft.Windows.exe', 'javaw.exe')

# ---------------------------------------------------------------------
#  Общие функции. Этот же блок кладётся в откат, игровой режим и самопроверку.
# ---------------------------------------------------------------------
$CommonCode = @'
$Utf8Bom   = New-Object System.Text.UTF8Encoding($true)
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$Count = @{ OK = 0; SKIP = 0; ERR = 0; INFO = 0 }

# Raster console fonts can render Cyrillic as question marks even with UTF-8.
# Change only the current classic console; keep existing TrueType fonts and Terminal settings.
function Set-BoostConsoleFont {
    if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT -or $env:WT_SESSION) { return }
    try {
        if (-not ('BoostConsoleFont' -as [type])) {
            Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class BoostConsoleFont {
    [StructLayout(LayoutKind.Sequential)]
    public struct Coord { public short X; public short Y; }
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct FontInfo {
        public uint Size;
        public uint Index;
        public Coord Cell;
        public uint Family;
        public uint Weight;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string Face;
    }
    [DllImport("kernel32.dll")] static extern IntPtr GetStdHandle(int id);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern bool GetCurrentConsoleFontEx(IntPtr handle, bool maximum, ref FontInfo font);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern bool SetCurrentConsoleFontEx(IntPtr handle, bool maximum, ref FontInfo font);
    public static bool IsRaster(uint family) { return (family & 4) == 0; }
    public static bool EnsureUnicodeFont() {
        IntPtr handle = GetStdHandle(-11);
        if (handle == IntPtr.Zero || handle == new IntPtr(-1)) return false;
        var font = new FontInfo();
        font.Size = (uint)Marshal.SizeOf(typeof(FontInfo));
        if (!GetCurrentConsoleFontEx(handle, false, ref font)) return false;
        if (!IsRaster(font.Family)) return true;
        font.Face = "Consolas";
        font.Family = 0x36;
        font.Weight = 400;
        font.Cell.X = 0;
        font.Cell.Y = (short)Math.Max(12, (int)font.Cell.Y);
        if (!SetCurrentConsoleFontEx(handle, false, ref font)) return false;
        return GetCurrentConsoleFontEx(handle, false, ref font) && !IsRaster(font.Family);
    }
}
"@
        }
        [void][BoostConsoleFont]::EnsureUnicodeFont()
    } catch {
        # Font APIs are unavailable for redirected output and some console hosts.
        # A display-only fallback must never prevent startup or rollback.
    }
}

function Initialize-BoostGraphicsNative {
    if ('P3Graphics' -as [type]) { return }
    Add-Type -TypeDefinition @"
using System;
using System.IO;
using System.Runtime.InteropServices;
public static class P3Graphics {
    [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
    struct DisplayDevice {
        public int cb;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string Name;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string Description;
        public uint Flags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string Id;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string Key;
    }
    [StructLayout(LayoutKind.Sequential)] struct Luid { public uint Low; public int High; }
    [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
    struct OpenAdapter { [MarshalAs(UnmanagedType.LPWStr)] public string Name; public uint Handle; public Luid Id; public uint Source; }
    [StructLayout(LayoutKind.Sequential)] struct QueryAdapter { public uint Handle; public int Type; public IntPtr Data; public uint Size; }
    [StructLayout(LayoutKind.Sequential)] struct CloseAdapter { public uint Handle; }
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern bool EnumDisplayDevices(string device, uint index, ref DisplayDevice data, uint flags);
    // EDD_GET_DEVICE_INTERFACE_NAME identifies the active monitor, not just its resolution.
    public static string PrimaryMonitor() {
        for (uint i=0;i<64;i++) {
            var adapter=new DisplayDevice();adapter.cb=Marshal.SizeOf(typeof(DisplayDevice));
            if (!EnumDisplayDevices(null,i,ref adapter,0)) break;
            if ((adapter.Flags & 4)==0) continue;
            string id=null;
            for (uint n=0;n<64;n++) {
                var monitor=new DisplayDevice();monitor.cb=Marshal.SizeOf(typeof(DisplayDevice));
                if (!EnumDisplayDevices(adapter.Name,n,ref monitor,1)) break;
                if ((monitor.Flags & 1)==0) continue;
                if (id!=null || String.IsNullOrWhiteSpace(monitor.Id)) return null;
                id=monitor.Id;
            }
            return id;
        }
        return null;
    }
    [DllImport("gdi32.dll")] static extern int D3DKMTOpenAdapterFromDeviceName(ref OpenAdapter data);
    [DllImport("gdi32.dll")] static extern int D3DKMTQueryAdapterInfo(ref QueryAdapter data);
    [DllImport("gdi32.dll")] static extern int D3DKMTCloseAdapter(ref CloseAdapter data);
    // Null means unknown, not unsupported. Match the actual PnP instance rather than a GPU name heuristic.
    public static uint? HagsCaps(string pnp) {
        if (String.IsNullOrWhiteSpace(pnp)) return null;
        for (uint i=0;i<64;i++) {
            var d=new DisplayDevice();d.cb=Marshal.SizeOf(typeof(DisplayDevice));
            if (!EnumDisplayDevices(null,i,ref d,0)) break;
            if (!String.Equals(d.Id,pnp,StringComparison.OrdinalIgnoreCase)) continue;
            var a=new OpenAdapter();a.Name=d.Name;
            if (D3DKMTOpenAdapterFromDeviceName(ref a)!=0) return null;
            IntPtr data=Marshal.AllocHGlobal(4);
            try {
                Marshal.WriteInt32(data,0);
                var q=new QueryAdapter();q.Handle=a.Handle;q.Type=70;q.Data=data;q.Size=4;
                if (D3DKMTQueryAdapterInfo(ref q)!=0) return null;
                return unchecked((uint)Marshal.ReadInt32(data));
            } finally { Marshal.FreeHGlobal(data);var c=new CloseAdapter();c.Handle=a.Handle;D3DKMTCloseAdapter(ref c); }
        }
        return null;
    }
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)] static extern IntPtr LoadLibraryEx(string path, IntPtr file, uint flags);
    [DllImport("kernel32.dll", CharSet=CharSet.Ansi, ExactSpelling=true)] static extern IntPtr GetProcAddress(IntPtr module, string name);
    [DllImport("kernel32.dll")] static extern bool FreeLibrary(IntPtr module);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl, CharSet=CharSet.Ansi)] delegate void Profile(string name);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl, CharSet=CharSet.Ansi)]
    [return:MarshalAs(UnmanagedType.Bool)] delegate bool Property(string name, IntPtr data, uint size);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate void Update();
    static Delegate Proc(IntPtr module,string name,Type type) {
        IntPtr p=GetProcAddress(module,name);
        if(p==IntPtr.Zero) throw new InvalidOperationException("RTSS SDK export is missing: "+name);
        return Marshal.GetDelegateForFunctionPointer(p,type);
    }
    static uint Rtss(string directory, string profile, uint? limit) {
        string path=Path.Combine(Path.GetFullPath(directory),"RTSSHooks64.dll");
        IntPtr module=LoadLibraryEx(path,IntPtr.Zero,0x1100);
        if(module==IntPtr.Zero) throw new InvalidOperationException("RTSSHooks64.dll could not be loaded");
        IntPtr data=Marshal.AllocHGlobal(4);
        try {
            var load=(Profile)Proc(module,"LoadProfile",typeof(Profile));
            var get=(Property)Proc(module,"GetProfileProperty",typeof(Property));
            // Resolve every required export before making any change.
            Profile save=null;Property set=null;Update update=null;
            if(limit.HasValue) {
                save=(Profile)Proc(module,"SaveProfile",typeof(Profile));
                set=(Property)Proc(module,"SetProfileProperty",typeof(Property));
                update=(Update)Proc(module,"UpdateProfiles",typeof(Update));
            }
            load(profile);
            if(!get("FramerateLimit",data,4)) throw new InvalidOperationException("RTSS FramerateLimit is unavailable");
            if(limit.HasValue) {
                Marshal.WriteInt32(data,unchecked((int)limit.Value));
                if(!set("FramerateLimit",data,4)) throw new InvalidOperationException("RTSS rejected FramerateLimit");
                save(profile);update();load(profile);
                if(!get("FramerateLimit",data,4)) throw new InvalidOperationException("RTSS readback failed");
            }
            uint actual=unchecked((uint)Marshal.ReadInt32(data));
            if(limit.HasValue && actual!=limit.Value) throw new InvalidOperationException("RTSS FramerateLimit did not persist");
            return actual;
        } finally { Marshal.FreeHGlobal(data);FreeLibrary(module); }
    }
    public static uint ReadRtssLimit(string directory) { return Rtss(directory,"",null); }
    public static void WriteRtssLimit(string directory,uint value) { Rtss(directory,"",value); }
    static string ExistingRtssProfile(string directory,string name) {
        if (String.IsNullOrWhiteSpace(name) || Path.GetFileName(name)!=name ||
            !name.EndsWith(".exe",StringComparison.OrdinalIgnoreCase) ||
            !File.Exists(Path.Combine(directory,"Profiles",name+".cfg")))
            throw new InvalidOperationException("RTSS: нет доступного профиля этого EXE.");
        IntPtr encoded=Marshal.StringToHGlobalAnsi(name);
        try {
            if (Marshal.PtrToStringAnsi(encoded)!=name)
                throw new InvalidOperationException("RTSS: имя EXE недоступно в кодировке профилей.");
        } finally { Marshal.FreeHGlobal(encoded); }
        return name;
    }
    public static uint ReadGameLimit(string directory,string name) {
        return Rtss(directory,ExistingRtssProfile(directory,name),null);
    }
    public static void WriteGameLimit(string directory,string name,uint value) {
        Rtss(directory,ExistingRtssProfile(directory,name),value);
    }
}
"@
}
function Get-HagsCapability($Sys) {
    if ([int]$Sys.Build -lt 19041 -or -not $Sys.Main) { return @{Known=$true;Supported=$false;Enabled=$false} }
    try {
        Initialize-BoostGraphicsNative
        $caps=[P3Graphics]::HagsCaps([string]$Sys.Main.Pnp)
        if ($null -eq $caps) { return @{Known=$false;Supported=$false;Enabled=$false} }
        return @{Known=$true;Supported=([uint32]$caps -band 1) -ne 0;Enabled=([uint32]$caps -band 2) -ne 0}
    } catch { return @{Known=$false;Supported=$false;Enabled=$false} }
}
function Get-RtssFrameLimit([string]$Directory) {
    if (-not [Environment]::Is64BitProcess) {throw 'RTSS: нужен 64-битный PowerShell'}
    Initialize-BoostGraphicsNative
    return [P3Graphics]::ReadRtssLimit($Directory)
}
function Set-RtssFrameLimit([string]$Directory, [uint32]$Limit) {
    if (-not [Environment]::Is64BitProcess) {throw 'RTSS: нужен 64-битный PowerShell'}
    Initialize-BoostGraphicsNative
    [P3Graphics]::WriteRtssLimit($Directory,$Limit)
}

function Write-LogFile([string]$Text) {
    if (-not $script:LogStatus) { $script:LogStatus = @{} }
    foreach ($p in @($LogPath, $LogCopy)) {
        if (-not $p) { continue }
        try {
            [IO.File]::AppendAllText($p, $Text + "`r`n", $Utf8Bom)
            if (-not $script:LogStatus.ContainsKey($p)) { $script:LogStatus[$p] = 'Complete' }
            elseif ($script:LogStatus[$p] -eq 'Missing') { $script:LogStatus[$p] = 'Partial' }
        } catch {
            if ($script:LogStatus[$p] -in @('Complete','Partial')) { $script:LogStatus[$p] = 'Partial' }
            else { $script:LogStatus[$p] = 'Missing' }
        }
    }
}

function Show-BoostLog {
    foreach ($status in @('Complete','Partial')) {
        foreach ($p in @($LogPath,$LogCopy)) {
            if ($p -and $script:LogStatus -and $script:LogStatus[$p] -eq $status -and [IO.File]::Exists($p)) {
                if ($status -eq 'Complete') { Write-Host ('  Лог: ' + $p) }
                else { Write-Host ('  Лог записан не полностью: ' + $p) -ForegroundColor Yellow }
                return
            }
        }
    }
    Write-Host '  Лог сохранить не удалось. Проверь свободное место и доступ к папке BOOST.' -ForegroundColor Yellow
}

function Get-FailedStep($St) {
    $failed = @($St.Results | Where-Object { $_.Status -eq 'Failed' } | Select-Object -Last 1)
    if ($failed.Count -and $failed[0].Title) { return [string]$failed[0].Title }
    if ($St.ActiveStep) { return [string]$St.ActiveStep }
    return 'подготовка или завершение настройки'
}

function Log([string]$Kind, [string]$Text) {
    $Count[$Kind]++
    switch ($Kind) {
        'OK'    { $tag = '[OK]   '; $color = 'Green' }
        'SKIP'  { $tag = '[ПРОП] '; $color = 'DarkGray' }
        'ERR'   { $tag = '[ОШИБ] '; $color = 'Red' }
        default { $tag = '       '; $color = 'Gray' }
    }
    Write-Host ('   ' + $tag + $Text) -ForegroundColor $color
    Write-LogFile ($tag + $Text)
}

function Section([string]$Title) {
    Write-Host ''
    Write-Host ('  » ' + $Title) -ForegroundColor Cyan
    Write-LogFile ''
    Write-LogFile ('--- ' + $Title + ' ---')
}

function Split-RegPath([string]$Path) {
    $i = $Path.IndexOf('\')
    $hive = $Path.Substring(0, $i).ToUpper()
    switch ($hive) {
        'HKLM'  { [Microsoft.Win32.RegistryHive]::LocalMachine }
        'HKCU'  { [Microsoft.Win32.RegistryHive]::CurrentUser }
        default { throw ('Неизвестный раздел реестра: ' + $hive) }
    }
    $Path.Substring($i + 1)
}

function Open-RegBase($Hive) {
    [Microsoft.Win32.RegistryKey]::OpenBaseKey($Hive, [Microsoft.Win32.RegistryView]::Registry64)
}

function Get-RegValue([string]$Path, [string]$Name) {
    $h, $sub = Split-RegPath $Path
    $base = Open-RegBase $h
    try {
        $k = $base.OpenSubKey($sub)
        if ($null -eq $k) { return $null }
        try {
            if ($k.GetValueNames() -notcontains $Name) { return $null }
            return [pscustomobject]@{
                Kind  = $k.GetValueKind($Name).ToString()
                Value = $k.GetValue($Name, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            }
        } finally { $k.Close() }
    } finally { $base.Close() }
}

function Get-RegNames([string]$Path) {
    $h, $sub = Split-RegPath $Path
    $base = Open-RegBase $h
    try {
        $k = $base.OpenSubKey($sub)
        if ($null -eq $k) { return }
        try { return $k.GetValueNames() } finally { $k.Close() }
    } finally { $base.Close() }
}

function Get-RegSubKeys([string]$Path) {
    $h, $sub = Split-RegPath $Path
    $base = Open-RegBase $h
    try {
        $k = $base.OpenSubKey($sub)
        if ($null -eq $k) { return }
        try { return $k.GetSubKeyNames() } finally { $k.Close() }
    } finally { $base.Close() }
}

function Convert-RegData([string]$Kind, $Value) {
    switch ($Kind) {
        'DWord' {
            $v = [int64]$Value
            if ($v -gt 2147483647) { $v -= 4294967296 }
            return [int32]$v
        }
        'QWord' { return [int64]$Value }
        'Binary' {
            if ($null -eq $Value) { return ,([byte[]]@()) }
            if ($Value -is [string]) {
                $b = New-Object byte[] ([int]($Value.Length / 2))
                for ($i = 0; $i -lt $b.Length; $i++) { $b[$i] = [Convert]::ToByte($Value.Substring($i * 2, 2), 16) }
                return ,$b
            }
            return ,([byte[]]@($Value))
        }
        'MultiString' {
            if ($null -eq $Value) { return ,([string[]]@()) }
            return ,([string[]]@($Value))
        }
        default { return [string]$Value }
    }
}

# Значение реестра в виде строки для сравнения: DWord без знака, Binary в hex, MultiString через перевод строки
function Format-RegData([string]$Kind, $Value) {
    if ($null -eq $Value) { return '' }
    $d = Convert-RegData $Kind $Value
    switch ($Kind) {
        'DWord' { $v = [int64]$d; if ($v -lt 0) { $v += 4294967296 }; return [string]$v }
        'Binary' { return ((@($d) | ForEach-Object { ([byte]$_).ToString('X2') }) -join '') }
        'MultiString' { return ((@($d) | ForEach-Object { [string]$_ }) -join "`n") }
        default { return [string]$d }
    }
}

function Set-RawReg([string]$Path, [string]$Name, [string]$Kind, $Value) {
    $data = Convert-RegData $Kind $Value
    $h, $sub = Split-RegPath $Path
    $base = Open-RegBase $h
    try {
        $k = $base.CreateSubKey($sub)
        if ($null -eq $k) { throw ('Не открыть раздел ' + $Path) }
        try { $k.SetValue($Name, $data, [Microsoft.Win32.RegistryValueKind]$Kind) } finally { $k.Close() }
    } finally { $base.Close() }
}

function Remove-RawReg([string]$Path, [string]$Name) {
    $h, $sub = Split-RegPath $Path
    $base = Open-RegBase $h
    try {
        $k = $base.OpenSubKey($sub, $true)
        if ($null -eq $k) { return }
        try { $k.DeleteValue($Name, $false) } finally { $k.Close() }
    } finally { $base.Close() }
}

function Clear-Keys {
    try { while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) } } catch {}
}

function Read-Line {
    # Never turn a missing console, a closed pipe or a host exception into an Enter key.
    if ([Console]::IsInputRedirected) { throw 'Для подтверждения нужен ввод с клавиатуры. Действие отменено.' }
    Clear-Keys
    try { $answer = Read-Host '  ' -ErrorAction Stop }
    catch { throw 'Не удалось прочитать ответ. Действие отменено.' }
    if ($null -eq $answer) { throw 'Окно ввода закрыто. Действие отменено.' }
    return $answer.Trim()
}

# Вопрос: цифра и Enter, пустой Enter = рекомендуемый ответ. Возвращает номер ответа
function Ask-Opt([string]$Question, [string]$Hint, [string[]]$Opts, [int]$Def) {
    Write-Host ''
    Write-Host ('  ' + $Question) -ForegroundColor White
    if ($Hint) { foreach ($h in ($Hint -split "`n")) { Write-Host ('  ' + $h) -ForegroundColor DarkGray } }
    for ($i = 0; $i -lt $Opts.Count; $i++) {
        $t = '     [' + ($i + 1) + '] ' + $Opts[$i]
        if (($i + 1) -eq $Def) { $t += '   [рекомендуется]' }
        Write-Host $t -ForegroundColor Cyan
    }
    $n = 0
    while ($true) {
        $in = Read-Line
        if ($in -eq '' -and $Def -gt 0) { $n = $Def; break }
        $n = 0
        if ([int]::TryParse($in, [ref]$n) -and $n -ge 1 -and $n -le $Opts.Count) { break }
        Write-Host '     Введи цифру из списка и нажми Enter.' -ForegroundColor Yellow
    }
    Write-Host ('     > ' + $Opts[$n - 1]) -ForegroundColor Green
    return $n
}

function Ask([string]$Question, [string]$Hint, [string]$Yes = 'Да', [string]$No = 'Нет', [int]$Def = 1) {
    return ((Ask-Opt $Question $Hint @($Yes, $No) $Def) -eq 1)
}

# Выбор из списка номерами через пробел. Items: N, Text, Pre (отмечено заранее)
function Ask-Multi([string]$Question, [string]$Hint, $Items) {
    Write-Host ''
    Write-Host ('  ' + $Question) -ForegroundColor White
    if ($Hint) { foreach ($h in ($Hint -split "`n")) { Write-Host ('  ' + $h) -ForegroundColor DarkGray } }
    foreach ($it in @($Items)) {
        $m = '[ ]'
        if ($it.Pre) { $m = '[x]' }
        Write-Host ('    ' + $it.N + '. ' + $m + ' ' + $it.Text)
    }
    Write-Host '  Номера через пробел и Enter. Пустой Enter: как отмечено [x]. 0: ничего.' -ForegroundColor DarkGray
    $pick = @()
    while ($true) {
        $in = Read-Line
        if ($in -eq '') { $pick = @(@($Items) | Where-Object { $_.Pre } | ForEach-Object { [int]$_.N }); break }
        if ($in -eq '0') { $pick = @(); break }
        $pick = @()
        $bad = $false
        foreach ($t in ($in -split '[\s,;]+')) {
            if (-not $t) { continue }
            $n = 0
            if ([int]::TryParse($t, [ref]$n) -and @(@($Items) | Where-Object { [int]$_.N -eq $n }).Count -gt 0) { $pick += $n } else { $bad = $true }
        }
        if (-not $bad) { break }
        Write-Host '     Только номера из списка, через пробел.' -ForegroundColor Yellow
    }
    $pick = @($pick | Select-Object -Unique)
    $txt = 'ничего'
    if ($pick.Count -gt 0) { $txt = ($pick -join ' ') }
    Write-Host ('     > ' + $txt) -ForegroundColor Green
    return $pick
}

function Wait-Key([string]$Text = '  Нажми любую клавишу, чтобы закрыть окно...') {
    Write-Host ''
    Write-Host $Text -ForegroundColor DarkGray
    Clear-Keys
    try { [void][Console]::ReadKey($true) } catch { Start-Sleep -Seconds 5 }
}

function Test-Admin {
    ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Request-Admin {
    Write-Host ''
    Write-Host '  Нужны права администратора. Сейчас Windows спросит разрешение, нажми «Да».' -ForegroundColor Yellow
    try {
        $argList = @()
        if ($env:P3_ARG -match '^(1|2|4|5|6|7|9|10|12|13|16|17|after|reset|tools)$') { $argList = @($env:P3_ARG) }
        $start = @{ FilePath = $env:P3_SELF; Verb = 'RunAs'; ErrorAction = 'Stop' }
        if ($argList.Count -gt 0) { $start.ArgumentList = $argList }
        Start-Process @start
    }
    catch {
        Write-Host '  Без прав администратора ничего не получится. Запусти файл ещё раз и нажми «Да».' -ForegroundColor Red
        Wait-Key
    }
}

function Invoke-Native([string]$Exe, [string[]]$ArgList) {
    $ErrorActionPreference = 'Continue'
    $out = & $Exe @ArgList 2>&1 | ForEach-Object { [string]$_ }
    [pscustomobject]@{ Code = $LASTEXITCODE; Out = ($out -join "`n") }
}


# JSON is validated before replacing the current file. Never delete a good backup on failure.
function Write-JsonAtomic([string]$Path, $Object, [int]$Depth = 12) {
    $text = ConvertTo-Json -InputObject $Object -Depth $Depth
    [void](ConvertFrom-Json $text -ErrorAction Stop)
    Write-BoostTextAtomic $Path $text
}

function Write-BoostTextAtomic([string]$Path, [string]$Text) {
    if (Test-Path -LiteralPath $Path) {
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { throw ('Файл бэкапа является ссылкой: ' + $Path) }
    }
    $tmp = $Path + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
    try {
        [IO.File]::WriteAllText($tmp, $text, $Utf8NoBom)
        if ([IO.File]::ReadAllText($tmp, [Text.Encoding]::UTF8) -cne $Text) { throw ('Ошибка проверки записи: ' + $Path) }
        if ([IO.File]::Exists($Path)) { [IO.File]::Replace($tmp, $Path, ($Path + '.bak')) }
        else { [IO.File]::Move($tmp, $Path) }
    } finally { if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) } }
}

function Enter-BoostLock([switch]$GameRecovery) {
    if ($script:BoostLock) { return }
    [void][IO.Directory]::CreateDirectory($P3Root)
    try { $script:BoostLock = [IO.File]::Open((Join-Path $P3Root 'operation.lock'), [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None) }
    catch { throw 'Другой запуск BOOST уже меняет настройки. Закрой настройку, откат или игровой режим и повтори.' }
    try {
        # An abandoned side image may be the only way back. Do not replace the
        # installation or its backups until the game worker has reconciled it.
        $journal=Join-Path $P3Root 'game.json'
        if (-not $GameRecovery -and ((Test-Path -LiteralPath ($journal+'.pending') -ErrorAction Stop) -or
             (Test-Path -LiteralPath ($journal+'.snapshot') -ErrorAction Stop))) {
            throw 'Возврат настроек не подтверждён. Сначала восстанови игровой сеанс.'
        }
    } catch {Exit-BoostLock;throw}
}
function Protect-BoostDirectory {
    $dir = Get-Item -LiteralPath $P3Root -Force -ErrorAction Stop
    if (($dir.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { throw 'Папка бэкапа является ссылкой. Используй обычную локальную папку.' }
    $acl = New-Object Security.AccessControl.DirectorySecurity
    $acl.SetAccessRuleProtection($true, $false)
    $me = [Security.Principal.WindowsIdentity]::GetCurrent().User
    $acl.SetOwner($me)
    foreach ($sid in @($me, (New-Object Security.Principal.SecurityIdentifier('S-1-5-18')), (New-Object Security.Principal.SecurityIdentifier('S-1-5-32-544')))) {
        $rule = New-Object Security.AccessControl.FileSystemAccessRule($sid, 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow')
        $acl.AddAccessRule($rule)
    }
    Set-Acl -LiteralPath $P3Root -AclObject $acl -ErrorAction Stop
}
function Exit-BoostLock {
    if ($script:BoostLock) { $script:BoostLock.Dispose(); $script:BoostLock = $null }
}

function Get-AppPackages([string]$Name, [bool]$AllUsers) {
    if ($AllUsers) { return @(Get-AppxPackage -AllUsers -Name $Name -ErrorAction Stop) }
    return @(Get-AppxPackage -Name $Name -ErrorAction Stop)
}
function Test-RemovalAllUsers($St, [string]$Name) {
    if (-not $St.RemovalScopeVersion) { return $true } # Original 3.0 used AllUsers.
    return (@($St.RemovedAllUsersPkgs) -contains $Name)
}

function Test-NvidiaBackupFiles([string]$Directory) {
    try {
        $files = @(Get-ChildItem -LiteralPath $Directory -Filter '*.bin' -File -ErrorAction Stop)
        if ($files.Count -eq 0 -or @($files | Where-Object { $_.Length -eq 0 }).Count -gt 0) { return $false }
        $manifestPath = Join-Path $Directory 'manifest.json'
        if (-not (Test-Path -LiteralPath $manifestPath)) { return $true } # Legacy backup: no hash manifest.
        $manifest = Read-Json $manifestPath
        if ($manifest.Schema -ne 1 -or @($manifest.Files).Count -ne $files.Count) { return $false }
        foreach ($file in $files) {
            $entry = @($manifest.Files | Where-Object { $_.Name -ceq $file.Name })
            if ($entry.Count -ne 1 -or $entry[0].Hash -notmatch '^[a-fA-F0-9]{64}$') { return $false }
            if ((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256 -ErrorAction Stop).Hash -ne $entry[0].Hash) { return $false }
        }
        return $true
    } catch { return $false }
}

function Get-AfterReportTask {
    return @(Get-ScheduledTask -TaskPath '\' -ErrorAction Stop | Where-Object { $_.TaskName -eq $TaskAfter })
}
function Remove-AfterReportTask {
    foreach ($task in @(Get-AfterReportTask)) { Unregister-ScheduledTask -TaskName $TaskAfter -TaskPath '\' -Confirm:$false -ErrorAction Stop }
    if (@(Get-AfterReportTask).Count -gt 0) { throw 'Не удалось удалить задачу автоотчёта' }
}

function Read-Json([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    try { return (ConvertFrom-Json ([IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)) -ErrorAction Stop) }
    catch { throw ('Не удалось прочитать ' + $Path + '. Настройки остановлены. Сохрани файл и его .bak для восстановления. ' + $_.Exception.Message) }
}

function Add-BoostHistory([string]$Category,[string]$Title,[string]$Detail,[string]$Game='',[string]$Outcome='ok',[string]$SessionId='',[string]$Stage='',[long]$DurationSeconds=-1,$Summary=$null) {
    # History must never overwrite any recovery data or block recovery.
    $gate=$null
    try {
        $path=Join-Path $P3Root 'history.json'
        if ($Category -eq 'profile') {
            $folder=Join-Path $env:LOCALAPPDATA 'playsin boost'
            [void][IO.Directory]::CreateDirectory($folder)
            $path=Join-Path $folder 'console-history.json'
        }
        $gate=[IO.File]::Open(($path+'.lock'),[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::Write,[IO.FileShare]::None)
        $items=@()
        if (Test-Path -LiteralPath $path) {
            $history=Read-Json $path
            if ($history.schema -ne 1 -or $history.items -isnot [array]) { throw 'Проверь сохранённый журнал.' }
            $items=@($history.items | Select-Object -First 299)
        }
        $stamp=[long](([datetime]::UtcNow.Ticks-621355968000000000)/10000)
        $entry=[ordered]@{at=$stamp;category=$Category;title=$Title;detail=$Detail.Substring(0,[Math]::Min(1024,$Detail.Length));game=$Game;outcome=$Outcome}
        if ($SessionId -match '^[0-9a-f]{32}$') {
            $entry.sessionId=$SessionId
            if ($Stage -in @('start','end')) { $entry.stage=$Stage }
            if ($DurationSeconds -ge 0) { $entry.durationSeconds=$DurationSeconds }
            if ($Category -eq 'game' -and $Stage -eq 'end' -and $Summary) { $entry.summary=$Summary }
        }
        Write-JsonAtomic $path ([ordered]@{schema=1;items=(@($entry)+$items)})
    } catch { Write-Host ('  Журнал изменений недоступен. '+$_.Exception.Message) -ForegroundColor Yellow }
    finally {if ($gate) {$gate.Dispose()}}
}

function Read-StateDocument([string]$Path) {
    $file = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    if ($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Нужен обычный файл состояния BOOST.' }
    $text = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)
    if ($text -notmatch '^\s*\{') { throw 'Ожидался объект состояния BOOST.' }
    $st = ConvertFrom-Json $text -ErrorAction Stop
    if ($st.Product -cne 'BOOST' -or $st.Product -isnot [string] -or $st.Version -isnot [string] -or $st.Version -notmatch '^3\.[01234](?:\.\d+)?$') {
        throw 'Неизвестный продукт или несовместимая версия состояния.'
    }
    if ($st.RolledBack -isnot [bool] -or $st.Runs -isnot [array] -or $st.Runs.Count -eq 0 -or -not $st.Created -or $st.Created -is [array]) { throw 'Не хватает сведений о запуске или откате.' }
    foreach ($stamp in (@($st.Created) + @($st.Runs))) {
        $parsed = [datetime]::MinValue
        if ($stamp -isnot [datetime] -and ($stamp -isnot [string] -or -not [datetime]::TryParse($stamp, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind, [ref]$parsed))) {
            throw 'Не удалось прочитать даты запуска BOOST.'
        }
    }
    if ($null -ne $st.PendingDefExcl -and ($st.PendingDefExcl -isnot [string] -or $st.PendingDefExcl -notmatch '^[A-Za-z]:\\.+')) {
        throw 'Повреждена запись о незавершённом изменении Defender.'
    }
    foreach ($name in @('Tasks','DefExcl','PowerDevs','OwnedSchemes','RemovedPkgs','NvSet','LassoServices')) {
        if ($null -ne $st.$name -and $st.$name -isnot [array]) { throw ('Повреждён список ' + $name) }
    }
    return $st
}

# A single atomic snapshot is the commit point for both journals. Legacy files
# keep their original format until the next complete setup. The helper scripts
# change only the state view, never rewrite the registry just to bump a counter.
function Get-BoostPairPath { return ($StateFile + '.pair') }

function Get-BoostPairDigest($Pair) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $text = @([string]$Pair.OperationId,[string]$Pair.StateRevision,[string]$Pair.RegistryRevision,[string]$Pair.Initial,
            [string]$Pair.StateText,[string]$Pair.RegistryText) -join [char]0
        return [Convert]::ToBase64String($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($text)))
    } finally { $sha.Dispose() }
}

function Read-BoostPair {
    $path = Get-BoostPairPath
    $pair = Read-Json $path
    if ($pair.Product -cne 'BOOST' -or $pair.Schema -ne 1 -or $pair.OperationId -notmatch '^[0-9a-f]{32}$' -or
        $pair.Initial -isnot [bool] -or $pair.StateRevision -lt 1 -or $pair.RegistryRevision -lt 1 -or
        $pair.StateText -isnot [string] -or $pair.RegistryText -isnot [string] -or
        $pair.Digest -cne (Get-BoostPairDigest $pair)) {
        throw 'Общий снимок BOOST повреждён. Сохрани файлы и их копии .bak.'
    }
    return $pair
}

function Test-BoostPairView([string]$Path, [string]$Text) {
    if (-not (Test-Path -LiteralPath $Path -ErrorAction Stop)) { return $false }
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw ('Нужен обычный файл ' + $Path) }
    return [string]::Equals([IO.File]::ReadAllText($Path,[Text.Encoding]::UTF8),$Text,[StringComparison]::Ordinal)
}

function Test-InitialBoostPair($Pair) {
    # No earlier installation, both revisions start at one, no effects yet.
    if (-not $Pair.Initial -or $Pair.StateRevision -ne 1 -or $Pair.RegistryRevision -ne 1) { return $false }
    foreach ($path in @($StateFile,$RegFile,(Get-BoostPairPath))) {
        if (Test-Path -LiteralPath ($path + '.bak') -ErrorAction Stop) { return $false }
    }
    foreach ($path in @($StateFile,$RegFile)) {
        $text = if ($path -eq $StateFile) { $Pair.StateText } else { $Pair.RegistryText }
        if ((Test-Path -LiteralPath $path -ErrorAction Stop) -and -not (Test-BoostPairView $path $text)) { return $false }
    }
    $st = ConvertFrom-Json $Pair.StateText -ErrorAction Stop
    $rg = ConvertFrom-Json $Pair.RegistryText -ErrorAction Stop
    return ($st.Product -ceq 'BOOST' -and $st.OperationId -ceq $Pair.OperationId -and $rg.OperationId -ceq $Pair.OperationId -and
        $st.Revision -eq 1 -and $rg.Revision -eq 1 -and $st.Runs.Count -eq 1 -and -not $st.RolledBack -and
        $rg.Items -is [array] -and $rg.Items.Count -eq 0 -and -not $st.RunStatus -and
        -not $st.Tasks -and -not $st.PowerDevs -and -not $st.OwnedSchemes -and -not $st.PendingRestorePoint)
}

function Write-BoostPair($StateData, $RegistryData, [switch]$NewRun) {
    $pairPath = Get-BoostPairPath
    $previous = $null
    if (Test-Path -LiteralPath $pairPath -ErrorAction Stop) {
        $previous = Read-BoostPair
        if (-not (Test-BoostPairView $StateFile $previous.StateText) -or -not (Test-BoostPairView $RegFile $previous.RegistryText)) {
            throw 'Последняя запись была прервана. Сначала восстанови согласованную пару в «История и откат».'
        }
    }
    if ($NewRun) {
        $id = [guid]::NewGuid().ToString('N')
        $first = (-not $previous -and -not (Test-Path -LiteralPath $StateFile) -and -not (Test-Path -LiteralPath $RegFile))
    } else {
        if (-not $previous) { throw 'Не найден общий снимок BOOST.' }
        $id = $previous.OperationId
        $first = $false
        if ($StateData -and ($StateData.OperationId -cne $id -or $StateData.Revision -ne $previous.StateRevision)) {
            throw 'Состояние уже обновлено другим действием. Повтори операцию.'
        }
    }
    $revS = [long]$previous.StateRevision
    $revR = [long]$previous.RegistryRevision
    $stText = $previous.StateText
    $rgText = $previous.RegistryText
    if ($StateData) {
        $revS++
        $st = [ordered]@{}
        if ($StateData -is [Collections.IDictionary]) { foreach ($k in $StateData.Keys) { $st[$k] = $StateData[$k] } }
        else { foreach ($k in $StateData.PSObject.Properties) { $st[$k.Name] = $k.Value } }
        $st.OperationId = $id
        $st.Revision = $revS
        $stText = ConvertTo-Json -InputObject $st -Depth 12
    }
    if ($RegistryData) {
        $revR++
        $rg = [ordered]@{ Sign=$RegistryData.Sign; OperationId=$id; Revision=$revR; Items=$RegistryData.Items }
        $rgText = ConvertTo-Json -InputObject $rg -Depth 8
    }
    $pair = [ordered]@{
        Product='BOOST'; Schema=1; Initial=$first; OperationId=$id
        StateRevision=$revS; RegistryRevision=$revR; StateText=$stText; RegistryText=$rgText
    }
    $pair.Digest = Get-BoostPairDigest $pair
    # Publish both images together before either view and before any OS action.
    Write-JsonAtomic $pairPath $pair 4
    if ($RegistryData) { Write-BoostTextAtomic $RegFile $rgText }
    if ($StateData) {
        Write-BoostTextAtomic $StateFile $stText
        $StateData.OperationId = $id
        $StateData.Revision = $revS
    }
}

# A checkpoint attempt must never enable or disable System Protection itself.
# Its temporary creation frequency can be recovered after an interrupted process.
function Resume-BoostRestorePoint($St) {
    $record = $St.PendingRestorePoint
    if (-not $record) { return }
    $key = 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    $name = 'SystemRestorePointCreationFrequency'
    $old = $record.Original
    if ($record.Schema -ne 1 -or $record.Existed -isnot [bool] -or $record.Existed -ne ($null -ne $old) -or
        ($record.Existed -and ($old.Kind -ne 'DWord' -or $null -eq $old.Value))) {
        throw 'Не удалось прочитать исходный интервал создания точек восстановления.'
    }
    $now = Get-RegValue $key $name
    if ($now -and $now.Kind -eq 'DWord' -and $now.Value -eq 0) {
        if ($old) { Set-RawReg $key $name $old.Kind $old.Value }
        else { Remove-RawReg $key $name }
        $now = Get-RegValue $key $name
        if (($null -eq $old) -ne ($null -eq $now) -or ($old -and ($old.Kind -ne $now.Kind -or $old.Value -ne $now.Value))) {
            throw 'Проверка исходного интервала создания точек восстановления не пройдена.'
        }
    } elseif (($null -eq $old) -ne ($null -eq $now) -or ($old -and ($old.Kind -ne $now.Kind -or $old.Value -ne $now.Value))) {
        Log INFO 'Интервал создания точек восстановления был изменён вне BOOST. Сохранено новое значение.'
    }
    $St.PendingRestorePoint = $null
    try { Save-StateObj $St }
    catch { $St.PendingRestorePoint = $record; throw }
}

function Read-BoostState {
    try {
        if (Test-Path -LiteralPath ($StateFile + '.pair') -ErrorAction Stop) {
            $pair = Read-BoostPair
            if (-not (Test-BoostPairView $StateFile $pair.StateText) -or -not (Test-BoostPairView $RegFile $pair.RegistryText)) {
                if (Test-InitialBoostPair $pair) { return $null }
                throw ('Расхождение файлов. Запуск ' + $pair.OperationId + ', ожидаемые ревизии состояния и реестра ' + $pair.StateRevision + ' / ' + $pair.RegistryRevision + '.')
            }
            $current = Read-StateDocument $StateFile
            $registry = Read-RegistryBackup
            if ($current.OperationId -cne $pair.OperationId -or $current.Revision -ne $pair.StateRevision -or
                $registry.OperationId -cne $pair.OperationId -or $registry.Revision -ne $pair.RegistryRevision) {
                throw 'Номера запуска или ревизии файлов не совпали с общим снимком.'
            }
            return $current
        }
        if (Test-Path -LiteralPath ($StateFile + '.pair.bak') -ErrorAction Stop) { throw 'Не найден основной парный снимок BOOST.' }
        if (Test-Path -LiteralPath $StateFile -ErrorAction Stop) {
            $existing = Read-StateDocument $StateFile
            if ($existing.OperationId) { throw 'Общий снимок запуска BOOST отсутствует.' }
            if ($RegFile -and (Test-Path -LiteralPath $RegFile) -and (Read-Json $RegFile).OperationId) {
                throw 'Старый state.json и новый журнал реестра относятся к разным поколениям.'
            }
            return $existing
        }
        if ((Test-Path -LiteralPath ($StateFile + '.bak')) -or (Test-Path -LiteralPath $RegFile) -or (Test-Path -LiteralPath ($RegFile + '.bak'))) {
            throw 'Сохранились резервные файлы, но нет основного состояния.'
        }
        return $null
    } catch { throw ('Проверка state.json не пройдена. ' + $_.Exception.Message + ' Для проверки копии выбери пункт 4 «История и откат».') }
}

function Read-RegistryBackup([string]$Path = $RegFile) {
    $data = Read-Json $Path
    if ($null -eq $data -or $data.Items -isnot [array]) {
        throw ('Отсутствует или повреждён бэкап реестра: ' + $RegFile + '. Проверь исходный файл и его .bak.')
    }
    foreach ($entry in $data.Items) {
        if ($entry.Path -isnot [string] -or -not $entry.Path -or $entry.Name -isnot [string] -or
            $entry.Existed -isnot [bool] -or $entry.NewKind -isnot [string] -or -not $entry.NewKind -or
            $null -eq $entry.NewValue -or ($entry.Existed -and
            ($entry.Kind -isnot [string] -or -not $entry.Kind -or $null -eq $entry.Value))) {
            throw 'Повреждена запись бэкапа реестра. Проверь registry.json и его .bak.'
        }
    }
    return $data
}

function Get-BootMs($Since) {
    try {
        $e = Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Diagnostics-Performance/Operational'; Id = 100 } -MaxEvents 1 -ErrorAction Stop
    } catch { return $null }
    if (-not $e) { return $null }
    if ($Since -and $e.TimeCreated -lt $Since) { return $null }
    $x = [xml]$e.ToXml()
    $d = $x.Event.EventData.Data | Where-Object { $_.Name -eq 'BootTime' } | Select-Object -First 1
    if ($d) { return [int]$d.'#text' }
    return $null
}

function Get-Snapshot($Since) {
    $ram=$null; $procs=$null; $running=$null
    try {
        $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
        if ($os.TotalVisibleMemorySize -gt 0 -and $null -ne $os.FreePhysicalMemory -and
            $os.FreePhysicalMemory -ge 0 -and $os.FreePhysicalMemory -le $os.TotalVisibleMemorySize) {
            $ram = [int][math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1024)
        }
    } catch {}
    try {
        $list = @(Get-Process -ErrorAction Stop)
        if ($list.Count) { $procs = $list.Count }
    } catch {}
    try {
        $list = @(Get-Service -ErrorAction Stop)
        if ($list.Count) { $running = @($list | Where-Object { $_.Status -eq 'Running' }).Count }
    } catch {}
    [pscustomobject]@{
        BootMs    = (Get-BootMs $Since)
        RamUsedMB = $ram
        Procs     = $procs
        Services  = $running
        At        = (Get-Date).ToString('o')
    }
}

function Format-Measurement($Value, [string]$Unit='') {
    if ($null -eq $Value) { return 'нет данных' }
    return ([string]$Value + $Unit)
}

function Format-Boot($Ms) {
    if ($null -eq $Ms -or $Ms -le 0) { return 'нет данных' }
    return ('{0:N1} с' -f ($Ms / 1000))
}

# Окно консоли: без QuickEdit (клик мышью не замораживает батник), свернуть
$P3ConCode = @"
using System;
using System.Runtime.InteropServices;
public static class P3Con {
    [DllImport("kernel32.dll")] static extern IntPtr GetStdHandle(int n);
    [DllImport("kernel32.dll")] static extern bool GetConsoleMode(IntPtr h, out int m);
    [DllImport("kernel32.dll")] static extern bool SetConsoleMode(IntPtr h, int m);
    [DllImport("kernel32.dll")] static extern IntPtr GetConsoleWindow();
    [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int c);
    public static void NoQuickEdit() {
        IntPtr h = GetStdHandle(-10);
        int m;
        if (GetConsoleMode(h, out m)) { SetConsoleMode(h, (m & ~0x40) | 0x80); }
    }
    public static void Minimize() { ShowWindow(GetConsoleWindow(), 6); }
}
"@
function Set-NoQuickEdit {
    Set-BoostConsoleFont
    try { if (-not ('P3Con' -as [type])) { Add-Type -TypeDefinition $P3ConCode }; [P3Con]::NoQuickEdit() } catch {}
}

# Частота основного монитора: текущая, максимальная для текущего разрешения, смена частоты
$P3DisplayCode = @"
using System;
using System.Runtime.InteropServices;
public static class P3Display {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct DEVMODE {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmDeviceName;
        public short dmSpecVersion; public short dmDriverVersion; public short dmSize; public short dmDriverExtra;
        public int dmFields; public int dmPositionX; public int dmPositionY; public int dmDisplayOrientation; public int dmDisplayFixedOutput;
        public short dmColor; public short dmDuplex; public short dmYResolution; public short dmTTOption; public short dmCollate;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmFormName;
        public short dmLogPixels; public int dmBitsPerPel; public int dmPelsWidth; public int dmPelsHeight;
        public int dmDisplayFlags; public int dmDisplayFrequency;
        public int dmICMMethod; public int dmICMIntent; public int dmMediaType; public int dmDitherType;
        public int dmReserved1; public int dmReserved2; public int dmPanningWidth; public int dmPanningHeight;
    }
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern bool EnumDisplaySettings(string deviceName, int modeNum, ref DEVMODE devMode);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern int ChangeDisplaySettings(ref DEVMODE devMode, int flags);
}
"@
function Get-RefreshRate {
    if (-not ('P3Display' -as [type])) { Add-Type -TypeDefinition $P3DisplayCode }
    $dm = New-Object P3Display+DEVMODE
    $dm.dmSize = [int16][Runtime.InteropServices.Marshal]::SizeOf([type]'P3Display+DEVMODE')
    # -1 = текущий режим. [NullString] вместо $null: иначе PowerShell передаст пустую строку
    if (-not [P3Display]::EnumDisplaySettings([NullString]::Value, -1, [ref]$dm)) { return $null }
    $w = $dm.dmPelsWidth
    $h = $dm.dmPelsHeight
    $cur = $dm.dmDisplayFrequency
    $max = $cur
    $i = 0
    while ($i -lt 2000 -and [P3Display]::EnumDisplaySettings([NullString]::Value, $i, [ref]$dm)) {
        if ($dm.dmPelsWidth -eq $w -and $dm.dmPelsHeight -eq $h -and $dm.dmDisplayFrequency -gt $max) { $max = $dm.dmDisplayFrequency }
        $i++
    }
    $displayId = $null
    try { Initialize-BoostGraphicsNative; $displayId = [P3Graphics]::PrimaryMonitor() } catch {}
    return @{ DisplayId = $displayId; Current = $cur; Max = $max; W = $w; H = $h; Res = ('' + $w + 'x' + $h) }
}

# Ставит частоту основному монитору для текущего разрешения. true = Windows приняла
function Set-RefreshRate([int]$Hz) {
    if (-not ('P3Display' -as [type])) { Add-Type -TypeDefinition $P3DisplayCode }
    $dm = New-Object P3Display+DEVMODE
    $dm.dmSize = [int16][Runtime.InteropServices.Marshal]::SizeOf([type]'P3Display+DEVMODE')
    if (-not [P3Display]::EnumDisplaySettings([NullString]::Value, -1, [ref]$dm)) { return $false }
    $dm.dmDisplayFrequency = $Hz
    $dm.dmFields = 0x400000
    # CDS_UPDATEREGISTRY = 1: частота остаётся после перезагрузки
    return ([P3Display]::ChangeDisplaySettings([ref]$dm, 1) -eq 0)
}

function Test-BitLockerOn {
    try {
        $v = Get-CimInstance -Namespace 'root/cimv2/Security/MicrosoftVolumeEncryption' -ClassName Win32_EncryptableVolume -Filter ("DriveLetter='" + $env:SystemDrive + "'") -ErrorAction Stop
        if (-not $v -or [int]$v.ProtectionStatus -notin @(0, 1)) { throw 'Состояние защиты тома неизвестно' }
        return ([int]$v.ProtectionStatus -eq 1)
    } catch { throw 'Не удалось определить состояние BitLocker. Загрузчик не меняется.' }
}

# Перед правкой загрузчика: BitLocker на паузу на одну перезагрузку, иначе Windows спросит ключ восстановления
function Suspend-BitLockerOnce {
    try { $on = Test-BitLockerOn } catch { Log ERR $_.Exception.Message; return $false }
    if (-not $on) { return $true }
    try { [void](Suspend-BitLocker -MountPoint $env:SystemDrive -RebootCount 1 -ErrorAction Stop); Log INFO 'BitLocker на паузе на одну перезагрузку (потом включится сам)'; return $true }
    catch { Log ERR ('BitLocker не встал на паузу, загрузчик не трогаю: ' + $_.Exception.Message); return $false }
}

# Изоляция ядра: работает ли VBS, включена ли «Целостность памяти», закреплена ли в UEFI
function Get-VbsState {
    $running = $false
    try {
        $dg = Get-CimInstance -Namespace 'root/Microsoft/Windows/DeviceGuard' -ClassName Win32_DeviceGuard -ErrorAction Stop
        $running = ([int]$dg.VirtualizationBasedSecurityStatus -eq 2)
    } catch {}
    $hvci = Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' 'Enabled'
    $lock = Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard' 'Locked'
    return @{ Running = $running; Hvci = ($hvci -and [int]$hvci.Value -eq 1); Locked = ($lock -and [int]$lock.Value -eq 1) }
}

# Значение загрузчика (bcdedit /enum {current}): строка значения или $null, если не задано
function Get-BcdValue([string]$Name) {
    $r = Invoke-Native 'bcdedit.exe' @('/enum', '{current}')
    if ($r.Code -ne 0) { throw ('загрузчик не прочитался: ' + $r.Out) }
    if ($r.Out -match ('(?m)^' + [regex]::Escape($Name) + '\s+(\S+)')) { return $Matches[1] }
    return $null
}

# Значение параметра схемы питания «от сети» из реестра (там его хранит powercfg)
function Get-PowerAc([string]$Scheme, [string]$Sub, [string]$Setting) {
    $v = Get-RegValue ('HKLM\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes\' + $Scheme + '\' + $Sub + '\' + $Setting) 'ACSettingIndex'
    if ($v) { return [int64]$v.Value }
    return $null
}

# Use the hardware name once per generated tool. No driver or WMI requirement.
function Test-RyzenX3d([string]$Cpu='') {
    if (-not $Cpu) {
        if ($null -ne $script:BoostX3d) { return $script:BoostX3d }
        try {
            $Cpu=[string](Get-RegValue 'HKLM\HARDWARE\DESCRIPTION\System\CentralProcessor\0' 'ProcessorNameString').Value
        } catch { return $false }
        if (-not $Cpu) { return $false }
        $script:BoostX3d = $Cpu -match '\bRyzen\b.*\b[0-9]{4}H?X3D2?\b'
        return $script:BoostX3d
    }
    return ($Cpu -match '\bRyzen\b.*\b[0-9]{4}H?X3D2?\b')
}

function Get-ActiveScheme {
    $r = Invoke-Native 'powercfg.exe' @('/getactivescheme')
    if ($r.Code -eq 0 -and $r.Out -match '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}') { return $Matches[0] }
    return $null
}

function Test-SchemeExists([string]$Guid) {
    if (-not $Guid) { return $false }
    $result = Invoke-Native 'powercfg.exe' @('/list')
    if ($result.Code -ne 0 -or $result.Out -notmatch '[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}') {
        throw ('Список схем питания недоступен. Код powercfg: ' + $result.Code)
    }
    return ($result.Out -match [regex]::Escape($Guid))
}

function New-Shortcut([string]$Lnk, [string]$Target, [string]$ArgsLine, [string]$Dir, [string]$Icon, [string]$Desc, [int]$Style = 1) {
    $ws = New-Object -ComObject WScript.Shell
    $sc = $ws.CreateShortcut($Lnk)
    $sc.TargetPath = $Target
    if ($ArgsLine) { $sc.Arguments = $ArgsLine }
    if ($Dir) { $sc.WorkingDirectory = $Dir }
    if ($Icon) { $sc.IconLocation = $Icon }
    $sc.Description = $Desc
    $sc.WindowStyle = $Style
    $sc.Save()
}
'@
. ([scriptblock]::Create($CommonCode))

# PLAYSIN BOOST 3.0 · playsin333
# ---------------------------------------------------------------------
#  Бэкап: каждое значение реестра запоминается ДО изменения, вместе с тем,
#  что поставили мы (по этому списку работают откат и самопроверка).
#  При повторном запуске исходное значение не перезаписывается.
# ---------------------------------------------------------------------
$RegBackup = New-Object System.Collections.ArrayList
$RegIndex  = @{}
$State     = @{}
$RegNote   = ''
$RegNoFix  = $false

function Save-RegBackup {
    $o = [ordered]@{ Sign = $BR.Sign; Items = $RegBackup.ToArray() }
    if ($State.OperationId) { Write-BoostPair $null $o }
    else { Write-JsonAtomic $RegFile $o 8 }
}

# Подпись первым полем, дальше всё остальное
function Save-State([switch]$NewRun) {
    $o = [ordered]@{ Sign = $BR.Sign }
    foreach ($k in @($State.Keys | Sort-Object)) { if ($k -ne 'Sign') { $o[$k] = $State[$k] } }
    if ($NewRun -or $State.OperationId) {
        $reg = $null
        if ($NewRun) { $reg = [ordered]@{ Sign=$BR.Sign; Items=$RegBackup.ToArray() } }
        Write-BoostPair $o $reg -NewRun:$NewRun
        $State.OperationId = $o.OperationId
        $State.Revision = $o.Revision
    } else { Write-JsonAtomic $StateFile $o 12 }
}

function Initialize-Backup {
    if (-not (Test-Path -LiteralPath $P3Root)) { [void](New-Item -ItemType Directory -Path $P3Root -Force) }
    $s = Read-BoostState
    if (-not $s -and (Test-Path -LiteralPath (Get-BoostPairPath))) {
        $pair = Read-BoostPair
        if (-not (Test-InitialBoostPair $pair)) { throw 'Нельзя повторить прерванную инициализацию с непустым журналом.' }
        if (-not (Test-Path -LiteralPath $RegFile)) { Write-BoostTextAtomic $RegFile $pair.RegistryText }
        if (-not (Test-Path -LiteralPath $StateFile)) { Write-BoostTextAtomic $StateFile $pair.StateText }
        $s = Read-BoostState
        Write-Host '  Восстановлена прерванная первая запись BOOST. Настройки Windows ещё не менялись.' -ForegroundColor Yellow
    }
    $old = $null
    if (Test-Path -LiteralPath $StateFile) { $old = Read-RegistryBackup }
    elseif (Test-Path -LiteralPath $RegFile) { throw 'Обнаружен бэкап реестра без state.json. Проверь state.json и его .bak.' }
    if ($old -and $old.Items) {
        foreach ($e in @($old.Items | ForEach-Object { $_ })) {
            if ($null -eq $e) { continue }
            $e = [pscustomobject]@{ Path = [string]$e.Path; Name = [string]$e.Name; Existed = [bool]$e.Existed; Kind = $e.Kind; Value = $e.Value; NewKind = $e.NewKind; NewValue = $e.NewValue; Fix = [bool]$e.Fix; Note = [string]$e.Note; CapturedAt = $e.CapturedAt }
            $RegIndex[($e.Path + '|' + $e.Name).ToLower()] = $RegBackup.Count
            [void]$RegBackup.Add($e)
        }
    }
    if ($s) { foreach ($p in $s.PSObject.Properties) { $State[$p.Name] = $p.Value } }
    if (-not $State.Created) { $State.Created = (Get-Date).ToString('o') }
    if (-not $State.RemovalScopeVersion) {
        $State.RemovedAllUsersPkgs = @($State.RemovedPkgs | Where-Object { $_ })
        $State.RemovalScopeVersion = 1
    }
    $State.Sign = $BR.Sign
    $State.Product = 'BOOST'
    $State.Version = $P3Version
    $State.Build = 'free'
    $State.RolledBack = $false
    foreach ($k in @('Tasks', 'PowerDevs', 'RemovedApps', 'RemovedPkgs', 'DefExcl', 'PowerSet', 'Programs', 'GameRoots', 'GameProcs', 'GameClose', 'Runs')) {
        $State[$k] = @($State[$k] | Where-Object { $_ })
    }
    # Из JSON загрузчик приходит объектом, а писать в него нужно как в таблицу
    $bcd = @{}
    if ($State.Bcd -is [hashtable]) { $bcd = $State.Bcd }
    elseif ($State.Bcd) { foreach ($p in $State.Bcd.PSObject.Properties) { $bcd[$p.Name] = @{ Old = $p.Value.Old; New = $p.Value.New; Fix = [bool]$p.Value.Fix } } }
    $State.Bcd = $bcd
    $State.Runs = @($State.Runs) + (Get-Date).ToString('o')
    Save-State -NewRun
}

function Backup-RegValue([string]$Path, [string]$Name, [string]$Kind, $Value) {
    $id = ($Path + '|' + $Name).ToLower()
    $fresh = -not $RegIndex.ContainsKey($id)
    if ($fresh) {
        $cur = Get-RegValue $Path $Name
        $e = [pscustomobject]@{ Path = $Path; Name = $Name; Existed = $false; Kind = $null; Value = $null; NewKind = $Kind; NewValue = $Value; Fix = (-not $RegNoFix); Note = $RegNote; CapturedAt = [datetime]::UtcNow.ToString('o') }
        if ($null -ne $cur) { $e.Existed = $true; $e.Kind = $cur.Kind; $e.Value = $cur.Value }
        $RegIndex[$id] = $RegBackup.Count
        [void]$RegBackup.Add($e)
    } else {
        $e = $RegBackup[$RegIndex[$id]]
        $previous = $e.PSObject.Copy()
        $e.NewKind = $Kind
        $e.NewValue = $Value
        $e.Fix = (-not $RegNoFix)
        if ($RegNote) { $e.Note = $RegNote }
    }
    try { Save-RegBackup }
    catch {
        # A later successful save must not commit an unapplied target from this failed attempt.
        if ($fresh) { $RegBackup.RemoveAt($RegIndex[$id]); $RegIndex.Remove($id) }
        else { $RegBackup[$RegIndex[$id]] = $previous }
        throw
    }
}

function Set-Reg([string]$Path, [string]$Name, [string]$Kind, $Value) {
    Backup-RegValue $Path $Name $Kind $Value
    Set-RawReg $Path $Name $Kind $Value
}

# Spec: 'HIVE\путь|Имя|Тип|Значение'. После записи читаем назад
function Apply-Reg([string]$Title, [string[]]$Specs) {
    $script:RegNote = $Title
    $ok = 0
    $bad = @()
    foreach ($s in $Specs) {
        $p = $s.Split('|')
        try {
            Set-Reg $p[0] $p[1] $p[2] $p[3]
            $back = Get-RegValue $p[0] $p[1]
            if ($null -eq $back -or (Format-RegData $back.Kind $back.Value) -ne (Format-RegData $p[2] $p[3])) { throw 'после записи значение другое' }
            $ok++
        }
        catch { $bad += ($p[0] + '\' + $p[1] + ': ' + $_.Exception.Message) }
    }
    $script:RegNote = ''
    if ($bad.Count -eq 0) { Log OK ($Title + ' (' + $ok + ')') }
    else {
        Log ERR ($Title + ': не применилось ' + $bad.Count + ' из ' + $Specs.Count)
        foreach ($b in $bad) { Log INFO $b }
    }
}

function Disable-Svc([string[]]$Names) {
    $script:RegNote = 'служба'
    foreach ($n in $Names) {
        $path = 'HKLM\SYSTEM\CurrentControlSet\Services\' + $n
        $cur = Get-RegValue $path 'Start'
        if ($null -eq $cur) { Log SKIP ($n + ': такой службы нет'); continue }
        if ([int]$cur.Value -eq 4) { Log SKIP ($n + ': уже отключена'); continue }
        # Некоторые службы Windows закрывает от записи в реестр, тогда через sc.exe
        $done = $false
        Backup-RegValue $path 'Start' 'DWord' 4
        try { Set-RawReg $path 'Start' 'DWord' 4; $done = $true } catch {}
        if (-not $done) {
            $r = Invoke-Native 'sc.exe' @('config', $n, 'start=', 'disabled')
            $done = ($r.Code -eq 0)
        }
        $back = Get-RegValue $path 'Start'
        $done = ($done -and $back -and [int]$back.Value -eq 4)
        if ($done) {
            try { Stop-Service -Name $n -Force -ErrorAction Stop -WarningAction SilentlyContinue } catch {}
            Log OK ($n + ': отключена')
        } else { Log SKIP ($n + ': Windows защищает эту службу, пропускаю') }
    }
    $script:RegNote = ''
}

function Add-StateList([string]$Key, $Item) {
    if (@($State[$Key]) -contains $Item) { return }
    $hadKey = $State.Contains($Key)
    $previous = $State[$Key]
    $State[$Key] = @(@($previous) + $Item | Where-Object { $_ })
    try { Save-State }
    catch {
        if ($hadKey) { $State[$Key] = $previous } else { $State.Remove($Key) }
        throw
    }
}

# ---------------------------------------------------------------------
#  Железо и профиль
# ---------------------------------------------------------------------
# Объём видеопамяти из реестра драйвера: AdapterRAM 32-битный и на картах больше 4 ГБ врёт
function Get-GpuVram([string]$Name, $Vc) {
    foreach ($n in @(Get-RegSubKeys $GpuClass)) {
        if ($n -notmatch '^\d{4}$') { continue }
        $k = $GpuClass + '\' + $n
        try {
            $d = Get-RegValue $k 'DriverDesc'
            if (-not $d -or [string]$d.Value -ne $Name) { continue }
            $q = Get-RegValue $k 'HardwareInformation.qwMemorySize'
            if ($q) { return [math]::Round([double][uint64]$q.Value / 1GB, 1) }
            $m = Get-RegValue $k 'HardwareInformation.MemorySize'
            if ($m) {
                if ($m.Value -is [byte[]]) { $v = [BitConverter]::ToUInt32([byte[]]$m.Value, 0) }
                else { $v = [BitConverter]::ToUInt32([BitConverter]::GetBytes([int32]$m.Value), 0) }
                return [math]::Round([double]$v / 1GB, 1)
            }
        } catch {}
    }
    if ($Vc -and $Vc.AdapterRAM) { return [math]::Round([double][uint32]$Vc.AdapterRAM / 1GB, 1) }
    return 0
}

function Get-GpuList {
    $list = @()
    try { $controllers = @(Get-CimInstance Win32_VideoController -ErrorAction Stop) }
    catch { return @() }
    foreach ($vc in $controllers) {
        $name = [string]$vc.Name
        if (-not $name -or $name -match 'Microsoft Basic|Remote|Virtual|Parsec|Citrix|DisplayLink|Mirage|Indirect') { continue }
        $igpu = ($name -match 'Intel') -and ($name -notmatch 'Arc\b')
        if ($name -match 'Radeon\(TM\) Graphics|Radeon Graphics|Radeon\(TM\) Vega|Radeon Vega|Vega \d+ Graphics|Radeon\(TM\) \d{3}M|Radeon \d{3}M') { $igpu = $true }
        $disc = (-not $igpu) -and ($name -match 'NVIDIA|GeForce|Quadro|Radeon|FirePro|Arc\b')
        $date = $null
        try { if ($vc.DriverDate) { $date = [datetime]$vc.DriverDate } } catch {}
        $list += [pscustomobject]@{
            Name = $name; Pnp = [string]$vc.PNPDeviceID; Discrete = $disc; Integrated = $igpu
            Nvidia = ($name -match 'NVIDIA|GeForce|Quadro'); Amd = ($name -match 'Radeon|AMD|FirePro')
            VramGB = (Get-GpuVram $name $vc); DriverVer = [string]$vc.DriverVersion; DriverDate = $date
        }
    }
    return $list
}

# Слабая видеокарта: GTX до 1660 Ti и GTX 1070, RX 570–590, 5500 XT, 6500 XT, 4 ГБ и меньше, только встройка
function Test-WeakGpu($G) {
    $n = [string]$G.Name
    if ($G.VramGB -gt 0 -and $G.VramGB -le 4.1) { return @{ Weak = $true; Why = ('видеопамять ' + $G.VramGB + ' ГБ'); Known = $true } }
    if ($G.Nvidia) {
        if ($n -match 'RTX') { return @{ Weak = $false; Why = 'RTX'; Known = $true } }
        if ($n -match 'GTX\s*(\d{3,4})') {
            if ([int]$Matches[1] -eq 1080) { return @{ Weak = $false; Why = 'GTX 1080'; Known = $true } }
            return @{ Weak = $true; Why = 'GTX до 1660 Ti / 1070'; Known = $true }
        }
        if ($n -match '\bGT\s*\d{3,4}|\bMX\s*\d{3}|Quadro') { return @{ Weak = $true; Why = 'офисная или старая NVIDIA'; Known = $true } }
    }
    if ($G.Amd) {
        if ($n -match 'RX\s*Vega') { return @{ Weak = $true; Why = 'RX Vega'; Known = $true } }
        if ($n -match 'RX\s*(\d{3,4})') {
            $m = [int]$Matches[1]
            if ($m -lt 1000) { return @{ Weak = $true; Why = ('RX ' + $m); Known = $true } }
            if (@(5300, 5500, 6300, 6400, 6500) -contains $m) { return @{ Weak = $true; Why = ('RX ' + $m); Known = $true } }
            return @{ Weak = $false; Why = ('RX ' + $m); Known = $true }
        }
        if ($n -match '\bR9\b|\bR7\b|\bHD\s*\d') { return @{ Weak = $true; Why = 'старая Radeon'; Known = $true } }
    }
    if ($n -match 'Arc\b') { return @{ Weak = $false; Why = 'Intel Arc'; Known = $true } }
    if ($G.VramGB -gt 4.1) { return @{ Weak = $false; Why = 'карта не из списка, видеопамяти больше 4 ГБ'; Known = $false } }
    return @{ Weak = $true; Why = 'карта не из списка, видеопамять не определилась'; Known = $false }
}

# Поколение Intel Core по названию: i7-8700 → 8, i5-10400 → 10. Не Intel Core iX → 0
function Get-IntelGen([string]$Cpu) {
    if ($Cpu -notmatch 'Intel' -or $Cpu -notmatch '\bi[3579]-(\d{4,5})(?:[a-z][a-z0-9]*)?\b') { return 0 }
    $num = $Matches[1]
    # Mobile parts such as 1165G7 and 1240P also have a two-digit generation.
    if ($num -match '^1[0-4]') { return [int]$num.Substring(0, 2) }
    if ($num -match '^[2-9]\d{3}$') { return [int]$num.Substring(0, 1) }
    return 0
}

# Слабый процессор: Intel до 11 поколения, Ryzen на Zen, Zen+ и Zen 2 (1000–4000, 5300U/5500U/5700U, мобильные 7x2x)
function Test-WeakCpu([string]$Cpu) {
    if ($Cpu -match 'Intel') {
        if ($Cpu -match 'Core\(TM\) Ultra|Core Ultra') { return @{ Weak = $false; Why = 'Intel Core Ultra'; Known = $true } }
        if ($Cpu -match 'Pentium|Celeron|Atom|Processor N\d|\bN\d{2,3}\b|Core\(TM\)2|Core 2') { return @{ Weak = $true; Why = 'Pentium, Celeron или N-серия'; Known = $true } }
        $gen = Get-IntelGen $Cpu
        if ($gen -gt 0 -and $gen -le 11) { return @{ Weak = $true; Why = ('Intel ' + $gen + '-го поколения'); Known = $true } }
        if ($gen -ge 12) { return @{ Weak = $false; Why = ('Intel ' + $gen + '-го поколения'); Known = $true } }
        if ($Cpu -match 'Core\(TM\) i[3579] CPU|Core\(TM\) i[3579]\s+\d{3}\b') { return @{ Weak = $true; Why = 'Intel 1-го поколения'; Known = $true } }
        if ($Cpu -match 'Core\(TM\) [3579] \d{3}|Core [3579] \d{3}') { return @{ Weak = $false; Why = 'Intel Core новой серии'; Known = $true } }
        return @{ Weak = $false; Why = 'процессор не из списка'; Known = $false }
    }
    if ($Cpu -match 'AMD') {
        if ($Cpu -match 'Athlon|FX-|\bA\d{1,2}-|Phenom|Sempron|\bE\d-') { return @{ Weak = $true; Why = 'Athlon, FX или A-серия'; Known = $true } }
        if ($Cpu -match 'Ryzen\s*(?:Threadripper\s*)?(?:PRO\s*)?[3579]?\s*(?:PRO\s*)?(\d)(\d)(\d)(\d)([A-Za-z0-9]*)') {
            $s = [int]$Matches[1]
            $d3 = [int]$Matches[3]
            $suf = [string]$Matches[5]
            $model = [int]($Matches[1] + $Matches[2] + $Matches[3] + $Matches[4])
            $mobile = ($suf -match '^(U|H|HS|HX|HN)')
            if ($s -le 4) { return @{ Weak = $true; Why = ('Ryzen ' + $model + ' (Zen, Zen+ или Zen 2)'); Known = $true } }
            if ($s -eq 5 -and $suf -match '^U' -and @(5300, 5500, 5700) -contains $model) { return @{ Weak = $true; Why = ('Ryzen ' + $model + 'U (Zen 2)'); Known = $true } }
            if ($s -ge 7 -and $mobile -and $d3 -le 2) { return @{ Weak = $true; Why = ('Ryzen ' + $model + $suf + ' (Zen 2)'); Known = $true } }
            return @{ Weak = $false; Why = ('Ryzen ' + $model + $suf); Known = $true }
        }
        return @{ Weak = $false; Why = 'процессор не из списка'; Known = $false }
    }
    return @{ Weak = $false; Why = 'процессор не из списка'; Known = $false }
}

# Тип диска по букве: 'SSD', 'HDD' или '' (не определился)
function Get-DriveKind([string]$Letter) {
    try {
        $part = Get-Partition -DriveLetter $Letter -ErrorAction Stop
        $pd = Get-PhysicalDisk -ErrorAction Stop | Where-Object { [string]$_.DeviceId -eq [string]$part.DiskNumber } | Select-Object -First 1
        if (-not $pd) { return '' }
        $media = [string]$pd.MediaType
        $bus = [string]$pd.BusType
        if ($media -eq 'SSD' -or $media -eq '4' -or $bus -eq 'NVMe' -or $bus -eq '17') { return 'SSD' }
        if ($media -eq 'HDD' -or $media -eq '3') { return 'HDD' }
        if ($pd.SpindleSpeed -eq 0) { return 'SSD' }
    } catch {}
    return ''
}

# Где стоят игры: библиотеки Steam, Epic и папки Riot Games
function Get-GameFolders($Status=$null, [string[]]$LocalDrives=$null, $SearchToken=$null) {
    if ($null -eq $Status) { $Status=@{} }
    $Status.Issues=@()
    $found = New-Object System.Collections.ArrayList
    # Desktop searches only fixed local libraries. Keep the existing BAT discovery scope.
    $localOnly=$null -ne $SearchToken
    function Test-LocalGameFolder([string]$Path) {
        if (-not $localOnly) { return $true }
        if ($Path -notmatch '^[A-Za-z]:[\\/]') { return $false }
        $full=[IO.Path]::GetFullPath($Path)
        if ($LocalDrives -notcontains $full.Substring(0,2)) { return $false }
        $part=[IO.Path]::GetPathRoot($full)
        foreach ($child in $full.Substring($part.Length).Split('\')) {
            if (-not $child) { continue }
            $part=[IO.Path]::Combine($part,$child)
            if ([IO.File]::GetAttributes($part) -band [IO.FileAttributes]::ReparsePoint) { return $false }
        }
        return $true
    }
    $steam=$null
    try { $steam = Get-RegValue 'HKCU\Software\Valve\Steam' 'SteamPath' }
    catch { $Status.Issues += 'Steam · не удалось прочитать путь установки' }
    if ($steam -and $steam.Value) {
        $libs = @(([string]$steam.Value) -replace '/', '\')
        try {
            $vdf = [IO.Path]::Combine($libs[0], 'steamapps', 'libraryfolders.vdf')
            if ((Test-LocalGameFolder $libs[0]) -and (Test-Path -LiteralPath $vdf -PathType Leaf -ErrorAction Stop)) {
                if ($localOnly -and (-not (Test-LocalGameFolder $vdf) -or [IO.FileInfo]::new($vdf).Length -gt 4MB)) { throw 'Проверь файл библиотеки' }
                foreach ($m in [regex]::Matches([IO.File]::ReadAllText($vdf), '"path"\s+"([^"]+)"')) { $libs += ($m.Groups[1].Value -replace '\\\\', '\') }
            }
        } catch { $Status.Issues += 'Steam · не прочитан libraryfolders.vdf' }
        foreach ($lib in @($libs | Select-Object -Unique)) {
            if ($localOnly -and $SearchToken.IsCancellationRequested) { return }
            if ([string]::IsNullOrWhiteSpace([string]$lib)) { continue }
            try {
                $common = [IO.Path]::Combine($lib, 'steamapps', 'common')
                if (-not (Test-LocalGameFolder $lib)) { throw 'Библиотека вне локального диска' }
                if (-not (Test-Path -LiteralPath $lib -PathType Container -ErrorAction Stop)) { throw 'Диск недоступен' }
                if (-not (Test-Path -LiteralPath $common -PathType Container -ErrorAction Stop)) { continue }
                if (-not (Test-LocalGameFolder $common)) { throw 'Папка вне локальной библиотеки' }
                foreach ($g in @(Get-ChildItem -LiteralPath $common -Directory -ErrorAction Stop)) {
                    if ($localOnly -and $SearchToken.IsCancellationRequested) { return }
                    if ($g.Name -match 'Steamworks|Redist|Proton|Runtime') { continue }
                    [void]$found.Add([pscustomobject]@{ Path = $g.FullName; Title = $g.Name; Source='Steam' })
                }
            } catch { $Status.Issues += ('Steam · недоступна библиотека ' + $lib) }
        }
    }
    try {
        $man = Join-Path $env:ProgramData 'Epic\EpicGamesLauncher\Data\Manifests'
        if (Test-Path -LiteralPath $man -PathType Container -ErrorAction Stop) {
            if (-not (Test-LocalGameFolder $man)) { throw 'Манифесты вне локального диска' }
            foreach ($f in @(Get-ChildItem -LiteralPath $man -File -Filter '*.item' -ErrorAction Stop)) {
                if ($localOnly -and $SearchToken.IsCancellationRequested) { return }
                try {
                    if ($localOnly -and ($f.Length -gt 4MB -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint))) { throw 'Проверь манифест' }
                    $j = ConvertFrom-Json ([IO.File]::ReadAllText($f.FullName)) -ErrorAction Stop
                    if ($j.InstallLocation -isnot [string] -or $j.InstallLocation -notmatch '^(?:[A-Za-z]:[\\/]|\\\\[^\\]+\\[^\\]+\\).+') { throw 'Путь установки не указан' }
                    $dir=[IO.Path]::GetFullPath($j.InstallLocation)
                    if (-not (Test-LocalGameFolder $dir)) { throw 'Папка вне локальной библиотеки' }
                    if ($j.bIsIncompleteInstall -eq $true -or -not (Test-Path -LiteralPath $dir -PathType Container -ErrorAction Stop)) {
                        $Status.Issues += ('Epic · установка отсутствует или не завершена, ' + $f.Name)
                        continue
                    }
                    [void]$found.Add([pscustomobject]@{ Path = $dir; Title = [string]$j.DisplayName; Source='Epic'; Launch=[string]$j.LaunchExecutable })
                } catch { $Status.Issues += ('Epic · не прочитан манифест или путь, ' + $f.Name) }
            }
        }
    } catch { $Status.Issues += 'Epic · папка манифестов недоступна' }
    try {
        if ($localOnly) { $drives=@(foreach($id in $LocalDrives){ [pscustomobject]@{DeviceID=$id} }) }
        else { $drives=@(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction Stop) }
    }
    catch { $drives=@(); $Status.Issues += 'Riot · не удалось получить список дисков' }
    foreach ($drv in $drives) {
        if ($localOnly -and $SearchToken.IsCancellationRequested) { return }
        $riot = [string]$drv.DeviceID + '\Riot Games'
        try {
            if (-not (Test-Path -LiteralPath $riot -PathType Container -ErrorAction Stop)) { continue }
            if (-not (Test-LocalGameFolder $riot)) { throw 'Папка вне локального диска' }
            foreach ($g in @(Get-ChildItem -LiteralPath $riot -Directory -ErrorAction Stop)) {
                if ($g.Name -match 'Riot Client') { continue }
                [void]$found.Add([pscustomobject]@{ Path = $g.FullName; Title = $g.Name; Source='Riot' })
            }
        } catch { $Status.Issues += ('Riot · недоступна папка ' + $riot) }
    }
    $Status.Folders=$found.Count
    return $found
}

# Папки для исключений Defender: steamapps\common целиком, Epic и Riot только папка самой игры
function Get-GameRoots {
    $roots = @()
    foreach ($g in @(Get-GameFolders)) {
        try { $p = Split-Path -Parent ([string]$g.Path) } catch { continue }
        if ($p -notmatch '\\steamapps\\common$') { $p = [string]$g.Path }
        if ($p -and $p -match '^[A-Za-z]:\\.+' -and (Test-Path -LiteralPath $p) -and $roots -notcontains $p) { $roots += $p }
    }
    return $roots
}

function Get-GameExes($Status=$null) {
    if ($null -eq $Status) { $Status=@{} }
    $found = @()
    foreach ($g in @(Get-GameFolders $Status | Sort-Object -Property Path -Unique)) {
        $dir = [string]$g.Path
        $scanErrors=@()
        try {
            foreach ($f in @(Get-ChildItem -LiteralPath $dir -Recurse -Depth 5 -File -Filter '*.exe' -ErrorAction SilentlyContinue -ErrorVariable scanErrors | Where-Object { $GameExeNames -contains $_.Name })) {
                if ($found -notcontains $f.FullName) { $found += $f.FullName }
            }
        } catch { $scanErrors=@($_) }
        if ($scanErrors.Count) { $Status.Issues += ('Не все файлы доступны в ' + $dir) }
    }
    $Status.Result = if ($found.Count) { 'found' } elseif ($Status.Issues.Count) { 'unavailable' } elseif ($Status.Folders) { 'unrecognized' } else { 'empty' }
    return $found
}

# OneDrive: установлен ли и лежат ли в нём папки пользователя (тогда удалять нельзя)
function Get-OneDriveInfo {
    $setups = @()
    foreach ($p in @("$env:LOCALAPPDATA\Microsoft\OneDrive", "$env:ProgramFiles\Microsoft OneDrive", "${env:ProgramFiles(x86)}\Microsoft OneDrive")) {
        foreach ($f in @(Get-ChildItem -LiteralPath $p -Recurse -Depth 2 -Filter 'OneDriveSetup.exe' -File -ErrorAction SilentlyContinue)) { $setups += $f.FullName }
    }
    foreach ($f in @("$env:SystemRoot\System32\OneDriveSetup.exe", "$env:SystemRoot\SysWOW64\OneDriveSetup.exe")) { if (Test-Path -LiteralPath $f) { $setups += $f } }
    $installed = (Test-Path -LiteralPath "$env:LOCALAPPDATA\Microsoft\OneDrive\OneDrive.exe") -or (Test-Path -LiteralPath "$env:ProgramFiles\Microsoft OneDrive\OneDrive.exe") -or (Test-Path -LiteralPath "${env:ProgramFiles(x86)}\Microsoft OneDrive\OneDrive.exe")
    $why = $null
    $shell = 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'
    foreach ($n in @('Desktop', 'Personal', 'My Pictures', '{F42EE2D3-909F-4907-8871-4C22FC0BF756}')) {
        $v = Get-RegValue $shell $n
        if ($v -and [string]$v.Value -match 'OneDrive') { $why = 'рабочий стол, документы или изображения перенесены в OneDrive'; break }
    }
    if (-not $why) {
        foreach ($a in @(Get-RegSubKeys 'HKCU\Software\Microsoft\OneDrive\Accounts')) {
            $f = Get-RegValue ('HKCU\Software\Microsoft\OneDrive\Accounts\' + $a) 'UserFolder'
            try {
                if (-not $f -or -not (Test-Path -LiteralPath ([string]$f.Value) -PathType Container -ErrorAction Stop)) { throw 'папка недоступна' }
                $cloud = Get-ChildItem -LiteralPath ([string]$f.Value) -Recurse -Force -ErrorAction Stop |
                    Where-Object { ([int]$_.Attributes -band 0x441000) -ne 0 } | Select-Object -First 1
                if ($cloud) { $why = 'в OneDrive есть данные, доступные по запросу'; break }
            } catch { $why = 'не удалось полностью проверить папку OneDrive'; break }
        }
    }
    return @{ Installed = $installed; Setups = @($setups | Select-Object -Unique); Block = $why }
}

function Get-SystemInfo {
    $cv = 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $build = [int](Get-RegValue $cv 'CurrentBuildNumber').Value
    $isWin11 = $build -ge 22000
    $edition = [string](Get-RegValue $cv 'ProductName').Value
    if ($isWin11) { $edition = $edition -replace 'Windows 10', 'Windows 11' }
    $dv = Get-RegValue $cv 'DisplayVersion'
    if ($null -eq $dv) { $dv = Get-RegValue $cv 'ReleaseId' }
    $ver = ''
    if ($dv) { $ver = ' ' + $dv.Value }

    $cs = Get-CimInstance Win32_ComputerSystem
    $ramGB = [math]::Round($cs.TotalPhysicalMemory / 1GB)
    $ramKB = [int64][math]::Floor($cs.TotalPhysicalMemory / 1KB)
    $cpu = ([string](@(Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue) | Select-Object -First 1).Name).Trim()

    $gpus = @(Get-GpuList)
    $dgpu = @($gpus | Where-Object { $_.Discrete })
    $main = $null
    if ($dgpu.Count -gt 0) { $main = $dgpu | Sort-Object -Property VramGB -Descending | Select-Object -First 1 }
    $isNvidia = ($main -and $main.Nvidia)
    $isAmd = ($main -and $main.Amd)

    # Память: тип, частота сейчас и на которую рассчитана. 26 = DDR4, 34 = DDR5, 24 = DDR3
    $ramMHz = 0; $ramRated = 0; $ramType = ''
    try {
        $mods = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction Stop)
        $ramMHz = [int](($mods | ForEach-Object { if ($_.ConfiguredClockSpeed) { [int]$_.ConfiguredClockSpeed } else { [int]$_.Speed } } | Measure-Object -Minimum).Minimum)
        $ramRated = [int](($mods | ForEach-Object { [int]$_.Speed } | Measure-Object -Minimum).Minimum)
        $t = [int](@($mods | ForEach-Object { $_.SMBIOSMemoryType }) | Select-Object -First 1)
        if ($t -eq 26) { $ramType = 'DDR4' } elseif ($t -eq 34) { $ramType = 'DDR5' } elseif ($t -eq 24) { $ramType = 'DDR3' }
    } catch {}

    # Ноутбук: по типу корпуса, батарея только если корпус не определился
    $laptopTypes = @(8, 9, 10, 11, 12, 14, 18, 21, 30, 31, 32)
    $chassis = @(Get-CimInstance Win32_SystemEnclosure -ErrorAction SilentlyContinue | ForEach-Object { $_.ChassisTypes })
    $hasBattery = @(Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue).Count -gt 0
    $isLaptop = @($laptopTypes | Where-Object { $chassis -contains $_ }).Count -gt 0
    $chassisUnknown = ($chassis.Count -eq 0) -or (@($chassis | Where-Object { @(1, 2) -notcontains $_ }).Count -eq 0)
    if (-not $isLaptop -and $hasBattery -and $chassisUnknown) { $isLaptop = $true }

    $kind = Get-DriveKind $env:SystemDrive.Substring(0, 1)
    $isSSD = ($kind -eq 'SSD')
    $diskNote = $kind
    if (-not $kind) { $diskNote = 'не определился, считаю HDD' }

    $rr = $null
    try { $rr = Get-RefreshRate } catch {}

    $wg = @{ Weak = $false; Why = 'нет данных об адаптере'; Known = $false }
    if ($main) { $wg = Test-WeakGpu $main }
    elseif ($gpus.Count -gt 0 -and @($gpus | Where-Object { -not $_.Integrated }).Count -eq 0) {
        $wg = @{ Weak = $true; Why = 'только встроенная графика'; Known = $true }
    }
    $wc = Test-WeakCpu $cpu
    $wr = ($cs.TotalPhysicalMemory / 1GB) -le 8.5

    $devs = @{ Printer = $false; Bluetooth = $false; Xbox = $false; Bio = $false }
    try { $devs.Printer = @(Get-CimInstance Win32_Printer -ErrorAction Stop | Where-Object { [string]$_.Name -notmatch 'PDF|XPS|OneNote|Fax|Факс' -and [string]$_.PortName -notmatch '^(PORTPROMPT|nul|FILE)' }).Count -gt 0 } catch {}
    try { $devs.Bluetooth = @(Get-PnpDevice -Class Bluetooth -PresentOnly -ErrorAction Stop | Where-Object { [string]$_.InstanceId -match '^USB\\|^PCI\\' -or [string]$_.FriendlyName -match 'Adapter|Radio|Адаптер' }).Count -gt 0 } catch {}
    try { $devs.Xbox = @(Get-AppxPackage -AllUsers -Name 'Microsoft.GamingApp' -ErrorAction Stop).Count -gt 0 } catch {}
    try { $devs.Bio = @(Get-PnpDevice -Class Biometric -PresentOnly -ErrorAction Stop).Count -gt 0 } catch {}

    $vgk = (Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Services\vgk' 'Start') -or (Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Services\vgc' 'Start')
    $faceit = [bool](Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Services\FACEIT' 'Start')

    return @{
        Build = $build; IsWin11 = $isWin11; Name = ($edition + $ver + ' (сборка ' + $build + ')')
        RamGB = $ramGB; RamKB = $ramKB; RamMHz = $ramMHz; RamRated = $ramRated; RamType = $ramType
        Cpu = $cpu; Gpus = $gpus; Gpu = $(if ($gpus.Count) { ($gpus | ForEach-Object { $_.Name }) -join ' + ' } else { 'нет данных' }); Main = $main
        HasDGpu = ($dgpu.Count -gt 0); MultiGpu = ($gpus.Count -gt 1); IsNvidia = [bool]$isNvidia; IsAmdGpu = [bool]$isAmd
        IsLaptop = $isLaptop; IsSSD = $isSSD; DiskNote = $diskNote; Refresh = $rr
        WeakGpu = $wg; WeakCpu = $wc; WeakRam = $wr; Devices = $devs; Vanguard = [bool]$vgk; Faceit = $faceit
    }
}

# Профиль: ноутбук по корпусу, иначе слабый ПК при любом слабом пункте, иначе мощный
function Get-AutoProfile($Sys) {
    if ($Sys.IsLaptop) { return 'Laptop' }
    if ($Sys.WeakGpu.Weak -or $Sys.WeakCpu.Weak -or $Sys.WeakRam) { return 'Weak' }
    return 'Strong'
}

$ProfileTitle = @{ Weak = 'ПК с ограничением CPU, RAM или GPU'; Strong = 'ПК без выявленных ограничений по эвристике'; Laptop = 'Ноутбук' }

# PLAYSIN BOOST 3.0 · playsin333
# ---------------------------------------------------------------------
#  Видеокарта: профиль NVIDIA и настройки AMD Adrenalin
# ---------------------------------------------------------------------
# Настройки глобального профиля NVIDIA: имя в Profile Inspector, ID, значение
function Get-NvSettings([bool]$WeakVideo, [bool]$Ultra) {
    $set = @(
        @('Power management mode', 274197361, 1),
        @('Maximum pre-rendered frames', 8102046, 1),
        @('Ultra Low Latency - CPL State', 390467, 1),
        @('Texture filtering - Quality', 13510289, 20),
        @('Anisotropic filter - Sample Optimization', 15151633, 1),
        @('Shader Cache - Cache Size', 11306135, 4294967295),
        @('Antialiasing - FXAA Enabled', 276089202, 0),
        @('Antialiasing - MFAA Enabled', 10011052, 0),
        @('Ambient Occlusion - Setting', 6714153, 0)
    )
    if ($Ultra) {
        $set[2] = @('Ultra Low Latency - CPL State', 390467, 2)
        $set += ,@('Ultra Low Latency - Enabled', 277041152, 1)
    }
    # Слабой видеокарте помогает ещё потоковая и трилинейная оптимизация
    if ($WeakVideo) {
        $set += ,@('Threaded optimization', 549528094, 1)
        $set += ,@('Texture filtering - Trilinear optimization', 3066610, 0)
    }
    return $set
}

# AMD Radeon: Anti-Lag, Chill, Boost в разделе видеокарты, остальное в UMD цифрами в UTF-16.
# Меняем только то, что у драйвера уже есть
function Get-AmdGpuKeys([bool]$SkipIgpu) {
    $keys = @()
    foreach ($n in @(Get-RegSubKeys $GpuClass)) {
        if ($n -notmatch '^\d{4}$') { continue }
        $k = $GpuClass + '\' + $n
        try {
            $desc = [string](Get-RegValue $k 'DriverDesc').Value
            $prov = Get-RegValue $k 'ProviderName'
            if (-not ($desc -match 'Radeon|AMD' -or ($prov -and [string]$prov.Value -match 'Advanced Micro Devices|AMD'))) { continue }
            # Встроенная Radeon в процессоре: через неё идёт экран ноутбука, не трогаем
            if ($SkipIgpu -and $desc -match 'Radeon\(TM\) Graphics|Radeon Graphics|Vega \d+ Graphics|Radeon\(TM\) Vega|Radeon Vega|Radeon\(TM\) \d{3}M|Radeon \d{3}M') { continue }
            if (@(Get-RegSubKeys $k) -contains 'UMD') { $keys += [pscustomobject]@{ Key = $k; Title = $desc } }
        } catch {}
    }
    return $keys
}

function Set-AmdUmd([string]$Key, [string]$Name, [string]$Digits) {
    $cur = Get-RegValue ($Key + '\UMD') $Name
    if ($null -eq $cur) { return $false }
    $hex = (([Text.Encoding]::Unicode.GetBytes($Digits)) | ForEach-Object { $_.ToString('X2') }) -join ''
    Set-Reg ($Key + '\UMD') $Name 'Binary' $hex
    return $true
}

function Set-AmdKmd([string]$Key, [string]$Name, [int]$Value) {
    $cur = Get-RegValue $Key $Name
    if ($null -eq $cur) { return $false }
    Set-Reg $Key $Name 'DWord' $Value
    return $true
}

function Apply-AmdProfile([bool]$WeakVideo, [bool]$SkipIgpu, [bool]$ChangeQuality = $true) {
    $gpus = @(Get-AmdGpuKeys $SkipIgpu)
    if ($gpus.Count -eq 0) { Log SKIP 'Нет ключей Adrenalin (драйвер без панели или видеокарта не Radeon), пропускаю'; return $false }
    $script:RegNote = 'AMD Adrenalin'
    $any = $false
    foreach ($g in $gpus) {
        $done = @()
        try {
            if (Set-AmdKmd $g.Key 'KMD_DeLagEnabled' 1) { $done += 'Anti-Lag вкл' }
            if (Set-AmdKmd $g.Key 'KMD_ChillEnabled' 0) { $done += 'Chill выкл' }
            if (Set-AmdKmd $g.Key 'KMD_RadeonBoostEnabled' 0) { $done += 'Boost выкл' }
            if (Set-AmdUmd $g.Key 'TurboSync' '0') { $done += 'Enhanced Sync выкл' }
            if ($ChangeQuality) {
            if (Set-AmdUmd $g.Key 'TFQ' '2') { $done += 'фильтрация текстур «Производительность»' }
            if (Set-AmdUmd $g.Key 'SurfaceFormatReplacements' '1') { $done += 'оптимизация формата поверхности вкл' }
            if ($WeakVideo) {
                if ((Set-AmdUmd $g.Key 'Tessellation_OPTION' '2') -and (Set-AmdUmd $g.Key 'Tessellation' '1')) { $done += 'тесселяция выкл' }
            }
            }
            if ($done.Count -gt 0) { $any = $true; Log OK ($g.Title + ': ' + ($done -join ', ') + ' (после перезагрузки)') }
            else { Log SKIP ($g.Title + ': у этого драйвера нет знакомых настроек, Adrenalin руками') }
        } catch { Log ERR ($g.Title + ': ' + $_.Exception.Message) }
    }
    $script:RegNote = ''
    return $any
}

# ---------------------------------------------------------------------
#  Сеть и устройства
# ---------------------------------------------------------------------
function Get-NicClassKey([string]$Guid) {
    foreach ($n in @(Get-RegSubKeys $NetClass)) {
        if ($n -notmatch '^\d{4}$') { continue }
        try {
            $id = Get-RegValue ($NetClass + '\' + $n) 'NetCfgInstanceId'
            if ($id -and ([string]$id.Value).Trim('{}') -ieq $Guid.Trim('{}')) { return ($NetClass + '\' + $n) }
        } catch {}
    }
    return $null
}

function Get-PhysicalNics {
    $list = @()
    foreach ($a in @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { [string]$_.Status -ne 'Disabled' })) {
        $wifi = ([string]$a.PhysicalMediaType -match '802\.11|Wireless') -or ([string]$a.NdisPhysicalMedium -match '^9$|Native802_11') -or ([string]$a.InterfaceDescription -match 'Wi-?Fi|Wireless|802\.11|WLAN')
        $list += [pscustomobject]@{ Name = [string]$a.Name; Desc = [string]$a.InterfaceDescription; Guid = [string]$a.InterfaceGuid; Pnp = [string]$a.PnPDeviceID; Wifi = $wifi }
    }
    return $list
}

# Галочка «Разрешить отключение этого устройства для экономии энергии». Откат ставит обратно
function Disable-DevicePowerOff([string[]]$Prefixes) {
    $changed = @()
    $items = @(Get-CimInstance -Namespace 'root/wmi' -ClassName MSPower_DeviceEnable -ErrorAction Stop)
    foreach ($it in $items) {
        $name = [string]$it.InstanceName
        $hit = $false
        foreach ($p in $Prefixes) { if ($p -and $name.StartsWith($p, [StringComparison]::OrdinalIgnoreCase)) { $hit = $true; break } }
        if (-not $hit) { continue }
        if ($it.Enable -isnot [bool]) { throw ('Состояние питания устройства не прочитано: ' + $name) }
        if (-not $it.Enable) { continue }
        Add-StateList 'PowerDevs' $name
        try { [void](Set-CimInstance -InputObject $it -Property @{ Enable = $false } -ErrorAction Stop) }
        catch { throw ('Устройство ' + $name + ' — ' + $_.Exception.Message) }
        $changed += $name
    }
    if ($changed.Count) {
        $disabled = @(Get-CimInstance -Namespace 'root/wmi' -ClassName MSPower_DeviceEnable -ErrorAction Stop |
            Where-Object { $_.Enable -is [bool] -and -not $_.Enable } | ForEach-Object { [string]$_.InstanceName })
        foreach ($name in $changed) {
            if ($disabled -notcontains $name) { throw ('Параметр питания не подтвердился: ' + $name) }
        }
    }
    return $changed.Count
}

# ---------------------------------------------------------------------
#  Автозагрузка (то же, что вкладка «Автозагрузка» в диспетчере задач)
# ---------------------------------------------------------------------
$SysAppData = 'HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData'

function Test-Approved([string]$Path, [string]$Name) {
    $v = Get-RegValue $Path $Name
    if ($null -eq $v -or $v.Kind -ne 'Binary') { return $true }
    $b = [byte[]]$v.Value
    if ($b.Length -eq 0) { return $true }
    return (($b[0] -band 1) -eq 0)
}

function Get-StartupItems {
    $items = New-Object System.Collections.ArrayList
    $runs = @(
        @('HKCU\Software\Microsoft\Windows\CurrentVersion\Run', 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'),
        @('HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run', 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'),
        @('HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run', 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32')
    )
    foreach ($r in $runs) {
        foreach ($n in @(Get-RegNames $r[0])) {
            if (-not $n) { continue }
            $v = Get-RegValue $r[0] $n
            [void]$items.Add([pscustomobject]@{ Kind = 'run'; Name = $n; Title = $n; Command = [string]$v.Value; Appr = $r[1]; Enabled = (Test-Approved $r[1] $n) })
        }
    }
    $folders = @(
        @([Environment]::GetFolderPath('Startup'), 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder'),
        @([Environment]::GetFolderPath('CommonStartup'), 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder')
    )
    foreach ($f in $folders) {
        if (-not $f[0] -or -not (Test-Path -LiteralPath $f[0])) { continue }
        foreach ($file in @(Get-ChildItem -LiteralPath $f[0] -File -Force -ErrorAction SilentlyContinue)) {
            if ($file.Name -ieq 'desktop.ini') { continue }
            [void]$items.Add([pscustomobject]@{ Kind = 'run'; Name = $file.Name; Title = $file.BaseName; Command = $file.FullName; Appr = $f[1]; Enabled = (Test-Approved $f[1] $file.Name) })
        }
    }
    foreach ($pkg in @(Get-RegSubKeys $SysAppData)) {
        foreach ($task in @(Get-RegSubKeys ($SysAppData + '\' + $pkg))) {
            $key = $SysAppData + '\' + $pkg + '\' + $task
            $st = Get-RegValue $key 'State'
            if ($null -eq $st) { continue }
            [void]$items.Add([pscustomobject]@{ Kind = 'appx'; Name = $task; Title = ($pkg -split '_')[0]; Command = $pkg; Appr = $key; Enabled = (@(2, 4) -contains [int]$st.Value) })
        }
    }
    return $items.ToArray()
}

function Disable-StartupItem($It) {
    $script:RegNote = 'автозагрузка'
    if ($It.Kind -eq 'appx') { Set-Reg $It.Appr 'State' 'DWord' 1 }
    else { Set-Reg $It.Appr $It.Name 'Binary' '030000000000000000000000' }
    $script:RegNote = ''
}

# ---------------------------------------------------------------------
#  Встроенные приложения
# ---------------------------------------------------------------------
# Store, Калькулятор, Фото, Терминал, панели драйверов и утилиты ноутбуков не трогаем. Список можно дополнять
$JunkApps = @(
    'Microsoft.BingNews|Новости',
    'Microsoft.BingWeather|Погода',
    'Microsoft.GetHelp|Техническая поддержка',
    'Microsoft.Getstarted|Советы',
    'Microsoft.MicrosoftSolitaireCollection|Solitaire',
    'Microsoft.WindowsMaps|Карты',
    'Microsoft.People|Люди',
    'microsoft.windowscommunicationsapps|Почта и Календарь',
    'Microsoft.OutlookForWindows|Outlook (new)',
    'Clipchamp.Clipchamp|Clipchamp',
    'Microsoft.549981C3F5F10|Cortana',
    'Microsoft.YourPhone|Связь с телефоном',
    'Microsoft.WindowsFeedbackHub|Центр отзывов',
    'Microsoft.MicrosoftOfficeHub|Microsoft 365 (реклама Office)',
    'Microsoft.Todos|Microsoft To Do',
    'Microsoft.PowerAutomateDesktop|Power Automate',
    'Microsoft.BingSearch|Поиск Bing',
    'Microsoft.ZuneVideo|Кино и ТВ',
    'Microsoft.MixedReality.Portal|Портал смешанной реальности',
    'Microsoft.Microsoft3DViewer|Средство 3D-просмотра',
    'Microsoft.SkypeApp|Skype',
    'Microsoft.Copilot|Copilot',
    'Microsoft.Windows.DevHome|Dev Home',
    '*CandyCrush*|Candy Crush',
    '*Disney*|Disney+',
    '*TikTok*|TikTok',
    '*Facebook*|Facebook',
    '*Instagram*|Instagram',
    '*SpotifyAB.SpotifyMusic*|Spotify (предустановленный)'
)
$XboxApps = @('Microsoft.GamingApp|Xbox', 'Microsoft.XboxApp|Компаньон консоли Xbox')

function Find-JunkApps([bool]$WithXbox, [bool]$AllUsers = $false) {
    $found = @()
    $specs = $JunkApps
    if ($WithXbox) { $specs = $specs + $XboxApps }
    foreach ($s in $specs) {
        $p = $s.Split('|')
        $pk = @(Get-AppPackages $p[0] $AllUsers)
        if ($pk.Count -gt 0) { $found += [pscustomobject]@{ Name = $p[0]; Title = $p[1]; Packages = $pk; AllUsers = $AllUsers } }
    }
    return $found
}

function Remove-JunkApp($App) {
    $all = [bool]$App.AllUsers
    try {
        # A failed or interrupted removal must never become permission to remove it again.
        $intent = $App.Name + '|' + [string]$all
        Add-StateList 'PendingAppRemovals' $intent
        foreach ($pkg in @(Get-AppPackages $App.Name $all | Sort-Object -Property PackageFullName -Unique)) {
            if ($all) { Remove-AppxPackage -Package $pkg.PackageFullName -AllUsers -ErrorAction Stop }
            else { Remove-AppxPackage -Package $pkg.PackageFullName -ErrorAction Stop }
        }
        if ($all) {
            foreach ($pkg in @(Get-AppxProvisionedPackage -Online -ErrorAction Stop | Where-Object { $_.DisplayName -like $App.Name })) {
                [void](Remove-AppxProvisionedPackage -Online -PackageName $pkg.PackageName -ErrorAction Stop)
            }
        }
        if (@(Get-AppPackages $App.Name $all).Count -gt 0) { throw 'Часть пакетов осталась установлена' }
        Add-StateList 'RemovedApps' $App.Title
        if ($all) { Add-StateList 'RemovedAllUsersPkgs' $App.Name }
        Add-StateList 'RemovedPkgs' $App.Name
        if (@($State.PendingAppRemovals) -contains $intent) {
            $State.PendingAppRemovals = @($State.PendingAppRemovals | Where-Object { $_ -ne $intent })
            Save-State
        }
        return $true
    } catch { Log ERR ('Удаление ' + $App.Title + ': ' + $_.Exception.Message);return $false }
}

# Классический Windows Media Player: компонент Windows (в 11 бывает «компонентом по запросу»)
function Enable-ClassicWmp {
    $wmp = Join-Path ${env:ProgramFiles(x86)} 'Windows Media Player\wmplayer.exe'
    if (Test-Path -LiteralPath $wmp) {
        try {
            $f = Get-WindowsOptionalFeature -Online -FeatureName 'WindowsMediaPlayer' -ErrorAction Stop
            if ([string]$f.State -eq 'Enabled') { return $true }
        } catch { return $true }
    }
    try {
        $f = Get-WindowsOptionalFeature -Online -FeatureName 'WindowsMediaPlayer' -ErrorAction Stop
        if ($f -and [string]$f.State -ne 'Enabled') { [void](Enable-WindowsOptionalFeature -Online -FeatureName 'WindowsMediaPlayer' -All -NoRestart -ErrorAction Stop) }
        if ($f) { return $true }
    } catch {}
    try {
        $cap = @(Get-WindowsCapability -Online -ErrorAction Stop | Where-Object { $_.Name -like 'Media.WindowsMediaPlayer*' }) | Select-Object -First 1
        if ($cap) {
            if ([string]$cap.State -ne 'Installed') { [void](Add-WindowsCapability -Online -Name $cap.Name -ErrorAction Stop) }
            return $true
        }
    } catch {}
    return $false
}

# ---------------------------------------------------------------------
#  Программы: только скачиваем с официальных источников и ставим, ничего не настраиваем.
#  Сначала winget (сверяет хеш установщика), если его нет: прямая ссылка с сайта.
#  Ссылки держим здесь, чтобы их было легко поправить
# ---------------------------------------------------------------------
$Programs = @(
    [pscustomobject]@{ N = 1; Id = 'BitSum.ProcessLasso'; Title = 'Process Lasso'; Why = 'держит игру в приоритете, фон не мешает'; Site = 'bitsum.com'; Url = 'https://dl.bitsum.com/files/processlassosetup64.exe'; Page = ''; Rx = '' },
    [pscustomobject]@{ N = 2; Id = 'Wagnardsoft.ISLC'; Title = 'ISLC'; Why = 'чистит список ожидания памяти, помогает при статтерах'; Site = 'wagnardsoft.com'; Url = ''; Page = 'https://www.wagnardsoft.com/'; Rx = 'https?://[^"''\s<>]*ISLC[^"''\s<>]*\.exe' },
    [pscustomobject]@{ N = 3; Id = 'Guru3D.Afterburner'; Title = 'MSI Afterburner с RTSS'; Why = 'счётчик FPS, ровный лимит кадров, мониторинг'; Site = 'msi.com'; Url = 'https://download.msi.com/uti_exe/vga/MSIAfterburnerSetup.zip'; Page = ''; Rx = '' },
    [pscustomobject]@{ N = 4; Id = 'CXWorld.CapFrameX'; Title = 'CapFrameX'; Why = 'замер FPS и 1% low, температуры и частоты'; Site = 'capframex.com'; Url = ''; Page = 'https://api.github.com/repos/CXWorld/CapFrameX/releases/latest'; Rx = 'https://github\.com/CXWorld/CapFrameX/releases/download/[^"]+\.(?:exe|msi|zip)' },
    [pscustomobject]@{ N = 5; Id = 'REALiX.HWiNFO'; Title = 'HWiNFO'; Why = 'температуры, прямо пишет троттлинг'; Site = 'hwinfo.com'; Url = ''; Page = 'https://www.hwinfo.com/download/'; Rx = 'https?://[^"''\s<>]*hwi(?:64)?_\d+\.exe' }
)

function Get-Winget {
    $c = Get-Command 'winget.exe' -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    $p = @(Get-ChildItem -Path (Join-Path $env:ProgramFiles 'WindowsApps') -Filter 'Microsoft.DesktopAppInstaller_*_x64__8wekyb3d8bbwe' -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1)
    if ($p.Count -gt 0) {
        $w = Join-Path $p[0].FullName 'winget.exe'
        if (Test-Path -LiteralPath $w) { return $w }
    }
    return $null
}

function Save-Download([string]$Url, [string]$Dir) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $name = [IO.Path]::GetFileName(([Uri]$Url).AbsolutePath)
    if (-not $name) { $name = 'setup.exe' }
    $dst = Join-Path $Dir $name
    Invoke-WebRequest -Uri $Url -OutFile $dst -UseBasicParsing -TimeoutSec 180 -Headers @{ 'User-Agent' = 'Mozilla/5.0' }
    return $dst
}

function Find-DownloadUrl($P) {
    if ($P.Url) { return $P.Url }
    if (-not $P.Page) { return $null }
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $html = (Invoke-WebRequest -Uri $P.Page -UseBasicParsing -TimeoutSec 60 -Headers @{ 'User-Agent' = 'Mozilla/5.0' }).Content
    $m = [regex]::Match($html, $P.Rx)
    if ($m.Success) { return $m.Value }
    return $null
}

# Ставит одну программу. Возвращает строку для лога; бросает исключение, если не вышло
function Install-Program($P, [string]$Winget) {
    $dir = Join-Path $ProgDir $P.Title
    [void](New-Item -ItemType Directory -Path $dir -Force)
    if ($Winget) {
        $common = @('--id', $P.Id, '-e', '--accept-source-agreements', '--accept-package-agreements', '--disable-interactivity')
        [void](Invoke-Native $Winget (@('download') + $common + @('-d', $dir)))
        $r = Invoke-Native $Winget (@('install') + $common + @('--silent'))
        # 0 = поставлено, -1978335189 и -1978335135 = уже стоит
        if ($r.Code -eq 0 -or $r.Code -eq -1978335189 -or $r.Code -eq -1978335135) {
            if ($r.Code -eq 0) { return 'поставлен через winget (установщик с официального источника, хеш проверен)' }
            return 'уже стоит последней версии'
        }
        Log INFO ($P.Title + ': winget не справился (код ' + $r.Code + '), качаю с ' + $P.Site)
    }
    $url = Find-DownloadUrl $P
    if (-not $url) { throw ('ссылка на ' + $P.Site + ' не нашлась, скачать руками') }
    $file = Save-Download $url $dir
    if ($file -match '\.zip$') {
        $ex = Join-Path $dir 'распаковано'
        Expand-Archive -LiteralPath $file -DestinationPath $ex -Force
        $exe = @(Get-ChildItem -LiteralPath $ex -Recurse -Filter '*.exe' -File | Select-Object -First 1)
        if ($exe.Count -eq 0) { throw 'в архиве нет установщика' }
        $file = $exe[0].FullName
    }
    $sig = Get-AuthenticodeSignature -FilePath $file
    if ([string]$sig.Status -ne 'Valid') { throw ('у установщика нет действительной подписи (' + $sig.Status + '), не запускаю. Файл: ' + $file) }
    if ($P.Id -eq 'Wagnardsoft.ISLC') { return ('скачан в «' + (Split-Path -Leaf $ProgDir) + '», распаковать вместе с продавцом') }
    Write-Host ('   Открываю установщик ' + $P.Title + ', пройди его до конца...') -ForegroundColor Yellow
    $pr = Start-Process -FilePath $file -PassThru
    try {
        if (-not $pr.WaitForExit(900000)) { throw 'Время ожидания истекло. Установщик может продолжать работу.' }
        if ($pr.ExitCode -eq 1602) { throw 'Установка отменена пользователем.' }
        if ($pr.ExitCode -notin @(0,3010,1641)) { throw ('Код завершения установщика: ' + $pr.ExitCode) }
        if ($pr.ExitCode -ne 0) { return 'установщик завершился успешно, требуется перезагрузка' }
    } finally { $pr.Dispose() }
    return ('скачан с ' + $P.Site + ', подпись проверена, код выхода установщика 0')
}

# Process Lasso: не запускаем, автозапуск выключаем до настройки с продавцом (иначе он меняет схему питания)
function Stop-Lasso {
    $off = 0
    # Capture service state before stopping its process. Never enable an already disabled service.
    $services = @(Get-Service -ErrorAction Stop | Where-Object { $_.Name -match 'ProcessGovernor|ProcessLasso' -or $_.DisplayName -match 'Process Lasso|Process Governor' })
    foreach ($s in $services) {
        $path = 'HKLM\SYSTEM\CurrentControlSet\Services\' + $s.Name
        $start = Get-RegValue $path 'Start'
        if ($s.Status -notin @('Running','Stopped') -or $start.Kind -ne 'DWord' -or $start.Value -notin @(2,3,4)) {
            throw ('Не удалось определить исходное состояние службы ' + $s.Name)
        }
        if (-not @($State.LassoServices | Where-Object { $_.Name -eq $s.Name }).Count) {
            Add-StateList 'LassoServices' @{ Name=$s.Name; WasRunning=($s.Status -eq 'Running'); Start=[int]$start.Value }
        }
        try {
            if ($start.Value -eq 2) {
                $script:RegNote = 'Process Lasso до настройки'
                Set-Reg $path 'Start' 'DWord' 3
                if ((Get-RegValue $path 'Start').Value -ne 3) { throw 'Тип запуска не изменился.' }
            }
            if ($s.Status -eq 'Running') {
                Stop-Service -Name $s.Name -ErrorAction Stop
                if ((Get-Service -Name $s.Name -ErrorAction Stop).Status -ne 'Stopped') { throw 'Остановка не подтвердилась.' }
                $off++
            }
            Log INFO ('Process Lasso, служба ' + $s.Name + ' остановлена или не работала.')
        } catch { throw ('Служба ' + $s.Name + '. ' + $_.Exception.Message) }
        finally { $script:RegNote = '' }
    }
    foreach ($proc in @(Get-Process -ErrorAction Stop | Where-Object { $_.ProcessName -in @('ProcessLasso','ProcessGovernor','bitsumsessionagent') })) {
        try {
            Stop-Process -Id $proc.Id -Force -ErrorAction Stop
            $off++
            Log INFO ('Остановлен процесс ' + $proc.ProcessName)
        } catch { throw ('Процесс ' + $proc.ProcessName + '. ' + $_.Exception.Message) }
    }
    foreach ($it in @(Get-StartupItems | Where-Object { $_.Enabled -and (($_.Name + ' ' + $_.Command) -match 'ProcessLasso|Process Lasso|ProcessGovernor|bitsumsessionagent') })) {
        try {
            Disable-StartupItem $it
            if ($it.Kind -eq 'appx') { $ok = ((Get-RegValue $it.Appr 'State').Value -eq 1) }
            else { $ok = -not (Test-Approved $it.Appr $it.Name) }
            if (-not $ok) { throw 'Не удалось подтвердить отключение.' }
            Log INFO ('Отключена автозагрузка ' + $it.Name)
            $off++
        } catch { throw ('Автозагрузка ' + $it.Name + '. ' + $_.Exception.Message) }
        finally { $script:RegNote = '' }
    }
    foreach ($t in @(Get-ScheduledTask -ErrorAction Stop | Where-Object { $_.TaskName -match 'Process Lasso|ProcessLasso|ProcessGovernor' -and [string]$_.State -ne 'Disabled' })) {
        if ([string]$t.State -notin @('Ready','Queued','Running')) { throw ('Неизвестное состояние задачи ' + $t.TaskName) }
        Add-StateList 'Tasks' ($t.TaskPath + '|' + $t.TaskName)
        [void](Disable-ScheduledTask -TaskPath $t.TaskPath -TaskName $t.TaskName -ErrorAction Stop)
        $check = Get-ScheduledTask -TaskPath $t.TaskPath -TaskName $t.TaskName -ErrorAction Stop
        if ([string]$check.State -ne 'Disabled') { throw ('Не подтверждено отключение задачи ' + $t.TaskName) }
        Log INFO ('Отключена задача ' + $t.TaskName)
        $off++
    }
    return $off
}

# ---------------------------------------------------------------------
#  Было / стало (как в Input Lag 1.0)
# ---------------------------------------------------------------------
function Get-GpuMsiState($Sys) {
    if (-not $Sys.Main -or [string]$Sys.Main.Pnp -notmatch '^PCI\\') { return 'нет отд. видеокарты' }
    $v = Get-RegValue ('HKLM\SYSTEM\CurrentControlSet\Enum\' + $Sys.Main.Pnp + '\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties') 'MSISupported'
    if ($v -and [int]$v.Value -eq 1) { return 'вкл' }
    return 'выкл'
}

function Get-SchemeName {
    $r = Invoke-Native 'powercfg.exe' @('/getactivescheme')
    if ($r.Out -match '\(([^)]+)\)\s*$') { return $Matches[1] }
    return '?'
}

function Get-LagState($Sys) {
    $s = [ordered]@{}
    try {
        $rr = Get-RefreshRate
        if ($rr) { $s['Частота монитора'] = ('' + $rr.Current + ' из ' + $rr.Max + ' Гц') } else { $s['Частота монитора'] = '?' }
    } catch { $s['Частота монитора'] = '?' }
    $ms = Get-RegValue 'HKCU\Control Panel\Mouse' 'MouseSpeed'
    if ($ms -and [string]$ms.Value -eq '0') { $s['Акселерация мыши'] = 'выкл' } else { $s['Акселерация мыши'] = 'вкл' }
    $s['Схема питания'] = Get-SchemeName
    $pc = Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Control\PriorityControl' 'Win32PrioritySeparation'
    if ($pc) { $s['Приоритет окна'] = ('0x' + ([int]$pc.Value).ToString('X')) } else { $s['Приоритет окна'] = 'стандарт' }
    $gm = Get-RegValue 'HKCU\Software\Microsoft\GameBar' 'AutoGameModeEnabled'
    if ($gm -and [int]$gm.Value -eq 0) { $s['Режим игры'] = 'выкл' } else { $s['Режим игры'] = 'вкл' }
    $dvr = Get-RegValue 'HKCU\System\GameConfigStore' 'GameDVR_Enabled'
    if ($dvr -and [int]$dvr.Value -eq 0) { $s['Фоновая запись игр'] = 'выкл' } else { $s['Фоновая запись игр'] = 'вкл' }
    $hw = Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode'
    $caps=Get-HagsCapability $Sys
    if (-not $caps.Known) {$s['Аппаратное план. GPU']='состояние драйвера неизвестно'}
    elseif (-not $caps.Supported) {$s['Аппаратное план. GPU']='не поддерживается текущим драйвером'}
    elseif ($caps.Enabled) {$s['Аппаратное план. GPU']='вкл (подтверждено драйвером)'}
    elseif ($hw -and [int]$hw.Value -eq 2) {$s['Аппаратное план. GPU']='запрошено, драйвер пока не включил; требуется перезагрузка'}
    else {$s['Аппаратное план. GPU']='выкл (по драйверу)'}
    if ($Sys.IsWin11) {
        $dx = Get-RegValue 'HKCU\Software\Microsoft\DirectX\UserGpuPreferences' 'DirectXUserGlobalSettings'
        if ($dx -and [string]$dx.Value -match 'SwapEffectUpgradeEnable=1') { $s['Игры в окне без задержки'] = 'вкл' } else { $s['Игры в окне без задержки'] = 'стандарт' }
        $gt = Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' 'GlobalTimerResolutionRequests'
        if ($gt -and [int]$gt.Value -eq 1) { $s['Точный таймер'] = 'вкл' } else { $s['Точный таймер'] = 'выкл' }
    }
    $s['MSI mode видеокарты'] = Get-GpuMsiState $Sys
    $bg = Get-RegValue 'HKCU\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' 'GlobalUserDisabled'
    if ($bg -and [int]$bg.Value -eq 1) { $s['Фоновые приложения'] = 'выкл' } else { $s['Фоновые приложения'] = 'вкл' }
    $v = Get-VbsState
    if ($v.Running -or $v.Hvci) { $s['VBS (изоляция ядра)'] = 'вкл' } else { $s['VBS (изоляция ядра)'] = 'выкл' }
    $s['Автозагрузка, шт.'] = [string]@(Get-StartupItems | Where-Object { $_.Enabled }).Count
    return $s
}

function Get-Cell([string]$V) { if ($V.Length -gt 27) { return $V.Substring(0, 26) + '…' }; return $V }

# PLAYSIN BOOST 3.0 · playsin333
# ---------------------------------------------------------------------
#  Окно, шапка, проверки перед стартом
# ---------------------------------------------------------------------
function Set-ConsoleLook {
    try { $Host.UI.RawUI.WindowTitle = $BR.Title } catch {}
    try {
        $raw = $Host.UI.RawUI
        if ($raw.WindowSize.Width -lt 110) {
            $buf = $raw.BufferSize
            if ($buf.Width -lt 112) { $buf.Width = 112; $raw.BufferSize = $buf }
            $win = $raw.WindowSize
            $win.Width = [Math]::Min(112, $raw.MaxPhysicalWindowSize.Width)
            $raw.WindowSize = $win
        }
    } catch {}
    Set-NoQuickEdit
}

function Show-Banner {
    Clear-Host
    Write-Host ''
    foreach ($l in $BR.Art) { Write-Host $l -ForegroundColor Cyan }
    Write-Host ''
    foreach ($l in $BR.Head) { Write-Host ('   ' + $l) -ForegroundColor White }
    Write-Host ''
    Write-Host '   Перед изменениями: точка восстановления и бэкап каждого значения, откат одним ярлыком.' -ForegroundColor DarkGray
    Write-Host '===================================================================='
    Write-Host ('   Бесплатный BOOST 3.0 · обновлённая сборка ' + $P3Version) -ForegroundColor Green
}

function Stop-Nothing([string]$Text) {
    Write-Host ''
    Write-Host ('   ' + $Text) -ForegroundColor Yellow
    Write-Host '   Ничего не изменено.' -ForegroundColor Yellow
    Wait-Key
    return 2
}

# Запущен из архива или временной папки: рядом нет папки nvidia, после закрытия всё пропадёт
function Test-Unpacked {
    $p = [string]$PackDir
    if ($p -match '\\AppData\\Local\\Temp\\|\\Temp\\Rar\$|\\Temp\\7z|\.zip\\|\\INetCache\\') { return $false }
    return $true
}

# Тот ли пользователь: настройки HKCU и ярлыки должны достаться тому, кто вошёл в Windows
function Test-SameUser {
    try {
        $owner = [string](Get-CimInstance Win32_ComputerSystem).UserName
        if (-not $owner) { return $false }
        $me = [Security.Principal.WindowsIdentity]::GetCurrent().Name
        return ($owner -ieq $me)
    } catch { return $false }
}

# Старые бэкапы: пак 2.x или Input Lag без отката, BOOST другой сборки, свой прошлый запуск
function Test-OldBackups {
    $other = Read-Json (Join-Path $OtherRoot 'state.json')
    if ($other -and [string]$other.Product -eq 'BOOST' -and -not $other.RolledBack) {
        Write-Host ''
        Write-Host ('   На этом ПК уже стоит другая сборка BOOST (бэкап в ' + $OtherRoot + ').') -ForegroundColor Yellow
        Write-Host '   Сначала откати её ярлыком отката на рабочем столе, перезагрузись и запусти этот файл снова.' -ForegroundColor Yellow
        return 'exit'
    }
    $old = @()
    foreach ($b in @((Join-Path $P3Root 'backup'), (Join-Path $P3Root 'InputLag\backup'))) {
        if (Test-Path -LiteralPath (Join-Path $b 'registry.json')) { $old += $b }
    }
    if ($old.Count -gt 0) {
        $root = Split-Path -Parent $old[0]
        $rb = @(Get-ChildItem -LiteralPath $root -Filter 'Откат*.bat' -File -ErrorAction SilentlyContinue | Select-Object -First 1)
        Write-Host ''
        Write-Host '   Нашёл бэкап старого пака (Lite, Max, Esports или Input Lag), откат которого не делали.' -ForegroundColor Yellow
        Write-Host '   Если ставить BOOST поверх, его откат вернёт настройки старого пака, а не чистой Windows.' -ForegroundColor DarkGray
        $c = Ask-Opt 'Что делаем?' '' @('Запустить откат старого пака сейчас', 'Выйти') 2
        if ($c -eq 1) {
            if ($rb.Count -gt 0) {
                Start-Process -FilePath $rb[0].FullName -WorkingDirectory $root
                Write-Host ''
                Write-Host '   Открыл откат старого пака. Пройди его, перезагрузи ПК и запусти BOOST снова.' -ForegroundColor Green
            } else {
                Write-Host ''
                Write-Host ('   Файл отката не нашёл в ' + $root + '. Запусти ярлык отката старого пака на рабочем столе, потом BOOST снова.') -ForegroundColor Yellow
            }
        }
        return 'exit'
    }
    foreach ($d in @(Get-ChildItem -LiteralPath $P3Root -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'backup-откачен-*' } | Select-Object -First 1)) {
        Write-LogFile 'Найден старый бэкап, откат уже сделан: старые файлы не трогаю.'
    }
    $mine = Read-BoostState
    if ($mine -and [string]$mine.Product -eq 'BOOST') {
        if ($mine.RolledBack) {
            # Откат делали: старые файлы BOOST убираем в сторону, начинаем с чистого бэкапа
            $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
            foreach ($f in @('state.json', 'registry.json', 'measure-before.json', 'state.json.bak', 'registry.json.bak', 'state.json.pair', 'state.json.pair.bak')) {
                $p = Join-Path $P3Root $f
                if (Test-Path -LiteralPath $p) { Rename-Item -LiteralPath $p -NewName ($f.Replace('.json','') + '-откачен-' + $stamp + '.json') }
            }
            if (Test-Path -LiteralPath $DrsBackup) { Rename-Item -LiteralPath $DrsBackup -NewName ('nvidia-drs-откачен-' + $stamp) }
            return 'fresh'
        }
        Write-Host ''
        if ($mine.RunStatus -eq 'Applying' -or $mine.RunStatus -eq 'Prepared' -or $mine.RunStatus -eq 'Failed') {
            Write-Host ('   Предыдущая настройка не завершилась. Последний блок: ' + (Get-FailedStep $mine) + '. Можно повторить настройку с исходным бэкапом или выполнить откат.') -ForegroundColor Yellow
        }
        Write-Host '   BOOST на этом ПК уже запускали.' -ForegroundColor Yellow
        Write-Host '   Исходные значения в бэкапе не перезапишутся, откат всё равно вернёт Windows как до первого запуска.' -ForegroundColor DarkGray
        if ((Ask-Opt 'Что делаем?' '' @('Применить заново', 'Выйти') 2) -eq 2) { return 'exit' }
        return 'again'
    }
    return 'fresh'
}

# ---------------------------------------------------------------------
#  Экран «что нашёл» и профиль
# ---------------------------------------------------------------------
function Show-Profile($Sys, [string]$Prof, $Fl) {
    Write-Host ''
    Write-Host '  ---------------------------- Что я нашёл ----------------------------' -ForegroundColor White
    Write-Host ('    Windows:     ' + $Sys.Name)
    $dev = 'ПК'
    if ($Sys.IsLaptop) { $dev = 'ноутбук' }
    Write-Host ('    Устройство:  ' + $dev)
    Write-Host ('    Процессор:   ' + $Sys.Cpu)
    $g = $Sys.Gpu
    if ($Sys.Main -and $Sys.Main.VramGB -gt 0) { $g = $g + ' (' + $Sys.Main.VramGB + ' ГБ)' }
    Write-Host ('    Видеокарта:  ' + $g)
    $ram = [string]$Sys.RamGB + ' ГБ'
    if ($Sys.RamMHz -gt 0) { $ram = $ram + ' · ' + (($Sys.RamType + ' ' + $Sys.RamMHz + ' МГц').Trim()) }
    Write-Host ('    Память:      ' + $ram)
    Write-Host ('    Диск C:      ' + $Sys.DiskNote)
    if ($Sys.Refresh) {
        Write-Host ('    Монитор:     ' + $Sys.Refresh.Current + ' Гц, доступно до ' + $Sys.Refresh.Max + ' Гц')
        if ($Sys.Refresh.Max - $Sys.Refresh.Current -ge 5) { Write-Host '    Изменить частоту можно в блоке «Мышь и монитор» после подтверждения.' -ForegroundColor Cyan }
    } else { Write-Host '    Монитор:     частота не определена' }
    Write-Host ''
    Write-Host ('    Профиль: ' + $ProfileTitle[$Prof]) -ForegroundColor Green
    $vw = 'адаптация для ограниченной графики не выбрана'
    if (-not $Sys.WeakGpu.Known -and -not $Sys.Main) {
        $vw = 'тип адаптера не определён. Автоматическая адаптация графики пропущена.'
        if ($Fl.Video) { $vw = 'тип адаптера не определён. Адаптация выбрана вручную.' }
    } elseif ($Fl.Video) { $vw = 'адаптация по признаку: ' + $Sys.WeakGpu.Why }
    $sw = 'адаптация оформления, группировки служб и браузеров по CPU/RAM не выбрана'
    if ($Fl.System) {
        $why = @()
        if ($Sys.WeakCpu.Weak) { $why += $Sys.WeakCpu.Why }
        if ($Sys.WeakRam) { $why += ('память ' + $Sys.RamGB + ' ГБ') }
        if ($why.Count -eq 0) { $why += 'выбран слабый профиль' }
        $sw = 'слабые (' + ($why -join ', ') + '), адаптация действует только в выбранных блоках'
    }
    Write-Host ('    Видеокарта: ' + $vw)
    Write-Host ('    Процессор и память: ' + $sw)
}

# Профиль выбран руками: «Слабый» включает все пункты для слабого железа, «Мощный» ни одного
function Get-Flags($Sys, [string]$Prof, [bool]$Manual) {
    if ($Manual -and $Prof -eq 'Weak') { return @{ Video = $true; System = $true } }
    if ($Manual -and $Prof -eq 'Strong') { return @{ Video = $false; System = $false } }
    return @{ Video = [bool]$Sys.WeakGpu.Weak; System = ([bool]$Sys.WeakCpu.Weak -or [bool]$Sys.WeakRam) }
}

# ---------------------------------------------------------------------
#  Вопросы по выбранным блокам и дополнительным возможностям
# ---------------------------------------------------------------------
$Closable = [ordered]@{
    'Telegram'         = @('Telegram')
    'WhatsApp'         = @('WhatsApp', 'WhatsApp.Root')
    'Viber'            = @('Viber')
    'Skype'            = @('Skype')
    'Teams'            = @('ms-teams', 'Teams')
    'Zoom'             = @('Zoom')
    'Spotify'          = @('Spotify')
    'Яндекс Музыка'    = @('Яндекс Музыка', 'YandexMusic')
    'OneDrive'         = @('OneDrive')
    'Яндекс Диск'      = @('YandexDisk2')
    'Google Drive'     = @('GoogleDriveFS')
    'Dropbox'          = @('Dropbox')
    'qBittorrent'      = @('qbittorrent')
    'uTorrent'         = @('uTorrent')
    'BitTorrent'       = @('BitTorrent')
    'Wallpaper Engine' = @('wallpaper32', 'wallpaper64')
    'iCUE'             = @('iCUE')
    'Armoury Crate'    = @('ArmouryCrate')
}

function Get-ClosableFound {
    $running = @(Get-Process -ErrorAction SilentlyContinue | ForEach-Object { $_.ProcessName } | Sort-Object -Unique)
    $start = (@(Get-StartupItems | Where-Object { $_.Enabled } | ForEach-Object { $_.Name + ' ' + $_.Command }) -join "`n")
    $found = @()
    foreach ($k in $Closable.Keys) {
        $hit = @($Closable[$k] | Where-Object { $running -contains $_ -or $start -match [regex]::Escape($_) }).Count -gt 0
        if ($hit) { $found += $k }
    }
    return $found
}

function Get-Context($Sys, [string]$Prof) {
    $c = @{}
    $c.Vbs = Get-VbsState
    $c.IntelGen = Get-IntelGen $Sys.Cpu
    $c.GameRoots = @(Get-GameRoots)
    $c.Closable = @(Get-ClosableFound | Where-Object { $_ -notmatch 'iCUE|Armoury' })
    $previous = Read-BoostState
    if ($previous -and -not $previous.RolledBack) {
        $c.PreviousMonitor = $previous.Monitor
        $c.GameProfiles = @($previous.GameProfiles | Where-Object { $_.Path })
        $c.GameClose = @($previous.GameClose | Where-Object { $_ } | Select-Object -Unique)
        $c.GameForceClose = $previous.GameForceClose -is [bool] -and $previous.GameForceClose
    }
    $c.ShowIslc = ($Sys.RamGB -le 16)
    $c.MonitorLow = ($Sys.Refresh -and $Sys.Refresh.Max - $Sys.Refresh.Current -ge 5)
    return $c
}

$SvcItems = @(
    @(1, 'принтер или сканер'), @(2, 'Bluetooth (наушники, геймпад, мышь)'), @(3, 'Xbox и Game Pass'),
    @(4, 'удалённый рабочий стол Windows (RDP)'), @(5, 'вход по лицу или отпечатку'),
    @(6, 'геолокация (карты, погода, поиск устройства)'), @(7, 'быстрый поиск по файлам в Пуске'), @(8, 'смарт-карты и токены (ЭЦП)')
)

function Ask-Services($Sys) {
    $pre = @(1, 2, 3, 4, 5, 6, 7, 8)
    if ($Sys.Devices.Printer) { $pre += 1 }
    if ($Sys.Devices.Xbox) { $pre += 3 }
    if ($Sys.Devices.Bio) { $pre += 5 }
    $items = @($SvcItems | ForEach-Object { [pscustomobject]@{ N = $_[0]; Text = $_[1]; Pre = ($pre -contains $_[0]) } })
    $r = Ask-Multi 'Службы: отметь, чем пользуешься, остальное выключу.' 'По умолчанию отмечены все функции. Сними отметку только с ненужной. Сеть и звук сохраняются.' $items
    return @($r)
}

function Ask-Programs($Ctx, [bool]$Laptop) {
    $items = @()
    foreach ($p in $Programs) {
        if ($p.N -eq 2 -and -not $Ctx.ShowIslc) { continue }
        $items += [pscustomobject]@{ N = $p.N; Text = ($p.Title + ': ' + $p.Why); Pre = $false }
    }
    $r = Ask-Multi 'Программы: что скачать и поставить?' 'Необязательная установка. Выбирай только нужное; настройка программ выполняется отдельно.' $items
    return @($r)
}

function Ask-Vbs($Sys, $Ctx, $Ans) {
    $def = 1
    if ($Sys.Vanguard -or $Sys.Faceit) { $def = 1 }
    $h = "Требования Vanguard и FACEIT зависят от версии и конфигурации. При сомнениях сохраняй совместимость.`nБез гипервизора не работают WSL, Docker, Песочница Windows и эмуляторы Android на Hyper-V."
    if ($Sys.Vanguard) { $h += "`nНа этом ПК стоит Vanguard (Valorant)." }
    if ($Sys.Faceit) { $h += "`nНа этом ПК стоит клиент FACEIT." }
    $Ans.UsesVbs = ((Ask-Opt 'Играешь в Valorant или на FACEIT, пользуешься WSL, Docker, Песочницей или эмулятором Android на Hyper-V?' $h @('Да', 'Нет') $def) -eq 1)
}

function Get-RtssDirectory {
    $candidates=@()
    foreach ($key in @('HKLM\SOFTWARE\Unwinder\RTSS','HKLM\SOFTWARE\WOW6432Node\Unwinder\RTSS','HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\RTSS','HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\RTSS')) {
        foreach ($name in @('InstallDir','InstallPath','InstallLocation')) {
            try { $v=Get-RegValue $key $name;if ($v -and $v.Value) {$candidates+=[string]$v.Value} } catch {}
        }
    }
    foreach ($base in @(${env:ProgramFiles(x86)},$env:ProgramFiles)) { if ($base) { $candidates+=Join-Path $base 'RivaTuner Statistics Server' } }
    foreach ($dir in @($candidates | Select-Object -Unique)) {
        if ((Test-Path -LiteralPath (Join-Path $dir 'RTSS.exe') -PathType Leaf) -and (Test-Path -LiteralPath (Join-Path $dir 'RTSSHooks64.dll') -PathType Leaf)) { return [IO.Path]::GetFullPath($dir) }
    }
    return $null
}
function Select-FrameLimit($Sys, [bool]$RaiseRefresh) {
    $hz=0
    if ($Sys.Refresh) { $hz=[int]$Sys.Refresh.Current;if ($RaiseRefresh) {$hz=[int]$Sys.Refresh.Max} }
    while ($true) {
        Write-Host ''
        Write-Host '  Какой лимит FPS поставить?' -ForegroundColor Cyan
        Write-Host '    0 — без ограничения со стороны выбранного лимитера'
        if ($hz -gt 0 -and $hz -le 1000) { Write-Host ('    М — по частоте основного монитора: '+$hz+' Гц → '+$hz+' FPS') }
        else { Write-Host '    Частота монитора недоступна; можно указать своё число.' }
        Write-Host '    Или введи своё число от 1 до 1000. Enter — сохранить текущий лимит.'
        $answer=(Read-Line).Trim();$fps=-1
        if (-not $answer) { return $null }
        if ($answer -match '^(м|m)$' -and $hz -gt 0 -and $hz -le 1000) {$fps=$hz}
        elseif ($answer -match '^\d{1,4}$') { $number=0;if ([int]::TryParse($answer,[ref]$number) -and $number -le 1000) {$fps=$number} }
        if ($fps -lt 0) { Write-Host '  Введи 0, М или число от 1 до 1000.' -ForegroundColor Yellow;continue }
        $backend='Manual';$rtss=Get-RtssDirectory
        if ($Sys.IsNvidia -and (Test-Path -LiteralPath $DrsDir) -and (Test-Path -LiteralPath (Join-Path $NpiSrc 'nvidiaProfileInspector.exe'))) { $backend='Nvidia' }
        elseif ($rtss -and [Environment]::Is64BitProcess) { $backend='RTSS' }
        if ($backend -eq 'Manual') { Write-Host '  Автоматический лимитер не найден. Выбор попадёт в план и подсказку для ручной настройки; FPS автоматически не изменится.' -ForegroundColor Yellow }
        elseif ($backend -eq 'RTSS') { Write-Host '  Используется установленный RTSS. Для действия лимита RTSS должен работать; игровые профили RTSS могут переопределять общий лимит.' }
        else { Write-Host '  Общий лимит драйвера NVIDIA; отдельные профили игр и другие ограничители могут задавать свой предел.' }
        return @{Value=$fps;Backend=$backend;Directory=$rtss;ByRefresh=($answer -match '^(м|m)$')}
    }
}
function Get-FrameLimitText($Frame) {
    if (-not $Frame) { return 'сохранить текущее значение' }
    $value=([string]$Frame.Value+' FPS');if ([int]$Frame.Value -eq 0) {$value='без ограничения выбранного лимитера (0)'}
    $names=@{Nvidia='общий профиль NVIDIA';RTSS='общий профиль RTSS';Manual='ручная настройка, автоматически не применяется'}
    return ($value+' · '+$names[[string]$Frame.Backend])
}
function Merge-NvSettings($Existing, $Added) {
    $map=[ordered]@{}
    foreach ($row in @($Existing)+@($Added)) { if ($row -and $row.Count -ge 3) {$map[[string]$row[1]]=$row} }
    return ,@($map.Values)
}
function Invoke-FrameLimit($Sys, $Frame) {
    if (-not $Frame) { return }
    $State.FrameLimit=$Frame;$State.FrameLimitApplied=$false;Save-State
    switch ([string]$Frame.Backend) {
        'Nvidia' {
            $answer=@{FrameLimitOnly=$true;FrameLimit=$Frame;NvUltra=$false;ChangeQuality=$false}
            $result=Invoke-Nvidia $Sys @{Video=$false} $answer
            if ($result -ne 'ok') { Log ERR 'Лимит FPS NVIDIA не применён; выбранное значение сохранено в отчёте' }
            else {$State.FrameLimitApplied=$true;Save-State}
        }
        'RTSS' {
            $dir=[string]$Frame.Directory
            if (-not $dir -or -not (Test-Path -LiteralPath (Join-Path $dir 'RTSSHooks64.dll')) -or -not (Test-Path -LiteralPath (Join-Path $dir 'RTSS.exe'))) { throw 'RTSS больше не найден; лимит не применён' }
            $old=Get-RtssFrameLimit $dir
            if (-not $State.RtssFrameLimit) { $State.RtssFrameLimit=@{Directory=$dir;Old=$old;New=[uint32]$Frame.Value} }
            else {
                if ([string]$State.RtssFrameLimit.Directory -ine $dir) { throw 'RTSS переустановлен в другую папку. Сначала верни прежний лимит через откат.' }
                $State.RtssFrameLimit.New=[uint32]$Frame.Value
            }
            Save-State
            Set-RtssFrameLimit $dir ([uint32]$Frame.Value)
            $State.FrameLimitApplied=$true;Save-State
            if ([int]$Frame.Value -gt 0 -and -not (Get-Process -Name RTSS -ErrorAction SilentlyContinue)) {
                Start-Process -FilePath (Join-Path $dir 'RTSS.exe') -WorkingDirectory $dir -WindowStyle Minimized -ErrorAction Stop
            }
            Log OK ('Лимит RTSS сохранён и проверен: '+$Frame.Value+'; исходный лимит записан в бэкап')
        }
        default { Log INFO ('Лимит FPS выбран: '+$Frame.Value+'. Настрой его в игре или панели драйвера; автоматически не применялся.') }
    }
}
function Set-DeviceMsiIfDeclared([string]$Path, [bool]$Requested, [string]$Title) {
    $cur=Get-RegValue $Path 'MSISupported'
    if ($cur -and [string]$cur.Kind -eq 'DWord' -and [int64]$cur.Value -eq 1) { Log SKIP ($Title+': MSI уже включён');return }
    if (-not $Requested) { Log SKIP ($Title+': MSI сохраняется по настройке драйвера');return }
    if (-not $cur -or [string]$cur.Kind -ne 'DWord' -or [int64]$cur.Value -ne 0) { Log SKIP ($Title+': нет явной настройки MSI драйвера; поддержка не доказана, значение не создаётся');return }
    $script:RegNote=$Title+': эксперимент MSI'
    try {
        Set-Reg $Path 'MSISupported' 'DWord' 1
        $actual=Get-RegValue $Path 'MSISupported'
        if (-not $actual -or $actual.Kind -ne 'DWord' -or [int64]$actual.Value -ne 1) {throw 'проверка записи не пройдена'}
        Log OK ($Title+': MSI записан по явному выбору; действие проверяется после перезагрузки')
    } finally {$script:RegNote=''}
}

function Get-Answers($Sys, [string]$Prof, $Fl, $Ctx, [string]$Mode, [string[]]$Blocks) {
    $A = @{ Mode = $Mode; Blocks = @($Blocks); PowerStyle = 'Adaptive'; GameProfiles = @() }
    $manual = ($Mode -eq 'Manual')
    # Inspect the sync folders only when they can affect the user's choices.
    if ($null -eq $Ctx.OneDrive -and ($Blocks -contains 'startup' -or ($manual -and $Blocks -contains 'apps'))) {
        $Ctx.OneDrive = Get-OneDriveInfo
    }
    if ($Blocks -contains 'power' -and (Test-RyzenX3d $Sys.Cpu)) {
        $A.PowerStyle='Adaptive'
        Write-Host '  Ryzen X3D. Сохраняем управление парковкой ядер Windows и AMD.' -ForegroundColor Cyan
    } elseif ($Mode -eq 'Manual' -and $Blocks -contains 'power') {
        if ((Ask-Opt 'Как настраивать питание?' 'Адаптивное питание сохраняет парковку ядер и ставит минимум CPU от сети 5%. Режим 3.0 отключает парковку от сети, на настольном ПК задаёт минимум CPU 100%, меняет питание USB и на SSD отключает гибернацию. Возможны нагрев и шум.' @('Адаптивное', 'Исходное питание 3.0') 1) -eq 2) { $A.PowerStyle = 'Legacy' }
    }
    if ($Blocks -contains 'game-profiles') { $A.GameProfiles = @(Select-GameProfiles $Sys $Ctx.GameProfiles) }

    # 4. Максимальная производительность: только слабый ПК и ноутбук
    $A.MaxPerf = $null
    if ($Blocks -contains 'power' -and $A.PowerStyle -eq 'Legacy' -and $Prof -eq 'Weak') {
        $A.MaxPerf = ((Ask-Opt 'Использовать Ultimate и EPP 0?' 'В обоих вариантах режима 3.0 отключается парковка ядер и минимум CPU от сети равен 100%. Ultimate дополнительно отдаёт приоритет производительности. Возможны нагрев и шум.' @('Да', 'Нет') 2) -eq 1)
    } elseif ($Blocks -contains 'power' -and $A.PowerStyle -eq 'Legacy' -and $Prof -eq 'Laptop') {
        $A.MaxPerf = ((Ask-Opt 'Максимальная производительность в игровом режиме?' 'Только от сети в игровом режиме минимум CPU составит 100%. Возможны нагрев и шум. После игры вернётся обычная схема.' @('Да', 'Нет') 2) -eq 1)
    }

    # 5. Valorant, FACEIT и VBS
    $A.UsesVbs = $true
    if ($Blocks -contains 'security' -or $Blocks -contains 'services') { Ask-Vbs $Sys $Ctx $A }
    $A.VbsOff = $false
    $A.VbsNote = ''
    if ($manual -and $Blocks -contains 'security' -and -not $A.UsesVbs) {
        if (-not ($Ctx.Vbs.Running -or $Ctx.Vbs.Hvci)) { $A.VbsNote = 'VBS уже выключена' }
        elseif ($Ctx.Vbs.Locked) { $A.VbsNote = 'VBS закреплена в UEFI (BIOS), батник её не трогает' }
        else { $A.VbsOff = ((Ask-Opt 'Выключить VBS и целостность памяти?' "Больше всего FPS на процессорах без MBEC и GMET (Intel до 7-го поколения, Ryzen до 2000).`nЗащита от вредоносных драйверов станет слабее. Откат включит обратно." @('Да', 'Нет') 2) -eq 1) }
        if (-not $A.VbsOff -and -not $A.VbsNote) { $A.VbsNote = 'VBS оставлена по ответу' }
    } else { $A.VbsNote = 'VBS сохраняется по выбранному режиму и ответам' }

    # 6. Spectre: только Intel до 9 поколения
    $A.Spectre = $null
    if ($manual -and $Blocks -contains 'security' -and $Ctx.IntelGen -gt 0 -and $Ctx.IntelGen -le 9) {
        $A.Spectre = ((Ask-Opt ('Защита Spectre и Meltdown (Intel ' + $Ctx.IntelGen + '-го поколения)?') 'Отключение уменьшает защиту системы. Рекомендуется оставить защиту включённой.' @('Выключить', 'Оставить') 2) -eq 1)
    }

    # 7. Пауза обновлений: даже в максимуме «Нет» (FACEIT не пускает без обновлений безопасности)
    $A.Pause = $false
    if ($manual -and $Blocks -contains 'security') { $A.Pause = ((Ask-Opt 'Поставить обновления Windows на паузу на 5 недель?' "Потом обновления пойдут сами. Перезагрузки регулируются активными часами и настройками Windows.`nFACEIT не пускает с Windows без обновлений безопасности." @('Да', 'Нет') 2) -eq 1) }

    # 8. Службы
    $A.Svc = @(1,2,3,4,5,6,7,8)
    if ($Blocks -contains 'services') { $A.Svc = @(Ask-Services $Sys) }

    # 9. Исключения Defender
    $A.DefExcl = @()
    if ($Blocks -contains 'defender' -and $Ctx.GameRoots.Count -gt 0) {
        if ($manual) {
            Write-Host ''
            Write-Host '  Нашёл папки с играми:' -ForegroundColor White
            foreach ($r in $Ctx.GameRoots) { Write-Host ('    ' + $r) -ForegroundColor Gray }
            if ((Ask-Opt 'Добавить их в исключения Defender?' 'Меньше подлагиваний при подгрузке. Только эти папки, никаких дисков и «Загрузок».' @('Да', 'Нет') 2) -eq 1) { $A.DefExcl = $Ctx.GameRoots }
        }
    }

    # 10. Изменения драйвера, ограничения фона и выбор приложений
    $A.ChangeQuality = $false
    if ($manual -and ($Blocks -contains 'nvidia' -or $Blocks -contains 'amd')) { $A.ChangeQuality = Ask 'Менять качество в глобальном профиле драйвера?' 'Влияет на все игры: фильтрация, сглаживание и тесселяция по старому набору 3.0. Можно сохранить эти параметры.' 'Разрешить изменения качества' 'Сохранить качество' 2 }
    $A.RestrictBackground = $false
    if ($Blocks -contains 'startup') { $A.RestrictBackground = ((Ask-Opt 'Фон приложений Windows, Edge и Chrome' 'Сохранение фона оставляет уведомления и фоновые задачи. Ограничение может остановить их работу.' @('Сохранить фон и уведомления', 'Ограничить фон Windows-приложений, Edge и Chrome') 1) -eq 2) }
    $A.AppScope = 'CurrentUser'
    if ($manual -and $Blocks -contains 'apps') {
        if ((Ask-Opt 'Для кого удалять выбранные Appx?' 'Все пользователи также удаляет provisioning для новых учётных записей. Возврата данных нет.' @('Только текущий пользователь', 'Все пользователи и provisioning') 1) -eq 2) { $A.AppScope = 'AllUsers' }
    }
    $junk = @()
    if ($manual -and $Blocks -contains 'apps') { $junk = @(Find-JunkApps (@($A.Svc) -notcontains 3) ($A.AppScope -eq 'AllUsers')) }
    $A.Junk = @()
    if ($junk.Count -gt 0) {
        Write-Host ''
        Write-Host ('  Нашёл встроенные приложения (' + $junk.Count + '): ' + (($junk | ForEach-Object { $_.Title }) -join ', ')) -ForegroundColor White
        $c = Ask-Opt 'Что с ними делать?' 'Store, Калькулятор, Фото, Терминал и панели драйверов не трогаю. Удалённое ставится обратно из Microsoft Store.' @('Удалить все из списка', 'Выбрать номера', 'Не трогать') 3
        if ($c -eq 1) { $A.Junk = $junk }
        elseif ($c -eq 2) {
            $i = 0
            $items = @($junk | ForEach-Object { $i++; [pscustomobject]@{ N = $i; Text = $_.Title; Pre = $false } })
            $pick = @(Ask-Multi 'Номера того, что удалить:' '' $items)
            $A.Junk = @(for ($j = 0; $j -lt $junk.Count; $j++) { if ($pick -contains ($j + 1)) { $junk[$j] } })
        }
    }

    # 11–13. Лёгкие замены, старое меню, OneDrive
    $A.Light = $false
    if ($manual -and $Blocks -contains 'apps') { $A.Light = ((Ask-Opt 'Лёгкие классические замены: старый просмотр фото, Windows Media Player, старый Блокнот?' 'Открываются сразу. Новый Блокнот убираю, только если старый на месте.' @('Да', 'Нет') 1) -eq 1) }
    $A.Menu = $false
    if ($manual -and $Blocks -contains 'apps' -and $Sys.IsWin11) {
        $A.Menu = ((Ask-Opt 'Старое меню по правой кнопке (без «Показать дополнительные параметры»)?' '' @('Да', 'Нет') 2) -eq 1)
    }
    $A.OneDrive = $false
    $A.OneDriveNote = ''
    if (-not $Ctx.OneDrive.Installed) { $A.OneDriveNote = 'OneDrive не установлен' }
    elseif ($Ctx.OneDrive.Block) { $A.OneDriveNote = ('удаление не предлагаю: ' + $Ctx.OneDrive.Block) }
    elseif ($manual -and $Blocks -contains 'apps') { $A.OneDrive = ((Ask-Opt 'OneDrive?' 'У многих там файлы, поэтому рекомендую оставить.' @('Удалить', 'Оставить') 2) -eq 1) }

    # 14. Низкая задержка NVIDIA
    $A.NvUltra = $false
    if ($manual -and $Blocks -contains 'nvidia' -and $Sys.IsNvidia) {
        $A.NvUltra = ((Ask-Opt 'Режим низкой задержки NVIDIA?' 'В играх с Reflex задержкой управляет сама игра.' @('Вкл', 'Ultra') 1) -eq 2)
    }

    # 15–17. Мышь, таймер, частота монитора
    $A.NoAccel = $false
    if ($Blocks -contains 'input') { $A.NoAccel = ((Ask-Opt 'Выключить акселерацию мыши?' 'Выключается «Повышенная точность установки указателя» для всей Windows.' @('Да', 'Нет') 2) -eq 1) }
    $A.Timer = $false
    if ($Blocks -contains 'timer') { $A.Timer = ((Ask-Opt ('Таймер ' + $BR.Short + ' (dynamic tick)?') "Можно попробовать: у части ПК кадры ровнее, у части разницы нет.`nBitLocker батник сам поставит на паузу на одну перезагрузку." @('Да', 'Нет') 2) -eq 1) }
    $A.Monitor = $false
    if ($Blocks -contains 'input' -and $Ctx.MonitorLow) {
        if (-not $Sys.Refresh.DisplayId) {
            Write-Host '  Основной монитор не удалось однозначно определить. Частота останется прежней.' -ForegroundColor Yellow
        } elseif ($Ctx.PreviousMonitor -and ($Ctx.PreviousMonitor.DisplayId -ne $Sys.Refresh.DisplayId -or $Ctx.PreviousMonitor.W -ne $Sys.Refresh.W -or $Ctx.PreviousMonitor.H -ne $Sys.Refresh.H)) {
            Write-Host '  Монитор или разрешение отличаются от резервной копии. Частота останется прежней.' -ForegroundColor Yellow
        } elseif ($Ctx.PreviousMonitor -and $Ctx.PreviousMonitor.New -ne $Sys.Refresh.Current) {
            $A.Monitor = Ask ('Частоту меняли после BOOST. Повысить с ' + $Sys.Refresh.Current + ' до ' + $Sys.Refresh.Max + ' Гц?') ('При откате вернётся исходная частота ' + $Ctx.PreviousMonitor.Old + ' Гц.') 'Повысить' 'Оставить' 2
        } else { $A.Monitor = ((Ask-Opt ('Монитор работает на ' + $Sys.Refresh.Current + ' Гц, а умеет ' + $Sys.Refresh.Max + ' Гц. Поставить максимум?') 'Старую частоту запишу в бэкап.' @('Да', 'Нет') 2) -eq 1) }
    }

    $A.FrameLimit=Select-FrameLimit $Sys ([bool]$A.Monitor)
    if ($A.FrameLimit -and $A.FrameLimit.Backend -in @('Nvidia','RTSS')) {
        if (-not (Ask 'Изменить общий лимит FPS для всех игр?' (Get-FrameLimitText $A.FrameLimit) 'Применить' 'Сохранить текущий лимит' 2)) { $A.FrameLimit = $null }
    }
    $A.MemoryCompression='Keep';$A.DisableSysMain=$false;$A.LegacySystem=$false
    if ($manual -and $Blocks -contains 'memory') {
        $i=Ask-Opt 'Сжатие памяти' 'Обычный выбор сохраняет управление Windows. Исходное правило 3.0: включить до 8 ГБ, выключить от 24 ГБ.' @('Оставить как есть','Включить','Выключить','Исходное правило 3.0') 1
        $A.MemoryCompression=@('Keep','On','Off','Legacy')[$i-1]
    }
    if ($manual -and $Blocks -contains 'services' -and $Sys.IsSSD -and [double]$Sys.RamGB -gt 8) {
        $A.DisableSysMain=Ask 'Отключить SysMain?' 'Для SSD само по себе это не требуется. Прежняя возможность 3.0 остаётся для конкретной проблемы с этой службой.' 'Отключить' 'Оставить' 2
    }
    if ($Blocks -contains 'system') {
        $A.LegacySystem=Ask 'Изменить планировщик и системные параметры?' 'Изменится приоритет активной программы и задач MMCSS, повысится приоритет списка игр по имени EXE (IFEO). Отключится быстрый запуск Windows, на ПК также Power Throttling.' 'Применить' 'Сохранить настройки' 2
    }
    $A.MsiTweaks=$false
    if ($manual -and ($Blocks -contains 'video' -or $Blocks -contains 'network')) {
        $A.MsiTweaks=Ask 'Применить эксперимент MSI для GPU и проводной сети?' 'Только для существующего MSISupported=0. Поддержку по имени устройства определить нельзя; после перезагрузки возможны проблемы драйвера. Обычно сохраняй выбор драйвера.' 'Применить эксперимент' 'Сохранить выбор драйвера' 2
    }
    $A.GamePower=$false
    if ($Blocks -contains 'power' -and $A.PowerStyle -eq 'Adaptive') {
        $A.GamePower=Ask 'Подготовить отдельное питание на время игрового режима?' 'Игровая схема включится только от сети. Для Ryzen X3D используем копию сбалансированной схемы, для других CPU — высокой производительности. После игры вернётся текущая схема. Во время режима работает наблюдатель PowerShell.' 'Подготовить' 'Только постоянная схема' 2
    }
    $A.GameDownloadPercent=0
    if (Get-GameDownloadPolicy) {
        if (Ask 'Ограничивать фоновые загрузки Windows во время игрового режима?' 'До 10% измеренной полосы для Delivery Optimization. Не ограничивает Steam/браузер; заданные политики сохраняются. После игры и после входа ограничение возвращается.' 'Ограничивать во время режима' 'Не ограничивать' 2) {$A.GameDownloadPercent=10}
    }

    # При ручном выборе новое разрешение на принудительное закрытие даётся только в пункте 10.
    $A.GameClose = @($Ctx.GameClose | Where-Object { $_ })
    $A.GameForceClose = ($A.GameClose.Count -gt 0 -and [bool]$Ctx.GameForceClose)
    if ($manual) {
        $A.GameClose = @()
        $A.GameForceClose = $false
        if ($Ctx.Closable.Count -gt 0) {
            $i = 0
            $items = @($Ctx.Closable | ForEach-Object { $i++; [pscustomobject]@{ N = $i; Text = $_; Pre = $false } })
            $pick = @(Ask-Multi 'Игровой режим. Что закрывать при включении?' 'Только штатное закрытие. Выбор заменит предыдущий список и сбросит разрешение на принудительное завершение. Его можно дать в пункте 10.' $items)
            $A.GameClose = @(for ($j = 0; $j -lt $items.Count; $j++) { if ($pick -contains ($j + 1)) { $Closable[$items[$j].Text] } })
        }
    }

    # 19. Программы
    $A.Progs = @()
    if ($manual -and $Blocks -contains 'programs') { $A.Progs = Ask-Programs $Ctx ($Prof -eq 'Laptop') }
    return $A
}

function Show-Answers($Sys, [string]$Prof, $Fl, $Ctx, $A) {
    $yn = @{ $true='да'; $false='нет' }
    $blocks = @($A.Blocks)
    $title = @{Keep='Windows';Light='Облегчить фон';Gaming='Игры и стриминг';Max='Максимум'}[[string]$A.Preset]
    if ($A.Mode -eq 'Manual') { $title='Ручной' }
    $L = @('Режим: ' + $title + ' · профиль: ' + $ProfileTitle[$Prof])
    if ($blocks -contains 'power' -and $Prof -eq 'Weak' -and $A.PowerStyle -eq 'Legacy') { $L += ('Ultimate и EPP 0: ' + $yn[[bool]$A.MaxPerf]) }
    if ($blocks -contains 'security') {
        $L += ('Сохранить совместимость с античитами/виртуализацией: ' + $yn[[bool]$A.UsesVbs] + '; выключить VBS: ' + $yn[[bool]$A.VbsOff])
        if ($null -ne $A.Spectre) { $L += ('Выключить защиту Spectre: ' + $yn[[bool]$A.Spectre]) }
        $L += ('Пауза обновлений: ' + $yn[[bool]$A.Pause])
    } else { $L += 'Защита VBS и Spectre: блок изменения защиты не выбран' }
    if ($blocks -contains 'services') {
        $keep = @($SvcItems | Where-Object { @($A.Svc) -contains $_[0] } | ForEach-Object { $_[1] })
        $L += ('Сохранить функции служб: ' + ($keep -join ', '))
    }
    if ($blocks -contains 'defender') { $L += ('Исключения Defender: ' + @($A.DefExcl).Count) }
    if ($blocks -contains 'apps') {
        $L += ('Область Appx: ' + @{CurrentUser='текущий пользователь';AllUsers='все пользователи и provisioning'}[[string]$A.AppScope])
        $L += ('Удалить выбранных Appx: ' + @($A.Junk).Count)
        $L += ('Классические замены с возможным удалением приложений: ' + $yn[[bool]$A.Light])
        $L += ('Старое меню Windows 11: ' + $yn[[bool]$A.Menu])
        $L += ('Удалить OneDrive: ' + $yn[[bool]$A.OneDrive] + ' ' + $A.OneDriveNote)
    }
    if ($blocks -contains 'nvidia') { $L += ('Низкая задержка NVIDIA: ' + @{ $true='Ultra'; $false='Вкл' }[[bool]$A.NvUltra]) }
    if ($blocks -contains 'amd' -or $blocks -contains 'nvidia') { $L += ('Разрешить глобальные изменения качества картинки: ' + $yn[[bool]$A.ChangeQuality]) }
    if ($blocks -contains 'power') { $L += ('Питание: ' + @{Adaptive='адаптивная копия исходной схемы';Legacy='исходный режим 3.0'}[[string]$A.PowerStyle]) }
    if ($blocks -contains 'input') {
        $L += ('Выключить акселерацию мыши: ' + $yn[[bool]$A.NoAccel])
        $L += ('Поставить максимальную частоту основного монитора: ' + $yn[[bool]$A.Monitor])
    }
    if ($blocks -contains 'timer') { $L += ('Выключить dynamic tick в BCD: ' + $yn[[bool]$A.Timer] + '; принудительный useplatformclock проверяется отдельно') }
    $L += ('Глобальный запрос таймера Windows 11: ' + $yn[$blocks -contains 'global-timer'])
    if ($blocks -contains 'power') {
        $gamePower = if ($A.PowerStyle -eq 'Legacy') { $Prof -eq 'Laptop' -and $A.MaxPerf } else { $A.GamePower }
        $L+=('Отдельное игровое питание по ярлыку: '+$yn[[bool]$gamePower])
    }
    if ($blocks -contains 'memory') { $L+=('Сжатие памяти: '+@{Keep='оставить Windows';On='включить';Off='выключить';Legacy='исходное правило 3.0'}[[string]$A.MemoryCompression]) }
    if ($blocks -contains 'services') {$L+=('SysMain: '+@{$true='отключить при условиях исходного набора';$false='оставить'}[[bool]$A.DisableSysMain])}
    if ($blocks -contains 'video' -or $blocks -contains 'network') {$L+=('Эксперимент MSI для существующей настройки: '+$yn[[bool]$A.MsiTweaks])}
    $L += ('Лимит FPS: '+(Get-FrameLimitText $A.FrameLimit))
    $L += ('Фоновые загрузки Windows в игровом режиме: '+$A.GameDownloadPercent+'% (0 — не ограничивать)')
    $L += ('Автоотчёт после входа: ' + $yn[[bool]$A.AfterReportEnabled])
    $L += ('Закрытие программ игровым переключателем: ' + $(if (@($A.GameClose).Count) { $A.GameClose -join ', ' } else { 'ничего' }))
    if (@($A.GameClose).Count -gt 0) { $L += ('Принудительное завершение при ручном запуске режима — ' + $yn[[bool]$A.GameForceClose]) }
    if ($blocks -contains 'programs') { $L += ('Выбранные утилиты: ' + (@($Programs | Where-Object { @($A.Progs) -contains $_.N } | ForEach-Object { $_.Title }) -join ', ')) }
    Write-Host '  ---------------------------- Проверь ответы ----------------------------' -ForegroundColor White
    foreach ($line in $L) { Write-Host ('    ' + $line) }
    return $L
}

# Перед подтверждением показываем риски фактически выбранных действий
function Show-SetupWarning($A, $Prof) {
    $r = @()
    if ($A.PowerStyle -eq 'Legacy') {
        if ($Prof -eq 'Laptop') {
            $r += 'от сети отключается парковка ядер'
            if ($A.MaxPerf) { $r += 'в игровом режиме минимум CPU от сети 100%, возможен нагрев' }
        } else { $r += 'минимум CPU от сети 100%, парковка ядер отключена, возможны нагрев и шум' }
    }
    if ($A.VbsOff) { $r += 'изоляция ядра (VBS) выключится: слабее защита от вредоносных драйверов' }
    if ($A.Spectre) { $r += 'защита Spectre и Meltdown выключится: меньше защиты от атак через браузер' }
    if ($A.Timer) { $r += ('таймер ' + $BR.Short + ' меняет загрузчик (BitLocker на паузу на одну перезагрузку)') }
    if ($r.Count -eq 0) { return }
    Write-Host ''
    Write-Host '  Обрати внимание на последствия выбранных настроек' -ForegroundColor Yellow
    foreach ($x in $r) { Write-Host ('    · ' + $x) -ForegroundColor Yellow }
    Write-Host '  Настройки можно вернуть ярлыком отката. Удалённые файлы и программы не восстанавливаются.' -ForegroundColor DarkGray
}

# PLAYSIN BOOST 3.0 · playsin333
# =====================================================================
#  Твики. Каждый пункт: старое значение в бэкап, запись, чтение назад, OK или ERR
# =====================================================================
$ADV = 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
$CDM = 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
$MM  = 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
$IFEO = 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options'

# An explicit per-game choice owns the EXE name, including "do not change".
# Use the same fallback names for the preview and the system step.
function Get-DefaultPriorityGames($Answers) {
    $selected = @($Answers.GameProfiles | Where-Object { $_.Path } | ForEach-Object { [IO.Path]::GetFileName($_.Path) })
    $IfeoGames | Where-Object { $selected -notcontains $_ }
}

function Invoke-SystemTweaks($Sys, [string]$Prof, $Fl, $A) {
    $isPC = ($Prof -ne 'Laptop')
    Section 'Система'
    if (-not $A.LegacySystem) { Log SKIP 'Исходный планировщик 3.0 не выбран; параметры Windows сохраняются';return }
    Apply-Reg 'Приоритет активной программы (Win32PrioritySeparation 38)' @(
        'HKLM\SYSTEM\CurrentControlSet\Control\PriorityControl|Win32PrioritySeparation|DWord|38'
    )
    # Только 10, никогда 0: меньше 10 Windows считает за 20
    Apply-Reg 'Настройки MMCSS для игр (эффект зависит от приложения)' @(
        "$MM|SystemResponsiveness|DWord|10",
        "$MM\Tasks\Games|Priority|DWord|6",
        "$MM\Tasks\Games|Scheduling Category|String|High"
    )
    # «Высокий» (3), не «Реального времени»: иначе игра душит мышь и звук
    $defaults = @(Get-DefaultPriorityGames $A)
    if ($defaults.Count) {
        Apply-Reg ('Высокий приоритет игр: ' + (($defaults | ForEach-Object { $_ -replace '\.exe$', '' }) -join ', ')) @($defaults | ForEach-Object { "$IFEO\$_\PerfOptions|CpuPriorityClass|DWord|3" })
    }
    Apply-Reg 'Быстрый запуск Windows выкл (драйверы грузятся начисто)' @(
        'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Power|HiberbootEnabled|DWord|0'
    )
    if ($isPC) {
        Apply-Reg 'Power Throttling выкл' @('HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling|PowerThrottlingOff|DWord|1')
    } else { Log SKIP 'Power Throttling: ноутбук, не трогаю (нагрев и батарея)' }


}

function Invoke-InterfaceTweaks($Sys, [string]$Prof, $Fl, $A) {
    Section 'Меню и задержки запуска'
    Apply-Reg 'Мгновенные меню, автозагрузка без задержки' @(
        'HKCU\Control Panel\Desktop|MenuShowDelay|String|0',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize|StartupDelayInMSec|DWord|0',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize|WaitForIdleState|DWord|0'
    )

}

function Invoke-AppearanceTweaks($Sys, [string]$Prof, $Fl, $A) {
    Section 'Оформление'
    if (-not $Fl.System) { Log SKIP 'Адаптация для ограниченного CPU/RAM не выбрана'; return }
        Apply-Reg 'Визуальные эффекты на быстродействие (эскизы и сглаживание шрифтов остаются)' @(
            'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects|VisualFXSetting|DWord|3',
            'HKCU\Control Panel\Desktop|UserPreferencesMask|Binary|9012038010000000',
            'HKCU\Control Panel\Desktop|DragFullWindows|String|0',
            'HKCU\Control Panel\Desktop|FontSmoothing|String|2',
            'HKCU\Control Panel\Desktop\WindowMetrics|MinAnimate|String|0',
            "$ADV|TaskbarAnimations|DWord|0",
            "$ADV|ListviewAlphaSelect|DWord|0",
            "$ADV|ListviewShadow|DWord|0",
            "$ADV|IconsOnly|DWord|0",
            'HKCU\Software\Microsoft\Windows\DWM|EnableAeroPeek|DWord|0',
            'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize|EnableTransparency|DWord|0'
        )

}

function Invoke-GroupingTweaks($Sys, [string]$Prof, $Fl, $A) {
    Section 'Группировка служб'
    if (-not $Fl.System) { Log SKIP 'Адаптация для ограниченного CPU/RAM не выбрана'; return }
        Apply-Reg ('Меньше процессов svchost (группировка по объёму памяти ' + $Sys.RamGB + ' ГБ)') @(
            ('HKLM\SYSTEM\CurrentControlSet\Control|SvcHostSplitThresholdInKB|DWord|' + $Sys.RamKB)
        )

}

function Invoke-BrowserMemoryTweaks($Sys, [string]$Prof, $Fl, $A) {
    Section 'Экономия памяти браузеров'
    if (-not $Fl.System) { Log SKIP 'Адаптация для ограниченного CPU/RAM не выбрана'; return }
        Apply-Reg 'Edge и Chrome: сон вкладок и экономия памяти' @(
            'HKLM\SOFTWARE\Policies\Microsoft\Edge|SleepingTabsEnabled|DWord|1',
            'HKLM\SOFTWARE\Policies\Microsoft\Edge|SleepingTabsTimeout|DWord|300',
            'HKLM\SOFTWARE\Policies\Google\Chrome|HighEfficiencyModeEnabled|DWord|1'
        )

}

function Invoke-MemoryTweaks($Sys, [string]$Prof, $Fl, $A) {
    Section 'Память и подкачка'
    $choice=[string]$A.MemoryCompression
    if (-not $choice) { $choice='Keep' }
    try {
        $target=$null
        if ($choice -eq 'On') { $target=$true }
        elseif ($choice -eq 'Off') { $target=$false }
        elseif ($choice -eq 'Legacy') {
            if ([double]$Sys.RamGB -le 8) {$target=$true}
            elseif ([double]$Sys.RamGB -ge 24) {$target=$false}
        }
        if ($null -ne $target) {
            $mm=Get-MMAgent -ErrorAction Stop
            if ($mm.MemoryCompression -isnot [bool]) { throw 'Не удалось прочитать текущее состояние' }
        }
        if ($null -eq $target) { Log SKIP 'Сжатие памяти: сохраняется управление Windows' }
        elseif ($mm.MemoryCompression -eq $target) { Log SKIP 'Сжатие памяти уже соответствует выбору' }
        else {
            $previous = $State.Mmc
            $newBaseline = -not $State.ContainsKey('MemoryCompressionOriginal')
            if ($newBaseline) {
                $original=[bool]$mm.MemoryCompression
                if ($State.Mmc -eq 'on') {$original=$false} elseif ($State.Mmc -eq 'off') {$original=$true}
                $State.MemoryCompressionOriginal=$original
            }
            $State.Mmc=$(if ($target) {'on'} else {'off'})
            try { Save-State } catch {
                if ($newBaseline) { $State.Remove('MemoryCompressionOriginal') }
                if ($previous) { $State.Mmc=$previous } else { $State.Remove('Mmc') }
                throw
            }
            if ($target) { Enable-MMAgent -MemoryCompression -ErrorAction Stop }
            else { Disable-MMAgent -MemoryCompression -ErrorAction Stop }
            Log OK ('Сжатие памяти: '+$State.Mmc+' по явному выбору, после перезагрузки')
        }
    } catch { Log ERR ('Сжатие памяти: '+$_.Exception.Message); return }

    # Файл подкачки на авто: чинит ручные «оптимизации». Это значение реестра, оно в бэкапе
    try {
        $pf = Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' 'PagingFiles'
        $cur = ''
        if ($pf) { $cur = ((@($pf.Value) | ForEach-Object { [string]$_ }) -join '; ') }
        if ($cur -match '^\?:\\pagefile\.sys$') { Log SKIP 'Файл подкачки: по выбору системы, всё в порядке' }
        else {
            Apply-Reg ('Файл подкачки на авто (было: ' + @{ $true = 'нет файла'; $false = $cur }[[string]::IsNullOrWhiteSpace($cur)] + '), после перезагрузки') @(
                'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management|PagingFiles|MultiString|?:\pagefile.sys'
            )
        }
    } catch { Log ERR ('Файл подкачки: ' + $_.Exception.Message) }


}

function Invoke-StorageTweaks($Sys, [string]$Prof, $Fl, $A) {
    Section 'Параметры NTFS'
    Apply-Reg 'NTFS: без отметок доступа и коротких имён 8.3' @(
        'HKLM\SYSTEM\CurrentControlSet\Control\FileSystem|NtfsDisableLastAccessUpdate|DWord|0x80000001',
        'HKLM\SYSTEM\CurrentControlSet\Control\FileSystem|NtfsDisable8dot3NameCreation|DWord|1'
    )

}

function Invoke-GlobalTimerTweaks($Sys, [string]$Prof, $Fl, $A) {
    Section 'Глобальный запрос таймера Windows 11'
    if ($Sys.IsWin11) {
        Apply-Reg 'Таймер, который запросила игра, действует на всю систему (GlobalTimerResolutionRequests)' @(
            'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel|GlobalTimerResolutionRequests|DWord|1'
        )
    } else { Log SKIP 'GlobalTimerResolutionRequests: пропущено, только Win11' }

}

function Invoke-KeyboardTweaks($Sys, [string]$Prof, $Fl, $A) {
    Section 'Клавиатура'
    Apply-Reg 'Залипание клавиш выкл, быстрый повтор клавиатуры' @(
        'HKCU\Control Panel\Accessibility\StickyKeys|Flags|String|506',
        'HKCU\Control Panel\Accessibility\ToggleKeys|Flags|String|58',
        'HKCU\Control Panel\Accessibility\Keyboard Response|Flags|String|122',
        'HKCU\Control Panel\Keyboard|KeyboardDelay|String|0',
        'HKCU\Control Panel\Keyboard|KeyboardSpeed|String|31'
    )
}

function Save-BcdChange([string]$Name, $Old, $New, [bool]$Fix) {
    if ($State.Bcd.ContainsKey($Name)) { $Old = $State.Bcd[$Name].Old }
    $State.Bcd[$Name] = @{ Old=$Old; New=$New; Fix=$Fix }
    Save-State
}

function Invoke-SecurityTweaks($Sys, $A) {
    Section 'Защита (по ответам)'
    $script:RegNoFix = $true
    if ($A.VbsOff) {
        $vs = Get-VbsState
        if ($vs.Locked) { Log INFO ('VBS закреплена в UEFI (BIOS): батник её не трогает. Выключается в BIOS' + $BR.Plus) }
        else {
            Apply-Reg 'VBS и целостность памяти выкл (после перезагрузки)' @(
                'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard|EnableVirtualizationBasedSecurity|DWord|0',
                'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity|Enabled|DWord|0'
            )
            if (Suspend-BitLockerOnce) {
                try {
                    $old = Get-BcdValue 'hypervisorlaunchtype'
                    if ($old -and $old -match '^(Off|Выкл)') { Log SKIP 'Запуск гипервизора уже выключен' }
                    else {
                        Save-BcdChange 'hypervisorlaunchtype' $old 'Off' $false
        $r = Invoke-Native 'bcdedit.exe' @('/set', '{current}', 'hypervisorlaunchtype', 'off')
                        if ($r.Code -eq 0) { Log OK 'Запуск гипервизора выкл (после перезагрузки)' }
                        else { Log ERR ('hypervisorlaunchtype: ' + $r.Out) }
                    }
                } catch { Log ERR ('Гипервизор: ' + $_.Exception.Message) }
            }
            $State.VbsOff = $true
            Save-State
        }
    } else { Log SKIP $A.VbsNote }
    if ($A.Spectre) {
        Apply-Reg 'Защита Spectre и Meltdown выкл (старый Intel, после перезагрузки)' @(
            'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management|FeatureSettingsOverride|DWord|3',
            'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management|FeatureSettingsOverrideMask|DWord|3'
        )
    } elseif ($null -ne $A.Spectre) { Log SKIP 'Защита Spectre: оставлена по ответу' }
    if ($A.Pause) {
        # Пауза как кнопка в Параметрах: 5 недель, потом обновится само
        $UX = 'HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
        $t0 = (Get-Date).ToUniversalTime()
        $from = $t0.ToString('yyyy-MM-ddTHH:mm:ssZ')
        $till = $t0.AddDays(35).ToString('yyyy-MM-ddTHH:mm:ssZ')
        Apply-Reg ('Обновления Windows на паузе до ' + $t0.AddDays(35).ToLocalTime().ToString('dd.MM.yyyy')) @(
            "$UX|PauseUpdatesStartTime|String|$from",
            "$UX|PauseUpdatesExpiryTime|String|$till",
            "$UX|PauseFeatureUpdatesStartTime|String|$from",
            "$UX|PauseFeatureUpdatesEndTime|String|$till",
            "$UX|PauseQualityUpdatesStartTime|String|$from",
            "$UX|PauseQualityUpdatesEndTime|String|$till"
        )
    } else { Log SKIP 'Пауза обновлений: нет, обновления как обычно' }
    $script:RegNoFix = $false
}

# Схема питания под профиль. Шаблон Ultimate на ноутбуке не используем никогда
$PwrSub = @{
    Cpu = '54533251-82be-4824-96c1-47b60b740d00'; MinCpu = '893dee8e-2bef-41e0-89c6-b55d0929964c'; Cores = '0cc5b647-c1df-4637-891a-dec35c318583'; Epp = '36687f9e-e3a5-4dbf-b1dc-15eb381c6863'
    Disk = '0012ee47-9041-4b5d-9b77-535fba8b1442'; DiskIdle = '6738e2c4-e8a5-4a42-b16a-e040e769756e'
    Pcie = '501a4d13-42af-4429-9fd1-a8218c268e20'; Aspm = 'ee12f906-d277-404b-b6da-e5fa1a576df5'
    Usb = '2a737441-1930-4402-8d77-b2bebba308a3'; UsbSusp = '48e6b7a6-50f5-4782-a5d4-53bb8f07e226'
}

function New-OurScheme([string[]]$Bases, [string]$Name, [string]$About) {
    # Journal the destination first, as in the standalone game module.
    $g = [guid]::NewGuid().ToString()
    Add-StateList 'OwnedSchemes' $g
    $dup = $null
    foreach ($b in @($Bases | Where-Object { $_ })) {
        $dup = Invoke-Native 'powercfg.exe' @('/duplicatescheme', $b, $g)
        if ($dup.Code -eq 0) { break }
    }
    if (-not $dup -or $dup.Code -ne 0 -or -not (Test-SchemeExists $g)) {
        throw ('не удалось подтвердить создание схемы: ' + $dup.Out)
    }
    [void](Invoke-Native 'powercfg.exe' @('/changename', $g, $Name, $About))
    return $g
}

function Set-SchemeAc([string]$Scheme, $Values) {
    $bad = 0
    foreach ($v in $Values) {
        if ($v[1] -eq '0cc5b647-c1df-4637-891a-dec35c318583' -and (Test-RyzenX3d)) {
            Log SKIP 'Ryzen X3D. Парковка ядер остаётся под управлением Windows и AMD.'
            continue
        }
        $r = Invoke-Native 'powercfg.exe' @('/setacvalueindex', $Scheme, $v[0], $v[1], [string]$v[2])
        if ($r.Code -ne 0) { $bad++; continue }
        # A repeated selection replaces the target for this one AC setting.
        $prefix = $Scheme + '|' + $v[0] + '|' + $v[1] + '|'
        $oldTargets = $State.PowerSet
        $State.PowerSet = @($oldTargets | Where-Object { $_ -and -not ([string]$_).StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) }) + ($prefix + $v[2])
        try { Save-State } catch { $State.PowerSet = $oldTargets; throw }
    }
    return $bad
}

function Invoke-Power($Sys, [string]$Prof, $A) {
    Section 'Питание'
    $x3d = Test-RyzenX3d $Sys.Cpu
    if ($x3d -or $A.PowerStyle -ne 'Legacy') {
        $State.GamePowerEnabled=$false
        $active = Get-ActiveScheme
        if (-not $active) { throw 'Не определена текущая схема питания' }
        if (-not $State.OldScheme) { $State.OldScheme = $active; Save-State }
        foreach ($oldOwned in @($State.NewScheme, $State.GameScheme)) { if ($oldOwned) { Add-StateList 'OwnedSchemes' $oldOwned } }
        $ours = [string]$State.AdaptiveScheme
        if ($x3d) {
            # Older BOOST plans can pin CPMINCORES=100. Never inherit those
            # changes from an old daily or game plan after a processor change.
            $ours = [string]$State.X3dDailyScheme
            if (-not $ours -or -not (Test-SchemeExists $ours)) {
                $base=[string]$State.OldScheme
                if ($base -in @('e9a42b02-d5df-448d-aa00-03f14749eb61','8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c') -or
                    $base -in $State.OwnedSchemes -or -not (Test-SchemeExists $base)) { $base='381b4222-f694-41f0-9685-ff5bb260df2e' }
                $ours = New-OurScheme @($base) ($BR.Tag+' Ryzen X3D') 'Парковкой ядер управляют Windows и AMD'
                $State.X3dDailyScheme = $ours
            }
            Log INFO 'Ryzen X3D. Не отключаем парковку ядер и не форсируем минимальную частоту или EPP.'
        } else {
            if (-not $ours -or -not (Test-SchemeExists $ours)) { $ours = New-OurScheme @([string]$State.OldScheme, $active) ($BR.Tag + ' Адаптивная') 'Копия текущей схемы; минимум CPU от сети 5%' }
            $State.AdaptiveScheme = $ours
        }
        $State.NewScheme = $ours; Add-StateList 'OwnedSchemes' $ours; Save-State
        if ((Set-SchemeAc $ours @(,@($PwrSub.Cpu, $PwrSub.MinCpu, 5))) -gt 0) { throw 'Минимум CPU не поддерживается; схема не включена' }
        $r = Invoke-Native 'powercfg.exe' @('/setactive', $ours)
        if ($r.Code -ne 0 -or (Get-ActiveScheme) -ne $ours) { throw ('Схема не включена: ' + $r.Out) }
        Log OK 'Адаптивная схема: копия исходной схемы, минимум CPU от сети 5%; остальные параметры унаследованы'
        if ($A.GamePower) {
            $game=if ($x3d) {[string]$State.X3dGameScheme} else {[string]$State.AdaptiveGameScheme}
            $base=if ($x3d) {'381b4222-f694-41f0-9685-ff5bb260df2e'} else {'8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'}
            if (-not $game -or -not (Test-SchemeExists $game)) {
                $game=New-OurScheme @($base) ($BR.Tag+' Игра от сети') 'Отдельная схема только для игрового режима от сети'
            }
            if ($x3d) { $State.X3dGameScheme=$game } else { $State.AdaptiveGameScheme=$game }
            $State.GameScheme=$game;Add-StateList 'OwnedSchemes' $game;Save-State
            if ((Set-SchemeAc $game @(,@($PwrSub.Cpu,$PwrSub.MinCpu,5))) -gt 0) { throw 'Не удалось подготовить игровое питание; переключение не включено' }
            $State.GamePowerEnabled=$true;Save-State
            Log OK 'Игровое питание готово. Минимум CPU от сети 5%, после игры возврат к исходной схеме.'
        } else { Save-State;Log SKIP 'Отдельное игровое питание не выбрано; постоянная схема остаётся активной' }
        return
    }
    try {
        $State.GamePowerEnabled=$false
        $active = Get-ActiveScheme
        $ours = $null
        if ($State.LegacyScheme -and (Test-SchemeExists ([string]$State.LegacyScheme))) { $ours = [string]$State.LegacyScheme }
        elseif ($State.NewScheme -and $State.NewScheme -ne $State.AdaptiveScheme -and (Test-SchemeExists ([string]$State.NewScheme))) { $ours = [string]$State.NewScheme }
        if (-not $State.OldScheme -and $active -and $active -ne $ours) { $State.OldScheme = $active; Save-State }
        $S = $PwrSub
        $common = @(@($S.Cpu, $S.Cores, 100), @($S.Disk, $S.DiskIdle, 0), @($S.Pcie, $S.Aspm, 0))
        if ($Prof -eq 'Laptop') {
            # Из прежней схемы ноутбука: от сети минимум 5%, от батареи всё как было
            if (-not $ours) { $ours = New-OurScheme @([string]$State.OldScheme, $active) ($BR.Tag + ' BOOST Ноутбук') ($BR.Tag + ': быстрее от сети, на батарее как раньше') }
            $State.LegacyScheme = $ours; $State.NewScheme = $ours; Add-StateList 'OwnedSchemes' $ours; Save-State
            $bad = Set-SchemeAc $ours ($common + ,@($S.Cpu, $S.MinCpu, 5))
            $r = Invoke-Native 'powercfg.exe' @('/setactive', $ours)
            if ($r.Code -ne 0) { throw ('не включилась: ' + $r.Out) }
            Log OK ('Схема «' + $BR.Tag + ' BOOST Ноутбук»: из прежней схемы ноутбука, от сети ядра не паркуются и минимум процессора 5%, от батареи всё как было' + @{ $true = ''; $false = (' (' + $bad + ' настройки ноутбук не поддерживает)') }[$bad -eq 0])
            if ($A.MaxPerf) {
                $game = $null
                if ($State.GameScheme -and (Test-SchemeExists ([string]$State.GameScheme))) { $game = [string]$State.GameScheme }
                if (-not $game) { $game = New-OurScheme @($ours) ($BR.Tag + ' BOOST Игровая') ($BR.Tag + ': только в игровом режиме и только от сети') }
                $State.GameScheme = $game;$State.GamePowerEnabled=$true; Add-StateList 'OwnedSchemes' $game; Save-State
                $bad2 = Set-SchemeAc $game ($common + @(@($S.Cpu, $S.MinCpu, 100), @($S.Cpu, $S.Epp, 0)))
                [void](Invoke-Native 'powercfg.exe' @('/setactive', $ours))
                Log OK 'Игровая схема готова: включается только игровым режимом и только от сети, после игры обычная'
            } else { Log SKIP 'Игровая схема ноутбука: по ответу не нужна, игровой режим схему не меняет' }
        } else {
            $ultimate = ($Prof -eq 'Strong') -or [bool]$A.MaxPerf
            if (-not $ours) {
                if ($ultimate) { $ours = New-OurScheme @('e9a42b02-d5df-448d-aa00-03f14749eb61', '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c', $active) ($BR.Tag + ' BOOST') ($BR.Tag + ': максимальная производительность') }
                else { $ours = New-OurScheme @('8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c', $active) ($BR.Tag + ' BOOST') ($BR.Tag + ': высокая производительность') }
            }
            $State.LegacyScheme = $ours; $State.NewScheme = $ours; Add-StateList 'OwnedSchemes' $ours; Save-State
            $vals = $common + @(,@($S.Cpu, $S.MinCpu, 100)) + @(,@($S.Usb, $S.UsbSusp, 0))
            if ($ultimate) { $vals += ,@($S.Cpu, $S.Epp, 0) }
            $bad = Set-SchemeAc $ours $vals
            $r = Invoke-Native 'powercfg.exe' @('/setactive', $ours)
            if ($r.Code -ne 0) { throw ('не включилась: ' + $r.Out) }
            $what = 'ядра не паркуются, минимум процессора 100%'
            if ($ultimate) { $what = 'максимальная: ' + $what + ', EPP 0' }
            Log OK ('Схема «' + $BR.Tag + ' BOOST»: ' + $what + ', диск, PCIe и USB не засыпают' + @{ $true = ''; $false = (' (' + $bad + ' настройки этот ПК не поддерживает)') }[$bad -eq 0])
        }
    } catch { Log ERR ('Схема питания: ' + $_.Exception.Message) }

    if ($Prof -eq 'Laptop') { Log SKIP 'Гибернация: ноутбук, оставлена' }
    elseif (-not $Sys.IsSSD) { Log SKIP 'Гибернация: системный диск HDD, оставлена' }
    else {
        try {
            $hib = Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled'
            $on = ($hib -and [int]$hib.Value -eq 1) -or (Test-Path -LiteralPath ($env:SystemDrive + '\hiberfil.sys'))
            if (-not $on) { Log SKIP 'Гибернация уже выключена' }
            else {
                if ($null -eq $State.HiberWasOn) { $State.HiberWasOn = $true; Save-State }
                $r = Invoke-Native 'powercfg.exe' @('/hibernate', 'off')
                if ($r.Code -eq 0) { Log OK 'Гибернация выкл (освобождено место на SSD)' } else { Log ERR ('Гибернация: ' + $r.Out) }
            }
        } catch { Log ERR ('Гибернация: ' + $_.Exception.Message) }
    }
    if ($Prof -eq 'Laptop') { Log SKIP 'USB-устройства: ноутбук, экономию энергии не трогаю' }
    else {
        $n = Disable-DevicePowerOff @('USB\')
        if ($n -gt 0) { Log OK ('Мышь, клавиатура и USB-хабы не отключаются для экономии энергии (' + $n + ')') } else { Log SKIP 'USB: нет доступных устройств, которым требуется изменение' }
    }
}

function Invoke-Timer($Sys, $A) {
    Section 'Таймер'
    $useClock = $null
    $dyn = $null
    try { $useClock = Get-BcdValue 'useplatformclock'; $dyn = Get-BcdValue 'disabledynamictick' } catch { Log SKIP ('Загрузчик не прочитался: ' + $_.Exception.Message); return }
    $need = @()
    if ($useClock -and $useClock -notmatch '^(No|Нет)$') { $need += 'clock' }
    if ($A.Timer -and -not ($dyn -and $dyn -match '^(Yes|Да)$')) { $need += 'dyn' }
    if (-not $A.Timer) { Log SKIP ('Таймер ' + $BR.Short + ' (dynamic tick): не включаю по ответу') }
    elseif ($need -notcontains 'dyn') { Log SKIP ('Таймер ' + $BR.Short + ': dynamic tick уже выключен') }
    if ($need.Count -eq 0) { if (-not $useClock) { Log SKIP 'Принудительного HPET нет, таймер по умолчанию' }; return }
    if (-not (Suspend-BitLockerOnce)) { return }
    if ($need -contains 'clock') {
        Save-BcdChange 'useplatformclock' $useClock $null $true
        $r = Invoke-Native 'bcdedit.exe' @('/deletevalue', '{current}', 'useplatformclock')
        if ($r.Code -eq 0) { Log OK 'Принудительный HPET (useplatformclock) убран, таймер по умолчанию Windows' }
        else { Log ERR ('useplatformclock: ' + $r.Out) }
    }
    if ($need -contains 'dyn') {
        Save-BcdChange 'disabledynamictick' $dyn 'Yes' $true
        $r = Invoke-Native 'bcdedit.exe' @('/set', '{current}', 'disabledynamictick', 'yes')
        if ($r.Code -eq 0) { Log OK ('Таймер ' + $BR.Short + ': dynamic tick выкл (после перезагрузки)') }
        else { Log ERR ('disabledynamictick: ' + $r.Out) }
    }
}

function Invoke-VideoTweaks($Sys, [string]$Prof, $Fl, $A) {
    Section 'Видеокарта'
    Apply-Reg 'Игровой режим Windows вкл' @(
        'HKCU\Software\Microsoft\GameBar|AutoGameModeEnabled|DWord|1',
        'HKCU\Software\Microsoft\GameBar|AllowAutoGameMode|DWord|1'
    )
    if ($A.KeepCapture -is [bool] -and -not $A.KeepCapture) {
        Apply-Reg 'Фоновая запись Game Bar выкл' @(
            'HKCU\System\GameConfigStore|GameDVR_Enabled|DWord|0',
            'HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR|AppCaptureEnabled|DWord|0',
            'HKLM\SOFTWARE\Policies\Microsoft\Windows\GameDVR|AllowGameDVR|DWord|0'
        )
    }
    $hags=Get-HagsCapability $Sys
    if (-not $hags.Known) { Log SKIP 'HAGS: поддержку драйвера определить не удалось, настройка сохранена' }
    elseif (-not $hags.Supported) { Log SKIP 'HAGS: текущий GPU/драйвер не сообщает поддержку' }
    elseif ($hags.Enabled) { Log SKIP 'HAGS уже включён драйвером' }
    else { Apply-Reg 'Аппаратное планирование GPU (HAGS) вкл, после перезагрузки' @('HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers|HwSchMode|DWord|2') }
    # Оптимизация оконных игр: в значении лежат и другие настройки через «;», меняем только свою часть
    if (-not $Sys.IsWin11) { Log SKIP 'Оптимизация оконных игр: пропущено, только Win11' }
    else {
        try {
            $script:RegNote = 'оптимизация оконных игр'
            $dxKey = 'HKCU\Software\Microsoft\DirectX\UserGpuPreferences'
            $cur = Get-RegValue $dxKey 'DirectXUserGlobalSettings'
            $parts = @()
            if ($cur) { $parts = @(([string]$cur.Value).Split(';') | Where-Object { $_ -and $_ -notmatch '^\s*SwapEffectUpgradeEnable=' }) }
            $parts += 'SwapEffectUpgradeEnable=1'
            Set-Reg $dxKey 'DirectXUserGlobalSettings' 'String' (($parts -join ';') + ';')
            $script:RegNote = ''
            Log OK 'Оптимизация оконных игр включена; результат зависит от игры и режима'
        } catch { Log ERR ('Оптимизация оконных игр: ' + $_.Exception.Message) }
    }
    # Назначение GPU разрешено только списком из Select-GameProfiles.
    # MSI mode: только дискретная и только если сейчас выключен
    if ($Sys.Main -and [string]$Sys.Main.Pnp -match '^PCI\\') {
        $mk = 'HKLM\SYSTEM\CurrentControlSet\Enum\' + $Sys.Main.Pnp + '\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties'
        Set-DeviceMsiIfDeclared $mk ([bool]$A.MsiTweaks) 'MSI mode видеокарты'
    } else { Log SKIP 'MSI mode видеокарты: отдельной видеокарты на PCIe нет' }
}

function Save-NvidiaBackup([string]$Driver) {
    if (-not $Driver) { throw 'Версия драйвера неизвестна: профиль NVIDIA не применяется' }
    if ($State.NvDrs) {
        if ($State.NvDriver -ne $Driver -or -not (Test-NvidiaBackupFiles $DrsBackup)) { throw 'Версия драйвера изменилась или бэкап NVIDIA повреждён; профиль не применяется' }
        return
    }
    $stage = $DrsBackup + '.preparing-' + [guid]::NewGuid().ToString('N')
    try {
        [void][IO.Directory]::CreateDirectory($stage)
        $files = @(Get-ChildItem -LiteralPath $DrsDir -Filter '*.bin' -File -ErrorAction Stop)
        if ($files.Count -eq 0) { throw 'Файлы базы NVIDIA не найдены' }
        $manifest = @()
        foreach ($file in $files) {
            $dest = Join-Path $stage $file.Name
            Copy-Item -LiteralPath $file.FullName -Destination $dest -ErrorAction Stop
            $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256 -ErrorAction Stop).Hash
            if ((Get-FileHash -LiteralPath $dest -Algorithm SHA256 -ErrorAction Stop).Hash -ne $hash) { throw 'Копия базы NVIDIA не совпадает с исходной' }
            $manifest += @{Name=$file.Name;Hash=$hash}
        }
        Write-JsonAtomic (Join-Path $stage 'manifest.json') @{Schema=1;Driver=$Driver;Files=$manifest}
        if (-not (Test-NvidiaBackupFiles $stage)) { throw 'Проверка бэкапа NVIDIA не пройдена' }
        if (Test-Path -LiteralPath $DrsBackup) { [IO.Directory]::Move($DrsBackup, ($DrsBackup + '.incomplete-' + [guid]::NewGuid().ToString('N'))) }
        [IO.Directory]::Move($stage, $DrsBackup)
        $State.NvDrs=$true; $State.NvDriver=$Driver; Save-State
    } finally { if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue } }
}

function Invoke-Nvidia($Sys, $Fl, $A) {
    Section 'Профиль NVIDIA'
    if (-not $Sys.IsNvidia) { Log SKIP 'Видеокарта не NVIDIA, пропускаю'; return 'skip' }
    if (-not (Test-Path -LiteralPath $DrsDir)) { Log SKIP 'Драйвер NVIDIA не установлен: профиль пропущен'; return 'nodriver' }
    $src = Join-Path $NpiSrc 'nvidiaProfileInspector.exe'
    if (-not (Test-Path -LiteralPath $src)) { Log ERR 'Нет папки nvidia рядом с батником, профиль пропущен'; return 'err' }
    try {
        # Profile Inspector копируем в бэкап: им же пользуются самопроверка и повторный импорт
        [void](New-Item -ItemType Directory -Path $NvDir -Force)
        foreach ($f in @(Get-ChildItem -LiteralPath $NpiSrc -File | Where-Object { $_.Extension -ne '.nip' })) { Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $NvDir $f.Name) -Force }
        $npi = Join-Path $NvDir 'nvidiaProfileInspector.exe'
        $firstBackup = -not $State.NvDrs
        Save-NvidiaBackup ([string]$Sys.Main.DriverVer)
        if ($firstBackup) {
            $before = Export-NvCustom $npi
            if ($before) { Copy-Item -LiteralPath $before -Destination (Join-Path $P3Root 'nvidia-до.nip') -Force; Remove-Item -LiteralPath $before -Force -ErrorAction SilentlyContinue }
        }
        $set = @(Get-NvSettings ([bool]$Fl.Video) ([bool]$A.NvUltra))
        if ($A.FrameLimitOnly) { $set=@(,@('Frame Rate Limiter', 0x10835002, [int]$A.FrameLimit.Value)) }
        if (-not $A.FrameLimitOnly -and -not $A.ChangeQuality) { $set = @($set | Where-Object { $_[0] -match 'Power management|pre-rendered|Low Latency|Shader Cache' }) }
        $nip = Join-Path $NvDir ($BR.Tag + ' BOOST-apply.nip')
        Write-NvNip $nip $set
        $tracked=Merge-NvSettings (ConvertFrom-NvState $State.NvSet) $set
        $State.NvSet = @($tracked | ForEach-Object { '' + $_[1] + '|' + $_[2] + '|' + $_[0] })
        Save-State
        Write-NvNip (Join-Path $NvDir ($BR.Tag + ' BOOST.nip')) $tracked
        $res = Import-NvAndCheck $npi $nip $set
        if ($A.FrameLimitOnly) {
            if (-not $res.Checked -or $res.Bad.Count -gt 0) { Log ERR 'Лимит FPS NVIDIA записан, но подтвердить его в выгрузке не удалось';return 'err' }
            Log OK ('Общий лимит FPS NVIDIA проверен: '+$A.FrameLimit.Value);return 'ok'
        }
        if ($res.Bad.Count -eq 0 -and $res.Checked) { Log OK ('Профиль NVIDIA применён и проверен: ' + $set.Count + ' настроек (питание макс., низкая задержка ' + @{ $true = 'Ultra'; $false = 'Вкл' }[[bool]$A.NvUltra] + ', кэш шейдеров без лимита)') }
        elseif (-not $res.Checked) { Log ERR 'Не все параметры NVIDIA подтверждены выгрузкой. Проверь профиль в Панели NVIDIA.'; return 'err' }
        else { Log ERR ('Профиль NVIDIA: не встали ' + ($res.Bad -join ', ')) }
        return 'ok'
    } catch { Log ERR ('Профиль NVIDIA: ' + $_.Exception.Message); return 'err' }
}

function Invoke-NetTweaks($Sys, $A = $null) {
    Section 'Сеть'
    $nics = @(Get-PhysicalNics)
    $wired = @($nics | Where-Object { -not $_.Wifi })
    if (-not $wired.Count) { Log SKIP 'Проводных адаптеров не найдено. Сетевые параметры Windows сохранены.'; return }
    Apply-Reg 'Windows не ограничивает сеть, пока играет звук (NetworkThrottlingIndex)' @("$MM|NetworkThrottlingIndex|DWord|0xffffffff")
    Apply-Reg 'P2P-раздача обновлений другим ПК выкл' @('HKLM\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization|DODownloadMode|DWord|0')
    $nicKeys = @('*InterruptModeration', '*FlowControl', '*EEE', 'EEE', 'EEELinkAdvertisement', 'AdvancedEEE', 'EnableGreenEthernet', 'GreenEthernet', 'GigaLite', 'PowerSavingMode', 'ULPMode', '*SelectiveSuspend', 'EnablePowerManagement')
    foreach ($nic in $nics) { if ($nic.Wifi) { Log SKIP ($nic.Desc + ': параметры драйвера Wi-Fi не меняются') } }
    foreach ($nic in $wired) {
        $key = Get-NicClassKey $nic.Guid
        if (-not $key) { Log SKIP ($nic.Desc + ': настройки драйвера не нашлись'); continue }
        $changed = @()
        $script:RegNote = 'сетевая карта'
        foreach ($k in $nicKeys) {
            $v = Get-RegValue $key $k
            if ($null -eq $v -or [string]$v.Value -eq '0') { continue }
            try {
                Set-Reg $key $k 'String' '0'
                $read = Get-RegValue $key $k
                if ($read.Kind -ne 'String' -or [string]$read.Value -ne '0') { throw 'Изменение не подтвердилось.' }
                $changed += $k
            } catch {
                $script:RegNote = ''
                throw ($nic.Desc + ' — ' + $k + '. ' + $_.Exception.Message)
            }
        }
        $script:RegNote = ''
        if ($changed.Count -gt 0) { Log OK ($nic.Desc + ': выкл ' + ($changed -join ', ') + ' (после перезагрузки)') }
        else { Log SKIP ($nic.Desc + ': модерация прерываний и энергосбережение уже выключены или их нет у драйвера') }
        $g = '{' + $nic.Guid.Trim('{}') + '}'
        Apply-Reg ($nic.Desc + ': TcpAckFrequency и TCPNoDelay') @(
            ('HKLM\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\' + $g + '|TcpAckFrequency|DWord|1'),
            ('HKLM\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\' + $g + '|TCPNoDelay|DWord|1')
        )
        if ($nic.Pnp -match '^PCI\\') {
            $mk = 'HKLM\SYSTEM\CurrentControlSet\Enum\' + $nic.Pnp + '\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties'
            Set-DeviceMsiIfDeclared $mk ([bool]$A.MsiTweaks) 'MSI mode проводной сети'
        }
    }
    $pnps = @($wired | ForEach-Object { $_.Pnp } | Where-Object { $_ })
    if ($pnps.Count -gt 0) {
        $n = Disable-DevicePowerOff $pnps
        if ($n -gt 0) { Log OK ('Проводная сетевая: Windows не отключает её для экономии энергии (' + $n + ')') }
    }
}

function Invoke-BackgroundTweaks($Sys, $A, $Ctx) {
    Section 'Телеметрия, реклама, советы'
    Apply-Reg 'Политики диагностических данных и отзывов (уровень зависит от редакции Windows)' @(
        'HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection|AllowTelemetry|DWord|0',
        'HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection|DoNotShowFeedbackNotifications|DWord|1',
        'HKLM\SOFTWARE\Policies\Microsoft\Windows\AppCompat|AITEnable|DWord|0',
        'HKLM\SOFTWARE\Policies\Microsoft\Windows\System|PublishUserActivities|DWord|0',
        'HKLM\SOFTWARE\Policies\Microsoft\Windows\System|UploadUserActivities|DWord|0',
        'HKCU\Software\Microsoft\Siuf\Rules|NumberOfSIUFInPeriod|DWord|0',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Privacy|TailoredExperiencesWithDiagnosticDataEnabled|DWord|0'
    )
    Log INFO 'Полное отключение диагностических данных доступно не во всех редакциях; запись AllowTelemetry не является проверкой фактической отправки'
    Apply-Reg 'Реклама, рекламный ID, предложения и советы Windows выкл' @(
        'HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo|Enabled|DWord|0',
        'HKLM\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo|DisabledByGroupPolicy|DWord|1',
        "$CDM|SilentInstalledAppsEnabled|DWord|0",
        "$CDM|SystemPaneSuggestionsEnabled|DWord|0",
        "$CDM|SoftLandingEnabled|DWord|0",
        "$CDM|PreInstalledAppsEnabled|DWord|0",
        "$CDM|OemPreInstalledAppsEnabled|DWord|0",
        "$CDM|RotatingLockScreenOverlayEnabled|DWord|0",
        "$CDM|SubscribedContent-310093Enabled|DWord|0",
        "$CDM|SubscribedContent-338388Enabled|DWord|0",
        "$CDM|SubscribedContent-338389Enabled|DWord|0",
        "$CDM|SubscribedContent-338393Enabled|DWord|0",
        "$CDM|SubscribedContent-353694Enabled|DWord|0",
        "$CDM|SubscribedContent-353696Enabled|DWord|0",
        "$ADV|ShowSyncProviderNotifications|DWord|0",
        'HKCU\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement|ScoobeSystemSettingEnabled|DWord|0',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.Suggested|Enabled|DWord|0'
    )
    Apply-Reg 'Bing и веб-подсказки в поиске Пуска выкл' @(
        'HKCU\Software\Policies\Microsoft\Windows\Explorer|DisableSearchBoxSuggestions|DWord|1',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Search|BingSearchEnabled|DWord|0',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Search|CortanaConsent|DWord|0',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\SearchSettings|IsDynamicSearchBoxEnabled|DWord|0'
    )
    if ($Sys.IsWin11) {
        Apply-Reg 'Политики виджетов, прежнего Copilot, Recall и рекомендаций в Пуске' @(
            'HKLM\SOFTWARE\Policies\Microsoft\Dsh|AllowNewsAndInterests|DWord|0',
            'HKCU\Software\Policies\Microsoft\Windows\WindowsCopilot|TurnOffWindowsCopilot|DWord|1',
            'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot|TurnOffWindowsCopilot|DWord|1',
            "$ADV|ShowCopilotButton|DWord|0",
            'HKCU\Software\Policies\Microsoft\Windows\WindowsAI|DisableAIDataAnalysis|DWord|1',
            'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsAI|DisableAIDataAnalysis|DWord|1',
            "$ADV|Start_IrisRecommendations|DWord|0"
        )
        Log INFO 'Отдельное приложение Copilot этими старыми политиками не удаляется; его можно выбрать в разделе приложений'
    } else {
        Apply-Reg '«Новости и интересы» на панели задач выкл' @('HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds|EnableFeeds|DWord|0')
    }

}

function Invoke-StartupTweaks($Sys, $A, $Ctx) {
    Section 'Фон и автозагрузка'
    if ($A.RestrictBackground) {
    Apply-Reg 'Фоновые приложения выкл' @(
        'HKCU\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications|GlobalUserDisabled|DWord|1',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Search|BackgroundAppGlobalToggle|DWord|0'
    )
    Apply-Reg 'Edge не стартует заранее, фон Edge и Chrome ограничен' @(
        'HKLM\SOFTWARE\Policies\Microsoft\Edge|StartupBoostEnabled|DWord|0',
        'HKLM\SOFTWARE\Policies\Microsoft\Edge|BackgroundModeEnabled|DWord|0',
        'HKLM\SOFTWARE\Policies\Google\Chrome|BackgroundModeEnabled|DWord|0'
    )
    } else { Log SKIP 'Фон приложений, Edge и Chrome сохранён. Меняется только выбранная автозагрузка.' }
    $keepOd = [bool]$Ctx.OneDrive.Block
    $auto = @($A.Startup | Where-Object { $_ })
    if ($auto.Count -eq 0) { Log SKIP 'Нет выбранных записей автозагрузки' }
    foreach ($it in $auto) {
        if ($keepOd -and ($it.Name + ' ' + $it.Command) -match 'OneDrive') { continue }
        try { Disable-StartupItem $it; Log OK ('Автозапуск выкл: ' + $it.Title) } catch { Log ERR ('Автозапуск ' + $it.Title + ': ' + $_.Exception.Message) }
    }
    if ($keepOd) { Log SKIP ('OneDrive: автозапуск оставлен. ' + $Ctx.OneDrive.Block) }

}

function Invoke-TaskTweaks($Sys, $A, $Ctx) {
    Section 'Задачи телеметрии в планировщике'
    $tasks = @(
        '\Microsoft\Windows\Application Experience\|Microsoft Compatibility Appraiser',
        '\Microsoft\Windows\Application Experience\|ProgramDataUpdater',
        '\Microsoft\Windows\Application Experience\|MareBackup',
        '\Microsoft\Windows\Application Experience\|StartupAppTask',
        '\Microsoft\Windows\Application Experience\|PcaPatchDbTask',
        '\Microsoft\Windows\Customer Experience Improvement Program\|Consolidator',
        '\Microsoft\Windows\Customer Experience Improvement Program\|UsbCeip',
        '\Microsoft\Windows\Customer Experience Improvement Program\|KernelCeipTask',
        '\Microsoft\Windows\Autochk\|Proxy',
        '\Microsoft\Windows\DiskDiagnostic\|Microsoft-Windows-DiskDiagnosticDataCollector',
        '\Microsoft\Windows\Feedback\Siuf\|DmClient',
        '\Microsoft\Windows\Feedback\Siuf\|DmClientOnScenarioDownload',
        '\Microsoft\Windows\Windows Error Reporting\|QueueReporting',
        '\Microsoft\Windows\Maps\|MapsUpdateTask',
        '\Microsoft\Windows\Maps\|MapsToastTask',
        '\Microsoft\Windows\CloudExperienceHost\|CreateObjectTask',
        '\Microsoft\Windows\Power Efficiency Diagnostics\|AnalyzeSystem',
        '\Microsoft\Windows\NetTrace\|GatherNetworkInfo',
        '\Microsoft\Windows\Device Information\|Device',
        '\Microsoft\Windows\Device Information\|Device User',
        '\Microsoft\Windows\PI\|Sqm-Tasks',
        '\Microsoft\Office\|OfficeTelemetryAgentLogOn2016',
        '\Microsoft\Office\|OfficeTelemetryAgentFallBack2016',
        '\Microsoft\Office\|OfficeTelemetryAgentLogOn',
        '\Microsoft\Office\|OfficeTelemetryAgentFallBack'
    )
    $off = 0; $skip = 0
    foreach ($t in $tasks) {
        $p = $t.Split('|')
        try { $task = Get-ScheduledTask -TaskPath $p[0] -TaskName $p[1] -ErrorAction Stop }
        catch {
            if ($_.CategoryInfo.Category -eq 'ObjectNotFound') { $skip++; continue }
            throw ('Не удалось проверить задачу ' + $t + '. ' + $_.Exception.Message)
        }
        if (-not $task -or [string]$task.State -eq 'Disabled') { $skip++; continue }
        if ([string]$task.State -notin @('Ready','Queued','Running')) { throw ('Неизвестное состояние задачи ' + $t) }
        Add-StateList 'Tasks' $t
        try {
            [void](Disable-ScheduledTask -TaskPath $p[0] -TaskName $p[1] -ErrorAction Stop)
            $check = Get-ScheduledTask -TaskPath $p[0] -TaskName $p[1] -ErrorAction Stop
            if ([string]$check.State -ne 'Disabled') { throw 'Отключение не подтвердилось.' }
            $off++
        } catch { throw ('Задача ' + $t + '. ' + $_.Exception.Message) }
    }
    if ($off -gt 0) { Log OK ('Задачи телеметрии выкл: ' + $off + ' (остальных нет в системе или уже выключены: ' + $skip + ')') } else { Log SKIP 'Задачи телеметрии: уже выключены или их нет' }

}

function Invoke-ServiceTweaks($Sys, $A, $Ctx) {
    Section 'Службы'
    Disable-Svc @('DiagTrack', 'dmwappushservice', 'WerSvc', 'MapsBroker', 'Fax', 'RemoteRegistry', 'RetailDemo', 'WMPNetworkSvc', 'diagnosticshub.standardcollector.service', 'TrkWks')
    $keep = @($A.Svc)
    if ($keep -contains 1) { Log SKIP 'Печать: оставлена' } else { Disable-Svc @('Spooler') }
    if ($keep -contains 2) { Log SKIP 'Bluetooth: оставлен' } else { Disable-Svc @('bthserv', 'BTAGService', 'BthAvctpSvc') }
    if ($keep -contains 3) { Log SKIP 'Xbox: оставлен' } else { Disable-Svc @('XblAuthManager', 'XblGameSave', 'XboxNetApiSvc', 'XboxGipSvc') }
    if ($keep -contains 4) { Log SKIP 'Удалённый рабочий стол: оставлен' } else { Disable-Svc @('TermService', 'UmRdpService', 'SessionEnv') }
    if ($keep -contains 5) { Log SKIP 'Биометрия: оставлена' } else { Disable-Svc @('WbioSrvc') }
    if ($keep -contains 6) { Log SKIP 'Геолокация: оставлена' } else { Disable-Svc @('lfsvc') }
    if ($keep -contains 7) { Log SKIP 'Поиск по файлам: оставлен' } else { Disable-Svc @('WSearch') }
    $domain = $false
    try { $domain = [bool](Get-CimInstance Win32_ComputerSystem).PartOfDomain } catch {}
    if ($keep -contains 8 -or $domain) { Log SKIP 'Смарт-карты: оставлены' } else { Disable-Svc @('SCardSvr', 'ScDeviceEnum', 'SCPolicySvc') }
    if ($A.UsesVbs) { Log SKIP 'Hyper-V: службы оставлены (Valorant, FACEIT или виртуализация)' }
    else { Disable-Svc @('HvHost', 'vmickvpexchange', 'vmicguestinterface', 'vmicshutdown', 'vmicheartbeat', 'vmicvmsession', 'vmicrdv', 'vmictimesync', 'vmicvss') }
    # SysMain: на SSD выкл, на HDD и при 8 ГБ и меньше нужен (на нём держится сжатие памяти)
    if (-not $Sys.IsSSD) { Log SKIP 'SysMain: системный диск HDD, оставлен' }
    elseif ($Sys.RamGB -le 8) { Log SKIP 'SysMain: памяти 8 ГБ и меньше, оставлен ради сжатия памяти' }
    elseif ($A.DisableSysMain) { Disable-Svc @('SysMain') }
    else { Log SKIP 'SysMain оставлен: тип накопителя сам по себе не требует отключения' }

}

function Invoke-DefenderTweaks($Sys, $A, $Ctx) {
    Section 'Defender и обновления'
    try { $mp = Get-MpPreference -ErrorAction Stop }
    catch {
        if (@($A.DefExcl | Where-Object { $_ }).Count) { Log ERR ('Defender недоступен. Исключения не добавлены. ' + $_.Exception.Message); return }
        Log SKIP ('Defender недоступен. ' + $_.Exception.Message)
        $mp = $null
    }
    if ($mp) {
        if ($null -eq $State.DefenderOld) {
            $State.DefenderOld = @{ ScanAvgCPULoadFactor = [int]$mp.ScanAvgCPULoadFactor; EnableLowCpuPriority = [bool]$mp.EnableLowCpuPriority }
            Save-State
        }
        try {
            Set-MpPreference -ScanAvgCPULoadFactor 25 -EnableLowCpuPriority $true -ErrorAction Stop
            $mp2 = Get-MpPreference -ErrorAction Stop
            if ([int]$mp2.ScanAvgCPULoadFactor -eq 25 -and $mp2.EnableLowCpuPriority) {
                $State.DefenderSet = $true
                Save-State
                Log OK 'Defender: целевая средняя нагрузка плановой проверки 25%. Фактическая нагрузка может быть выше.'
            } else { Log SKIP 'Defender не подтвердил изменение нагрузки проверки.' }
        } catch { Log ERR ('Не удалось подтвердить или сохранить настройки Defender. ' + $_.Exception.Message); return }
    }
    if (@($A.DefExcl | Where-Object { $_ }).Count -gt 0) {
        if ($State.PendingDefExcl) { throw 'Есть незавершённое изменение исключений Defender. Сначала выполни откат.' }
        foreach ($d in $A.DefExcl) {
            try {
                if (@((Get-MpPreference -ErrorAction Stop).ExclusionPath) -contains $d) { continue }
                # Only absent paths enter the journal. Undo also sees interrupted attempts.
                $State.PendingDefExcl = $d
                try { Save-State } catch { $State.Remove('PendingDefExcl'); throw }
                Add-MpPreference -ExclusionPath $d -ErrorAction Stop
                if (@((Get-MpPreference -ErrorAction Stop).ExclusionPath) -notcontains $d) {
                    $State.Remove('PendingDefExcl')
                    Save-State
                    throw 'Папка не появилась в списке исключений.'
                }
                if (@($State.DefExcl) -notcontains $d) { $State.DefExcl = @($State.DefExcl | Where-Object { $_ }) + $d }
                $State.Remove('PendingDefExcl')
                Save-State
                Log OK ('Подтверждено исключение Defender для папки ' + $d)
            } catch { Log ERR ('Исключение Defender для ' + $d + ' не подтверждено. ' + $_.Exception.Message); return }
        }
    } else { Log SKIP 'Исключения Defender: не добавлял' }
    $au=Get-RegValue 'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' 'AUOptions'
    if ($au -and [int]$au.Value -eq 4) {
        Apply-Reg 'Политика перезагрузки для уже настроенных плановых обновлений (AUOptions=4)' @(
            'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU|NoAutoRebootWithLoggedOnUsers|DWord|1'
        )
    } else { Log INFO 'Перезагрузки обновлений: сохраняются активные часы Windows; отдельный запрет без AUOptions=4 не обещается' }
}

function Invoke-Apps($Sys, $A, $Ctx) {
    Section 'Приложения'
    $scopeAll = ($A.AppScope -eq 'AllUsers')
    $all = @($A.Junk)
    if ($A.Light -and $Sys.IsWin11) {
        $np = @(Get-AppPackages 'Microsoft.WindowsNotepad' $scopeAll)
        if ($np.Count -gt 0) {
            if (Test-Path -LiteralPath (Join-Path $env:SystemRoot 'System32\notepad.exe')) { $all += [pscustomobject]@{ Name = 'Microsoft.WindowsNotepad'; Title = 'Блокнот (новый)'; Packages = $np; AllUsers = $scopeAll } }
            else { Log SKIP 'Новый Блокнот оставлен: старого notepad.exe в System32 нет' }
        }
    }
    if ($all.Count -eq 0) { Log SKIP 'Удалять нечего (так решили или уже удалено)' }
    else {
        Write-Host '   Удаляю приложения, это может занять пару минут...' -ForegroundColor DarkGray
        foreach ($app in $all) {
            if (Remove-JunkApp $app) { Log OK ('Удалено: ' + $app.Title) } else { Log SKIP ($app.Title + ': Windows не дала удалить') }
        }
    }
    if ($A.Light) {
        if (Enable-ClassicWmp) {
            Log OK 'Windows Media Player (классический) включён'
            $players = @()
            foreach ($s in @('Microsoft.ZuneMusic|Медиаплеер (новый)', 'Microsoft.ZuneVideo|Кино и ТВ')) {
                $p = $s.Split('|')
                $pk = @(Get-AppPackages $p[0] $scopeAll)
                if ($pk.Count -gt 0) { $players += [pscustomobject]@{ Name = $p[0]; Title = $p[1]; Packages = $pk; AllUsers = $scopeAll } }
            }
            foreach ($app in $players) { if (Remove-JunkApp $app) { Log OK ('Удалено: ' + $app.Title) } }
        } else { Log SKIP 'Классический Windows Media Player не включился (редакция N без медиапакета?), новый плеер оставлен' }
        $fa = 'HKLM\SOFTWARE\Microsoft\Windows Photo Viewer\Capabilities\FileAssociations'
        Apply-Reg 'Старый просмотр фотографий доступен для JPG, PNG, BMP, GIF' @(@('.jpg', '.jpeg', '.jpe', '.jfif', '.png', '.bmp', '.dib', '.gif', '.ico', '.wdp', '.jxr') | ForEach-Object { $fa + '|' + $_ + '|String|PhotoViewer.FileAssoc.Tiff' })
    } else { Log SKIP 'Лёгкие замены: не нужны по ответу' }
    if ($A.Menu) {
        try {
            $clsid = 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
            if (Test-Path -LiteralPath ($clsid + '\InprocServer32')) { Log SKIP 'Старое меню правой кнопки уже включено' }
            else {
                $State.ClassicMenu = $true; Save-State
                [void](New-Item -Path ($clsid + '\InprocServer32') -Force)
                Set-ItemProperty -LiteralPath ($clsid + '\InprocServer32') -Name '(default)' -Value ''
                Log OK 'Старое меню правой кнопки вкл (после перезагрузки)'
            }
        } catch { Log ERR ('Меню правой кнопки: ' + $_.Exception.Message) }
    }
    if ($A.OneDrive) {
        $live = Get-OneDriveInfo
        if ($live.Block) { Log ERR ('Удаление OneDrive остановлено: ' + $live.Block); return }
        try { Get-Process -Name 'OneDrive' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue } catch {}
        $done = $false
        foreach ($exe in $live.Setups) {
            $odArgs = @('/uninstall')
            if ($exe -match 'Program Files') { $odArgs += '/allusers' }
            try {
                $pr = Start-Process -FilePath $exe -ArgumentList $odArgs -PassThru -WindowStyle Hidden -ErrorAction Stop
                try {
                    if (-not $pr.WaitForExit(180000)) { throw 'Время ожидания удаления OneDrive истекло.' }
                    if ($pr.ExitCode -ne 0) { throw ('Код удаления OneDrive: ' + $pr.ExitCode) }
                } finally { $pr.Dispose() }
                if (-not (Get-OneDriveInfo).Installed) { $done = $true; break }
            } catch { Log ERR $_.Exception.Message; return }
        }
        if ($done) { $State.OneDriveRemoved = $true; Save-State; Log OK 'OneDrive удалён (файлы на ПК остались в папке OneDrive)' }
        else { Log ERR 'OneDrive не удалился. Руками: Параметры > Приложения > Microsoft OneDrive > Удалить' }
    } else { Log SKIP ('OneDrive: ' + @{ $true = $A.OneDriveNote; $false = 'оставлен' }[[bool]$A.OneDriveNote]) }
}

function Invoke-MouseMonitor($Sys, $A) {
    Section 'Мышь и монитор'
    if ($A.NoAccel) {
        try {
            Apply-Reg 'Акселерация мыши выкл («Повышенная точность установки указателя»)' @(
                'HKCU\Control Panel\Mouse|MouseSpeed|String|0',
                'HKCU\Control Panel\Mouse|MouseThreshold1|String|0',
                'HKCU\Control Panel\Mouse|MouseThreshold2|String|0'
            )
            if (-not ('P3Mouse' -as [type])) { Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public static class P3Mouse { [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint a, uint b, int[] c, uint d); }' }
            [void][P3Mouse]::SystemParametersInfo(4, 0, [int[]]@(0, 0, 0), 2)
        } catch { Log ERR ('Акселерация мыши: ' + $_.Exception.Message) }
    } else { Log SKIP 'Акселерация мыши: оставлена как есть' }
    if ($A.Monitor) {
        $rr = $Sys.Refresh
        try {
            $live = Get-RefreshRate
            if (-not $rr.DisplayId -or $rr.DisplayId -ne $live.DisplayId -or $rr.W -ne $live.W -or $rr.H -ne $live.H -or
                $rr.Current -ne $live.Current -or $rr.Max -ne $live.Max) { throw 'Монитор или его режим изменился после подтверждения.' }
            $original = $rr.Current
            if ($State.Monitor) {
                if ($State.Monitor.DisplayId -ne $rr.DisplayId -or $State.Monitor.W -ne $rr.W -or $State.Monitor.H -ne $rr.H) {
                    throw 'Исходная копия относится к другому монитору или разрешению.'
                }
                $original = $State.Monitor.Old
            }
            $previous = $State.Monitor
            $State.Monitor = @{ DisplayId=$rr.DisplayId; Old=$original; New=$rr.Max; W=$rr.W; H=$rr.H }
            try { Save-State }
            catch {
                if ($previous) { $State.Monitor = $previous } else { $State.Remove('Monitor') }
                throw
            }
            if (Set-RefreshRate $rr.Max) {
                $now = Get-RefreshRate
                if ($now -and $now.DisplayId -eq $rr.DisplayId -and $now.Current -eq $rr.Max) { Log OK ('Частота монитора: ' + $rr.Current + ' > ' + $rr.Max + ' Гц') }
                else { Log ERR ('Частота монитора: Windows приняла, но сейчас ' + $now.Current + ' Гц') }
            } else { Log ERR ('Частота монитора: Windows не дала поставить ' + $rr.Max + ' Гц (кабель или драйвер)') }
        } catch { Log ERR ('Частота монитора: ' + $_.Exception.Message) }
    }
}

function Invoke-Programs($Sys, $A) {
    Section 'Программы'
    $want = @($Programs | Where-Object { @($A.Progs) -contains $_.N })
    if ($want.Count -eq 0) { Log SKIP 'Программы не выбраны'; return @() }
    [void](New-Item -ItemType Directory -Path $ProgDir -Force)
    $note = @('Установщики от ' + $BR.Title + '.')
    if (-not $BR.Client) { $note = @('Установщики от ' + $BR.Pack + '.') }
    [IO.File]::WriteAllText((Join-Path $ProgDir 'ПРОЧИТАЙ.txt'), (($note + '') -join "`r`n"), $Utf8Bom)
    $wg = Get-Winget
    if (-not $wg) { Log INFO 'winget не найден: качаю прямо с сайтов программ' }
    $done = @()
    foreach ($p in $want) {
        Write-Host ('   Ставлю ' + $p.Title + '...') -ForegroundColor DarkGray
        try {
            $how = Install-Program $p $wg
            Log OK ($p.Title + ': ' + $how)
            $done += $p.Title
            Add-StateList 'Programs' $p.Title
        } catch { Log ERR ($p.Title + ': ' + $_.Exception.Message + ' (остальное идёт дальше)') }
    }
    if ($done -contains 'Process Lasso') {
        $n = Stop-Lasso
        Log OK ('Process Lasso. Остановлено процессов и служб, отключено записей автозапуска и задач: ' + $n)
    }
    return $done
}

function Get-CleanupRoots {
    # Never infer the contents of a directory from its name or from TEMP alone.
    $local = [Environment]::GetFolderPath('LocalApplicationData')
    if ($local -and $env:TEMP) {
        try {
            $expected = [IO.Path]::Combine($local, 'Temp')
            if ([IO.Path]::GetFullPath($env:TEMP).TrimEnd('\') -ieq $expected) { $expected }
            else { Write-Host '  Нестандартная папка TEMP пропущена.' -ForegroundColor Yellow }
        } catch { Write-Host '  Путь TEMP не распознан. Папка пропущена.' -ForegroundColor Yellow }
    }
    $windows = [Environment]::GetFolderPath('Windows')
    if ($windows) {
        [IO.Path]::Combine($windows, 'Temp')
        # Never clear the update cache while its owners are running or inaccessible.
        try {
            $services = @(Get-Service -Name 'wuauserv','BITS','DoSvc' -ErrorAction Stop)
            if ($services.Count -eq 3 -and @($services | Where-Object { $_.Status -ne 'Stopped' }).Count -eq 0) {
                [IO.Path]::Combine($windows, 'SoftwareDistribution', 'Download')
            }
        } catch {}
    }
}

function Test-CleanupDirectory([string]$Path) {
    try {
        if ($Path -notmatch '^[A-Za-z]:\\[^\\]' -or [IO.Path]::GetFullPath($Path) -ine $Path) { return $false }
        $dir = [IO.DirectoryInfo]::new($Path)
        if ([IO.DriveInfo]::new($dir.Root.FullName).DriveType -ne [IO.DriveType]::Fixed) { return $false }
        while ($dir) {
            if (-not $dir.Exists -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)) { return $false }
            $dir = $dir.Parent
        }
        return $true
    } catch { return $false }
}

function Get-CleanupPreview {
    $cutoff = [datetime]::UtcNow.AddDays(-7)
    foreach ($root in @(Get-CleanupRoots | Select-Object -Unique)) {
        if (-not (Test-CleanupDirectory $root)) { continue }
        $pending = New-Object 'Collections.Generic.Stack[string]'
        $pending.Push($root)
        $files = New-Object Collections.ArrayList
        [long]$bytes = 0
        while ($pending.Count) {
            $dir = $pending.Pop()
            if (-not (Test-CleanupDirectory $dir)) { continue }
            foreach ($item in @(Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue)) {
                if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
                if ($item.PSIsContainer) {
                    if ($env:P3_SELF -and $env:P3_SELF.StartsWith(($item.FullName+'\'), [StringComparison]::OrdinalIgnoreCase)) { continue }
                    $pending.Push($item.FullName)
                    continue
                }
                if ($item.FullName -ieq $env:P3_SELF -or $item.LastWriteTimeUtc -ge $cutoff -or $item.CreationTimeUtc -ge $cutoff) { continue }
                [void]$files.Add([pscustomobject]@{ Path=$item.FullName; Bytes=$item.Length; Created=$item.CreationTimeUtc; Modified=$item.LastWriteTimeUtc })
                $bytes += $item.Length
            }
        }
        [pscustomobject]@{ Root=$root; Files=$files; Bytes=$bytes; Cutoff=$cutoff }
    }
}

function Confirm-Cleanup($Preview) {
    Write-Host '  Удаление необратимо. Учитываются обычные файлы, созданные и изменённые более 7 суток назад.' -ForegroundColor Yellow
    foreach ($group in $Preview) {
        Write-Host ('  ' + $group.Root + ' — файлов ' + $group.Files.Count + ', ' + [math]::Round($group.Bytes/1MB, 2) + ' МБ')
    }
    Write-Host '  Остальные каталоги и файлы останутся на месте. Для просмотра списка введи СПИСОК.'
    Write-Host '  Чтобы разрешить удаление, введи ОЧИСТИТЬ. Любой другой ответ отменит настройку.'
    $answer = Read-Line
    if ($answer -ceq 'СПИСОК') {
        foreach ($group in $Preview) {
            foreach ($file in $group.Files) {
                Write-Host ('    ' + $file.Path + ' — ' + $file.Bytes + ' байт, изменён ' + $file.Modified.ToLocalTime().ToString('dd.MM.yyyy HH:mm'))
            }
        }
        Write-Host '  Для подтверждения введи ОЧИСТИТЬ. Любой другой ответ отменит настройку.'
        $answer = Read-Line
    }
    return ($answer -ceq 'ОЧИСТИТЬ')
}

function Invoke-Cleanup($Preview) {
    Section 'Чистка временных файлов'
    $allowed = @(Get-CleanupRoots)
    [long]$freed = 0
    $deleted = 0; $changed = 0; $unavailable = 0
    foreach ($group in $Preview) {
        if ($allowed -notcontains $group.Root -or -not (Test-CleanupDirectory $group.Root)) { $unavailable += $group.Files.Count; continue }
        foreach ($file in $group.Files) {
            try {
                $path = [IO.Path]::GetFullPath($file.Path)
                if (-not $path.StartsWith(($group.Root+'\'), [StringComparison]::OrdinalIgnoreCase) -or $path -ieq $env:P3_SELF -or
                    -not (Test-CleanupDirectory ([IO.Path]::GetDirectoryName($path)))) { $unavailable++; continue }
                $now = Get-Item -LiteralPath $path -Force -ErrorAction Stop
                if ($now.PSIsContainer -or ($now.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
                    $now.Length -ne $file.Bytes -or $now.LastWriteTimeUtc -ne $file.Modified -or $now.CreationTimeUtc -ne $file.Created -or
                    $now.LastWriteTimeUtc -ge $group.Cutoff -or $now.CreationTimeUtc -ge $group.Cutoff) { $changed++; continue }
                Remove-Item -LiteralPath $path -ErrorAction Stop
                $freed += $file.Bytes; $deleted++
            } catch { $unavailable++ }
        }
    }
    $summary = 'Удалено файлов ' + $deleted + ' (' + [math]::Round($freed / 1MB, 2) + ' МБ). Изменились после просмотра ' + $changed + '. Недоступны или заняты ' + $unavailable + '. Удаление не откатывается.'
    if ($unavailable -and $deleted) { Log INFO $summary }
    elseif ($deleted) { Log OK $summary }
    else { Log SKIP $summary }
}

function Get-Hints($Sys, [string]$Prof) {
    $h = @()
    Section 'Проверки и подсказки'
    if ($Prof -ne 'Laptop' -and $Sys.RamMHz -gt 0) {
        $limit = 2666
        if ($Sys.RamType -eq 'DDR5') { $limit = 4800 }
        if ($Sys.RamType -eq 'DDR3') { $limit = 1600 }
        $slow = ($Sys.RamType -ne '' -and $Sys.RamMHz -le $limit) -or ($Sys.RamRated -gt 0 -and $Sys.RamMHz -lt $Sys.RamRated - 100)
        if ($slow) {
            Log INFO ('Память работает на ' + $Sys.RamMHz + ' МГц: проверь характеристики модулей и настройки памяти; причина по одной частоте неизвестна')
            $h += ('Память на ' + $Sys.RamMHz + ' МГц: сверь режим с характеристиками модулей; изменение XMP/EXPO требует отдельной проверки стабильности' + $BR.Plus + '.')
        } else { Log OK ('Память: ' + (($Sys.RamType + ' ' + $Sys.RamMHz + ' МГц').Trim()) + ', всё в порядке') }
    }
    try {
        $rr = Get-RefreshRate
        if ($rr -and $rr.Max - $rr.Current -ge 5) { Log INFO ('Монитор на ' + $rr.Current + ' Гц, а умеет ' + $rr.Max + ' Гц'); $h += ('Монитор на ' + $rr.Current + ' Гц: Параметры > Система > Дисплей > Расширенные параметры дисплея > ' + $rr.Max + ' Гц.') }
        elseif ($rr -and $rr.Max -le 60 -and -not $Sys.IsLaptop) { Log INFO 'Монитор отдаёт только 60 Гц'; $h += 'Монитор отдаёт только 60 Гц. Если он на 144+ Гц: кабель DisplayPort (или HDMI 2.0+) и в видеокарту, а не в материнку.' }
        elseif ($rr) { Log OK ('Монитор: ' + $rr.Current + ' Гц, это максимум для ' + $rr.Res) }
    } catch {}
    $sb = $null
    try { $sb = Confirm-SecureBootUEFI -ErrorAction Stop } catch {}
    if ($sb -eq $true) { Log OK 'Secure Boot вкл (нужен Valorant, FACEIT, CoD, Battlefield 6)' }
    elseif ($sb -eq $false) { Log INFO 'Secure Boot выкл'; $h += 'Secure Boot выкл: нужен только для Valorant, FACEIT, CoD и Battlefield 6. Включается в BIOS > Boot/Security > Secure Boot.' }
    else { Log INFO 'Secure Boot недоступен (BIOS в режиме Legacy/CSM)'; $h += 'BIOS в режиме Legacy/CSM: Secure Boot не включить без перевода диска в GPT. Только если клиент сам этого хочет.' }
    $tpmOk = $false
    try {
        $tpm = Get-CimInstance -Namespace 'root/cimv2/Security/MicrosoftTpm' -ClassName Win32_Tpm -ErrorAction Stop | Select-Object -First 1
        if ($tpm -and ([string]$tpm.SpecVersion).StartsWith('2.0') -and $tpm.IsEnabled_InitialValue) { $tpmOk = $true }
    } catch {}
    if ($tpmOk) { Log OK 'TPM 2.0 вкл' } else { Log INFO 'TPM 2.0 не найден или выключен'; $h += 'TPM 2.0 выкл: нужен для Valorant и FACEIT на Windows 11. BIOS > fTPM (AMD) или PTT (Intel).' }
    $vgk = Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Services\vgk' 'Start'
    if ($vgk -and [int]$vgk.Value -eq 4) { Log INFO 'Vanguard выключен в службах: Valorant не запустится'; $h += 'Vanguard выключен: удалить Riot Vanguard и запустить Valorant, он поставит заново.' }
    if ($Sys.Main -and $Sys.Main.DriverDate) {
        $days = [int]((Get-Date) - $Sys.Main.DriverDate).TotalDays
        if ($days -gt 120) { Log INFO ('Драйвер видеокарты от ' + $Sys.Main.DriverDate.ToString('dd.MM.yyyy') + ' (' + $days + ' дн.)'); $h += 'Драйвер видеокарты старый: обнови через приложение NVIDIA или AMD Adrenalin (батник драйверы не ставит).' }
        else { Log OK ('Драйвер видеокарты свежий, от ' + $Sys.Main.DriverDate.ToString('dd.MM.yyyy')) }
    }
    try {
        $kinds = @{}
        $onHdd = @()
        foreach ($g in @(Get-GameFolders)) {
            if ($g.Path -notmatch '^([A-Za-z]):') { continue }
            $l = $Matches[1].ToUpper()
            if (-not $kinds.ContainsKey($l)) { $kinds[$l] = Get-DriveKind $l }
            if ($kinds[$l] -eq 'HDD') { $onHdd += ($g.Title + ' (' + $l + ':)') }
        }
        if ($onHdd.Count -gt 0) {
            $games = (@($onHdd | Select-Object -Unique | Select-Object -First 6) -join ', ')
            Log INFO ('Игры на HDD: ' + $games)
            $h += ('Игры на HDD (' + $games + '): дольше грузятся и подлагивают. Если есть место, перенести на SSD.')
        } elseif ($kinds.Count -gt 0) { Log OK 'Игр на HDD нет' }
    } catch {}
    $h += 'Надпись «Некоторыми параметрами управляет ваша организация» может появиться из-за локальных политик BOOST; сама надпись не определяет источник управления.'
    return $h
}

# PLAYSIN BOOST 3.0 · playsin333
# ---------------------------------------------------------------------
#  NVIDIA: выгрузка изменённых профилей и сверка базового профиля с нашим
#  набором. Нужна основному батнику и самопроверке
# ---------------------------------------------------------------------
$NvCode = @'
function Write-NvNip([string]$Path, $Set) {
    $xml = @('<?xml version="1.0" encoding="utf-16"?>', '<ArrayOfProfile>', '  <Profile>', '    <ProfileName>Base Profile</ProfileName>', '    <Executeables />', '    <Settings>')
    foreach ($s in $Set) {
        $xml += @('      <ProfileSetting>', ('        <SettingNameInfo>' + [Security.SecurityElement]::Escape([string]$s[0]) + '</SettingNameInfo>'), ('        <SettingID>' + [uint32]$s[1] + '</SettingID>'), ('        <SettingValue>' + [uint32]$s[2] + '</SettingValue>'), '        <ValueType>Dword</ValueType>', '      </ProfileSetting>')
    }
    $xml += @('    </Settings>', '  </Profile>', '</ArrayOfProfile>')
    [IO.File]::WriteAllText($Path, ($xml -join "`r`n"), [Text.Encoding]::Unicode)
}

function Export-NvCustom([string]$Npi) {
    $dir = Split-Path -Parent $Npi
    foreach ($e in @(Get-ChildItem -LiteralPath $dir -Filter 'CustomProfiles_*.nip' -ErrorAction SilentlyContinue)) { Remove-Item -LiteralPath $e.FullName -Force -ErrorAction SilentlyContinue }
    try {
        $pr = Start-Process -FilePath $Npi -ArgumentList '-exportCustomized' -WorkingDirectory $dir -PassThru -WindowStyle Hidden
        if (-not $pr.WaitForExit(60000)) { try { $pr.Kill() } catch {}; return $null }
    } catch { return $null }
    $e = @(Get-ChildItem -LiteralPath $dir -Filter 'CustomProfiles_*.nip' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
    if ($e.Count -gt 0) { return $e[0].FullName }
    return $null
}

function Get-NvBase([string]$Path) {
    $map = @{}
    $x = New-Object System.Xml.XmlDocument
    $x.Load($Path)
    if (-not $x.DocumentElement -or $x.DocumentElement.Name -ne 'ArrayOfProfile') {throw 'Неизвестный формат выгрузки NVIDIA'}
    foreach ($p in @($x.SelectNodes('//Profile'))) {
        if ([string]$p.ProfileName -ne 'Base Profile') { continue }
        foreach ($s in @($p.SelectNodes('Settings/ProfileSetting'))) { $map[[string]$s.SettingID] = [string]$s.SettingValue }
    }
    return $map
}

# Set: @(имя, ID, значение). Checked: выгрузка получилась. Bad: что стоит не так.
# A missing entry cannot prove the requested value, except a disabled FPS limiter.
function Test-NvSet([string]$Npi, $Set) {
    $exp = Export-NvCustom $Npi
    if (-not $exp) { return @{ Checked = $false; Bad = @() } }
    $map = @{}
    try { $map = Get-NvBase $exp } catch { Remove-Item -LiteralPath $exp -Force -ErrorAction SilentlyContinue;return @{Checked=$false;Bad=@()} }
    Remove-Item -LiteralPath $exp -Force -ErrorAction SilentlyContinue
    if ($map.Count -eq 0) {
        $onlyDefault=@($Set | Where-Object { [string]$_[1] -ne [string]0x10835002 -or [int]$_[2] -ne 0 }).Count -eq 0
        if ($onlyDefault) { return @{Checked=$true;Bad=@()} }
        return @{ Checked = $false; Bad = @() }
    }
    $bad = @()
    $unknown = @()
    foreach ($s in $Set) {
        $k = [string]$s[1]
        if ($map.ContainsKey($k)) { if ([string]$map[$k] -ne [string]$s[2]) { $bad += [string]$s[0] } }
        elseif ($k -eq [string]0x10835002 -and [int]$s[2] -ne 0) { $bad += [string]$s[0] }
        elseif ($k -eq '274197361') { $bad += [string]$s[0] }
        elseif ($k -ne [string]0x10835002) { $unknown += [string]$s[0] }
    }
    return @{ Checked = ($unknown.Count -eq 0); Bad = $bad; Unknown = $unknown }
}

function Import-NvNip([string]$Npi, [string]$Nip) {
    $pr = Start-Process -FilePath $Npi -ArgumentList @(('"' + $Nip + '"'), '-silentImport', '-mergeImport') -WorkingDirectory (Split-Path -Parent $Npi) -PassThru -WindowStyle Hidden
    if (-not $pr.WaitForExit(90000)) { try { $pr.Kill() } catch {}; throw 'Profile Inspector не ответил за 90 секунд' }
    if ($pr.ExitCode -ne 0) {throw ('Profile Inspector завершился с кодом '+$pr.ExitCode)}
}

function Import-NvAndCheck([string]$Npi, [string]$Nip, $Set) {
    Import-NvNip $Npi $Nip
    return (Test-NvSet $Npi $Set)
}

# Из state.json: строки 'ID|значение|имя' обратно в набор
function ConvertFrom-NvState($Lines) {
    $set = @()
    foreach ($l in @($Lines)) {
        $p = ([string]$l).Split('|')
        if ($p.Count -ge 3) { $set += ,@($p[2], [int64]$p[0], [int64]$p[1]) }
    }
    return ,$set
}
'@
. ([scriptblock]::Create($NvCode))

# ---------------------------------------------------------------------
#  Общее для отката, игрового режима и самопроверки (основной батник тоже
#  берёт отсюда ярлыки)
# ---------------------------------------------------------------------
$NestedCode = @'
$GameFile = Join-Path $P3Root 'game.json'
$GameFlag = Join-Path $P3Root 'game-off.flag'
$GameLog  = Join-Path $P3Root 'игровой режим лог.txt'

# BOOST_GAME_RECOVERY_V1
# The side image can only be used together with the matching commit record.
# Neither of the .bak files participates in session recovery.
function Get-GameDigest([byte[]]$Bytes) {
    $sha=[Security.Cryptography.SHA256]::Create()
    try {return [BitConverter]::ToString($sha.ComputeHash($Bytes)).Replace('-','')}
    finally {$sha.Dispose()}
}

function Write-GameJournal($Game,[switch]$Progress) {
    if ($Game.RecoverySchema -ne 1) {Write-JsonAtomic $GameFile $Game;return}
    $flag=$GameFile+'.pending'
    $snapshot=$GameFile+'.snapshot'
    $Game.RecoveryRevision=[long]$Game.RecoveryRevision+1
    Write-JsonAtomic $GameFile $Game
    if ($Progress -and (Test-Path -LiteralPath $flag -ErrorAction Stop) -and (Read-Json $flag).SessionId -cne $Game.SessionId) {
        return # Preserve a foreign flag; the primary still records completed returns.
    }
    $text=[IO.File]::ReadAllText($GameFile,[Text.Encoding]::UTF8)
    Write-BoostTextAtomic $snapshot $text
    $digest=Get-GameDigest ([Text.Encoding]::UTF8.GetBytes($text))
    Write-JsonAtomic $flag ([ordered]@{Schema=1;SessionId=$Game.SessionId;Revision=$Game.RecoveryRevision;Digest=$digest})
}

function Suspend-GameSnapshot($Game) {
    if ($Game.RecoverySchema -ne 1) {return}
    # A worker may die while returning settings. Do not replay an old snapshot
    # after a partial return. A failed operation checkpoints the remaining work.
    $path=$GameFile+'.pending'
    if ((Test-Path -LiteralPath $path -ErrorAction Stop) -and (Read-Json $path).SessionId -ceq $Game.SessionId) {
        Write-JsonAtomic $path ([ordered]@{SessionId=$Game.SessionId;Returning=$true})
    }
}

function Read-GameSnapshot($St) {
    $warning='Журнал сеанса потерян. Возврат не подтверждён. Проверь схему питания, лимит загрузок и фоновые программы.'
    if (-not $St -or $St.RolledBack -or (Test-Path -LiteralPath $GameFile -ErrorAction Stop)) {throw $warning}
    $flag=$GameFile+'.pending'
    $copy=$GameFile+'.snapshot'
    foreach ($path in @($flag,$copy)) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf -ErrorAction Stop)) {throw $warning}
        $file=Get-Item -LiteralPath $path -Force -ErrorAction Stop
        if (($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $file.Length -gt 4MB) {throw $warning}
    }
    $marker=Read-Json $flag
    $bytes=[IO.File]::ReadAllBytes($copy)
    $text=[Text.Encoding]::UTF8.GetString($bytes)
    $digest=Get-GameDigest $bytes
    if ($marker -isnot [pscustomobject] -or $marker.Schema -ne 1 -or ($marker.Revision -isnot [int] -and $marker.Revision -isnot [long]) -or
        $marker.Digest -isnot [string] -or $marker.SessionId -isnot [string] -or $marker.SessionId -cnotmatch '^[a-f0-9]{32}$' -or
        $marker.Digest -cne $digest -or $marker.Revision -lt 1 -or $text -notmatch '^\s*\{') {throw $warning}
    $saved=ConvertFrom-Json -InputObject $text -ErrorAction Stop
    if ($saved.RecoverySchema -ne 1 -or $saved.SessionId -isnot [string] -or $saved.RecoveryState -isnot [string] -or
        $saved.On -isnot [bool] -or -not $saved.On -or $saved.SessionId -cne $marker.SessionId -or
        $saved.RecoveryRevision -ne $marker.Revision -or $saved.Phase -notin @('starting','ready','failed') -or
        $saved.RecoveryState -cne (Get-GameDigest ([IO.File]::ReadAllBytes($StateFile))) -or
        $saved.OldScheme -isnot [string] -or $saved.GameScheme -isnot [string] -or
        ($saved.GameScheme -and ($saved.GameScheme -ne $St.GameScheme -or $saved.GameScheme -notmatch ('^'+$GuidRx+'$') -or
            $saved.OldScheme -notmatch ('^'+$GuidRx+'$') -or $saved.GameScheme -eq $saved.OldScheme))) {throw $warning}
    $policy=$saved.DownloadPolicy
    if ($null -ne $policy -and ($policy -isnot [pscustomobject] -or $policy.Path -cne 'HKLM\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' -or
        $policy.Name -notin @('DOPercentageMaxBackgroundBandwidth','PercentageMaxBackgroundBandwidth') -or
        $policy.Existed -isnot [bool] -or $policy.Existed -or [int]$policy.Applied -notin (1..100))) {throw $warning}
    if ($null -ne $saved.Eco -and $saved.Eco -isnot [array]) {throw $warning}
    foreach ($entry in $saved.Eco) {
        if ($entry.Name -notin @(Get-GamePrograms 'eco') -or $entry.Original -notin 0,1 -or
            [long]$entry.Created -le 0 -or [int]$entry.Id -le 0) {throw $warning}
    }
    return [pscustomobject]@{SessionId=$marker.SessionId;Digest=$digest;Text=$text}
}

function Restore-GameSnapshot($St,[switch]$DesktopRequest) {
    $saved=Read-GameSnapshot $St
    if ($DesktopRequest) {
        # The same scheduled task runs at logon. Only a recent explicit request
        # from the desktop is allowed to recover a missing primary journal.
        $path=$GameFile+'.restore'
        if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) {return $false}
        $request=Read-Json $path
        $age=([datetime]::UtcNow-[IO.File]::GetLastWriteTimeUtc($path)).TotalSeconds
        if ($request.SessionId -isnot [string] -or $request.Digest -isnot [string] -or
            $request.Token -isnot [string] -or $request.Token -cnotmatch '^[a-f0-9]{32}$' -or $age -lt 0 -or $age -gt 30 -or $request.SessionId -cne $saved.SessionId -or $request.Digest -cne $saved.Digest) {
            throw 'Запрос восстановления устарел. Повтори проверку.'
        }
        Remove-Item -LiteralPath $path -Force -ErrorAction Stop
    } elseif (-not (Ask 'Вернуть настройки из копии прерванного сеанса?' 'Основной журнал потерян. Копия проверена. Игровой режим останется выключенным.' 'Восстановить' 'Отмена' 2)) {
        return $false
    }
    $current=Read-GameSnapshot $St
    if ($current.Digest -cne $saved.Digest) {throw 'Копия изменилась. Повтори проверку.'}
    $temp=$GameFile+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
    try {
        [IO.File]::WriteAllText($temp,$current.Text,$Utf8NoBom)
        [IO.File]::Move($temp,$GameFile) # Never replace another session.
    } finally { if ([IO.File]::Exists($temp)) {[IO.File]::Delete($temp)} }
    return $true
}

# Temporary game settings are journaled in game.json, not in the permanent tweak backup.
function Get-GameDownloadPolicy {
    try {
        $cv='HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
        $build=Get-RegValue $cv 'CurrentBuildNumber';$edition=Get-RegValue $cv 'EditionID'
        if (-not $build -or [int]$build.Value -lt 17134 -or -not $edition -or [string]$edition.Value -notmatch '^(Professional|Enterprise|Education|IoTEnterprise)') { return $null }
        $admx=Join-Path $env:SystemRoot 'PolicyDefinitions\DeliveryOptimization.admx'
        if (-not (Test-Path -LiteralPath $admx)) { return $null }
        $xml=New-Object Xml.XmlDocument;$xml.XmlResolver=$null;$xml.Load($admx)
        foreach ($name in @('DOPercentageMaxBackgroundBandwidth','PercentageMaxBackgroundBandwidth')) {
            $node=$xml.SelectSingleNode(('//*[@valueName="'+$name+'"]'))
            if ($node) { return @{Path='HKLM\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization';Name=$name} }
        }
    } catch {}
    return $null
}

function Start-GameDownloads($St, $Game) {
    $percent=[int]$St.GameDownloadPercent
    if ($percent -le 0) { return }
    if ($percent -gt 100) { throw 'Недопустимый процент фоновых загрузок в состоянии игрового режима' }
    $policy=Get-GameDownloadPolicy
    if (-not $policy) { $Game.DownloadReason='Недоступно в этой редакции или в политиках Windows.'; Write-Host ('   '+$Game.DownloadReason);return }
    $path=$policy.Path;$name=$policy.Name
    if (Get-RegValue 'HKLM\SOFTWARE\Microsoft\PolicyManager\current\device\DeliveryOptimization' 'DOPercentageMaxBackgroundBandwidth') { $Game.DownloadReason='Загрузками управляет организация.'; Write-Host ('   '+$Game.DownloadReason);return }
    # Preserve existing management/user policies instead of overriding them on every game launch.
    foreach ($other in @('DOPercentageMaxBackgroundBandwidth','PercentageMaxBackgroundBandwidth','DOMaxBackgroundDownloadBandwidth','MaxBackgroundDownloadBandwidth','DOSetHoursToLimitBackgroundDownloadBandwidth','SetHoursToLimitBackgroundDownloadBandwidth')) {
        if (Get-RegValue $path $other) {$Game.DownloadReason='Полоса уже задана политикой.'; Write-Host ('   '+$Game.DownloadReason);return}
    }
    $old=Get-RegValue $path $name
    if ($old) { $Game.DownloadReason='Ограничение уже задано политикой.'; Write-Host ('   '+$Game.DownloadReason); return }
    $domain=$false
    try { $domain=[bool](Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).PartOfDomain } catch { $Game.DownloadReason='Не удалось проверить управление ПК.'; Write-Host ('   '+$Game.DownloadReason); return }
    if ($domain) { $Game.DownloadReason='Сохранена политика домена.'; Write-Host ('   '+$Game.DownloadReason); return }
    Set-StateProp $Game 'DownloadPolicy' ([pscustomobject]@{Path=$path;Name=$name;Existed=$false;Kind=$null;Value=$null;Applied=$percent})
    Write-GameJournal $Game
    Set-RawReg $path $name 'DWord' $percent
    $back=Get-RegValue $path $name
    if (-not $back -or $back.Kind -ne 'DWord' -or [int64]$back.Value -ne $percent) { throw 'Временный лимит загрузок не прошёл проверку' }
    Write-Host ('   Записана временная политика фоновых загрузок Windows: '+$percent+'% измеренной полосы; фактическую скорость регулирует Windows')
}
function Restore-GameDownloads($Game) {
    $item=$Game.DownloadPolicy
    if (-not $item) { return 'Ограничение загрузок не применялось.' }
    # Never accept arbitrary registry paths from a stale/corrupt recovery journal.
    $path='HKLM\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'
    $name='DOPercentageMaxBackgroundBandwidth'
    if ($item.Path -cne $path -or $item.Name -notin @('DOPercentageMaxBackgroundBandwidth','PercentageMaxBackgroundBandwidth') -or [int]$item.Applied -lt 1 -or [int]$item.Applied -gt 100) { throw 'Повреждена запись возврата лимита загрузок' }
    $name=[string]$item.Name
    $cur=Get-RegValue $path $name
    if (-not $cur) { return 'Временный лимит загрузок уже снят.' }
    if ($cur.Kind -ne 'DWord' -or [int64]$cur.Value -ne [int64]$item.Applied) { return 'Лимит загрузок менялся вручную. Новое значение сохранено.' }
    if ($item.Existed) { Set-RawReg $path $name ([string]$item.Kind) $item.Value }
    else { Remove-RawReg $path $name }
    $back=Get-RegValue $path $name
    if (-not $item.Existed -and $back) { throw 'Не удалось убрать временный лимит загрузок; запись восстановления сохранена' }
    if ($item.Existed -and (-not $back -or (Format-RegData $back.Kind $back.Value) -cne (Format-RegData ([string]$item.Kind) $item.Value))) { throw 'Не удалось вернуть прежний лимит загрузок; запись восстановления сохранена' }
    return 'Прежние параметры загрузок восстановлены.'
}
function Get-GamePowerScheme($St) {
    $present=$false
    if ($St -is [Collections.IDictionary]) {$present=$St.Contains('GamePowerEnabled')}
    else {$present=$null -ne $St.PSObject.Properties['GamePowerEnabled']}
    if ($present -and -not [bool]$St.GamePowerEnabled) { return '' }
    if ($St.GameScheme -and $St.GameScheme -ne $St.X3dGameScheme -and (Test-RyzenX3d)) { return '' }
    return [string]$St.GameScheme
}
# These are process base names, never patterns, command lines or file paths.
function Get-GamePrograms([string]$Kind) {
    if ($Kind -eq 'eco') {
        return @('OneDrive','YandexDisk2','GoogleDriveFS','Dropbox','qbittorrent','uTorrent','BitTorrent','wallpaper32','wallpaper64','chrome','msedge','firefox','brave','opera','vivaldi','Yandex')
    }
    return @('Telegram','WhatsApp','WhatsApp.Root','Viber','Skype','ms-teams','Teams','Zoom','Spotify','Яндекс Музыка','YandexMusic','OneDrive','YandexDisk2','GoogleDriveFS','Dropbox','qbittorrent','uTorrent','BitTorrent','wallpaper32','wallpaper64')
}
function Test-GamePrograms($Programs,[string]$Kind) {
    if ($Programs -isnot [array]) { return $false }
    $allowed=@(Get-GamePrograms $Kind)
    if ($Programs.Count -gt $allowed.Count) { return $false }
    $seen=@{}
    foreach ($name in $Programs) {
        if ($name -isnot [string] -or $allowed -notcontains $name -or $seen.ContainsKey($name)) { return $false }
        $seen[$name]=$true
    }
    return $true
}
function Initialize-GameEco {
    if ('BoostEco' -as [type]) { return }
    $build=Get-RegValue 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'CurrentBuildNumber'
    if (-not $build -or [int]$build.Value -lt 22000) { throw 'EcoQoS требует Windows 11.' }
    Add-Type -ErrorAction Stop -TypeDefinition @"
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;

public sealed class BoostEco {
    const int PowerThrottling=4;
    const uint Execution=1;
    [StructLayout(LayoutKind.Sequential)]
    public struct Config { public uint Version, Control, State; }
    [DllImport("kernel32.dll",SetLastError=true)] static extern SafeProcessHandle OpenProcess(uint access,bool inherit,int pid);
    [DllImport("kernel32.dll",SetLastError=true)] static extern bool GetProcessTimes(SafeProcessHandle p,out long created,out long end,out long kernel,out long user);
    [DllImport("kernel32.dll",SetLastError=true)] static extern bool GetProcessInformation(SafeProcessHandle p,int kind,ref Config info,uint length);
    [DllImport("kernel32.dll",SetLastError=true)] static extern bool SetProcessInformation(SafeProcessHandle p,int kind,ref Config info,uint length);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr window,out int pid);
    public static int Foreground() {
        int pid;
        GetWindowThreadProcessId(GetForegroundWindow(),out pid);
        return pid;
    }
    static Config Read(SafeProcessHandle p) {
        var info=new Config{Version=1};
        if(!GetProcessInformation(p,PowerThrottling,ref info,12))throw new Win32Exception();
        return info;
    }
    // The handle stays open between identity, precondition and readback checks.
    // Return -1 for a process that no longer exists, -2 for an outside change.
    public static int Policy(int pid,long created,int expected,int target) {
        using(var p=OpenProcess(0x1000|0x200,false,pid)) {
            if(p==null||p.IsInvalid) {
                int error=Marshal.GetLastWin32Error();
                if(error==87)return -1;
                throw new Win32Exception(error);
            }
            long start,end,kernel,user;
            if(!GetProcessTimes(p,out start,out end,out kernel,out user))throw new Win32Exception();
            if(start!=created||end!=0)return -1;
            var info=Read(p);
            int current=Mode(info);
            if(target<0||current==target)return current;
            if(current!=expected)return -2;
            info.Control=(info.Control&~Execution)|(target==0?0u:Execution);
            info.State=(info.State&~Execution)|(target==2?Execution:0u);
            if(!SetProcessInformation(p,PowerThrottling,ref info,12))throw new Win32Exception();
            if(Mode(Read(p))!=target)throw new InvalidOperationException("EcoQoS readback");
            return target;
        }
    }
    static int Mode(Config info) {
        return (info.Control&Execution)==0?0:((info.State&Execution)==0?1:2);
    }
}
"@
}
function Read-GameEcoTargets([string[]]$Names) {
    $me=[Security.Principal.WindowsIdentity]::GetCurrent().Name
    $session=[Diagnostics.Process]::GetCurrentProcess().SessionId
    $foreground=[BoostEco]::Foreground()
    foreach ($p in @(Get-Process -Name $Names -IncludeUserName -ErrorAction SilentlyContinue)) {
        try {
            if ($p.SessionId -ne $session -or $p.UserName -ine $me -or $p.Id -eq $foreground -or $Names -notcontains $p.ProcessName) { continue }
            [pscustomobject]@{ Id=$p.Id; Name=$p.ProcessName; Created=$p.StartTime.ToFileTimeUtc(); Path=$p.MainModule.FileName }
        } catch {} finally { $p.Dispose() }
    }
}
function Invoke-GameEcoPolicy($Entry,[int]$Expected,[int]$Target) {
    return [BoostEco]::Policy([int]$Entry.Id,[long]$Entry.Created,$Expected,$Target)
}
function Start-GameEco($St,$Game) {
    $names=@($St.GameEco | Where-Object { $_ -and @($St.GameClose) -notcontains $_ })
    if (-not $names.Count) { return }
    if (-not (Test-GamePrograms $names 'eco')) { throw 'Испорчен список EcoQoS.' }
    try { Initialize-GameEco }
    catch { $Game.Partial=$true; $Game.Skipped+=@('Eco'); $Game.Actions.Eco='EcoQoS недоступен. '+$_.Exception.Message; return }
    $skip=@(Get-GameLibrary $St)+@($Game.GamePath)
    $targets=@(Read-GameEcoTargets $names)
    $changes=@()
    $failed=0
    foreach ($entry in $targets) {
        if ($entry.Id -eq $Game.ProcessId -or !$entry.Path -or $skip -contains $entry.Path) {continue}
        try {
            $old=Invoke-GameEcoPolicy $entry -1 -1
            if ($old -in 0,1) {
                $changes+=@{ Id=$entry.Id; Name=$entry.Name; Created=[long]$entry.Created; Original=$old }
            }
        } catch { $failed++ }
    }
    $changed=0
    if ($changes.Count) {
        $Game.Eco=$changes
        # No process is touched until the complete rollback record is durable.
        Write-GameJournal $Game
        foreach ($entry in $changes) {
            try {
                $actual=Invoke-GameEcoPolicy $entry $entry.Original 2
                if ($actual -eq 2) { $changed++ }
            } catch { $failed++ }
        }
    }
    $Game.Actions.Eco='EcoQoS · изменено процессов ' + $changed + '.'
    if ($failed) {
        $Game.Partial=$true
        $Game.Skipped+=@('Eco')
        $Game.Actions.Eco+=' Недоступно ' + $failed + '.'
    }
}
function Restore-GameEco($Entries,$Stats=$null) {
    $allowed=@(Get-GamePrograms 'eco')
    $failed=0
    foreach ($entry in $Entries) {
        if ($entry.Name -isnot [string] -or $allowed -notcontains $entry.Name -or
            $entry.Original -notin 0,1 -or [long]$entry.Created -le 0 -or [int]$entry.Id -le 0) { throw 'Проверь журнал EcoQoS.' }
        $p=Get-Process -Id ([int]$entry.Id) -ErrorAction SilentlyContinue
        if (-not $p) {continue}
        try {
            if ($p.ProcessName -ine $entry.Name -or $p.StartTime.ToFileTimeUtc() -ne [long]$entry.Created) {continue}
            Initialize-GameEco
            $actual=Invoke-GameEcoPolicy $entry 2 $entry.Original
            if ($Stats -and $actual -eq $entry.Original) { $Stats.Verified++ }
            if ($Stats -and $actual -eq -2) { $Stats.Changed++ }
        } catch { $failed++ }
        finally { $p.Dispose() }
    }
    if ($failed) { throw ('Повтори возврат EcoQoS. Не подтверждено процессов ' + $failed + '.') }
}


function Game-Off($St, $Report=$null) {
    if (-not (Test-Path -LiteralPath $GameFile)) { return $false }
    $g = Read-Json $GameFile
    if (-not $g -or -not $g.PSObject.Properties['OldScheme']) {throw 'Журнал игрового режима повреждён; файл сохранён для восстановления'}
    if ($null -ne $Report) {
        $Report.GamePath = [string]$g.GamePath
        $Report.SessionId = [string]$g.SessionId
        $Report.Actions = [string]$g.Detail
        $Report.Summary=[ordered]@{partial=([bool]$g.Partial -or ($g.Phase -and $g.Phase -ne 'ready')); actions=[ordered]@{}; returned=[ordered]@{}; issues=[ordered]@{}; skipped=@(); note=''}
        foreach ($key in @('Power','Downloads','Close','Eco','Rtss','Memory')) {
            $message=[string]$g.Actions.$key
            if ($message) { $Report.Summary.actions[$key]=$message.Substring(0,[Math]::Min(512,$message.Length)) }
            if ($g.Skipped -contains $key) {
                $Report.Summary.skipped+=@($key)
                if (-not $Report.Summary.note) { $Report.Summary.note=$Report.Summary.actions[$key] }
            }
        }
        if ($g.Phase -and $g.Phase -ne 'ready') { $Report.Summary.note='Запуск режима не был подтверждён.' }
        $Report.DurationSeconds = -1
        if ($g.At) {
            try { $Report.DurationSeconds = [long][math]::Max(0.0, ([datetime]::UtcNow - ([datetime]$g.At).ToUniversalTime()).TotalSeconds) } catch {}
        }
    }
    if ($g.RecoverySchema -eq 1) {Suspend-GameSnapshot $g}
    # Restore all channels independently. Record successful returns when another
    # channel needs a retry, so we never roll back a later user change twice.
    $failures = @()
    $progress=$false
    $returns=[ordered]@{}
    $issues=[ordered]@{}
    if ($null -ne $Report) { $Report.Summary.returned=$returns; $Report.Summary.issues=$issues }
    if ($g.EcoResult) { $returns.Eco=[string]$g.EcoResult }
    if ($g.Eco) {
        try {
            $stats=@{Verified=0;Changed=0}
            Restore-GameEco $g.Eco $stats
            $returns.Eco='Прежний режим подтверждён для процессов · '+$stats.Verified+'.'
            if ($stats.Changed) { $returns.Eco+=' Сохранены изменения пользователя · '+$stats.Changed+'.' }
            $finished=@($g.Eco).Count-$stats.Verified-$stats.Changed
            if ($finished -gt 0) { $returns.Eco+=' Завершились или перезапустились · '+$finished+'.' }
            if ($g.PSObject.Properties['EcoResult']) { $g.EcoResult=$returns.Eco }
            if ($g.PSObject.Properties['PowerResult']) { $g.Eco=@(); $progress=$true }
        }
        catch { $issues.Eco=$_.Exception.Message; $failures += ('EcoQoS. ' + $_.Exception.Message) }
    }
    try {
        $downloads=if ($g.DownloadResult) { [string]$g.DownloadResult } else { Restore-GameDownloads $g }
        $returns.Downloads=$downloads
        if ($g.DownloadPolicy -and $g.PSObject.Properties['DownloadResult']) {
            $g.DownloadPolicy=$null; $g.DownloadResult=$downloads; $progress=$true
        }
    }
    catch { $issues.Downloads=$_.Exception.Message; $failures += ('Лимит загрузок. ' + $_.Exception.Message) }
    try {
        $power = if ($g.PowerResult) { [string]$g.PowerResult } else { 'Игровая схема не использовалась.' }
        $game = [string]$St.GameScheme
        if ($g.PSObject.Properties['GameScheme']) {$game=[string]$g.GameScheme}
        if ($game) {
            $active = Get-ActiveScheme
            if (-not $active) { throw 'Не удалось прочитать текущую схему питания. Журнал сохранён, повтори восстановление.' }
            $power = if ($active -eq $g.OldScheme) { 'Исходная схема питания активна.' } else { 'Выбранная вручную схема питания сохранена.' }
        }
        if ($game -and $active -eq $game -and $active -ne $g.OldScheme) {
            $to = [string]$g.OldScheme
            if (-not (Test-SchemeExists $to)) { $to = [string]$St.NewScheme }
            if (-not $to -or -not (Test-SchemeExists $to)) { throw 'Не найдена схема для возврата; состояние игрового режима сохранено' }
            $r = Invoke-Native 'powercfg.exe' @('/setactive', $to)
            if ($r.Code -ne 0 -or (Get-ActiveScheme) -ne $to) { throw 'Не удалось вернуть питание; состояние игрового режима сохранено для повторной попытки' }
            $power = if ($to -eq $g.OldScheme) { 'Исходная схема питания восстановлена.' } else { 'Исходная схема недоступна. Включена повседневная схема BOOST.' }
        }
        if ($game -and $g.PSObject.Properties['PowerResult']) {
            $g.GameScheme=''; $g.PowerResult=$power; $progress=$true
        }
        $returns.Power=$power
    } catch { $issues.Power=$_.Exception.Message; $failures += ('Питание. ' + $_.Exception.Message) }
    if (-not $failures.Count) {
        try {
            # Remove the independent flag only after all returns succeeded.
            # Never clear another session's flag or use it as a backup.
            $pendingFile=$GameFile+'.pending'
            if ($g.SessionId -and (Test-Path -LiteralPath $pendingFile -ErrorAction Stop)) {
                $pending=Read-Json $pendingFile
                if ($pending.SessionId -ne $g.SessionId) { throw 'Отметка возврата относится к другому сеансу.' }
            }
            if ($g.RecoverySchema -eq 1 -and (Test-Path -LiteralPath ($GameFile+'.snapshot') -ErrorAction Stop)) {
                Remove-Item -LiteralPath ($GameFile+'.snapshot') -Force -ErrorAction Stop
            }
            if ($g.SessionId -and (Test-Path -LiteralPath $pendingFile -ErrorAction Stop)) {
                Remove-Item -LiteralPath $pendingFile -Force -ErrorAction Stop
            }
            Remove-Item -LiteralPath $GameFile -Force -ErrorAction Stop
            if ($null -ne $Report) { $Report.Detail = $power + ' ' + $downloads }
            return $true
        } catch { $issues.Journal=$_.Exception.Message; $failures+=('Закрытие журнала. '+$_.Exception.Message) }
    }
    if ($progress -or $g.RecoverySchema -eq 1) {
        try { Write-GameJournal $g -Progress }
        catch { $issues.Journal=$_.Exception.Message; $failures+=('Не удалось записать выполненные действия. '+$_.Exception.Message) }
    }
    throw ('Восстановление не завершено. Журнал сохранён. ' + ($failures -join ' '))
}

# Раз в 5 секунд: идёт ли игра, не мало ли памяти. Игру закрыли и полминуты её нет: выключаемся
function Undo-MemoryCompression($St) {
    if (-not $St.Mmc) { return }
    $wanted=($St.Mmc -eq 'on')
    $original=(-not $wanted)
    if ($St.PSObject.Properties['MemoryCompressionOriginal'] -or ($St -is [Collections.IDictionary] -and $St.Contains('MemoryCompressionOriginal'))) {$original=[bool]$St.MemoryCompressionOriginal}
    try {
        $current=[bool](Get-MMAgent -ErrorAction Stop).MemoryCompression
        if ($current -eq $original) {Log SKIP 'Сжатие памяти уже соответствует исходному состоянию';return}
        if ($current -ne $wanted -and -not (Ask 'Сжатие памяти менялось после BOOST. Вернуть исходное?' '' 'Вернуть' 'Сохранить новое' 2)) {Log ERR 'Новое состояние сжатия памяти сохранено; исходное остаётся в бэкапе';return}
        if ($original) {Enable-MMAgent -MemoryCompression -ErrorAction Stop}
        else {Disable-MMAgent -MemoryCompression -ErrorAction Stop}
        Log OK 'Сжатие памяти возвращено к исходному состоянию, после перезагрузки'
    } catch {Log ERR ('Сжатие памяти: '+$_.Exception.Message)}
}

function Undo-RtssFrameLimit($St) {
    $saved=$St.RtssFrameLimit
    if (-not $saved) { return }
    try {
        $cur=Get-RtssFrameLimit ([string]$saved.Directory)
        if ($cur -eq [uint32]$saved.Old) { Log SKIP 'RTSS: исходный лимит FPS уже восстановлен'; return }
        if ($cur -ne [uint32]$saved.New) {
            if (-not (Ask 'Лимит RTSS изменён после BOOST. Вернуть исходный?' 'Можно сохранить новое значение; откат останется незавершённым.' 'Вернуть исходный' 'Сохранить новый' 2)) { Log ERR 'RTSS: новое значение сохранено; исходный лимит остаётся в бэкапе';return }
        }
        Set-RtssFrameLimit ([string]$saved.Directory) ([uint32]$saved.Old)
        Log OK ('RTSS: исходный лимит FPS возвращён ('+$saved.Old+')')
    } catch { Log ERR ('RTSS: лимит не возвращён, бэкап сохранён: '+$_.Exception.Message) }
}

function Show-Head([string]$What) {
    Clear-Host
    try { $Host.UI.RawUI.WindowTitle = $BR.Title } catch {}
    Write-Host ''
    Write-Host '  ==================================================================' -ForegroundColor Cyan
    Write-Host ('     ' + $What + ' · ' + $BR.Pack) -ForegroundColor Cyan
    Write-Host '  ==================================================================' -ForegroundColor Cyan
}

function Save-StateObj($St) {
    if ($St.OperationId) { Write-BoostPair $St $null }
    else { Write-JsonAtomic $StateFile $St 12 }
}

function Set-StateProp($St, [string]$Name, $Value) {
    if ($St -is [Collections.IDictionary]) { $St[$Name]=$Value;return }
    if ($St.PSObject.Properties[$Name]) { $St.$Name = $Value } else { $St | Add-Member -NotePropertyName $Name -NotePropertyValue $Value }
}

# Тип запуска службы через sc.exe: часть служб Windows закрывает от записи в реестр
function Set-SvcStartSc([string]$Path, $Value) {
    if ($Path -notmatch '\\Services\\([^\\]+)$') { return $false }
    $map = @{ 0 = 'boot'; 1 = 'system'; 2 = 'auto'; 3 = 'demand'; 4 = 'disabled' }
    $r = Invoke-Native 'sc.exe' @('config', $Matches[1], 'start=', $map[[int]$Value])
    return ($r.Code -eq 0)
}

# Значение из бэкапа обратно. Если его не было до BOOST, удаляем
function Restore-RegItem($E) {
    if (-not $E.Existed) { Remove-RawReg ([string]$E.Path) ([string]$E.Name); return }
    try { Set-RawReg ([string]$E.Path) ([string]$E.Name) ([string]$E.Kind) $E.Value }
    catch {
        $err = $_
        if ([string]$E.Name -eq 'Start' -and (Set-SvcStartSc ([string]$E.Path) $E.Value)) { return }
        throw $err
    }
}

# То, что поставил BOOST, ещё раз
function Set-RegItemNew($E) {
    try { Set-RawReg ([string]$E.Path) ([string]$E.Name) ([string]$E.NewKind) $E.NewValue }
    catch {
        $err = $_
        if ([string]$E.Name -eq 'Start' -and (Set-SvcStartSc ([string]$E.Path) $E.NewValue)) { return }
        throw $err
    }
}

function Test-RegOriginal($E, $cur) {
    if (-not $PSBoundParameters.ContainsKey('cur')) { $cur = Get-RegValue ([string]$E.Path) ([string]$E.Name) }
    if (-not $E.Existed) { return ($null -eq $cur) }
    if ($null -eq $cur) { return $false }
    return ([string]$cur.Kind -eq [string]$E.Kind -and (Format-RegData ([string]$cur.Kind) $cur.Value) -ceq (Format-RegData ([string]$E.Kind) $E.Value))
}

function Test-RegItem($E, $cur) {
    if (-not $PSBoundParameters.ContainsKey('cur')) { $cur = Get-RegValue ([string]$E.Path) ([string]$E.Name) }
    if ($null -eq $cur) { return $false }
    return ([string]$cur.Kind -eq [string]$E.NewKind -and (Format-RegData ([string]$cur.Kind) $cur.Value) -ceq (Format-RegData ([string]$E.NewKind) $E.NewValue))
}

# bcdedit на русской Windows иногда пишет значения по-русски, обратно ставим по-английски
function Convert-BcdWord([string]$V) {
    switch -Regex ($V) {
        '^(Да|Yes)$'   { return 'Yes' }
        '^(Нет|No)$'   { return 'No' }
        '^(Выкл|Off)$' { return 'Off' }
        '^(Авто|Auto)$' { return 'Auto' }
    }
    return $V
}

function Test-BcdEqual($Now, $Want) {
    if ($null -eq $Want -or [string]$Want -eq '') { return ($null -eq $Now) }
    if ($null -eq $Now) { return $false }
    return ((Convert-BcdWord ([string]$Now)) -ieq (Convert-BcdWord ([string]$Want)))
}

function Set-BcdItem([string]$Name, $Value) {
    if ($null -eq $Value -or [string]$Value -eq '') { [void](Invoke-Native 'bcdedit.exe' @('/deletevalue', '{current}', $Name)) }
    else { [void](Invoke-Native 'bcdedit.exe' @('/set', '{current}', $Name, (Convert-BcdWord ([string]$Value)))) }
    return (Test-BcdEqual (Get-BcdValue $Name) $Value)
}

# Значение схемы питания от сети: из реестра, а если его там нет, из powercfg /query (последние две цифры: от сети и от батареи)
function Get-PowerAcAny([string]$Scheme, [string]$Sub, [string]$Setting) {
    $v = Get-PowerAc $Scheme $Sub $Setting
    if ($null -ne $v) { return $v }
    $r = Invoke-Native 'powercfg.exe' @('/query', $Scheme, $Sub, $Setting)
    $hex = @([regex]::Matches($r.Out, '0x([0-9a-fA-F]{8})') | ForEach-Object { $_.Groups[1].Value })
    if ($hex.Count -ge 2) { return [Convert]::ToInt64($hex[$hex.Count - 2], 16) }
    return $null
}

function Test-OnAc {
    try {
        Add-Type -AssemblyName System.Windows.Forms
        return ([string][Windows.Forms.SystemInformation]::PowerStatus.PowerLineStatus -eq 'Online')
    } catch { return $false }
}

function New-RollbackLink {
    New-Shortcut (Join-Path $Desktop ($RollbackName + '.lnk')) (Join-Path $P3Root ($RollbackName + '.bat')) '' $P3Root ((Join-Path $P3Root 'raven.ico') + ',0') ('Откатить всё, что сделал ' + $BR.Pack) 1
}

# Ярлык запускает задачу планировщика: игровой режим с правами администратора без окна UAC на каждый клик
function New-GameLink {
    New-Shortcut (Join-Path $Desktop ($GameName + '.lnk')) (Join-Path $env:SystemRoot 'System32\schtasks.exe') ('/run /tn "' + $TaskGame + '"') $P3Root ((Join-Path $P3Root 'game.ico') + ',0') 'Игровой режим: клик включает, второй клик выключает' 7
}

# Оперативка: свободно и сколько лежит в кэше ожидания (его можно отдать игре)
$MemCode = '
using System;
using System.Runtime.InteropServices;
public static class P3Mem {
    [StructLayout(LayoutKind.Sequential, Pack = 4)]
    struct TokPriv { public int Count; public long Luid; public int Attr; }
    [DllImport("ntdll.dll")] static extern int NtSetSystemInformation(int infoClass, ref int info, int length);
    [DllImport("advapi32.dll", SetLastError = true)] static extern bool OpenProcessToken(IntPtr h, int acc, out IntPtr tok);
    [DllImport("advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)] static extern bool LookupPrivilegeValue(string sys, string name, out long luid);
    [DllImport("advapi32.dll", SetLastError = true)] static extern bool AdjustTokenPrivileges(IntPtr tok, bool all, ref TokPriv n, int len, IntPtr p, IntPtr r);
    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
    public static int PurgeStandby() {
        IntPtr t;
        if (!OpenProcessToken(GetCurrentProcess(), 0x28, out t)) { return -1; }
        TokPriv tp = new TokPriv();
        tp.Count = 1;
        tp.Attr = 2;
        if (!LookupPrivilegeValue(null, "SeProfileSingleProcessPrivilege", out tp.Luid)) { return -2; }
        if (!AdjustTokenPrivileges(t, false, ref tp, 0, IntPtr.Zero, IntPtr.Zero)) { return -3; }
        int cmd = 4;
        return NtSetSystemInformation(80, ref cmd, 4);
    }
}
'

function Get-MemState {
    try {
        $m = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory -ErrorAction Stop
        $standby = [int64]$m.StandbyCacheCoreBytes + [int64]$m.StandbyCacheNormalPriorityBytes + [int64]$m.StandbyCacheReserveBytes
        return @{ FreeMB = [int]([int64]$m.FreeAndZeroPageListBytes / 1MB); StandbyMB = [int]($standby / 1MB) }
    } catch { return $null }
}

function Clear-Standby {
    try {
        if (-not ('P3Mem' -as [type])) { Add-Type -TypeDefinition $MemCode }
        return ([P3Mem]::PurgeStandby() -eq 0)
    } catch { return $false }
}

# Маленький лог игрового режима в папке бэкапа, чтобы не раздувать лог на рабочем столе
function Write-GameLog([string]$Text) {
    try {
        if ((Test-Path -LiteralPath $GameLog) -and (Get-Item -LiteralPath $GameLog).Length -gt 200KB) {
            $keep = @([IO.File]::ReadAllLines($GameLog, [Text.Encoding]::UTF8) | Select-Object -Last 200)
            [IO.File]::WriteAllText($GameLog, (($BR.Sign, ($keep | Where-Object { $_ -ne $BR.Sign })) -join "`r`n") + "`r`n", $Utf8Bom)
        }
        if (-not (Test-Path -LiteralPath $GameLog)) { [IO.File]::WriteAllText($GameLog, $BR.Sign + "`r`n", $Utf8Bom) }
        [IO.File]::AppendAllText($GameLog, ((Get-Date -Format 'dd.MM.yyyy HH:mm') + '  ' + $Text + "`r`n"), $Utf8Bom)
    } catch {}
}

function Wait-Close([int]$Seconds) {
    Write-Host ''
    Write-Host ('  Окно закроется само через ' + [int]($Seconds / 60) + ' мин. или по любой клавише.') -ForegroundColor DarkGray
    Clear-Keys
    for ($i = 0; $i -lt $Seconds; $i++) {
        try { if ([Console]::KeyAvailable) { [void][Console]::ReadKey($true); return } } catch { return }
        Start-Sleep -Seconds 1
    }
}
'@
. ([scriptblock]::Create($NestedCode))

# ---------------------------------------------------------------------
#  Откат: всё из state.json и registry.json в обратную сторону
# ---------------------------------------------------------------------
$RollbackBody = @'
function Undo-Registry($Rg) {
    Section 'Значения реестра'
    $items = @($Rg.Items | Where-Object { $_ })
    [array]::Reverse($items)
    # Consent applies only to the exact values observed before the prompt.
    $review = foreach ($e in $items) {
        $check = @{ Entry=$e; Conflict=$false; Problem=''; Kind=$null; Value=$null }
        try {
            $cur = Get-RegValue ([string]$e.Path) ([string]$e.Name)
            if (-not (Test-RegOriginal $e $cur) -and -not (Test-RegItem $e $cur)) {
                if ($null -ne $cur) {
                    $check.Kind = $cur.Kind
                    $check.Value = Format-RegData $cur.Kind $cur.Value
                }
                $check.Conflict = $true
            }
        } catch { $check.Problem = $_.Exception.Message }
        $check
    }
    $conflicts = @($review | Where-Object { $_.Conflict } | ForEach-Object { $_.Entry })
    $force = $false
    if ($conflicts.Count -gt 0) {
        foreach ($entry in $conflicts) { Log INFO ('После BOOST изменено: ' + $entry.Path + '\' + $entry.Name) }
        $force = Ask 'Вернуть также значения, изменённые после BOOST?' 'По умолчанию такие значения сохраняются. Бэкап останется, откат можно повторить.' 'Вернуть из исходного бэкапа' 'Сохранить последующие изменения' 2
    }
    $groups = [ordered]@{}
    foreach ($check in $review) {
        $e = $check.Entry
        $note = [string]$e.Note
        if (-not $note) { $note = 'прочие значения' }
        if (-not $groups.Contains($note)) { $groups[$note] = @{ N = 0; Bad = @() } }
        $g = $groups[$note]
        $g.N++
        try {
            if ($check.Problem) { throw $check.Problem }
            $cur = Get-RegValue ([string]$e.Path) ([string]$e.Name)
            if (Test-RegOriginal $e $cur) { continue }
            if (-not (Test-RegItem $e $cur)) {
                if (-not $force -or -not $check.Conflict) { throw 'Значение изменено после BOOST. Возврат не подтверждён.' }
                if ($cur.Kind -ne $check.Kind -or ($null -ne $cur -and
                    (Format-RegData $cur.Kind $cur.Value) -cne $check.Value)) {
                    throw 'Значение изменилось во время подтверждения. Повтори откат.'
                }
            }
            Restore-RegItem $e
            if (-not (Test-RegOriginal $e)) { throw 'Значение после отката не совпадает с бэкапом' }
        }
        catch { $g.Bad += ([string]$e.Path + '\' + [string]$e.Name + ': ' + $_.Exception.Message) }
    }
    foreach ($k in $groups.Keys) {
        $g = $groups[$k]
        if ($g.Bad.Count -eq 0) { Log OK ($k + ': как было (' + $g.N + ')') }
        else {
            Log ERR ($k + ': не вернулось ' + $g.Bad.Count + ' из ' + $g.N)
            foreach ($b in $g.Bad) { Log INFO $b }
        }
    }
}

function Undo-LassoServices($St) {
    foreach ($saved in @($St.LassoServices | Where-Object { $_ })) {
        try {
            $name = [string]$saved.Name
            if ($saved.WasRunning -isnot [bool] -or -not $name -or $saved.Start -notin @(2,3,4)) { throw 'Не удалось прочитать состояние службы Process Lasso.' }
            if (-not $saved.WasRunning) { continue }
            $service = Get-Service -Name $name -ErrorAction Stop
            if ($service.Status -eq 'Running') { continue }
            $start = Get-RegValue ('HKLM\SYSTEM\CurrentControlSet\Services\' + $name) 'Start'
            if ($service.Status -ne 'Stopped' -or $start.Kind -ne 'DWord' -or $start.Value -ne $saved.Start) {
                throw 'Состояние службы изменилось. Проверь тип запуска перед повтором.'
            }
            Start-Service -Name $name -ErrorAction Stop
            if ((Get-Service -Name $name -ErrorAction Stop).Status -ne 'Running') { throw 'Запуск не подтвердился.' }
            Log OK ('Снова работает ' + $name)
        } catch { Log ERR ('Process Lasso — ' + $saved.Name + '. ' + $_.Exception.Message) }
    }
}

function Undo-Tasks($St) {
    Section 'Задачи Windows'
    $n = 0
    $bad = 0
    foreach ($t in @($St.Tasks | Where-Object { $_ })) {
        $p = ([string]$t).Split('|')
        try {
            $task = Get-ScheduledTask -TaskPath $p[0] -TaskName $p[1] -ErrorAction Stop
            if ([string]$task.State -eq 'Disabled') {
                [void](Enable-ScheduledTask -TaskPath $p[0] -TaskName $p[1] -ErrorAction Stop)
                $task = Get-ScheduledTask -TaskPath $p[0] -TaskName $p[1] -ErrorAction Stop
            }
            if ([string]$task.State -notin @('Ready','Queued','Running')) {
                throw 'Не удалось подтвердить, что задача включена.'
            }
            $n++
        } catch {
            $bad++
            Log INFO ($t + ' — ' + $_.Exception.Message)
        }
    }
    if ($n -eq 0 -and $bad -eq 0) { Log SKIP 'Задачи планировщика не выключались' }
    elseif ($bad -eq 0) { Log OK ('Задачи планировщика включены обратно (' + $n + ')') }
    else { Log ERR ('Задачи планировщика: не включилось ' + $bad) }
}

function Undo-Power($St) {
    Section 'Питание'
    $owned = @(@($St.OwnedSchemes) + @([string]$St.GameScheme, [string]$St.NewScheme)) | Where-Object { $_ }
    try {
        if ($St.OldScheme -or @($owned).Count -gt 0) {
            $active = Get-ActiveScheme
            $change = (@($owned) -contains $active)
            if (-not $active) { Log ERR 'Активная схема неизвестна: свои схемы не удаляю' }
            else {
                $restored = $true
                if ($change) {
                    $old = [string]$St.OldScheme
                    $fallback = (-not $old -or -not (Test-SchemeExists $old))
                    if ($fallback) {
                        $old = '381b4222-f694-41f0-9685-ff5bb260df2e'
                        if (-not (Test-SchemeExists $old)) { throw 'Прежняя и сбалансированная схемы отсутствуют.' }
                    }
                    $r = Invoke-Native 'powercfg.exe' @('/setactive', $old)
                    $restored = ($r.Code -eq 0 -and (Get-ActiveScheme) -eq $old)
                    if ($restored -and $fallback) { Log INFO ('Прежней схемы нет. Включена «Сбалансированная» — ' + $old) }
                    elseif ($restored) { Log OK ('Прежняя схема питания снова включена — ' + $old) }
                    else { Log ERR 'Не удалось вернуть прежнюю схему: схемы BOOST оставлены для повторного отката' }
                } else { Log INFO 'Активная схема выбрана вне BOOST; сохраняю её' }
                if ($restored) {
                    foreach ($g in @($owned | Select-Object -Unique)) {
                        $current = Get-ActiveScheme
                        if (-not $current) { throw 'Активная схема неизвестна, удаление остановлено.' }
                        if ($g -eq $current -or -not (Test-SchemeExists $g)) { continue }
                        $d = Invoke-Native 'powercfg.exe' @('/delete', $g)
                        if ($d.Code -ne 0 -or (Test-SchemeExists $g)) { Log ERR ('Не удалось удалить схему BOOST: ' + $g) }
                        else { Log OK ('Удалена схема BOOST: ' + $g) }
                    }
                }
            }
        } else { Log SKIP 'Схемы питания BOOST не создавались' }
    } catch { Log ERR ('Откат схем питания не завершён. ' + $_.Exception.Message) }
    if ($St.HiberWasOn) {
        $h = Invoke-Native 'powercfg.exe' @('/hibernate', 'on')
        if ($h.Code -eq 0) { Log OK 'Гибернация включена обратно' } else { Log ERR ('Гибернация: ' + $h.Out) }
    }
    $n = 0
    $bad = 0
    $devs = @($St.PowerDevs | Where-Object { $_ })
    if ($devs.Count -gt 0) {
        try {
            $items = @(Get-CimInstance -Namespace 'root/wmi' -ClassName MSPower_DeviceEnable -ErrorAction Stop)
            foreach ($it in $items) {
                if ($devs -notcontains [string]$it.InstanceName -or $it.Enable -isnot [bool] -or $it.Enable) { continue }
                try { [void](Set-CimInstance -InputObject $it -Property @{ Enable = $true } -ErrorAction Stop) }
                catch { Log INFO ([string]$it.InstanceName + ' — ' + $_.Exception.Message) }
            }
            $enabled = @(Get-CimInstance -Namespace 'root/wmi' -ClassName MSPower_DeviceEnable -ErrorAction Stop |
                Where-Object { $_.Enable -is [bool] -and $_.Enable } | ForEach-Object { [string]$_.InstanceName })
            foreach ($name in $devs) {
                if ($enabled -contains $name) { $n++ }
                else { $bad++; Log INFO ('Устройство недоступно или изменение не подтверждено — ' + $name) }
            }
            if ($bad -eq 0) { Log OK ('Экономия энергии устройств как была (' + $n + ')') }
            else { Log ERR ('Экономия энергии не подтверждена у ' + $bad + ' устройств. Подключи их и повтори откат.') }
        } catch { Log ERR ('Параметры питания устройств не проверены. ' + $_.Exception.Message) }
    }
}

function Undo-Bcd($St) {
    Section 'Загрузчик'
    $list = @()
    if ($St.Bcd) { $list = @($St.Bcd.PSObject.Properties) }
    if ($list.Count -eq 0) { Log SKIP 'Загрузчик не менялся'; return }
    $need = @()
    foreach ($p in $list) {
        try {
            $now = Get-BcdValue $p.Name
            if (Test-BcdEqual $now $p.Value.Old) { Log SKIP ($p.Name + ': исходное значение уже восстановлено'); continue }
            if (-not (Test-BcdEqual $now $p.Value.New)) { throw 'Параметр изменился после BOOST. Текущее значение сохранено.' }
            $need += $p
        } catch { Log ERR ($p.Name + ': ' + $_.Exception.Message) }
    }
    if (-not $need.Count) { return }
    if (-not (Suspend-BitLockerOnce)) { Log ERR 'Загрузчик не возвращаю: BitLocker не встал на паузу. Запусти откат ещё раз'; return }
    foreach ($p in $need) {
        try {
            if (-not (Test-BcdEqual (Get-BcdValue $p.Name) $p.Value.New)) { throw 'Значение изменилось при откате. Повтори проверку.' }
            if (Set-BcdItem $p.Name $p.Value.Old) { Log OK ($p.Name + ': как было (после перезагрузки)') }
            else { Log ERR ($p.Name + ': bcdedit не принял') }
        } catch { Log ERR ($p.Name + ': ' + $_.Exception.Message) }
    }
}

function Install-NvidiaDbFile($Entry) {
    if ($Entry.Existed) { [IO.File]::Replace($Entry.Ready, $Entry.Dest, $Entry.Previous) }
    else { [IO.File]::Move($Entry.Ready, $Entry.Dest) }
}

function Undo-Nvidia($St) {
    Section 'Видеокарта'
    if (-not $St.NvDrs) { Log SKIP 'Профиль NVIDIA не менялся'; return }
    if (-not (Test-Path -LiteralPath $DrsBackup)) { Log ERR 'Бэкап NVIDIA отсутствует: восстановление не выполнено'; return }
    if (-not (Test-NvidiaBackupFiles $DrsBackup)) { Log ERR 'Бэкап NVIDIA не прошёл проверку целостности'; return }
    try { $files = @(Get-ChildItem -LiteralPath $DrsBackup -File -Filter '*.bin' -ErrorAction Stop) }
    catch { Log ERR ('Файлы NVIDIA недоступны. ' + $_.Exception.Message); return }
    if ($files.Count -eq 0) { Log ERR 'Бэкап NVIDIA пуст: восстановление не выполнено'; return }
    $now = ''
    try { $now = [string](@(Get-CimInstance Win32_VideoController -ErrorAction Stop | Where-Object { [string]$_.Name -match 'NVIDIA' })[0].DriverVersion) } catch {}
    if (-not $now -or -not $St.NvDriver -or $now -ne [string]$St.NvDriver) {
        Log ERR 'Драйвер NVIDIA с тех пор обновили, старые настройки ему не подойдут. Панель NVIDIA > Управление параметрами 3D > «Восстановить»'
        return
    }
    $svc = 'NVDisplay.ContainerLocalSystem'
    $restart = $false
    $keep = $false
    $stage = $null
    $applied = @()
    try {
        # Keep replacements and originals on the same volume. Do not mix in extra DRS files.
        $root = Get-Item -LiteralPath $DrsDir -Force -ErrorAction Stop
        if (-not $root.PSIsContainer -or ($root.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Папка базы недоступна.' }
        $stage = Join-Path $DrsDir ('.boost-' + [guid]::NewGuid().ToString('N'))
        [void][IO.Directory]::CreateDirectory($stage)
        $plan = @()
        foreach ($f in $files) {
            $ready = Join-Path $stage $f.Name
            $hash = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256 -ErrorAction Stop).Hash
            Copy-Item -LiteralPath $f.FullName -Destination $ready -ErrorAction Stop
            if ((Get-FileHash -LiteralPath $ready -Algorithm SHA256 -ErrorAction Stop).Hash -ne $hash) { throw ('Ошибка подготовки ' + $f.Name) }
            $plan += @{Ready=$ready; Dest=(Join-Path $DrsDir $f.Name); Previous=($ready+'.old'); Hash=$hash}
        }
        if (-not (Test-NvidiaBackupFiles $DrsBackup)) { throw 'Копия NVIDIA изменилась во время подготовки.' }
        $status = [string](Get-Service -Name $svc -ErrorAction Stop).Status
        if ($status -eq 'Running') {
            $restart = $true
            Stop-Service -Name $svc -ErrorAction Stop -WarningAction SilentlyContinue
        } elseif ($status -ne 'Stopped') { throw ('Служба в переходном состоянии ' + $status) }
        if ((Get-Service -Name $svc -ErrorAction Stop).Status -ne 'Stopped') { throw 'Остановка службы не подтверждена.' }
        foreach ($entry in $plan) {
            $entry.Existed = Test-Path -LiteralPath $entry.Dest -ErrorAction Stop
            if ($entry.Existed) {
                $file = Get-Item -LiteralPath $entry.Dest -Force -ErrorAction Stop
                if ($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw ('Нужен обычный файл ' + $entry.Dest) }
                $entry.OldHash = (Get-FileHash -LiteralPath $entry.Dest -Algorithm SHA256 -ErrorAction Stop).Hash
            }
        }
        foreach ($entry in $plan) {
            if ($entry.Hash -eq $entry.OldHash) { continue }
            $applied += $entry
            Install-NvidiaDbFile $entry
            if ((Get-FileHash -LiteralPath $entry.Dest -Algorithm SHA256 -ErrorAction Stop).Hash -ne $entry.Hash) { throw ('Не совпала копия ' + $entry.Dest) }
        }
        Log OK 'Профиль NVIDIA как был до BOOST'
    } catch {
        Log ERR ('NVIDIA. ' + $_.Exception.Message)
        [array]::Reverse($applied)
        foreach ($entry in $applied) {
            try {
                if ($entry.Existed) {
                    if ([IO.File]::Exists($entry.Previous)) {
                        if ([IO.File]::Exists($entry.Dest)) { [IO.File]::Replace($entry.Previous, $entry.Dest, ($entry.Ready+'.rejected')) }
                        else { [IO.File]::Move($entry.Previous,$entry.Dest) }
                    }
                    if ((Get-FileHash -LiteralPath $entry.Dest -Algorithm SHA256 -ErrorAction Stop).Hash -ne $entry.OldHash) { throw 'Прежняя версия не подтверждена.' }
                } elseif (-not [IO.File]::Exists($entry.Ready) -and [IO.File]::Exists($entry.Dest)) {
                    [IO.File]::Move($entry.Dest,$entry.Ready)
                }
            } catch {
                $keep = $true
                Log ERR ('Не удалось вернуть ' + $entry.Dest + '. Файлы сохранены в ' + $stage + '. ' + $_.Exception.Message)
            }
        }
        if ($applied.Count -and -not $keep) { Log INFO 'Изменённые файлы базы NVIDIA возвращены к состоянию перед попыткой отката.' }
    } finally {
        if ($stage -and -not $keep -and [IO.Directory]::Exists($stage)) {
            try { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction Stop }
            catch { Log INFO ('Временные файлы NVIDIA остались в ' + $stage) }
        }
        if ($restart) {
            try {
                if ((Get-Service -Name $svc -ErrorAction Stop).Status -ne 'Running') { Start-Service -Name $svc -ErrorAction Stop -WarningAction SilentlyContinue }
                if ((Get-Service -Name $svc -ErrorAction Stop).Status -ne 'Running') { throw 'Запуск не подтвердился.' }
            } catch { Log ERR ('Служба NVIDIA не запущена. ' + $_.Exception.Message) }
        }
    }
}

function Undo-Misc($St) {
    Section 'Defender, память, меню, монитор'
    if ($St.DefenderOld) {
        try {
            $old = $St.DefenderOld
            $current = Get-MpPreference -ErrorAction Stop
            if ($null -eq $old.ScanAvgCPULoadFactor -or $old.EnableLowCpuPriority -isnot [bool] -or
                $null -eq $current.ScanAvgCPULoadFactor -or $current.EnableLowCpuPriority -isnot [bool]) {
                throw 'Нет полных данных для восстановления.'
            }
            if ($current.ScanAvgCPULoadFactor -eq $old.ScanAvgCPULoadFactor -and $current.EnableLowCpuPriority -eq $old.EnableLowCpuPriority) {
                Log SKIP 'Параметры нагрузки Defender уже соответствуют исходным.'
            } elseif ($current.ScanAvgCPULoadFactor -notin @($old.ScanAvgCPULoadFactor,25) -or $current.EnableLowCpuPriority -notin @($old.EnableLowCpuPriority,$true)) {
                throw 'Параметры изменились после BOOST. Новые значения сохранены.'
            } else {
                Set-MpPreference -ScanAvgCPULoadFactor ([int]$old.ScanAvgCPULoadFactor) -EnableLowCpuPriority $old.EnableLowCpuPriority -ErrorAction Stop
                $check = Get-MpPreference -ErrorAction Stop
                if ($check.ScanAvgCPULoadFactor -ne $old.ScanAvgCPULoadFactor -or $check.EnableLowCpuPriority -isnot [bool] -or
                    $check.EnableLowCpuPriority -ne $old.EnableLowCpuPriority) { throw 'Исходная нагрузка проверки не подтверждена.' }
                Log OK 'Defender: нагрузка проверки как была'
            }
        } catch { Log ERR ('Defender: ' + $_.Exception.Message) }
    }
    $ex = @((@($St.DefExcl) + @($St.PendingDefExcl)) | Where-Object { $_ } | Select-Object -Unique)
    if ($ex.Count -gt 0) {
        try {
            $current = @((Get-MpPreference -ErrorAction Stop).ExclusionPath)
            $remove = @($ex | Where-Object { $current -contains $_ })
            if ($remove.Count) { Remove-MpPreference -ExclusionPath $remove -ErrorAction Stop }
            $after = @((Get-MpPreference -ErrorAction Stop).ExclusionPath)
            if (@($ex | Where-Object { $after -contains $_ }).Count) { throw 'Остались исключения из списка BOOST.' }
            Log OK ('Убраны исключения Defender, добавленные BOOST. Всего ' + $remove.Count)
        } catch { Log ERR ('Исключения Defender: ' + $_.Exception.Message) }
    }
    Undo-MemoryCompression $St
    if ($St.ClassicMenu) {
        $root = 'HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
        $sub = $root + '\InprocServer32'
        try {
            $original = Get-RegValue $sub ''
            if ($original -and ($original.Kind -ne 'String' -or $original.Value -cne '')) {
                Log INFO 'Меню изменилось после BOOST. Текущее значение сохранено.'
            } else {
                if ($original) { Remove-RawReg $sub '' }
                # Delete only an empty leaf. Never recursively remove the CLSID or other values.
                $base = Open-RegBase ([Microsoft.Win32.RegistryHive]::CurrentUser)
                try {
                    $parent = $base.OpenSubKey($root.Substring(5), $true)
                    if ($parent) {
                        try {
                            $leaf = $parent.OpenSubKey('InprocServer32')
                            if ($leaf) {
                                try { $empty = $leaf.SubKeyCount -eq 0 -and $leaf.ValueCount -eq 0 } finally { $leaf.Close() }
                                if ($empty) { $parent.DeleteSubKey('InprocServer32',$false) }
                            }
                        } finally { $parent.Close() }
                    }
                } finally { $base.Close() }
                Log OK 'Настройка классического меню возвращена'
            }
        } catch { Log ERR ('Меню правой кнопки: ' + $_.Exception.Message) }
    }
    if ($St.Monitor) {
        try {
            $rr = Get-RefreshRate
            if (-not $rr -or ($St.Monitor.DisplayId -and $rr.DisplayId -ne $St.Monitor.DisplayId)) {
                Log ERR 'Исходный монитор недоступен. Подключи его как основной и повтори откат.'
            } elseif ($rr.Current -eq [int]$St.Monitor.New -and $rr.W -eq [int]$St.Monitor.W -and $rr.H -eq [int]$St.Monitor.H) {
                if (-not $St.Monitor.DisplayId -and -not (Ask 'Вернуть частоту основного монитора из прежней версии BOOST?' 'В копии нет идентификатора дисплея. Подтверди, что подключён тот же монитор.' 'Вернуть' 'Оставить' 2)) {
                    Log SKIP 'Частота оставлена по твоему выбору.'
                } elseif ((Set-RefreshRate ([int]$St.Monitor.Old)) -and (Get-RefreshRate).Current -eq [int]$St.Monitor.Old) {
                    Log OK ('Частота монитора как была: ' + $St.Monitor.Old + ' Гц')
                } else { Log ERR 'Не удалось подтвердить исходную частоту монитора.' }
            } else { Log SKIP 'Частоту монитора с тех пор меняли, оставляю как есть' }
        } catch { Log ERR ('Частота монитора: ' + $_.Exception.Message) }
    }
}

function Undo-Info($St) {
    Section 'Что откат не возвращает'
    $apps = @($St.RemovedApps | Where-Object { $_ })
    if ($apps.Count -gt 0) {
        Log INFO ('Удалённые приложения: ' + ($apps -join ', '))
        Log INFO 'Сами они не вернутся: нужные ставятся бесплатно из Microsoft Store (поиск по названию).'
    }
    foreach ($pending in @($St.PendingAppRemovals | Where-Object { $_ })) {
        Log INFO ('Результат удаления не подтверждён: ' + ([string]$pending).Split('|')[0])
    }
    if ($St.OneDriveRemoved) { Log INFO 'OneDrive удалялся: поставить заново можно с microsoft.com/onedrive, файлы в папке OneDrive на месте.' }
    $pr = @($St.Programs | Where-Object { $_ })
    if ($pr.Count -gt 0) {
        Log INFO ('Программы из меню остались: ' + ($pr -join ', ') + '. Удалить можно в Параметры > Приложения.')
        Log INFO ('Папка «' + (Split-Path -Leaf $ProgDir) + '» на рабочем столе оставлена, её можно удалить руками.')
    }
    Log INFO 'Временные файлы, которые BOOST почистил, не возвращаются (это мусор).'
}

function Main {
    if (-not (Test-Admin)) { Request-Admin; return 3 }
    Set-NoQuickEdit
    Show-Head 'ОТКАТ'
    $St = Read-BoostState
    if (-not $St -and (Test-Path -LiteralPath $RegFile)) { throw 'Файл состояния отсутствует. Проверь state.json и его .bak.' }
    if (-not $St -or $St.RolledBack) {
        Write-Host ''
        Write-Host '  Откатывать нечего: BOOST не запускали или откат уже сделан.' -ForegroundColor Yellow
        Wait-Key
        return 0
    }
    Write-Host ''
    Write-Host ('  Вернёт Windows как было до ' + $BR.Pack + ': каждое значение из бэкапа, службы, задачи,') -ForegroundColor White
    Write-Host '  питание, загрузчик, профиль видеокарты, игровой режим и самопроверку.' -ForegroundColor White
    Write-Host '  Программы из меню и удалённые приложения не возвращает, об этом будет в логе.' -ForegroundColor DarkGray
    function Get-GpuRollbackPreview($Rg) {
        foreach ($entry in @($Rg.Items)) {
            if ($entry.Path -ine 'HKCU\Software\Microsoft\DirectX\UserGpuPreferences' -or $entry.Name -notmatch '\.exe$') { continue }
            $date='дата исходной копии неизвестна'
            if ($entry.CapturedAt) {
                try { $date=([datetime]$entry.CapturedAt).ToLocalTime().ToString('dd.MM.yyyy HH:mm:ss') } catch {}
            }
            $target=if ($entry.Existed) { '«' + [string]$entry.Value + '»' } else { 'удалить запись, которой не было до настройки' }
            'GPU Windows · вся строка профиля · ' + $entry.Name + ' · ' + $date + ' → ' + $target
        }
    }

    $Rg = Read-RegistryBackup
    $reviewed = ConvertTo-Json -InputObject @($St, $Rg) -Depth 14 -Compress
    $gpuPreview=@(Get-GpuRollbackPreview $Rg)
    if ($gpuPreview.Count) {
        Write-Host '  Общий откат вернёт всю запись Windows. Копии из личных профилей игр остаются отдельными.' -ForegroundColor Yellow
        foreach ($line in $gpuPreview) { Write-Host ('  ' + $line) }
    }
    if (-not (Ask 'Откатываем?' '' 'Откатить' 'Отмена' 2)) { return 2 }

    Enter-BoostLock
    $St = Read-BoostState
    if (-not $St) { throw 'Файл состояния недоступен.' }
    if ($St.RolledBack) { Write-Host '  Откат уже выполнен.'; return 0 }
    $Rg = Read-RegistryBackup
    if ((ConvertTo-Json -InputObject @($St, $Rg) -Depth 14 -Compress) -cne $reviewed) {
        throw 'Состояние BOOST изменилось после предпросмотра. Повтори откат.'
    }
    if ($St.PendingRestorePoint) { Resume-BoostRestorePoint $St }
    Section ('Откат · ' + (Get-Date -Format 'dd.MM.yyyy HH:mm'))
    # Игровой режим: открытое окно режима выключится само по флагу
    if (Test-Path -LiteralPath $GameFile) {
        try { [IO.File]::WriteAllText($GameFlag, 'off') } catch {}
        Start-Sleep -Seconds 3
    }
    try {
        $names = @($TaskGame,$TaskAuto,$TaskReset,$TaskAfter)
        foreach ($task in @(Get-ScheduledTask -TaskPath '\' -ErrorAction Stop | Where-Object { $names -contains $_.TaskName })) {
            Unregister-ScheduledTask -TaskPath '\' -TaskName $task.TaskName -Confirm:$false -ErrorAction Stop
        }
        if (@(Get-ScheduledTask -TaskPath '\' -ErrorAction Stop | Where-Object { $names -contains $_.TaskName }).Count) {
            throw 'В планировщике остались задачи BOOST.'
        }
        Log OK 'Задачи BOOST удалены или уже отсутствуют'
    } catch { Log ERR ('Не удалось подтвердить удаление задач BOOST: ' + $_.Exception.Message) }
    $shortcut = Join-Path $Desktop ($GameName + '.lnk')
    try {
        if (Test-Path -LiteralPath $shortcut -ErrorAction Stop) { Remove-Item -LiteralPath $shortcut -Force -ErrorAction Stop }
    } catch { Log ERR ('Ярлык игрового режима: ' + $_.Exception.Message) }
    if (Test-Path -LiteralPath $GameFile) {
        try { [void](Game-Off $St) }
        catch { Log ERR ('Возврат временного лимита загрузок не завершён: '+$_.Exception.Message) }
    }
    Remove-Item -LiteralPath $GameFlag -Force -ErrorAction SilentlyContinue

    if ($Rg -and $Rg.Items) { Undo-Registry $Rg } else { Log SKIP 'Значения реестра не менялись' }
    if ($St.LassoServices) { Undo-LassoServices $St }
    Undo-Tasks $St
    Undo-Power $St
    Undo-Bcd $St
    Undo-Nvidia $St
    Undo-RtssFrameLimit $St
    Undo-Misc $St
    Undo-Info $St

    Write-LogFile ''
    if ($Count.ERR -eq 0) {
        Set-StateProp $St 'RolledBack' $true
        Set-StateProp $St 'RolledBackAt' (Get-Date).ToString('o')
        Save-StateObj $St
        Add-BoostHistory 'system' 'Выполнен откат' 'Исходные значения отслеживаемых параметров восстановлены.'
        Remove-Item -LiteralPath (Join-Path $Desktop ($RollbackName + '.lnk')) -Force -ErrorAction SilentlyContinue
        Write-LogFile ('Откат готов, ошибок нет. Папка ' + $P3Root + ' с логом осталась.')
        Write-Host ''
        Write-Host '  Откат готов, ошибок нет.' -ForegroundColor Green
    } else {
        Add-BoostHistory 'system' 'Неполный откат' ('Ошибок в журнале · '+$Count.ERR) '' 'error'
        Write-LogFile ('Откат прошёл с ошибками: ' + $Count.ERR + '. Ярлык отката оставлен, можно запустить ещё раз.')
        Write-Host ''
        Write-Host ('  Откат прошёл, ошибок: ' + $Count.ERR + '. Ярлык отката оставлен, его можно запустить ещё раз.') -ForegroundColor Yellow
        Write-Host '  Если не поможет: точка восстановления BOOST (Панель управления > Восстановление).' -ForegroundColor DarkGray
    }
    Write-LogFile $BR.Title
    if (Ask 'Перезагрузить компьютер сейчас?' 'Нужно, чтобы всё вернулось.' 'Перезагрузить сейчас' 'Позже' 2) {
        [void](Invoke-Native 'shutdown.exe' @('/r', '/t', '10'))
        Write-Host ''
        Write-Host '   Перезагрузка через 10 секунд...' -ForegroundColor Yellow
        Start-Sleep -Seconds 3
    } else { Wait-Key '  Не забудь перезагрузить компьютер. Нажми любую клавишу, чтобы закрыть окно...' }
    if ($Count.ERR -gt 0) { return 1 }
    return 0
}

$code = 1
try { $code = Main | Select-Object -Last 1 }
catch {
    Write-Host ('  Ошибка: ' + $_.Exception.Message) -ForegroundColor Red
    Write-LogFile ('[ОШИБ] Откат прерван: ' + $_.Exception.Message)
    Wait-Key
}
Exit-BoostLock
[Environment]::Exit([int]$code)
'@

# ---------------------------------------------------------------------
#  Игровой режим: клик включает, второй клик выключает. Пока включён,
#  окно свёрнуто и следит за игрой; закрыл игру, режим выключился сам
# ---------------------------------------------------------------------
$GameBody = @'
# BOOST_GAME_OPTIONS_V1
# BOOST_GAME_OPTIONS_V2
# BOOST_AUTO_V1
# BOOST_GAME_STATUS_V1
# BOOST_GAME_LISTS_V1
# BOOST_KEEP_BROWSERS_V1
function ConvertTo-GamePath($Value) {
    if ($Value -isnot [string] -or $Value -notmatch '^(?:[a-z]:[\\/]|\\\\[^\\]+\\[^\\]+\\).+\.exe$') { return '' }
    try { return [IO.Path]::GetFullPath($Value) } catch { return '' }
}

function Get-GameLibrary($St) {
    $paths = @($St.GameProfiles | ForEach-Object { ConvertTo-GamePath $_.Path })
    try {
        $library = Join-Path $env:LOCALAPPDATA 'playsin boost\library.json'
        if ([IO.File]::Exists($library) -and (Get-Item -LiteralPath $library).Length -le 1MB) {
            $raw = [IO.File]::ReadAllText($library,[Text.Encoding]::UTF8)
            if ($raw.TrimStart().StartsWith('[')) {
                $entries = ConvertFrom-Json -InputObject $raw
                $paths += @(foreach ($entry in $entries) { ConvertTo-GamePath $entry })
            }
        }
    } catch { Write-GameLog 'Не удалось прочитать библиотеку игр приложения.' }
    return @($paths | Where-Object { $_ } | Select-Object -Unique)
}

function Receive-AutoGameRequest {
    # Take the immutable request once. Never open or run the supplied executable.
    $source = Join-Path $P3Root 'auto-request.json'
    $claimed = Join-Path $P3Root ('auto-claimed-' + [guid]::NewGuid().ToString('N') + '.json')
    [IO.File]::Move($source,$claimed)
    try {
        $file = Get-Item -LiteralPath $claimed -Force
        $age = ([DateTime]::UtcNow - $file.LastWriteTimeUtc).TotalSeconds
        if (($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $file.Length -gt 64KB -or $age -lt 0 -or $age -ge 60) { throw 'Запрос игрового режима устарел или повреждён.' }
        $raw = [IO.File]::ReadAllText($claimed,[Text.Encoding]::UTF8)
        if (-not $raw.TrimStart().StartsWith('{')) { throw 'Ожидался запрос игрового режима.' }
        $request = ConvertFrom-Json -InputObject $raw
        if ($request.Schema -isnot [int] -and $request.Schema -isnot [long] -or $request.Schema -ne 1 -or
            $request.Power -isnot [bool] -or $request.Downloads -isnot [bool] -or $request.Close -isnot [bool]) {
            throw 'Неверные параметры автоматического игрового режима.'
        }
        if (($null -ne $request.Eco -and $request.Eco -isnot [bool]) -or
            ($null -ne $request.KeepBrowsers -and $request.KeepBrowsers -isnot [bool]) -or
            ($null -ne $request.ClosePrograms -and (!(Test-GamePrograms $request.ClosePrograms 'close') -or !$request.ClosePrograms.Count))) {
            throw 'Проверь личный список программ игры.'
        }
        $request.Path = ConvertTo-GamePath $request.Path
        if (-not $request.Path) { throw 'Не указан полный путь к игре.' }
        return $request
    } finally { [IO.File]::Delete($claimed) }
}

function Get-GameProcs($St, [string]$AutoPath='', $Library=@(), $Candidates=$null) {
    $names=@($St.GameProcs | Where-Object { $_ } | ForEach-Object { ([string]$_) -replace '\.exe$', '' })
    $roots=@($St.GameRoots | Where-Object { $_ } | ForEach-Object { ([string]$_).TrimEnd('\') + '\' })
    $ignore='^(RiotClient.*|EpicGamesLauncher|EpicWebHelper|steam|steamwebhelper|steamservice|CrashReportClient|UnrealCEFSubProcess|vgtray|vgc|EasyAntiCheat|EasyAntiCheat_EOS|BEService|Battle\.net|Agent|UnityCrashHandler\d*|wallpaper(?:32|64)?|wallpaper_engine|webwallpaper32|ui32)$'
    $session=[Diagnostics.Process]::GetCurrentProcess().SessionId
    $target=[IO.Path]::GetFileNameWithoutExtension($AutoPath)
    $known=@($Library | Where-Object { $_ } | ForEach-Object { [IO.Path]::GetFileNameWithoutExtension($_) })
    $byName=@()
    $query=@{ErrorAction='SilentlyContinue'}
    if ($AutoPath) { $query.Name=[Management.Automation.WildcardPattern]::Escape($target) }
    foreach ($p in @(Get-Process @query)) {
        try {
            if ($null -ne $p.SessionId -and $p.SessionId -ne $session) { continue }
            $n=[string]$p.ProcessName
            if ($AutoPath) {
                if ($n -ine $target) { continue }
                try { $actualPath=[string]$p.Path } catch { $actualPath='' }
                if ([string]::Equals($actualPath,$AutoPath,[StringComparison]::OrdinalIgnoreCase)) { $p }
                elseif (-not $actualPath -and $null -ne $Candidates) { [void]$Candidates.Add($p) }
                continue
            }
            if ($known -contains $n -and $Library -contains $p.Path) { $p; continue }
            if ($n -match $ignore -or $n -in @('java','javaw') -or $known -contains $n) { continue }
            $visible=([long]$p.MainWindowHandle -ne 0)
            if (-not $visible -and $names -notcontains $n -and $n -notlike 'FiveM*') { continue }
            $path=[string]$p.Path
            if (-not $path -or $path -match '\\wallpaper_engine\\') { continue }
            $rootMatch=$false
            foreach ($r in $roots) { if ($path.StartsWith($r,[StringComparison]::OrdinalIgnoreCase)) { $rootMatch=$true; break } }
            if ($names -contains $n -and $visible) { $byName+=$p; continue }
            if ($null -eq $Candidates) { continue }
            $why=if ($n -like 'FiveM*') { 'совпадение имени FiveM*' }
                elseif ($names -contains $n) { 'известное имя EXE без окна' }
                elseif ($rootMatch -and $visible) { 'окно в папке игр' }
                else { '' }
            if ($why) { [void]$Candidates.Add(@{Path=$path; Id=[int]$p.Id; Reason=$why}) }
        } catch { continue }
    }
    # Full paths from the library and confirmed selections were emitted first.
    foreach ($p in $byName) { $p }
}

function Read-GameHotkey {
    try { if ([Console]::KeyAvailable) { return [string][Console]::ReadKey($true).KeyChar } } catch {}
    return ''
}

function Get-AutoGameOptions($St,$Request) {
    # Personal close targets come from a fixed allow-list. Auto mode never forces closure.
    $options = @{ GameForceClose=$false; GamePurge=$false; GameClose=@(); GameScheme=''; GameDownloadPercent=0; NewScheme=$St.NewScheme }
    $options.Requested = @{Power=[bool]$Request.Power; Downloads=[bool]$Request.Downloads; Close=[bool]$Request.Close}
    if ($Request.Power) { $options.GameScheme = Get-GamePowerScheme $St; $options.X3dGameScheme=$St.X3dGameScheme }
    if ($Request.Downloads -and [int]$St.GameDownloadPercent -eq 10) { $options.GameDownloadPercent = 10 }
    if ($Request.Close) {
        if ($null -ne $Request.ClosePrograms) {
            if (!(Test-GamePrograms $Request.ClosePrograms 'close') -or !$Request.ClosePrograms.Count) { throw 'Проверь список программ этой игры.' }
            $options.GameClose=@($Request.ClosePrograms)
        } else { $options.GameClose = @($St.GameClose | Where-Object { $_ }) }
    }
    if ($Request.Eco -is [bool] -and $Request.Eco) {
        $options.GameEco=@($St.GameEco | Where-Object { $_ })
        if ($Request.KeepBrowsers -eq $true) {
            $browsers=@('chrome','msedge','firefox','brave','opera','vivaldi','Yandex')
            $options.GameEco=@($options.GameEco | Where-Object { $browsers -notcontains $_ })
            $options.KeepBrowsers=$true
        }
        $options.GameProfiles=$St.GameProfiles
        $options.Requested.Eco=$true
    }
    return $options
}

function Save-ObservedGame($Process,[string]$Reason='') {
    $g = Read-Json $GameFile
    if (-not $g -or -not $g.PSObject.Properties['OldScheme']) { throw 'Журнал игрового режима недоступен.' }
    $path = ''
    try { $path = [string]$Process.Path } catch {}
    Set-StateProp $g 'GamePath' $path
    Set-StateProp $g 'DetectionReason' $Reason
    Set-StateProp $g 'ProcessId' ([int]$Process.Id)
    Set-StateProp $g 'ProcessName' ([string]$Process.ProcessName)
    Write-GameJournal $g
    $script:GameSnapshot=$g
    if ($Process) { Write-GameLog ('Игра ' + $g.ProcessName + ', PID ' + $g.ProcessId) }
    else { Write-GameLog $Reason }
}

function Test-Islc {
    return (@(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like '*standby list cleaner*' -or $_.ProcessName -like 'ISLC*' }).Count -gt 0)
}

function Game-On($St, [string]$AutoPath='', $Process=$null) {
    $game=Get-GamePowerScheme $St
    $before=''
    if ($game -and (Test-OnAc)) {
        $before=Get-ActiveScheme
        if (-not $before) { throw 'Не определена исходная схема питания. Игровой режим не запущен.' }
    }
    $actions=[ordered]@{ Power=''; Downloads=''; Close=''; Rtss=''; Memory='' }
    $g=[ordered]@{ Sign=$BR.Sign; On=$true; At=[datetime]::UtcNow.ToString('o'); OldScheme=$before; GameScheme=''; PowerResult=''; DownloadResult=''
        RecoverySchema=1;RecoveryRevision=0;RecoveryState=''
        SessionId=[guid]::NewGuid().ToString('N'); Phase='starting'; Actions=$actions; Detail='Подготовка игрового режима'; Partial=$false; Skipped=@(); EcoResult=''
        GamePath=$AutoPath; ProcessId=[int]$Process.Id; ProcessName=[string]$Process.ProcessName }
    if ($AutoPath) { $g.AutoPath=$AutoPath }
    if ($StateFile -and [IO.File]::Exists($StateFile)) {
        $g.RecoveryState=(Get-GameDigest ([IO.File]::ReadAllBytes($StateFile)))
    }
    # The first write is recovery data only. The desktop waits for Phase=ready.
    Write-GameJournal $g
    $script:GameSnapshot=$g
    $action='Downloads'
    try {
        if ([int]$St.GameDownloadPercent -gt 0) {
            Start-GameDownloads $St $g
            if ($g.DownloadPolicy) { $actions.Downloads='Фоновые загрузки Windows · лимит ' + $g.DownloadPolicy.Applied + '%.' }
            else { $g.Partial=$true; $g.Skipped+=@($action); $actions.Downloads='Лимит загрузок пропущен. ' + $g.DownloadReason }
        } elseif ($St.Requested.Downloads) { $g.Partial=$true; $g.Skipped+=@($action); $actions.Downloads='Лимит загрузок не настроен.' }
        $action='Rtss'
        if ($St.RtssFrameLimit -and [uint32]$St.RtssFrameLimit.New -gt 0 -and $St.FrameLimit.Backend -eq 'RTSS') {
            if (Get-Process -Name RTSS -ErrorAction SilentlyContinue) { $actions.Rtss='RTSS уже запущен.' }
            else {
                $exe=Join-Path ([string]$St.RtssFrameLimit.Directory) 'RTSS.exe'
                if (Test-Path -LiteralPath $exe -PathType Leaf) {
                    Start-Process -FilePath $exe -WorkingDirectory ([string]$St.RtssFrameLimit.Directory) -WindowStyle Minimized -ErrorAction Stop
                    $actions.Rtss='Отправлена команда запуска RTSS.'
                } else { $g.Partial=$true; $g.Skipped+=@($action); $actions.Rtss='Запуск RTSS пропущен. Файл не найден.' }
            }
        }
        $action='Close'
        $close=@($St.GameClose | Where-Object { $_ })
        if ($close.Count) {
            $session=[Diagnostics.Process]::GetCurrentProcess().SessionId
            $procs=@(Get-Process -ErrorAction SilentlyContinue | Where-Object { $close -contains $_.ProcessName -and $_.Id -ne $g.ProcessId -and ($null -eq $_.SessionId -or $_.SessionId -eq $session) })
            foreach ($p in $procs) { try { [void]$p.CloseMainWindow() } catch {} }
            if ($procs.Count) { Start-Sleep -Seconds 3 }
            $left=@()
            foreach ($p in $procs) {
                try {
                    if (-not $AutoPath -and $St.GameForceClose -is [bool] -and $St.GameForceClose -and -not $p.HasExited) { Stop-Process -InputObject $p -Force -ErrorAction Stop }
                    if (-not $p.HasExited) { $left += $p.ProcessName }
                } catch { $left += $p.ProcessName }
            }
            $actions.Close=if ($procs.Count) { 'Закрыто процессов ' + ($procs.Count-$left.Count) + ' из ' + $procs.Count + '.' } else { 'Выбранные программы не запущены.' }
            if ($left.Count) {
                $g.Partial=$true; $g.Skipped+=@($action)
                $actions.Close+=' Закрытие не подтверждено · ' + (($left | Select-Object -Unique -First 8) -join ', ') + '.'
            }
            Write-Host ('   ' + $actions.Close)
        } elseif ($St.Requested.Close) { $g.Partial=$true; $g.Skipped+=@($action); $actions.Close='Программы для закрытия не выбраны.' }
        $action='Eco'
        if ($St.GameEco) { Start-GameEco $St $g }
        elseif ($St.KeepBrowsers) { $actions.Eco='Браузеры исключены из EcoQoS. Других программ в списке нет.' }
        elseif ($St.Requested.Eco) { $g.Partial=$true; $g.Skipped+=@($action); $actions.Eco='Список EcoQoS пуст.' }
        if ($St.KeepBrowsers -and $St.GameEco) { $actions.Eco=([string]$actions.Eco+' Браузеры оставлены без изменений.').Trim() }
        $action='Power'
        if ($game) {
            if (-not $before -or -not (Test-OnAc)) { $g.Partial=$true; $g.Skipped+=@($action); $actions.Power='Схема питания сохранена. Нет подтверждённого питания от сети.' }
            elseif (-not (Test-SchemeExists $game)) { $g.Partial=$true; $g.Skipped+=@($action); $actions.Power='Игровая схема отсутствует.' }
            elseif ((Get-ActiveScheme) -ne $before) { $g.Partial=$true; $g.Skipped+=@($action); $actions.Power='Схема изменилась во время запуска. Переключение пропущено.' }
            elseif ($before -eq $game) { $actions.Power='Игровая схема уже была активна. Переключение не требуется.' }
            else {
                # Only a switch we are about to attempt can require a rollback.
                $g.GameScheme=$game
                Write-GameJournal $g
                $r=Invoke-Native 'powercfg.exe' @('/setactive', $game)
                $now=Get-ActiveScheme
                if (-not $now) { throw 'Не удалось проверить включение игровой схемы.' }
                if ($now -ne $game) {
                    $g.GameScheme=''
                    if ($r.Code -eq 0) { throw 'Не удалось проверить включение игровой схемы.' }
                    $g.Partial=$true; $g.Skipped+=@($action); $actions.Power='Не удалось включить игровую схему питания.'
                }
                elseif (Test-OnAc) { $actions.Power='Игровая схема питания включена.' }
                else {
                    Suspend-GameSnapshot $g
                    $back=Invoke-Native 'powercfg.exe' @('/setactive', [string]$g.OldScheme)
                    if ($back.Code -ne 0 -or (Get-ActiveScheme) -ne [string]$g.OldScheme) { throw 'Не удалось вернуть питание после отключения сети.' }
                    $g.GameScheme=''
                    $g.Partial=$true; $g.Skipped+=@($action); $actions.Power='Исходное питание возвращено после перехода на батарею.'
                    $g.PowerResult=$actions.Power
                }
            }
        } elseif ($St.Requested.Power) { $g.Partial=$true; $g.Skipped+=@($action); $actions.Power='Игровая схема питания не подготовлена для этого процессора.' }
        elseif ($St.GameScheme -and $St.GamePowerEnabled -ne $false -and (Test-RyzenX3d)) {
            $g.Partial=$true; $g.Skipped+=@($action); $actions.Power='Ryzen X3D. Старая схема пропущена. Подготовь питание заново в параметрах режима.'
        }
        if ($actions.Power) { Write-Host ('   ' + $actions.Power) }
        $action='Memory'
        if (-not $St.GamePurge) { $memoryStatus='' }
        elseif ([double]$St.RamGB -le 0) { $memoryStatus='Объём памяти неизвестен. Очистка пропущена.' }
        elseif ([double]$St.RamGB -gt 16) { $memoryStatus='Больше 16 ГБ RAM. Очистка пропущена.' }
        elseif (Test-Islc) { $memoryStatus='Работает ISLC. Пока он запущен, очистка пропускается.' }
        else { $memoryStatus='Наблюдение за нехваткой памяти включено.' }
        $actions.Memory=$memoryStatus
        if ($memoryStatus) {
            if ([double]$St.RamGB -le 0 -or [double]$St.RamGB -gt 16) { $g.Partial=$true; $g.Skipped+=@($action) }
            Write-Host ('   ' + $memoryStatus)
        }
        $action=''
        $g.Detail=(@($actions.Values | Where-Object { $_ }) -join ' ')
        if (-not $g.Detail) { $g.Detail='Наблюдение включено. Дополнительные действия не выбраны.' }
        $g.Phase='ready'
        Write-GameJournal $g
    } catch {
        $failure=$_
        $g.Phase='failed'
        $g.Partial=$true; $g.Skipped+=@($action)
        if ($action) { $actions[$action]='Ошибка. ' + $failure.Exception.Message }
        $g.Detail=(@($actions.Values | Where-Object { $_ }) -join ' ')
        if (-not $action) { $g.Detail='Готовность не подтверждена. ' + $g.Detail }
        try { Write-GameJournal $g } catch {}
        throw $failure
    }
}

function Watch-Game($St, [string]$AutoPath='', [int]$FirstId=0, $FirstProcess=$null) {
    # GameScheme is the outstanding rollback obligation, not the configured plan.
    $session=Read-Json $GameFile
    $scheme=[string]$session.GameScheme
    $purge = ($St.GamePurge -and [double]$St.RamGB -gt 0 -and [double]$St.RamGB -le 16)
    $last = (Get-Date).AddMinutes(-5)
    $seen = [bool]$AutoPath
    $tracking = $FirstId
    $created=0L
    if ($FirstProcess) { try { $created=$FirstProcess.StartTime.ToFileTimeUtc() } catch {} }
    $unknown=0
    $ignored=@()
    $approved=@()
    $focus=''
    $candidate=$false
    $library = @()
    $interval = 2
    $missing = 2
    if (-not $AutoPath) {
        $library = @(Get-GameLibrary $St)
        $interval = 5
        $missing = 6
    }
    $gone = 0
    $purges = 0
    $tick = 0
    while ($true) {
        if (Test-Path -LiteralPath $GameFlag) { Remove-Item -LiteralPath $GameFlag -Force -ErrorAction SilentlyContinue; return 'вторым кликом по ярлыку' }
        if (-not (Test-Path -LiteralPath $GameFile)) { return 'снаружи' }
        $key=Read-GameHotkey
        if ($key -eq '1') { return 'кнопкой в окне' }
        if (-not $AutoPath -and $focus) {
            if ($key -eq '2') {
                $ignored+=$focus
                Write-Host ('  Пропускаю до конца сеанса · ' + $focus)
                if (-not $candidate) {
                    $seen=$false; $gone=0; $tracking=0
                    Save-ObservedGame $null 'Ошибочное распознавание отменено. Ожидаем игру.'
                }
                $focus=''; $candidate=$false
            } elseif ($key -eq '3' -and $candidate) {
                $approved+=$focus
                Write-Host ('  Подтверждено до конца сеанса · ' + $focus)
                $focus=''
            }
        }
        if ($tick % $interval -eq 0) {
            if ($scheme -and -not (Test-OnAc)) {
                $active = Get-ActiveScheme
                if (-not $active) { throw 'Не удалось прочитать схему питания после отключения сети.' }
                $saved = Read-Json $GameFile
                if (-not $saved -or $saved.SessionId -ne $session.SessionId -or $saved.GameScheme -ne $scheme) { throw 'Журнал игрового режима изменился.' }
                if ($saved.RecoverySchema -eq 1) {Suspend-GameSnapshot $saved}
                if ($active -eq $scheme) {
                    if (-not $saved.OldScheme -or -not (Test-SchemeExists ([string]$saved.OldScheme))) { throw 'Исходная схема питания недоступна.' }
                    $r = Invoke-Native 'powercfg.exe' @('/setactive', ([string]$saved.OldScheme))
                    if ($r.Code -ne 0 -or (Get-ActiveScheme) -ne [string]$saved.OldScheme) { throw 'Не удалось вернуть питание после отключения сети' }
                    $message='Питание от сети не подтверждено. Исходная схема питания возвращена.'
                } else { $message='Питание от сети не подтверждено. Текущая схема сохранена.' }
                $scheme=''
                $saved.GameScheme=''
                $saved.Partial=$true
                if ($saved.PSObject.Properties['Skipped']) { $saved.Skipped+=@('Power') }
                $saved.Actions.Power=$message
                $saved.PowerResult=$message
                $saved.Detail=(@($saved.Actions.PSObject.Properties | ForEach-Object { $_.Value } | Where-Object { $_ }) -join ' ')
                Write-GameJournal $saved
                $script:GameSnapshot=$saved
                Write-GameLog $message
            }
            $candidates=New-Object System.Collections.ArrayList
            $games=@(Get-GameProcs $St $AutoPath (@($approved)+@($library)) $candidates | Where-Object { $ignored -notcontains $_.Path })
            if ($games.Count -gt 0) {
                $chosen=$games[0]
                $trusted=@($games | Where-Object { $approved -contains $_.Path -or $library -contains $_.Path })
                $pool=if ($trusted.Count) { $trusted } else { $games }
                $current=@($pool | Where-Object { $_.Id -eq $tracking })
                if ($current.Count) { $chosen=$current[0] }
                $unknown=0
                if ($AutoPath -and ($tracking -ne $chosen.Id -or -not $created)) {
                    $created=0L
                    try { $created=$chosen.StartTime.ToFileTimeUtc() } catch {}
                }
                if (-not $seen -or $chosen.Id -ne $tracking -or (-not $AutoPath -and $focus -ine $chosen.Path)) {
                    $seen=$true
                    $tracking=[int]$chosen.Id
                    $focus=[string]$chosen.Path
                    $candidate=$false
                    $why=if ($AutoPath) { 'точный путь автопрофиля' }
                        elseif ($approved -contains $focus) { 'подтверждено вручную' }
                        elseif ($library -contains $focus) { 'путь из библиотеки' }
                        else { 'известное имя EXE и открытое окно' }
                    Write-Host ('   Игра · ' + $focus + ' · ' + $why) -ForegroundColor Green
                    if (-not $AutoPath) { Write-Host '   [2] Это не игра   [1] Завершить режим' }
                    Save-ObservedGame $chosen $why
                }
                $gone = 0
                if ($purge -and -not (Test-Islc)) {
                    $m = Get-MemState
                    if ($m -and $m.FreeMB -lt 1536 -and $m.StandbyMB -gt 1024 -and ((Get-Date) - $last).TotalSeconds -ge 60) {
                        $last = Get-Date
                        if (Clear-Standby) {
                            $purges++
                            Write-Host ('   ' + (Get-Date -Format 'HH:mm') + '  Память подчищена (' + $purges + '-й раз): было свободно ' + $m.FreeMB + ' МБ') -ForegroundColor Green
                        }
                    }
                }
            } else {
                $pending=@()
                $hold=$false
                if ($AutoPath) {
                    # A blocked path can sustain only the already verified process.
                    # Without a creation time, allow a short grace period for a retry.
                    $unreadable=$candidates | Where-Object { $_.Id -eq $tracking } | Select-Object -First 1
                    if ($unreadable) {
                        $unknown++
                        $stamp=0L
                        try { $stamp=$unreadable.StartTime.ToFileTimeUtc() } catch {}
                        $hold=if ($created -and $stamp) { $created -eq $stamp } else { $unknown -le 5 }
                        if ($hold -and $unknown -eq 1) { Write-GameLog 'Путь игры временно недоступен. Повторяем проверку процесса.' }
                    } else { $unknown=0 }
                } else { $pending=@($candidates | Where-Object { $ignored -notcontains $_.Path } | Select-Object -First 1) }
                if ($pending.Count -and (-not $candidate -or $pending[0].Path -ine $focus)) {
                    $focus=$pending[0].Path
                    $candidate=$true
                    Write-Host ('   Возможная игра · ' + $focus + ' · ' + $pending[0].Reason) -ForegroundColor Yellow
                    Write-Host '   [3] Это игра   [2] Это не игра   [1] Завершить режим'
                } elseif (-not $pending.Count) { $focus=''; $candidate=$false }
                if ($hold) { $gone=0 }
                elseif ($seen) {
                    $gone++
                    if ($gone -ge $missing) { return 'после выхода из игры' }
                } elseif ($tick -ge 600) { return 'через 10 минут ожидания запуска игры' }
            }
        }
        Start-Sleep -Seconds 1
        $tick++
    }
}

function Complete-GameSession($St,[string]$Title,[string]$Failure='') {
    $report=@{DurationSeconds=-1}
    $outcome=if ($Failure) { 'error' } else { 'ok' }
    try {
        # While holding the operation lock we can rebuild a missing journal from
        # this worker's own session. A .bak may belong to a different launch.
        if ($script:GameSnapshot -and -not (Test-Path -LiteralPath $GameFile)) {
            $report.SessionId=$script:GameSnapshot.SessionId
            $report.GamePath=$script:GameSnapshot.GamePath
            Write-GameJournal $script:GameSnapshot
            $Title='Журнал сеанса восстановлен из памяти. Игровой режим выключен'
        }
        if (-not (Game-Off $St $report)) { throw 'Журнал игрового режима исчез. Возврат настроек не подтверждён.' }
    } catch {
        $outcome='error'
        $report.Detail='Ошибка восстановления. ' + $_.Exception.Message
        throw
    } finally {
        $script:GameSnapshot=$null
        $detail=(@($report.Detail,$Failure,$report.Actions) | Where-Object { $_ } | Select-Object -Unique) -join ' '
        if ($outcome -eq 'error') { $Title='Ошибка игрового режима' }
        if ($report.Summary -and $Failure) {
            $report.Summary.partial=$true
            $report.Summary.note=$Failure.Substring(0,[Math]::Min(512,$Failure.Length))
        }
        Add-BoostHistory 'game' $Title $detail $report.GamePath $outcome $report.SessionId 'end' $report.DurationSeconds $report.Summary
        $script:GameEventWritten=$true
    }
    Write-GameLog ($Title + '. ' + $report.Detail)
}

function Restore-InterruptedGame($St) {
    if (-not (Test-Path -LiteralPath $GameFile)) { return $false }
    if (-not $St) { throw 'Нет состояния BOOST. Журнал игрового режима сохранён.' }
    Complete-GameSession $St 'Прерванный сеанс завершён'
    Remove-Item -LiteralPath $GameFlag -Force -ErrorAction SilentlyContinue
    Write-Host '  Восстановление завершено. Игровой режим остался выключенным.' -ForegroundColor Green
    return $true
}

function Restore-GameBeforeToggle {
    # Avoid publishing a live worker for an abandoned "ready" journal. If the
    # operation lock is held, the running worker still owns the toggle below.
    if (-not (Test-Path -LiteralPath $GameFile)) { return $false }
    try { Enter-BoostLock -GameRecovery } catch { return $false }
    [void](Restore-InterruptedGame (Read-BoostState))
    return $true
}

function Start-GameSession($Request) {
    $script:GameSnapshot=$null
    Enter-BoostLock -GameRecovery
    $st = Read-BoostState
    if (Restore-InterruptedGame $st) { return 0 }
    if ((Test-Path -LiteralPath ($GameFile+'.pending') -ErrorAction Stop) -or
        (Test-Path -LiteralPath ($GameFile+'.snapshot') -ErrorAction Stop)) {
        if ($Request) {throw 'Журнал прошлого сеанса пропал. Возврат не подтверждён. Автозапуск приостановлен.'}
        if (-not (Restore-GameSnapshot $st)) {return 2}
        [void](Restore-InterruptedGame $st)
        return 0
    }
    if (-not $st -or $st.RolledBack) {
        Write-Host '  Нет активной установки BOOST. Игровой режим недоступен.' -ForegroundColor Yellow
        return 2
    }
    $path = ''
    $process = $null
    if ($Request) {
        $path = $Request.Path
        $process = Get-GameProcs $st $path | Select-Object -First 1
        if (-not $process) { throw 'Запущенная игра по указанному пути не найдена.' }
        $st = Get-AutoGameOptions $st $Request
    }
    Remove-Item -LiteralPath $GameFlag -Force -ErrorAction SilentlyContinue
    $failure=''; $how=''
    try {
        Game-On $st $path $process
        if ($Request) {
            Write-GameLog ('Автоматически включён для ' + $process.ProcessName + ', PID ' + $process.Id)
        } else {
            Write-GameLog 'Включён вручную. Ожидание запуска игры до 10 минут.'
            Show-Head 'ИГРОВОЙ РЕЖИМ'
            Write-Host '  Игровой режим включён. Запусти игру в течение 10 минут.' -ForegroundColor Green
            Write-Host '  После выхода из игры режим выключится автоматически.'
            Write-Host ('  Чтобы выключить раньше, открой ярлык «' + $GameName + '» ещё раз или нажми [1].') -ForegroundColor Cyan
            Clear-Keys
            Write-Host '  Для незнакомого EXE нажми [3] после подсказки. Окно можно свернуть.'
        }
        $how = Watch-Game $st $path ([int]$process.Id) $process
    } catch {
        $failure=$_.Exception.Message
        throw
    } finally {
        if ($how -or $script:GameSnapshot -or (Test-Path -LiteralPath $GameFile)) { Complete-GameSession $st ('Игровой режим выключен ' + $how) $failure }
    }
    Write-Host ('  Игровой режим выключен ' + $how + '.') -ForegroundColor Green
    return 0
}

function Main {
    if ($env:P3_ARG -eq 'reset') {
        if (-not (Test-Path -LiteralPath $GameFile) -and -not (Test-Path -LiteralPath ($GameFile+'.restore'))) {return 0}
        Enter-BoostLock -GameRecovery
        $st=Read-BoostState
        if (-not (Test-Path -LiteralPath $GameFile)) {
            if (-not (Restore-GameSnapshot $st -DesktopRequest)) {return 0}
        } elseif ((Test-Path -LiteralPath ($GameFile+'.restore') -ErrorAction Stop) -and
            ([datetime]::UtcNow-[IO.File]::GetLastWriteTimeUtc($GameFile+'.restore')).TotalSeconds -le 30) {
            throw 'Вместо копии обнаружен другой журнал сеанса. Повтори проверку.'
        }
        [void](Restore-InterruptedGame $st)
        return 0
    }
    $request = $null
    if ($env:P3_ARG -eq 'auto') { $request = Receive-AutoGameRequest }
    if (-not (Test-Admin)) {
        if ($request) { throw 'Не удалось запустить задачу игрового режима.' }
        Request-Admin
        return 3
    }
    if (-not $request) { Set-NoQuickEdit }
    if (Restore-GameBeforeToggle) { return 0 }
    $mx = New-Object System.Threading.Mutex($false, ('Local\' + $BR.Tag + '_GAME'))
    $own = $false
    try {
        try { $own = $mx.WaitOne(0) } catch [Threading.AbandonedMutexException] { $own = $true }
        if ($own) { return (Start-GameSession $request) }
        if ($request) { return 0 } # A second auto request must never toggle an active session.
        Show-Head 'ИГРОВОЙ РЕЖИМ'
        [IO.File]::WriteAllText($GameFlag, 'off')
        $t = 0
        while (((Test-Path -LiteralPath $GameFlag) -or (Test-Path -LiteralPath $GameFile)) -and $t -lt 12) { Start-Sleep -Seconds 1; $t++ }
        if (-not (Test-Path -LiteralPath $GameFile) -and -not (Test-Path -LiteralPath $GameFlag)) {
            Write-Host '  Игровой режим выключен.' -ForegroundColor Green
        } else {
            Write-Host '  Выключение пока не подтверждено. Проверь журнал игрового режима.' -ForegroundColor Yellow
        }
        Start-Sleep -Seconds 2
        return 0
    } finally {
        if ($own) { $mx.ReleaseMutex() }
        $mx.Dispose()
    }
}

$code = 1
try { $code = Main | Select-Object -Last 1 }
catch {
    Write-Host ('  Ошибка: ' + $_.Exception.Message) -ForegroundColor Red
    Write-GameLog ('Ошибка: ' + $_.Exception.Message)
    if (-not $script:GameEventWritten) { Add-BoostHistory 'game' 'Ошибка игрового режима' $_.Exception.Message '' 'error' }
    if ($env:P3_ARG -notin @('auto','reset')) { Start-Sleep -Seconds 5 }
}
Exit-BoostLock
[Environment]::Exit([int]$code)
'@

# ---------------------------------------------------------------------
#  Замер «после» и самопроверка: каждое изменение из бэкапа. Сама через
#  5 минут после входа (один раз) или вручную файлом из папки бэкапа
# ---------------------------------------------------------------------
$CheckBody = @'
# BOOST_REPORT_READONLY_V1
# BOOST_REPORT_ONCE_V1
$Chk = @{ Total = 0; Fixed = 0; Boot = 0; Kept = 0; Failed = @() }
$Auto = ($env:P3_ARG -eq 'after')

# ok: стоит как надо; fixed: слетело и вернул; boot: вернул, заработает после перезагрузки; kept: по выбору клиента не трогаю
function Add-Check([string]$Res, [string]$Why) {
    $Chk.Total++
    switch ($Res) {
        'fixed' { $Chk.Fixed++ }
        'boot'  { $Chk.Fixed++; $Chk.Boot++ }
        'kept'  { $Chk.Kept++ }
        'fail'  { $Chk.Failed += $Why }
    }
}

function Get-FailWhy($E, [string]$Err) {
    if ([string]$E.Path -match '\\Policies\\' -and $Err) { return 'политика организации' }
    if ([string]$E.Note -match 'MSI mode|сетев|Adrenalin|Radeon') { return 'драйвер не поддерживает' }
    if ($Err -match 'denied|отказано|запрещ') { return 'Windows защищает' }
    return 'вернула Windows'
}

function Write-Measure($St) {
    Section 'Замер «после» (через 5 минут после входа)'
    $m = Read-Json $MeasureFile
    $since = $null
    if ($St.Finished) { try { $since = [datetime]::Parse([string]$St.Finished) } catch {} }
    $now = Get-Snapshot $since
    if ($m -and $m.Before) {
        $b = $m.Before
        Log INFO ('Загрузка Windows: ' + (Format-Boot $b.BootMs) + ' > ' + (Format-Boot $now.BootMs))
        Log INFO ('Занято памяти при замере: ' + (Format-Measurement $b.RamUsedMB ' МБ') + ' > ' + (Format-Measurement $now.RamUsedMB ' МБ'))
        Log INFO ('Процессов: ' + (Format-Measurement $b.Procs) + ' > ' + (Format-Measurement $now.Procs))
        Log INFO ('Работающих служб: ' + (Format-Measurement $b.Services) + ' > ' + (Format-Measurement $now.Services))
    } else {
        Log INFO ('Загрузка Windows: ' + (Format-Boot $now.BootMs) + ', занято памяти ' + (Format-Measurement $now.RamUsedMB ' МБ') + ', процессов ' + (Format-Measurement $now.Procs) + ', служб ' + (Format-Measurement $now.Services))
    }
}

function Check-Registry($Rg) {
    Section 'Значения реестра'
    $groups = [ordered]@{}
    $kept = [ordered]@{}
    foreach ($e in @($Rg.Items | Where-Object { $_ })) {
        if ($null -eq $e.NewKind) { continue }
        # Historical values are still needed by rollback, never by repair.
        if ($e.Name -in @('GPU Priority','SFIO Priority') -and $e.Path -match '\\Multimedia\\SystemProfile\\Tasks\\Games$') {
            Add-Check 'kept'
            Log INFO ('Старая запись MMCSS ' + $e.Name + ' сохранена только для отката.')
            continue
        }
        $note = [string]$e.Note
        if (-not $note) { $note = 'прочие значения' }
        if (-not $groups.Contains($note)) { $groups[$note] = @{ N = 0; Fixed = 0; Boot = $false; Bad = @() } }
        $g = $groups[$note]
        $g.N++
        if (Test-RegItem $e) { Add-Check 'ok'; continue }
        # A registry-only replay cannot establish the capabilities of the current driver.
        if ($e.Name -in @('MSISupported','HwSchMode') -or $e.Path -match '\\Control\\Class\\\{' -or
            $note -match 'AMD Adrenalin|сетевая карта|MSI mode') {
            Add-Check 'kept'
            $kept[$note] = 'driver'
            continue
        }
        if (-not $e.Fix) { Add-Check 'kept'; $kept[$note] = $true; continue }
        $err = ''
        try { Set-RegItemNew $e } catch { $err = $_.Exception.Message }
        if (-not $err -and (Test-RegItem $e)) {
            $g.Fixed++
            if ($note -match 'после перезагрузки|MSI mode|HAGS|служба|автозагрузка') { $g.Boot = $true; Add-Check 'boot' } else { Add-Check 'fixed' }
            if ($note -eq 'служба' -and [string]$e.NewValue -eq '4' -and [string]$e.Path -match '\\Services\\([^\\]+)$') { try { Stop-Service -Name $Matches[1] -Force -ErrorAction Stop -WarningAction SilentlyContinue } catch {} }
        } else {
            $why = Get-FailWhy $e $err
            $g.Bad += ([string]$e.Name + ': ' + $why)
            Add-Check 'fail' ($note + ': ' + $why)
        }
    }
    foreach ($k in $groups.Keys) {
        $g = $groups[$k]
        if ($kept.Contains($k) -and $g.Fixed -eq 0 -and $g.Bad.Count -eq 0) { continue }
        if ($g.Bad.Count -gt 0) { Log ERR ($k + ': не принялось ' + $g.Bad.Count + ' из ' + $g.N + ' (' + (($g.Bad | Select-Object -Unique) -join '; ') + ')') }
        elseif ($g.Fixed -gt 0) {
            $t = $k + ': слетело ' + $g.Fixed + ' из ' + $g.N + ', восстановлено'
            if ($g.Boot) { $t += ', заработает после перезагрузки' }
            Log OK $t
        } else { Log OK ($k + ' (' + $g.N + ')') }
    }
    foreach ($k in $kept.Keys) {
        if ([string]$kept[$k] -eq 'driver') { Log INFO ($k + ': параметр драйвера оставлен без изменений. Используй повторную настройку с проверкой устройства.') }
        elseif ($k -match 'паузе') { Log INFO 'Пауза обновлений закончилась или снята, не возвращаю' }
        elseif ($k -match 'VBS') { continue }
        elseif ($k -match 'Spectre') { Log INFO 'Защита Spectre снова включена (Windows или ты сам), не возвращаю' }
        else { Log INFO ($k + ': сейчас стоит иначе, это пункт по твоему выбору, не возвращаю') }
    }
}

function Check-Tasks($St) {
    $list = @($St.Tasks | Where-Object { $_ })
    if ($list.Count -eq 0) { return }
    Section 'Задачи Windows'
    $fixed = 0
    $bad = 0
    foreach ($t in $list) {
        $p = ([string]$t).Split('|')
        try {
            $task = Get-ScheduledTask -TaskPath $p[0] -TaskName $p[1] -ErrorAction Stop
            if ([string]$task.State -eq 'Disabled') { Add-Check 'ok'; continue }
            if ([string]$task.State -notin @('Ready','Queued','Running')) { throw 'Состояние задачи не определено.' }
            [void](Disable-ScheduledTask -TaskPath $p[0] -TaskName $p[1] -ErrorAction Stop)
            $check = Get-ScheduledTask -TaskPath $p[0] -TaskName $p[1] -ErrorAction Stop
            if ([string]$check.State -ne 'Disabled') { throw 'Не удалось подтвердить отключение.' }
            $fixed++; Add-Check 'fixed'
        } catch { $bad++; Add-Check 'fail' ('задача ' + $t); Log INFO ($t + ' — ' + $_.Exception.Message) }
    }
    if ($bad -gt 0) { Log ERR ('Задачи: не подтверждено отключение ' + $bad + ' из ' + $list.Count) }
    elseif ($fixed -gt 0) { Log OK ('Задачи телеметрии: Windows включила ' + $fixed + ', выключил снова') }
    else { Log OK ('Задачи телеметрии выключены (' + $list.Count + ')') }
}

# Only the current plan and its optional game companion are valid replay targets.
function Get-TrackedPowerSettings($St) {
    $targets = @{}
    foreach ($row in @($St.PowerSet | Where-Object { $_ })) {
        $p = ([string]$row).Split('|')
        if ($p.Count -ne 4 -or -not $p[0] -or -not $p[1] -or -not $p[2] -or $p[3] -notmatch '^\d+$') { throw 'Повреждена запись параметра питания.' }
        if ($p[0] -ne $St.NewScheme -and ($p[0] -ne $St.GameScheme -or $St.GamePowerEnabled -eq $false)) { continue }
        $key = $p[0..2] -join '|'
        if ($targets.ContainsKey($key) -and $targets[$key] -ne $p[3]) { throw 'В истории несколько целей одного параметра. Выбери питание заново.' }
        if (-not $targets.ContainsKey($key)) { $targets[$key]=$p[3]; $row }
    }
}

function Check-Power($St) {
    Section 'Питание'
    $ours = [string]$St.NewScheme
    if (-not $ours) { return }
    try {
        $rows = @(Get-TrackedPowerSettings $St)
        $cpu = [string](Get-RegValue 'HKLM\HARDWARE\DESCRIPTION\System\CentralProcessor\0' 'ProcessorNameString').Value
        if (-not $cpu) { throw 'Модель процессора неизвестна.' }
        if (Test-RyzenX3d $cpu) {
            if ($ours -ne $St.X3dDailyScheme -or @($rows | Where-Object {
                $parts = $_.Split('|')
                $parts[0] -notin @($St.X3dDailyScheme,$St.X3dGameScheme) -or
                $parts[2] -ne '893dee8e-2bef-41e0-89c6-b55d0929964c' -or $parts[3] -ne '5'
            }).Count) { throw 'Ryzen X3D. Старая схема не подтверждена для этого процессора.' }
        }
        if (-not (Test-SchemeExists $ours)) { throw 'Схема питания BOOST отсутствует.' }
        $active = Get-ActiveScheme
        if (-not $active) { throw 'Не удалось прочитать активную схему.' }
    } catch { Add-Check 'fail' 'питание'; Log ERR ($_.Exception.Message + ' Пройди блок питания заново.'); return }
    $game = [string]$St.GameScheme
    if ($active -eq $ours -or ($game -and $active -eq $game -and (Test-Path -LiteralPath $GameFile))) { Add-Check 'ok'; Log OK 'Схема питания BOOST включена' }
    else {
        $r = Invoke-Native 'powercfg.exe' @('/setactive', $ours)
        if ($r.Code -eq 0 -and (Get-ActiveScheme) -eq $ours) { Add-Check 'fixed'; Log OK 'Схему питания переключили, вернул схему BOOST'; $active = $ours }
        else { Add-Check 'fail' 'схема питания не включается'; Log ERR ('Схема питания: ' + $r.Out); return }
    }
    $fixed = 0
    $bad = 0
    $n = 0
    foreach ($ps in $rows) {
        $p = ([string]$ps).Split('|')
        if (-not (Test-SchemeExists $p[0])) { Add-Check 'fail' 'питание: схема удалена'; Log ERR ('Не найдена схема ' + $p[0]); continue }
        $n++
        $v = Get-PowerAcAny $p[0] $p[1] $p[2]
        if ($null -eq $v) { $bad++; Add-Check 'fail' 'параметр питания недоступен'; continue }
        if ([int64]$v -eq [int64]$p[3]) { Add-Check 'ok'; continue }
        [void](Invoke-Native 'powercfg.exe' @('/setacvalueindex', $p[0], $p[1], $p[2], $p[3]))
        $v = Get-PowerAcAny $p[0] $p[1] $p[2]
        if ($null -ne $v -and [int64]$v -eq [int64]$p[3]) { $fixed++; Add-Check 'fixed' } else { $bad++; Add-Check 'fail' 'параметр питания: устройство не поддерживает' }
    }
    if ($fixed -gt 0 -and $active) {
        if ((Get-ActiveScheme) -ne $active -or (Invoke-Native 'powercfg.exe' @('/setactive', $active)).Code -ne 0 -or (Get-ActiveScheme) -ne $active) {
            Add-Check 'fail' 'не подтверждено включение схемы'; Log ERR 'Не удалось подтвердить применение параметров к активной схеме.'
        }
    }
    if ($n -eq 0) { return }
    if ($bad -gt 0) { Log ERR ('Параметры схемы питания: не принялось ' + $bad + ' из ' + $n + ' (устройство не поддерживает)') }
    elseif ($fixed -gt 0) { Log OK ('Параметры схемы питания: слетело ' + $fixed + ' из ' + $n + ', восстановлено') }
    else { Log OK ('Параметры схемы питания на месте (' + $n + ')') }
    if ($St.HiberWasOn) {
        $hib = Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled'
        if ($hib -and [int]$hib.Value -eq 0) { Add-Check 'ok' }
        else { Add-Check 'kept'; Log INFO 'Гибернация сохранена. Повторно отключить её можно через блок питания в основной настройке.' }
    }
}

function Check-Boot($St) {
    $list = @()
    if ($St.Bcd) { $list = @($St.Bcd.PSObject.Properties | Where-Object { $_.Value.Fix }) }
    if ($list.Count -eq 0) { return }
    Section 'Загрузчик и таймер'
    $need = @()
    foreach ($p in $list) {
        $now = $null
        try { $now = Get-BcdValue $p.Name } catch { Add-Check 'fail' 'загрузчик не читается'; Log ERR ('Загрузчик: ' + $_.Exception.Message); return }
        if (Test-BcdEqual $now $p.Value.New) { Add-Check 'ok'; Log OK ($p.Name + ': как поставил BOOST') } else { $need += $p }
    }
    if ($need.Count -eq 0) { return }
    if (-not (Suspend-BitLockerOnce)) { foreach ($p in $need) { Add-Check 'fail' 'загрузчик: BitLocker не встал на паузу' }; return }
    foreach ($p in $need) {
        if (Set-BcdItem $p.Name $p.Value.New) { Add-Check 'boot'; Log OK ($p.Name + ': слетело, восстановлено, заработает после перезагрузки') }
        else { Add-Check 'fail' ($p.Name + ': вернула Windows'); Log ERR ($p.Name + ': bcdedit не принял') }
    }
}

function Check-Vbs($St, $Rg) {
    if (-not $St.VbsOff) { return }
    Section 'Изоляция ядра (VBS)'
    $v = Get-VbsState
    if (-not $v.Running -and -not $v.Hvci) { Add-Check 'ok'; Log OK 'VBS и целостность памяти выключены'; return }
    Add-Check 'kept'
    if ($v.Locked) { Log INFO ('VBS снова работает и закреплена в BIOS: батник её не трогает' + $BR.Plus); return }
    if ($Auto) { Log INFO 'VBS снова работает (включил ты ради FACEIT или Valorant, или вернула Windows). Не трогаю, выключить снова можно ручной самопроверкой'; return }
    Write-Host ''
    Write-Host '  VBS снова работает, хотя при настройке выбрали «выключить».' -ForegroundColor Yellow
    if ((Ask-Opt 'Что делаем с VBS?' 'Её могли включить ради FACEIT или Valorant, или её вернула Windows.' @('Выключить снова', 'Оставить') 2) -ne 1) { Log INFO 'VBS снова работает, оставлена по твоему выбору'; return }
    $bad = 0
    foreach ($e in @($Rg.Items | Where-Object { $_ -and ([string]$_.Note -match 'VBS') })) { try { Set-RegItemNew $e } catch { $bad++ } }
    if ($St.Bcd -and $St.Bcd.PSObject.Properties['hypervisorlaunchtype'] -and (Suspend-BitLockerOnce)) {
        if (-not (Set-BcdItem 'hypervisorlaunchtype' 'Off')) { $bad++ }
    }
    if ($bad -eq 0) { Log OK 'VBS выключится после перезагрузки (по твоему выбору)' } else { Log ERR 'VBS: не всё принялось, возможно, её держит BIOS' }
}

function Check-Memory($St) {
    if ($St.Mmc -ne 'on' -and $St.Mmc -ne 'off') { return }
    Section 'Сжатие памяти'
    try {
        $on = [bool](Get-MMAgent -ErrorAction Stop).MemoryCompression
        $want = ($St.Mmc -eq 'on')
        if ($on -eq $want) { Add-Check 'ok'; Log OK ('Сжатие памяти ' + @{ $true = 'вкл'; $false = 'выкл' }[$want]); return }
        if ($want) { Enable-MMAgent -MemoryCompression -ErrorAction Stop } else { Disable-MMAgent -MemoryCompression -ErrorAction Stop }
        Add-Check 'boot'
        Log OK 'Сжатие памяти слетело, восстановлено, заработает после перезагрузки'
    } catch { Add-Check 'fail' 'сжатие памяти: вернула Windows'; Log ERR ('Сжатие памяти: ' + $_.Exception.Message) }
}

function Check-Monitor($St) {
    if (-not $St.Monitor) { return }
    Section 'Монитор'
    try {
        $rr = Get-RefreshRate
        if (-not $rr -or -not $St.Monitor.DisplayId -or $rr.DisplayId -ne $St.Monitor.DisplayId) {
            Add-Check 'kept'; Log INFO 'Не удалось подтвердить исходный монитор. Частота сохранена.'; return
        }
        $want = [int]$St.Monitor.New
        if ($rr.W -ne [int]$St.Monitor.W -or $rr.H -ne [int]$St.Monitor.H) { Add-Check 'kept'; Log INFO ('Разрешение с тех пор сменили (' + $rr.Res + '), частоту не трогаю: сейчас ' + $rr.Current + ' Гц'); return }
        if ($rr.Current -eq $want) { Add-Check 'ok'; Log OK ('Частота монитора ' + $want + ' Гц'); return }
        if ((Set-RefreshRate $want) -and (Get-RefreshRate).Current -eq $want) { Add-Check 'fixed'; Log OK ('Частота монитора слетела на ' + $rr.Current + ' Гц, вернул ' + $want + ' Гц') }
        else { Add-Check 'fail' 'частота монитора: кабель или драйвер не дают'; Log ERR ('Частота монитора: Windows не даёт поставить ' + $want + ' Гц') }
    } catch { Add-Check 'fail' 'частота монитора'; Log ERR ('Частота монитора: ' + $_.Exception.Message) }
}

function Check-Nvidia($St) {
    $lines = @($St.NvSet | Where-Object { $_ })
    if ($lines.Count -eq 0) { return }
    Section 'Профиль NVIDIA'
    if (-not $St.NvDrs -or -not $St.NvDriver -or -not (Test-NvidiaBackupFiles $DrsBackup)) {
        Add-Check 'fail' 'NVIDIA: резервная копия не подтверждена'; Log ERR 'Нет проверенной копии NVIDIA. Повторный импорт отменён.'; return
    }
    try {
        $drivers = @(Get-CimInstance Win32_VideoController -ErrorAction Stop | Where-Object { [string]$_.Name -match 'NVIDIA' } |
            ForEach-Object { [string]$_.DriverVersion } | Select-Object -Unique)
        if ($drivers.Count -ne 1 -or $drivers[0] -ne [string]$St.NvDriver) { throw 'Версия драйвера не совпадает с исходной или неизвестна.' }
    } catch { Add-Check 'fail' 'NVIDIA: драйвер не подтверждён'; Log ERR ('Импорт отменён. ' + $_.Exception.Message); return }
    $npi = Join-Path $NvDir 'nvidiaProfileInspector.exe'
    $nip = Join-Path $NvDir ($BR.Tag + ' BOOST.nip')
    if (-not (Test-Path -LiteralPath $npi)) { Add-Check 'fail' 'профиль NVIDIA: нет Profile Inspector'; Log ERR 'Нет Profile Inspector в папке бэкапа'; return }
    if (-not (Test-Path -LiteralPath $DrsDir)) { Add-Check 'fail' 'драйвер NVIDIA не установлен'; Log ERR 'Драйвер NVIDIA не найден'; return }
    $set = ConvertFrom-NvState $lines
    if ($set.Count -ne $lines.Count) { Add-Check 'fail' 'NVIDIA: неполный профиль'; Log ERR 'Записи профиля NVIDIA неполные.'; return }
    $res = Test-NvSet $npi $set
    if (-not $res.Checked) { Add-Check 'fail' 'NVIDIA: нет полной выгрузки'; Log ERR 'Текущий профиль NVIDIA не подтверждён. Повторный импорт отменён.'; return }
    if ($res.Bad.Count -eq 0) { Add-Check 'ok'; Log OK ('Профиль NVIDIA на месте (' + $set.Count + ' настроек)'); return }
    try {
        # Rebuild on every repair, including upgrades with an old limiter-only .nip.
        Write-NvNip $nip $set
        Import-NvNip $npi $nip
        $res2 = Test-NvSet $npi $set
        if ($res2.Checked -and $res2.Bad.Count -eq 0) { Add-Check 'fixed'; Log OK 'Профиль NVIDIA повторно применён и проверен' }
        elseif (-not $res2.Checked) { Add-Check 'fail' 'профиль NVIDIA не проверен'; Log ERR 'Профиль NVIDIA импортирован, подтвердить результат не удалось' }
        else { Add-Check 'fail' ('профиль NVIDIA: ' + ($res2.Bad -join ', ') + ': нет совпадения'); Log ERR ('Профиль NVIDIA: не встали ' + ($res2.Bad -join ', ')) }
    } catch { Add-Check 'fail' 'профиль NVIDIA'; Log ERR ('Профиль NVIDIA: ' + $_.Exception.Message) }
}

function Get-AppRepairPlan($St) {
    foreach ($n in @($St.RemovedPkgs | Where-Object { $_ } | Sort-Object -Unique)) {
        if (@($St.PendingAppRemovals | Where-Object { ([string]$_).Split('|')[0] -eq $n }).Count) { continue }
        $all = Test-RemovalAllUsers $St $n
        foreach ($name in @(Get-AppPackages $n $all | ForEach-Object { $_.PackageFullName } | Sort-Object -Unique)) {
            if (-not $name) { throw 'Не удалось прочитать имя пакета.' }
            [pscustomobject]@{ Name=$n; Package=$name; AllUsers=$all }
        }
    }
}

function Check-Apps($St, $ReviewedApps) {
    $pk = @($St.RemovedPkgs | Where-Object { $_ })
    $ex = @($St.DefExcl | Where-Object { $_ })
    if ($pk.Count -eq 0 -and $ex.Count -eq 0 -and -not $St.DefenderSet -and -not $St.ClassicMenu) { return }
    Section 'Приложения, Defender, меню'
    foreach ($entry in @($ReviewedApps | Where-Object { $_ })) {
        try {
            if ($entry.AllUsers) { Remove-AppxPackage -Package $entry.Package -AllUsers -ErrorAction Stop }
            else { Remove-AppxPackage -Package $entry.Package -ErrorAction Stop }
            $left = @(Get-AppPackages $entry.Name $entry.AllUsers | Where-Object { $_.PackageFullName -eq $entry.Package })
            if ($left.Count) { throw 'Пакет остался установлен.' }
            Add-Check 'fixed'; Log OK ('Удалено повторно: ' + $entry.Package)
        } catch { Add-Check 'fail' ('приложение ' + $entry.Name); Log ERR ($entry.Package + ' — ' + $_.Exception.Message) }
    }
    try {
        if ($St.DefenderSet -or $ex.Count) { $mp = Get-MpPreference -ErrorAction Stop }
        if ($St.DefenderSet) {
            if ($null -eq $mp.ScanAvgCPULoadFactor -or $mp.EnableLowCpuPriority -isnot [bool]) { throw 'Неполные сведения о проверке Defender.' }
            if ([int]$mp.ScanAvgCPULoadFactor -eq 25 -and $mp.EnableLowCpuPriority) { Add-Check 'ok' }
            elseif ([int]$mp.ScanAvgCPULoadFactor -eq 25) {
                Add-Check 'kept'; Log INFO 'Приоритет проверки отличается. Чтобы обновить его, выбери блок Defender в основной настройке.'
            } else {
                Set-MpPreference -ScanAvgCPULoadFactor 25 -EnableLowCpuPriority $true -ErrorAction Stop
                $check = Get-MpPreference -ErrorAction Stop
                if ([int]$check.ScanAvgCPULoadFactor -ne 25 -or $check.EnableLowCpuPriority -ne $true) { throw 'Изменение не подтвердилось.' }
                Add-Check 'fixed'
                Log OK 'Defender: возвращена целевая нагрузка 25%'
            }
        }
        $have = @($mp.ExclusionPath)
        $miss = @($ex | Where-Object { $have -notcontains $_ })
        foreach ($d in $ex) { if ($have -contains $d) { Add-Check 'ok' } }
        if ($miss.Count) {
            foreach ($d in $miss) { Write-Host ('  Отсутствует исключение Defender: ' + $d) -ForegroundColor Yellow }
            if (-not (Ask 'Вернуть эти исключения Defender?' 'Выбирай только проверенные папки.' 'Вернуть' 'Оставить как есть' 2)) {
                foreach ($d in $miss) { Add-Check 'kept' }
                $miss = @()
            }
        }
        foreach ($d in $miss) {
            try {
                Add-MpPreference -ExclusionPath $d -ErrorAction Stop
                if (@((Get-MpPreference -ErrorAction Stop).ExclusionPath) -notcontains $d) { throw 'Проверка записи не пройдена.' }
                Add-Check 'fixed'
                Log OK ('Возвращено исключение Defender для ' + $d)
            } catch { Add-Check 'fail' 'исключение Defender'; Log ERR ('Исключение для ' + $d + ' не подтверждено. ' + $_.Exception.Message) }
        }
    } catch { Add-Check 'fail' 'Defender недоступен'; Log ERR ('Defender не проверен: ' + $_.Exception.Message) }
    if ($St.ClassicMenu) {
        $k = 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32'
        if (Test-Path -LiteralPath $k) { Add-Check 'ok'; Log OK 'Старое меню правой кнопки на месте' }
        else {
            try { [void](New-Item -Path $k -Force); Set-ItemProperty -LiteralPath $k -Name '(default)' -Value ''; Add-Check 'boot'; Log OK 'Старое меню правой кнопки слетело, восстановлено, заработает после перезагрузки' }
            catch { Add-Check 'fail' 'меню правой кнопки'; Log ERR ('Меню правой кнопки: ' + $_.Exception.Message) }
        }
    }
}

function Check-Links {
    Section 'Ярлыки и игровой режим'
    $rb = Join-Path $Desktop ($RollbackName + '.lnk')
    if (Test-Path -LiteralPath $rb) { Add-Check 'ok' }
    else { try { New-RollbackLink; Add-Check 'fixed'; Log OK ('Ярлык «' + $RollbackName + '» пропал, вернул') } catch { Add-Check 'fail' 'ярлык отката'; Log ERR ('Ярлык отката: ' + $_.Exception.Message) } }
    if (-not (Test-Path -LiteralPath (Join-Path $P3Root ($GameName + '.bat')))) { return }
    $task = Get-ScheduledTask -TaskName $TaskGame -ErrorAction SilentlyContinue
    if ($task) { Add-Check 'ok' } else { Add-Check 'fail' 'задачу игрового режима удалили (запусти BOOST заново)'; Log ERR 'Задача игрового режима удалена' }
    $gl = Join-Path $Desktop ($GameName + '.lnk')
    if (Test-Path -LiteralPath $gl) { Add-Check 'ok' }
    elseif ($task) { try { New-GameLink; Add-Check 'fixed'; Log OK ('Ярлык «' + $GameName + '» пропал, вернул') } catch { Add-Check 'fail' 'ярлык игрового режима'; Log ERR ('Ярлык игрового режима: ' + $_.Exception.Message) } }
    if ($task -and (Test-Path -LiteralPath $gl)) { Log OK 'Ярлыки отката и игрового режима на месте, задача игрового режима тоже' }
}

# Проверка после входа только сообщает о расхождениях. Исправление — вручную по блокам.
function Check-RtssFrameLimit($St) {
    $saved=$St.RtssFrameLimit
    if (-not $saved) {Log SKIP 'Лимит RTSS этим паком не менялся';return}
    try {
        $current=Get-RtssFrameLimit ([string]$saved.Directory)
        if ($current -eq [uint32]$saved.New) {Add-Check 'ok' '';Log OK 'Лимит RTSS соответствует сохранённому';return}
        if ($Auto) {Add-Check 'kept' '';Log INFO 'Лимит RTSS отличается; автоматический отчёт его не меняет';return}
        Set-RtssFrameLimit ([string]$saved.Directory) ([uint32]$saved.New)
        Add-Check 'fixed' '';Log OK 'Выбранный лимит RTSS записан и проверен; RTSS должен быть запущен для действия лимита'
    } catch {Add-Check 'fail' $_.Exception.Message;Log ERR ('Лимит RTSS не проверен: '+$_.Exception.Message)}
}

function Show-DriftReport($St, $Rg) {
    $ok = 0; $different = 0; $unknown = 0
    if ($St.RtssFrameLimit) {
        try {
            $limit = Get-RtssFrameLimit ([string]$St.RtssFrameLimit.Directory)
            if ($null -eq $limit) { throw 'Пустой ответ RTSS.' }
            if ($limit -eq [uint32]$St.RtssFrameLimit.New) { $ok++ }
            else { $different++; Log INFO 'Отличается общий лимит RTSS.' }
        } catch { $unknown++; Log INFO ('RTSS недоступен. ' + $_.Exception.Message) }
    }
    if ($null -eq $Rg -or $Rg.Items -isnot [array]) {
        $unknown++
        Log INFO 'Нет проверяемой копии реестра.'
    } else {
        foreach ($e in $Rg.Items) {
            try {
                if (-not $e.Path -or $null -eq $e.Name -or -not $e.NewKind) { throw 'В копии не хватает данных.' }
                if ($e.Name -in @('GPU Priority','SFIO Priority') -and $e.Path -match '\\Multimedia\\SystemProfile\\Tasks\\Games$') { continue }
                if (Test-RegItem $e) { $ok++ }
                else {
                    $target = Format-RegData $e.NewKind $e.NewValue
                    $different++
                    Log INFO ('Отличается ' + $e.Note + ' — ' + $e.Path + '\' + $e.Name + '. Цель ' + $target)
                }
            } catch { $unknown++; Log INFO ('Не прочитано ' + $e.Path + '\' + $e.Name + '. ' + $_.Exception.Message) }
        }
    }
    foreach ($t in @($St.Tasks | Where-Object { $_ })) {
        try {
            $parts = ([string]$t).Split('|')
            $task = Get-ScheduledTask -TaskPath $parts[0] -TaskName $parts[1] -ErrorAction Stop
            if (-not $task.State -or [string]$task.State -eq 'Unknown') { throw 'Задача недоступна.' }
            if ([string]$task.State -eq 'Disabled') { $ok++ }
            else { $different++; Log INFO ('Отличается состояние задачи ' + $t) }
        } catch { $unknown++; Log INFO ('Задача не проверена ' + $t + '. ' + $_.Exception.Message) }
    }
    if ($St.NewScheme) {
        try {
            $active = Get-ActiveScheme
            if (-not $active) { throw 'Пустой ответ powercfg.' }
            if ($active -eq [string]$St.NewScheme) { $ok++ }
            else { $different++; Log INFO 'Активная схема отличается от схемы BOOST.' }
        } catch { $unknown++; Log INFO ('Не прочитана схема питания. ' + $_.Exception.Message) }
    }
    if ($St.PowerSet) {
        try {
            $targets = @(Get-TrackedPowerSettings $St)
            foreach ($target in $targets) {
                try {
                    $p = ([string]$target).Split('|')
                    $value = Get-PowerAcAny $p[0] $p[1] $p[2]
                    if ($null -eq $value) { throw 'Пустой ответ.' }
                    if ([int64]$value -eq [int64]$p[3]) { $ok++ }
                    else { $different++; Log INFO ('Отличается параметр питания ' + $p[2] + ' в схеме ' + $p[0]) }
                } catch { $unknown++; Log INFO ('Параметр питания не прочитан. ' + $_.Exception.Message) }
            }
        } catch { $unknown += @($St.PowerSet).Count; Log INFO ('Питание не проверено. ' + $_.Exception.Message) }
    }
    if ($St.HiberWasOn) {
        try {
            $hib = Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled'
            if ($null -eq $hib.Value) { throw 'Нет состояния гибернации.' }
            if ([int]$hib.Value -eq 0) { $ok++ } else { $different++; Log INFO 'Гибернация снова включена.' }
        } catch { $unknown++; Log INFO ('Гибернация не проверена. ' + $_.Exception.Message) }
    }
    if ($St.Monitor) {
        try {
            $rr = Get-RefreshRate
            if (-not $rr.Current -or -not $St.Monitor.DisplayId -or $St.Monitor.DisplayId -ne $rr.DisplayId) { throw 'Не удалось определить исходный монитор.' }
            if ($rr.Current -eq [int]$St.Monitor.New) { $ok++ }
            else { $different++; Log INFO 'Частота основного монитора отличается.' }
        } catch { $unknown++; Log INFO ('Частота не проверена. ' + $_.Exception.Message) }
    }
    if ($St.Bcd) {
        foreach ($prop in $St.Bcd.PSObject.Properties) {
            try {
                if (Test-BcdEqual (Get-BcdValue $prop.Name) $prop.Value.New) { $ok++ }
                else { $different++; Log INFO ('Отличается параметр загрузчика ' + $prop.Name) }
            } catch { $unknown++; Log INFO ('Не прочитан параметр загрузчика ' + $prop.Name + '. ' + $_.Exception.Message) }
        }
    }
    if ($St.Mmc) {
        try {
            $mm = Get-MMAgent -ErrorAction Stop
            if ($null -eq $mm.MemoryCompression) { throw 'Нет состояния сжатия.' }
            if ([bool]$mm.MemoryCompression -eq ($St.Mmc -eq 'on')) { $ok++ }
            else { $different++; Log INFO 'Сжатие памяти отличается.' }
        } catch { $unknown++; Log INFO ('Сжатие памяти не прочитано. ' + $_.Exception.Message) }
    }
    foreach ($intent in @($St.PendingAppRemovals | Where-Object { $_ })) {
        $unknown++; Log INFO ('Результат удаления не подтверждён: ' + ([string]$intent).Split('|')[0] + '. Автоматическое повторение исключено.')
    }
    foreach ($n in @($St.RemovedPkgs | Where-Object { $_ })) {
        try {
            if (@(Get-AppPackages $n (Test-RemovalAllUsers $St $n)).Count -gt 0) { $different++; Log INFO ('Снова установлено приложение ' + $n + '. Оставлено без изменений.') }
            else { $ok++ }
        } catch { $unknown++; Log INFO ('Не удалось проверить приложение ' + $n + '. ' + $_.Exception.Message) }
    }
    $exclusions = @($St.DefExcl | Where-Object { $_ })
    if ($St.PendingDefExcl) { $unknown++; Log INFO 'Не завершено изменение исключений Defender. Проверь журнал перед откатом.' }
    if ($St.DefenderSet -or $exclusions.Count) {
        $mp = $null
        try { $mp = Get-MpPreference -ErrorAction Stop } catch { Log INFO ('Defender не прочитан. ' + $_.Exception.Message) }
        if ($St.DefenderSet) {
            if ($null -eq $mp.ScanAvgCPULoadFactor) { $unknown++ }
            elseif ([int]$mp.ScanAvgCPULoadFactor -eq 25) { $ok++ }
            else { $different++; Log INFO 'Отличается целевая средняя нагрузка Defender.' }
            if ($mp.EnableLowCpuPriority -isnot [bool]) { $unknown++; Log INFO 'Не прочитан приоритет плановой проверки Defender.' }
            elseif ($mp.EnableLowCpuPriority) { $ok++ }
            else { $different++; Log INFO 'Отличается приоритет плановой проверки Defender.' }
        }
        foreach ($d in $exclusions) {
            if (-not $mp) { $unknown++ }
            elseif (@($mp.ExclusionPath) -contains $d) { $ok++ }
            else { $different++; Log INFO ('Нет исключения Defender для ' + $d + '. Не добавлялось.') }
        }
    }
    if ($St.NvDrs -and @($St.NvSet | Where-Object { $_ }).Count) {
        $unknown += @($St.NvSet | Where-Object { $_ }).Count
        Log INFO 'Параметры NVIDIA здесь не проверялись. Они доступны в отдельном блоке NVIDIA с выгрузкой Inspector.'
    }
    Log INFO ('Отчёт. Совпало ' + $ok + ', расхождений ' + $different + ', не проверено ' + $unknown + '. Настройки не изменялись. Это не замер FPS.')
}

function Start-AutoReport {
    Enter-BoostLock
    try {
        $st = Read-BoostState
        if (-not $st -or $st.RolledBack -or ($st.PSObject.Properties['AfterReportEnabled'] -and -not $st.AfterReportEnabled)) {
            try { Remove-AfterReportTask } catch {}
            return $null
        }
        Set-StateProp $st 'AfterReportEnabled' $false
        Set-StateProp $st 'AfterReportStartedAt' (Get-Date).ToString('o')
        Save-StateObj $st
        try { Remove-AfterReportTask }
        catch { Log INFO ('Задачу отчёта удалить не удалось; повторный запуск отчёта уже запрещён сохранённым состоянием: ' + $_.Exception.Message) }
        return $st
    } finally { Exit-BoostLock }
}


function Main {
    if (-not (Test-Admin)) { Request-Admin; return 3 }
    Set-NoQuickEdit
    Show-Head 'САМОПРОВЕРКА'
    if ($Auto) { $St = Start-AutoReport } else { $St = Read-BoostState }
    if (-not $St -and $Auto) { return 0 }
    try { $Rg = Read-Json $RegFile } catch { $Rg = $null; Log INFO $_.Exception.Message }
    if (-not $St -or $St.RolledBack) { Write-Host '  Проверять нечего.'; if (-not $Auto) { Wait-Key }; return 0 }
    if ($Auto) { Write-Measure $St }
    Show-DriftReport $St $Rg
    if ($Auto) { Wait-Close 120; return 0 }
    $names = @('Реестр и службы', 'Задачи Windows', 'Питание', 'Загрузчик и таймер', 'VBS', 'Сжатие памяти', 'Монитор', 'NVIDIA', 'Приложения, Defender и меню (область из истории)', 'Ярлыки', 'Лимит FPS в RTSS')
    $n = 0
    $items = @($names | ForEach-Object { $n++; [pscustomobject]@{ N = $n; Text = $_; Pre = $false } })
    $pick = @(Ask-Multi 'Какие блоки проверить с повторным применением?' 'Ничего не выбрано. Повторное применение может заменить твои последующие настройки. Параметры устройств из реестра остаются без изменений. В блоке приложений может применяться удаление для всех пользователей, включая старые установки 3.0.' $items)
    if ($pick.Count -eq 0) { return 0 }
    $reviewed = ConvertTo-Json -InputObject @($St, $Rg) -Depth 14 -Compress
    $apps = @()
    if ($pick -contains 9) {
        $apps = @(Get-AppRepairPlan $St)
        if ($apps.Count) {
            foreach ($entry in $apps) {
                $scope = if ($entry.AllUsers) { 'все пользователи' } else { 'текущий пользователь' }
                Write-Host ('  Удалить ' + $entry.Package + ' — ' + $scope) -ForegroundColor Yellow
            }
            Write-Host '  Для повторного удаления этих приложений введи УДАЛИТЬ. Другой ответ отменит исправление.'
            if ((Read-Line) -cne 'УДАЛИТЬ') { return 2 }
        }
    }
    if (-not (Ask 'Повторно применить выбранные блоки?' 'Остальные останутся без изменений.' 'Применить' 'Отмена' 2)) { return 2 }
    Enter-BoostLock
    try {
        $St = Read-BoostState; $Rg = Read-RegistryBackup
        if (-not $St -or $St.RolledBack -or (ConvertTo-Json -InputObject @($St, $Rg) -Depth 14 -Compress) -cne $reviewed) {
            throw 'Состояние BOOST изменилось. Запусти проверку снова.'
        }
        if ($pick -contains 9 -and (ConvertTo-Json -InputObject @(Get-AppRepairPlan $St) -Compress) -cne (ConvertTo-Json -InputObject $apps -Compress)) {
            throw 'Список приложений изменился. Запусти проверку снова.'
        }
        if ($pick -contains 1) { Check-Registry $Rg }
        if ($pick -contains 2) { Check-Tasks $St }
        if ($pick -contains 3) { Check-Power $St }
        if ($pick -contains 4) { Check-Boot $St }
        if ($pick -contains 5) { Check-Vbs $St $Rg }
        if ($pick -contains 6) { Check-Memory $St }
        if ($pick -contains 7) { Check-Monitor $St }
        if ($pick -contains 8) { Check-Nvidia $St }
        if ($pick -contains 9) { Check-Apps $St $apps }
        if ($pick -contains 10) { Check-Links }
        if ($pick -contains 11) { Check-RtssFrameLimit $St }
        Set-StateProp $St 'Checked' (Get-Date).ToString('o'); Save-StateObj $St
        $errors = [Math]::Max([int]$Chk.Failed.Count, [int]$Count.ERR)
        Add-BoostHistory 'system' 'Ручная самопроверка' ('Повторно применено · '+$Chk.Fixed+' / Сохранено без изменений · '+$Chk.Kept+' / Ошибок · '+$errors) '' $(if ($errors) {'error'} else {'ok'})
    } finally { Exit-BoostLock }
    Write-Host ('  Повторно применено: ' + $Chk.Fixed + '; сохранено без изменений: ' + $Chk.Kept + '; ошибок: ' + $errors)
    Wait-Key
    if ($errors) { return 1 }
    return 0
}

$code = 1
try { $code = Main | Select-Object -Last 1 }
catch {
    Write-Host ('  Ошибка: ' + $_.Exception.Message) -ForegroundColor Red
    Write-LogFile ('[ОШИБ] Самопроверка прервана: ' + $_.Exception.Message)
    Wait-Key
}
[Environment]::Exit([int]$code)
'@

# ---------------------------------------------------------------------
#  Установка: скрипты в папку бэкапа, иконки, ярлыки, задачи
# ---------------------------------------------------------------------
$IconRaven = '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'
$IconGame  = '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'

function Q([string]$S) { return ("'" + $S.Replace("'", "''") + "'") }

# Блок подписи из начала этого же файла: он же идёт в начало каждого скрипта в папке бэкапа
function Get-SignBlock {
    $t = [IO.File]::ReadAllText($env:P3_SELF, [Text.Encoding]::UTF8)
    $m = [regex]::Match($t, '(?ms)^:: =+.*?^:: =+[^\r\n]*')
    if ($m.Success) { return @($m.Value -split "\r?\n") }
    return @()
}

function Get-NestedText([string]$Kind, [string]$Body, [bool]$WithNv) {
    $L = New-Object System.Collections.Generic.List[string]
    foreach ($x in @('<# :', '@echo off', 'chcp 65001 >nul', 'set "P3_SELF=%~f0"', 'set "P3_ARG=%~1"', 'powershell -NoProfile -ExecutionPolicy Bypass -Command "try { [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false); [Console]::InputEncoding = [Console]::OutputEncoding; $OutputEncoding = [Console]::OutputEncoding; iex ([IO.File]::ReadAllText($env:P3_SELF,[Text.Encoding]::UTF8)) } catch { $r=$_; $d=[IO.Path]::Combine([IO.Path]::GetTempPath(),''PLAYSIN-BOOST-error.txt''); $m=$r.ToString()+[Environment]::NewLine+$r.InvocationInfo.PositionMessage+[Environment]::NewLine+$r.ScriptStackTrace; try { [IO.File]::WriteAllText($d,$m,[Text.Encoding]::UTF8) } catch {}; Write-Host $m -ForegroundColor Red; Write-Host (''Error details: ''+$d); exit 1 }"', 'set "P3_EXIT=%errorlevel%"', 'if "%P3_EXIT%"=="1" pause', 'exit /b %P3_EXIT%')) { $L.Add($x) }
    foreach ($x in @(Get-SignBlock)) { $L.Add($x) }
    $L.Add('#>')
    $L.Add('# ' + $BR.Sign.TrimStart(';', ' ') + ' · ' + $Kind)
    $L.Add('$ErrorActionPreference = ''Stop''')
    $L.Add('$ProgressPreference = ''SilentlyContinue''')
    $L.Add('try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}')
    $kv = @()
    foreach ($k in @('Tag', 'Short', 'Pack', 'Title', 'Sign', 'Shop', 'Seller', 'Social', 'Plus')) { $kv += ($k + ' = ' + (Q ([string]$BR[$k]))) }
    $L.Add('$BR = @{ ' + ($kv -join '; ') + '; Client = $' + ([string][bool]$BR.Client).ToLower() + ' }')
    foreach ($n in @('P3Version', 'P3Root', 'Desktop', 'LogName', 'LogPath', 'LogCopy', 'RegFile', 'StateFile', 'MeasureFile', 'DrsBackup', 'NvDir', 'DrsDir', 'RollbackName', 'GameName', 'CheckName', 'ProgDir', 'TaskAfter', 'TaskGame', 'TaskAuto', 'TaskReset', 'GuidRx')) {
        $L.Add('$' + $n + ' = ' + (Q ([string](Get-Variable -Name $n -ValueOnly))))
    }
    $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $L.Add('if ([Security.Principal.WindowsIdentity]::GetCurrent().User.Value -ne ' + (Q $sid) + ') { throw ''Запусти инструмент из учётной записи владельца бэкапа.'' }')
    $L.Add($CommonCode)
    if ($WithNv) { $L.Add($NvCode) }
    $L.Add($NestedCode)
    $L.Add($Body)
    return (($L -join "`r`n") -replace "(?<!`r)`n", "`r`n")
}

function Write-Readme {
    $t = @(('Здесь хранится бэкап ' + ($BR.Title -replace ' · ', ' ') + '.'), 'Не удаляй эту папку: без неё откат не сработает.', ('Откатить всё: ярлык «' + $RollbackName + '» на рабочем столе.'))
    if ($SkipLinks) { $t[2]='Для отката открой файл «'+$RollbackName+'.bat» в этой папке.' }
    $t += $BR.Seller # @client
    $t += $BR.Social # @client
    [IO.File]::WriteAllText((Join-Path $P3Root 'ПРОЧИТАЙ.txt'), (($t + '') -join "`r`n"), $Utf8Bom)
}

# Откат, игровой режим и самопроверка в папку бэкапа, ярлык отката: до первой правки
function Install-Nested([switch]$SkipLinks) {
    Section 'Откат и самопроверка'
    [void](New-Item -ItemType Directory -Path $P3Root -Force)
    try {
        [IO.File]::WriteAllBytes((Join-Path $P3Root 'raven.ico'), [Convert]::FromBase64String($IconRaven))
        [IO.File]::WriteAllBytes((Join-Path $P3Root 'game.ico'), [Convert]::FromBase64String($IconGame))
    } catch { Log INFO ('Иконки ярлыков не записались, будут стандартные: ' + $_.Exception.Message) }
    $ok = $true
    $files = @(
        @(($RollbackName + '.bat'), 'откат', $RollbackBody, $false),
        @(($GameName + '.bat'), 'игровой режим', $GameBody, $false),
        @(($CheckName + '.bat'), 'самопроверка', $CheckBody, $true)
    )
    foreach ($f in $files) {
        try {
            $text = Get-NestedText $f[1] $f[2] $f[3]
            $tokens = $null; $errors = $null
            [void][Management.Automation.Language.Parser]::ParseInput($text, [ref]$tokens, [ref]$errors)
            if ($errors.Count -gt 0) { throw 'Скрипт содержит синтаксическую ошибку' }
            $path = Join-Path $P3Root $f[0]
            Write-BoostTextAtomic $path $text
        }
        catch { $ok = $false; Log ERR ($f[0] + ': ' + $_.Exception.Message) }
    }
    try { Write-Readme } catch {}
    if ($SkipLinks) { return $ok }
    try { New-RollbackLink; Log OK ('Откат готов заранее: ярлык «' + $RollbackName + '» на рабочем столе, скрипты в ' + $P3Root) }
    catch { Log INFO ('Ярлык отката: ' + $_.Exception.Message + '. Откат можно запустить файлом в ' + $P3Root) }
    return $ok
}

function Register-P3Task([string]$Name, [string]$Exe, [string]$Arg, [bool]$AtLogon, [int]$DelayMin, [string]$Desc) {
    $user = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    $act = New-ScheduledTaskAction -Execute $Exe -Argument $Arg -WorkingDirectory $P3Root
    $pr = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Highest
    # Only the manual shortcut needs a second instance to request a stop.
    $instances = if ($Name -in @($TaskAuto,$TaskReset)) { 'IgnoreNew' } else { 'Parallel' }
    $set = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances $instances
    $p = @{ TaskName = $Name; Action = $act; Principal = $pr; Settings = $set; Description = $Desc; Force = $true }
    if ($AtLogon) {
        $tr = New-ScheduledTaskTrigger -AtLogOn -User $user
        if ($DelayMin -gt 0) { $tr.Delay = ('PT' + $DelayMin + 'M') }
        $p.Trigger = $tr
    }
    [void](Register-ScheduledTask @p -ErrorAction Stop)
}

# Игровой режим (ярлык и задача) и задача замера «после» с самопроверкой
function Get-GameTaskDefinitions {
    $game=Join-Path $P3Root ($GameName+'.bat')
    $ps=Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    foreach ($action in @('reset','auto')) {
        $cmd='$env:P3_SELF='+ (Q $game) + ';$env:P3_ARG='+(Q $action)+';& ([scriptblock]::Create([IO.File]::ReadAllText($env:P3_SELF,[Text.Encoding]::UTF8)))'
        $encoded=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cmd))
        $arguments='-NoProfile -NonInteractive -WindowStyle Hidden -EncodedCommand '+$encoded
        if ($action -eq 'reset') {
            [pscustomobject]@{Name=$TaskReset;Label='Восстановление после входа';Exe=$ps;Arg=$arguments;AtLogon=$true;Desc=($BR.Pack+' — восстановить параметры после прерывания игрового режима')}
        } else {
            [pscustomobject]@{Name=$TaskAuto;Label='Запуск из приложения';Exe=$ps;Arg=$arguments;AtLogon=$false;Desc=($BR.Pack+' — игровой режим для запущенной игры из приложения')}
        }
    }
    [pscustomobject]@{Name=$TaskGame;Label='Ручной запуск';Exe=$env:ComSpec;Arg=('/c ""'+$game+'""');AtLogon=$false;Desc=($BR.Pack+' — игровой режим')}
}

function Register-GameRecoveryTask($St) {
    foreach ($task in @(Get-GameTaskDefinitions)) {
        if ($task.Name -ne $TaskGame) { Register-P3Task $task.Name $task.Exe $task.Arg $task.AtLogon 0 $task.Desc }
    }
}

function Install-Tasks {
    Section 'Ярлыки и задачи'
    $game = Join-Path $P3Root ($GameName + '.bat')
    $check = Join-Path $P3Root ($CheckName + '.bat')
    try {
        Register-P3Task $TaskGame $env:ComSpec ('/c ""' + $game + '""') $false 0 ($BR.Pack + ': игровой режим, ярлык на рабочем столе')
        New-GameLink
        Log OK ('Ярлык «' + $GameName + '»: клик включает, второй клик выключает, без окна UAC')
    } catch { Log ERR ('Игровой режим: ' + $_.Exception.Message) }
    try {
        Register-GameRecoveryTask $State
        Log OK 'Доступны автоматический игровой режим и возврат временных параметров после входа'
    } catch { Log ERR ('Задачи игрового режима: '+$_.Exception.Message) }
    try {
        Set-AfterReportTask ([bool]$State.AfterReportEnabled)
        if ($State.AfterReportEnabled) { Log OK 'Автоотчёт включён: один раз через 5 минут после следующего входа, без исправлений' }
        else { Log OK 'Автоотчёт выключен; ранее созданная задача удалена. Ручная самопроверка сохранена' }
    } catch { Log ERR ('Настройка автоотчёта: ' + $_.Exception.Message) }
}

# ---------------------------------------------------------------------
#  Итог: было/стало, что сделать руками, подсказки, последнее окно
# ---------------------------------------------------------------------
function Show-BeforeAfter($Before, $After) {
    Section 'Было / стало'
    $head = '   ' + 'Параметр'.PadRight(28) + 'Было'.PadRight(29) + 'Стало'
    Write-Host $head -ForegroundColor White
    Write-LogFile $head
    foreach ($k in $After.Keys) {
        $b = '?'
        if ($Before -and $Before.Contains($k)) { $b = [string]$Before[$k] }
        $a = [string]$After[$k]
        $line = '   ' + (Get-Cell $k).PadRight(28) + (Get-Cell $b).PadRight(29) + (Get-Cell $a)
        $color = 'Gray'
        if ($a -ne $b) { $color = 'Green' }
        Write-Host $line -ForegroundColor $color
        Write-LogFile $line
    }
    Write-Host '   Часть пунктов заработает после перезагрузки. Ручная самопроверка доступна в меню.' -ForegroundColor DarkGray
}

function Get-ManualNotes($Sys, [string]$NvRes, $Done) {
    $n = @()
    if (@($State.Plan) -contains 'frame-limit' -and $State.FrameLimit -and -not $State.FrameLimitApplied) { $n+=('Лимит FPS '+$State.FrameLimit.Value+' автоматически не применён. Выставь его в игре или панели драйвера; 0 отключает только соответствующий ограничитель.') }
    if ($NvRes -eq 'nodriver') { $n += 'Поставь драйвер NVIDIA (приложение NVIDIA или nvidia.com) и запусти BOOST ещё раз: профиль NVIDIA пропущен.' }
    if ($Sys.IsAmdGpu) { $n += 'Radeon: в Adrenalin включи FreeSync, если монитор его умеет, и выключи Мгновенный повтор, если не пишешь клипы.' }
    if (@($Done) -contains 'Process Lasso') {
        if ($BR.Client) { $n += 'Process Lasso поставлен и выключен до настройки с продавцом, автозапуск включается после настройки.' }
        else { $n += 'Process Lasso поставлен и выключен: автозапуск включить после настройки.' }
    }
    if (@($Done).Count -gt 0) {
        if ($BR.Client) { $n += ('Программы из меню (' + (@($Done) -join ', ') + ') настраивает продавец вместе с тобой. Установщики в папке «' + (Split-Path -Leaf $ProgDir) + '» на рабочем столе.') }
        else { $n += ('Программы из меню (' + (@($Done) -join ', ') + ') поставлены без настройки. Установщики в папке «' + (Split-Path -Leaf $ProgDir) + '» на рабочем столе.') }
    }
    return $n
}

function Show-List([string]$Title, $Items, [string]$Color) {
    $Items = @($Items | Where-Object { $_ })
    if ($Items.Count -eq 0) { return }
    Section $Title
    foreach ($i in $Items) {
        Write-Host ('   · ' + $i) -ForegroundColor $Color
        Write-LogFile ('  · ' + $i)
    }
}

function Show-Final {
    Write-Host ''
    if ($State.RunStatus -eq 'Completed') { Write-Host '  Настройка завершена. Перезагрузи ПК, когда будет удобно.' -ForegroundColor Green }
    else { Write-Host ('  Настройка выполнена не полностью. Ошибка на этапе «' + (Get-FailedStep $State) + '». Доступен откат.') -ForegroundColor Yellow }
    if ($State.AfterReportEnabled) { Write-Host '  После следующего входа будет один отчёт, затем автоотчёт выключится.' }
    else { Write-Host '  Автоотчёт выключен. Самопроверку можно запустить вручную из меню.' }
    Write-Host ('  Откат: ярлык «' + $RollbackName + '» или пункт в основном BAT.')
    Show-BoostLog
    Wait-Key
}

# PLAYSIN BOOST 3.0 · playsin333
# ---------------------------------------------------------------------
#  Главный порядок работы
# ---------------------------------------------------------------------
function Invoke-Step([string]$Name, [scriptblock]$Do) {
    try { & $Do } catch { Log ERR ($Name + ': ' + $_.Exception.Message + ' (остальное идёт дальше)') }
}

function Ask-Profile($Sys, [string]$Auto) {
    $prof = $Auto
    $manual = $false
    while ($true) {
        $fl = Get-Flags $Sys $prof $manual
        Show-Profile $Sys $prof $fl
        if ((Ask-Opt 'Всё верно?' '' @('Всё верно', 'Сменить профиль') 1) -eq 1) { return @{ Prof = $prof; Flags = $fl; Manual = $manual } }
        $n = Ask-Opt 'Какой профиль?' '' @('Включить адаптацию CPU/RAM/GPU', 'Без адаптации CPU/RAM/GPU', 'Ноутбук') (@{ Weak = 1; Strong = 2; Laptop = 3 }[$Auto])
        $pick = @('Weak', 'Strong', 'Laptop')[$n - 1]
        if ($Sys.IsLaptop -and $pick -ne 'Laptop') {
            Write-Host ''
            Write-Host '  Это ноутбук. Если затем выбрать питание 3.0, профиль ПК применит настройки для настольного компьютера. Возможны нагрев и шум.' -ForegroundColor Yellow
            if ((Ask-Opt 'Какой профиль оставляем?' '' @('Вернуть «Ноутбук»', 'Всё равно профиль ПК') 1) -eq 1) { $pick = 'Laptop' }
        }
        $prof = $pick
        $manual = $true
    }
}

function Write-HardwareLog($Sys, [string]$Prof, $Pp, $Lines) {
    Section 'Железо и профиль'
    $dev = 'ПК'
    if ($Sys.IsLaptop) { $dev = 'ноутбук' }
    Write-LogFile ('Устройство: ' + $dev + ' · Windows: ' + $Sys.Name)
    Write-LogFile ('Процессор: ' + $Sys.Cpu)
    $g = $Sys.Gpu
    if ($Sys.Main -and $Sys.Main.VramGB -gt 0) { $g = $g + ' (' + $Sys.Main.VramGB + ' ГБ)' }
    Write-LogFile ('Видеокарта: ' + $g)
    $ram = [string]$Sys.RamGB + ' ГБ'
    if ($Sys.RamMHz -gt 0) { $ram = $ram + ' · ' + (($Sys.RamType + ' ' + $Sys.RamMHz + ' МГц').Trim()) }
    Write-LogFile ('Память: ' + $ram)
    Write-LogFile ('Диск C: ' + $Sys.DiskNote)
    if ($Sys.Refresh) { Write-LogFile ('Монитор: ' + $Sys.Refresh.Current + ' Гц (умеет ' + $Sys.Refresh.Max + ' Гц)') }
    $yn = @{ $true = 'да'; $false = 'нет' }
    $how = ''
    if ($Pp.Manual) { $how = ' (выбран вручную)' }
    Write-LogFile ('Профиль: ' + $ProfileTitle[$Prof] + $how + ' · пункты для слабой видеокарты: ' + $yn[[bool]$Pp.Flags.Video] + ' · для слабого процессора и памяти: ' + $yn[[bool]$Pp.Flags.System])
    Section 'Ответы'
    foreach ($l in $Lines) { Write-LogFile ('  ' + $l) }
}

# Замер «до»: первый замер не перезаписывается при повторном запуске
function Write-MeasureBefore($Sys) {
    Section 'Замер «до»'
    $snap = Get-Snapshot $null
    $lag = Get-LagState $Sys
    if (-not (Test-Path -LiteralPath $MeasureFile)) {
        $m = [ordered]@{ Sign = $BR.Sign; At = (Get-Date).ToString('o'); Before = $snap; Lag = $lag }
        [IO.File]::WriteAllText($MeasureFile, (ConvertTo-Json -InputObject $m -Depth 5), $Utf8NoBom)
    }
    Log INFO ('Процессов: ' + (Format-Measurement $snap.Procs) + ' · работающих служб: ' + (Format-Measurement $snap.Services) + ' · занято памяти: ' + (Format-Measurement $snap.RamUsedMB ' МБ'))
    Log INFO ('Программ в автозагрузке: ' + $lag['Автозагрузка, шт.'] + ' · схема питания: ' + $lag['Схема питания'])
    $tm = 'по умолчанию'
    try {
        $parts = @()
        if ((Get-BcdValue 'useplatformclock') -match '^(Yes|Да)$') { $parts += 'HPET принудительно' }
        if ((Get-BcdValue 'disabledynamictick') -match '^(Yes|Да)$') { $parts += 'dynamic tick выкл' }
        if ($parts.Count -gt 0) { $tm = ($parts -join ', ') }
    } catch { $tm = '?' }
    Log INFO ('Таймер: ' + $tm + ' · загрузка Windows: ' + (Format-Boot $snap.BootMs))
    return $lag
}

# Windows даёт одну точку в сутки: на время снимаем ограничение и сразу возвращаем как было
function New-P3RestorePoint {
    Section 'Точка восстановления'
    $key = 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    if ($State.PendingRestorePoint) { Resume-BoostRestorePoint $State }
    $old = Get-RegValue $key 'SystemRestorePointCreationFrequency'
    if ($old -and ($old.Kind -ne 'DWord' -or $null -eq $old.Value)) { throw 'Неизвестный тип интервала создания точек восстановления.' }
    $State.PendingRestorePoint = @{ Schema=1; Existed=($null -ne $old); Original=$old }
    try { Save-State }
    catch { $State.PendingRestorePoint = $null; throw }
    $desc = $BR.Pack + ' ' + (Get-Date -Format 'dd.MM.yyyy HH:mm')
    $made = $false
    $why = ''
    try {
        # Respect the pre-existing System Protection setting.
        Set-RawReg $key 'SystemRestorePointCreationFrequency' 'DWord' 0
        Write-Host '   Создаю точку восстановления, это может занять минуту...' -ForegroundColor DarkGray
        Checkpoint-Computer -Description $desc -RestorePointType MODIFY_SETTINGS -ErrorAction Stop -WarningAction SilentlyContinue
        $made = (@(Get-ComputerRestorePoint -ErrorAction SilentlyContinue | Where-Object { $_.Description -eq $desc }).Count -gt 0)
    } catch { $why = $_.Exception.Message }
    finally {
        try {
            Resume-BoostRestorePoint $State
        } catch {
            Log ERR ('Не восстановлен параметр SystemRestorePointCreationFrequency. ' + $_.Exception.Message)
            throw 'Настройка остановлена. Проверь параметр частоты создания точек восстановления.'
        }
    }
    if ($made) { Log OK ('Точка восстановления «' + $desc + '» создана и найдена в списке'); return $true }
    if (-not $why) { $why = 'в списке точек её нет (защита системы выключена или мало места)' }
    Log INFO ('Точка восстановления не появилась: ' + $why)
    $c = Ask-Opt 'Продолжаем без точки восстановления?' 'Бэкап каждого значения и откат ярлыком работают и без неё.' @('Продолжить', 'Остановиться') 2
    return ($c -eq 1)
}

function Invoke-Setup([string]$Mode, [string]$Preset) {
    Set-ConsoleLook
    if (-not (Test-Admin)) { Request-Admin; return 3 }
    if (-not (Test-SameUser)) { return (Stop-Nothing 'Запусти BOOST из своей учётной записи Windows.') }
    if (-not (Test-Unpacked)) { return (Stop-Nothing 'Сначала распакуй всю папку из архива.') }
    Write-Host ''
    Write-Host '  Смотрю железо, это пара секунд...' -ForegroundColor DarkGray
    $Sys = Get-SystemInfo
    $Pp = Ask-Profile $Sys (Get-AutoProfile $Sys)
    $Prof = $Pp.Prof
    $Fl = $Pp.Flags
    $Ctx = Get-Context $Sys $Prof
    while ($true) {
        $script:BoostCatalog = @(Get-BoostPlan $Sys $Preset $Fl | Where-Object { $Mode -eq 'Manual' -or $_.Id -notin @('security','apps','programs') })
        $plan = @($script:BoostCatalog | Where-Object { $_.Pre })
        if ($Mode -eq 'Manual') { $plan = @(Select-BoostPlan $plan $true) }
        else {
            Write-Host ('  Предлагаются блоки — ' + ($plan.Title -join ', ')) -ForegroundColor Cyan
            if (Ask 'Изменить предложенный набор блоков?' 'Удаление приложений, установка программ и блок защиты доступны в ручном режиме.' 'Изменить' 'Оставить' 2) { $plan = @(Select-BoostPlan $plan $false) }
        }
        foreach ($extra in @($plan | Where-Object { $_.Id -in @('power','global-timer','video','network','nvidia','amd','storage','grouping','keyboard') -or
                ($Preset -eq 'Gaming' -and $_.Id -in @('interface','appearance','browser-memory','memory','privacy','tasks','services','defender')) })) {
            if (-not (Ask ('Применить для всей Windows — ' + $extra.Title + '?') $extra.About 'Применить' 'Пропустить блок' 2)) {
                $plan = @($plan | Where-Object { $_.Id -ne $extra.Id })
            }
        }
        if (@($plan.Id) -contains 'timer' -and -not (Ask 'Разрешить изменение таймеров загрузчика?' 'BOOST сможет снять принудительный useplatformclock и изменить dynamic tick. При изменении загрузчика BitLocker будет приостановлен на одну перезагрузку.' 'Разрешить' 'Пропустить блок' 2)) {
            $plan = @($plan | Where-Object { $_.Id -ne 'timer' })
        }
        if ($plan.Count -eq 0) { return (Stop-Nothing 'Ни один блок не выбран.') }
        $A = Get-Answers $Sys $Prof $Fl $Ctx $Mode @($plan.Id)
        $A.Preset = $Preset
        if (-not $A.LegacySystem) { $plan = @($plan | Where-Object { $_.Id -ne 'system' }) }
        if (-not $A.NoAccel -and -not $A.Monitor) { $plan = @($plan | Where-Object { $_.Id -ne 'input' }) }
        if ($A.FrameLimit) { $plan=@($plan | Where-Object { $_.Id -ne 'frame-limit' })+@([pscustomobject]@{Id='frame-limit';Title='Выбранный лимит FPS';About=(Get-FrameLimitText $A.FrameLimit)}) }
        if ((@($plan.Id) -contains 'nvidia' -or $A.FrameLimit.Backend -eq 'Nvidia') -and -not (Test-Path -LiteralPath (Join-Path $NpiSrc 'nvidiaProfileInspector.exe'))) {
            return (Stop-Nothing 'Для выбранной настройки нужен nvidiaProfileInspector.exe. Распакуй папку nvidia рядом с батником.')
        }
        if (@($plan.Id) -contains 'game-profiles' -and -not $A.GameProfiles.Count -and -not $A.GameDownloadPercent -and -not ($Mode -eq 'Manual' -and $A.GameClose.Count)) {
            Write-Host '  Игры не выбраны. Существующие профили сохраняются.' -ForegroundColor Yellow
            $plan = @($plan | Where-Object { $_.Id -ne 'game-profiles' })
        }
        if ($plan.Count -eq 0) { return (Stop-Nothing 'Нет выбранных действий.') }
        Show-SetupWarning $A $Prof
        $startup = @()
        if (@($plan.Id) -contains 'startup') {
            $startup = @(Select-Startup @(Get-StartupItems | Where-Object { $_.Enabled }) ([bool]$Ctx.OneDrive.Block))
        }
        $A.Startup = $startup
        $A.KeepCapture = $true
        if (@($plan.Id) -contains 'video') { $A.KeepCapture = Ask 'Сохранять запись и игровые клипы Windows?' 'Нужно для записи через Game Bar. OBS этим параметром не управляется.' 'Сохранить' 'Выключить' 1 }
        $A.AfterReportEnabled = Ask 'Создавать повторный лог после перезагрузки?' 'Один отчёт через 5 минут после следующего входа. После попытки задача удаляется; повторного лога при каждом включении не будет. Только проверка, без автоматического исправления. Можно отказаться и запускать самопроверку вручную.' 'Да, проверять после входа' 'Нет, только вручную' 2
        $cleanupPreview = @()
        if (@($plan.Id) -contains 'cleanup') {
            $cleanupPreview = @(Get-CleanupPreview | Where-Object { $_.Files.Count -gt 0 })
            if (-not $cleanupPreview.Count) {
                Write-Host '  Нет доступных для очистки файлов старше 7 суток. Пропускаю очистку.'
                $plan = @($plan | Where-Object { $_.Id -ne 'cleanup' })
            } elseif (-not (Confirm-Cleanup $cleanupPreview)) { return (Stop-Nothing 'Очистка не подтверждена.') }
        }
        if ($plan.Count -eq 0) { return (Stop-Nothing 'Ни один блок не выбран.') }
        $A.Blocks = @($plan.Id)
        $L = Show-Answers $Sys $Prof $Fl $Ctx $A
        Show-BoostPlan $plan $A
        if (@($plan.Id) -contains 'apps' -and (@($A.Junk).Count -gt 0 -or $A.Light -or $A.OneDrive)) {
            Write-Host '  Удаление Appx не откатывается автоматически. Область показана в плане; классические компоненты и OneDrive могут затрагивать систему.' -ForegroundColor Yellow
            Write-Host '  Для разрешения удаления введи УДАЛИТЬ. Любой другой ответ отменяет настройку.'
            if ((Read-Line) -cne 'УДАЛИТЬ') { return (Stop-Nothing 'Удаление не подтверждено.') }
        }
        $c = Ask-Opt 'Начинаем?' 'Проверь блоки и последствия. При ошибке выполнение остановится, откат останется доступен.' @('Начать', 'Изменить выбор и ответить заново', 'Отмена') 3
        if ($c -eq 1) { break }
        if ($c -eq 3) { return (Stop-Nothing 'Отменено.') }
    }

    Enter-BoostLock
    if (Test-Path -LiteralPath $GameFile) {
        $prior=Read-BoostState
        if (-not $prior) {throw 'Состояние прежнего игрового режима не прочитано; новая настройка не запускается'}
        [void](Game-Off $prior)
        Log INFO 'Временные параметры прежнего игрового режима возвращены до новой настройки'
    }
    Protect-BoostDirectory
    $ob = Test-OldBackups
    if ($ob -eq 'exit') { Wait-Key; return 2 }

    # Лог, бэкап и откат: всё до первой правки
    [void](New-Item -ItemType Directory -Path $P3Root -Force)
    if (Test-Path -LiteralPath $LogPath) {
        Write-LogFile ''
        Write-LogFile ('=================== Повторный запуск · ' + (Get-Date -Format 'dd.MM.yyyy HH:mm') + ' ===================')
    }
    Write-LogFile ($BR.Title + ' · лог настройки')
    Write-LogFile ('Дата: ' + (Get-Date -Format 'dd.MM.yyyy HH:mm') + '   Профиль: ' + $ProfileTitle[$Prof] + '   Windows: ' + $Sys.Name)
    Write-LogFile $BR.Seller # @client
    Write-LogFile ('Исходные значения отслеживаемых настроек сохраняются в ' + $P3Root + '. Для их возврата используй «' + $RollbackName + '».')
    Write-HardwareLog $Sys $Prof $Pp $L

    Initialize-Backup
    $ans = @{}
    foreach ($k in $A.Keys) {
        if ($k -eq 'Junk') { $ans[$k] = @($A.Junk | ForEach-Object { $_.Title }) } else { $ans[$k] = $A[$k] }
    }
    $State.Profile = $Prof
    $State.ProfileManual = [bool]$Pp.Manual
    $State.Flags = $Fl
    $State.Mode = $Mode
    $State.Preset = $Preset
    $State.Plan = @($plan | ForEach-Object { $_.Id })
    $State.RunStatus = 'Prepared'
    $State.Results = @()
    $State.AfterReportEnabled = [bool]$A.AfterReportEnabled
    $State.Answers = $ans
    $State.RamGB = $Sys.RamGB
    $State.IsLaptop = [bool]$Sys.IsLaptop
    # Skipping the block or submitting an empty selection must leave the saved library intact.
    if ($A.GameProfiles.Count -or -not $State.ContainsKey('GameProfiles')) { $State.GameProfiles = @($A.GameProfiles) }
    $State.GameDownloadPercent=[int]$A.GameDownloadPercent
    if (-not $State.ContainsKey('GamePurge')) { $State.GamePurge = $false }
    $State.GameClose = @($A.GameClose | Where-Object { $_ } | Select-Object -Unique)
    $State.GameForceClose = ($Mode -ne 'Manual' -and $State.GameClose.Count -gt 0 -and [bool]$A.GameForceClose)
    $State.GameProcs = @(@($IfeoGames) + @($GameExeNames) | Select-Object -Unique)
    $State.GameRoots = @($Ctx.GameRoots | Where-Object { $_ })
    Save-State
    if (-not (Install-Nested)) { throw 'Скрипты восстановления не готовы. Основная настройка не запущена.' }
    $lagBefore = Write-MeasureBefore $Sys
    if (-not (New-P3RestorePoint)) { return (Stop-Nothing ('Остановлено перед первой правкой. Бэкап и откат лежат в ' + $P3Root + '.')) }

    Write-Host ''
    Write-Host '  Настраиваю. Окно не закрывай, это займёт несколько минут.' -ForegroundColor White
    $nv = 'skip'; $done = @()
    $State.RunStatus = 'Applying'; Save-State
    $stepNumber = 0
    foreach ($step in $plan) {
        $stepNumber++
        Write-Host ('  [' + $stepNumber + ' из ' + $plan.Count + '] ' + $step.Title) -ForegroundColor Cyan
        $State.ActiveStep = $step.Id; Save-State
        $beforeErrors = $Count.ERR
        try {
            switch ($step.Id) {
                'system' { Invoke-SystemTweaks $Sys $Prof $Fl $A }
                'interface' { Invoke-InterfaceTweaks $Sys $Prof $Fl $A }
                'appearance' { Invoke-AppearanceTweaks $Sys $Prof $Fl $A }
                'grouping' { Invoke-GroupingTweaks $Sys $Prof $Fl $A }
                'browser-memory' { Invoke-BrowserMemoryTweaks $Sys $Prof $Fl $A }
                'memory' { Invoke-MemoryTweaks $Sys $Prof $Fl $A }
                'storage' { Invoke-StorageTweaks $Sys $Prof $Fl $A }
                'global-timer' { Invoke-GlobalTimerTweaks $Sys $Prof $Fl $A }
                'keyboard' { Invoke-KeyboardTweaks $Sys $Prof $Fl $A }
                'security' { Invoke-SecurityTweaks $Sys $A }
                'power' { Invoke-Power $Sys $Prof $A }
                'network' { Invoke-NetTweaks $Sys $A }
                'privacy' { Invoke-BackgroundTweaks $Sys $A $Ctx }
                'startup' { Invoke-StartupTweaks $Sys $A $Ctx }
                'tasks' { Invoke-TaskTweaks $Sys $A $Ctx }
                'services' { Invoke-ServiceTweaks $Sys $A $Ctx }
                'defender' { Invoke-DefenderTweaks $Sys $A $Ctx }
                'video' { Invoke-VideoTweaks $Sys $Prof $Fl $A }
                'game-profiles' { Invoke-GameProfiles $A.GameProfiles }
                'nvidia' { $nv = Invoke-Nvidia $Sys $Fl $A }
                'amd' { [void](Apply-AmdProfile ([bool]$Fl.Video) ([bool]$Sys.IsLaptop) ([bool]$A.ChangeQuality)) }
                'apps' { Invoke-Apps $Sys $A $Ctx }
                'input' { Invoke-MouseMonitor $Sys $A }
                'timer' { Invoke-Timer $Sys $A }
                'programs' { $done = @(Invoke-Programs $Sys $A) }
                'cleanup' { Invoke-Cleanup $cleanupPreview }
                'frame-limit' { Invoke-FrameLimit $Sys $A.FrameLimit }
            }
        } catch { Log ERR ($step.Title + ': ' + $_.Exception.Message) }
        $failed = $Count.ERR -gt $beforeErrors
        $State.Results += @{ Id = $step.Id; Title = $step.Title; Status = $(if ($failed) { 'Failed' } else { 'Processed' }); At = (Get-Date).ToString('o') }
        Save-State
        if ($failed) { $State.RunStatus = 'Failed'; Save-State; break }
    }
    # Recovery remains reachable even if one module failed.
    Install-Tasks
    if ($State.RunStatus -ne 'Failed' -and $Count.ERR -eq 0) { $State.RunStatus = 'Completed' } else { $State.RunStatus = 'Failed' }
    if ($State.RunStatus -ne 'Failed') { $State.ActiveStep = '' }
    elseif (-not @($State.Results | Where-Object { $_.Status -eq 'Failed' }).Count) { $State.ActiveStep = 'завершение настройки' }
    Save-State

    # Итог
    $lagAfter = Get-LagState $Sys
    Show-BeforeAfter $lagBefore $lagAfter
    Show-List 'Что сделать руками' (Get-ManualNotes $Sys ([string]$nv) $done) 'Yellow'
    $hints = @()
    try { $hints = @(Get-Hints $Sys $Prof) } catch {}
    Show-List 'Подсказки' $hints 'Gray'
    $State.Finished = (Get-Date).ToString('o')
    Save-State
    $summary=@($State.Results | ForEach-Object { $_.Title + $(if ($_.Status -eq 'Failed') {' (ошибка)'} else {''}) })
    $resultText=if ($State.RunStatus -eq 'Failed') {'Настройка прервана'} else {'Настройка завершена'}
    Add-BoostHistory 'system' $resultText ($Preset+' · '+($summary -join ', ')) '' $(if ($State.RunStatus -eq 'Failed') {'error'} else {'ok'})
    $t = 'Сделано: ' + $Count.OK + ' · пропущено: ' + $Count.SKIP + ' · ошибок: ' + $Count.ERR
    Section 'Итог'
    Write-Host ('   ' + $t) -ForegroundColor White
    Write-LogFile $t
    if ($State.AfterReportEnabled) { Write-LogFile 'Автоотчёт включён один раз: через 5 минут после следующего входа, без повторного применения настроек.' }
    else { Write-LogFile 'Автоотчёт выключен по выбору пользователя. Ручная самопроверка доступна.' }
    if ($Count.ERR -gt 0) { Write-Host '   Были ошибки. Проверь результаты блоков в логе; доступен откат.' -ForegroundColor Yellow }
    Show-Final
    if ($State.RunStatus -eq 'Failed') { return 1 }
    return 0
}

# Меню и план используют оригинальные блоки BOOST 3.0.
function Get-BoostPlan($Sys, [string]$Preset, $Flags = $null) {
    $rows = @(
        @('system', 'Планировщик и системные параметры', 'Приоритет активной программы, MMCSS и общий список игр по имени EXE. Отключает быстрый запуск Windows и на ПК Power Throttling. Требует отдельного подтверждения.'),
        @('interface', 'Меню и задержка автозапуска', 'Мгновенные меню, снятие задержек запуска программ.'),
        @('appearance', 'Оформление по профилю CPU/RAM', 'Упрощение визуальных эффектов при выбранной адаптации CPU/RAM. Сглаживание и эскизы сохраняются.'),
        @('grouping', 'Группировка служб svchost', 'При адаптации CPU/RAM меняется порог разделения служб по объёму памяти. Меньше процессов не означает рост FPS.'),
        @('browser-memory', 'Экономия памяти браузеров', 'Сон вкладок Edge, политика экономии памяти Chrome; применяется по профилю CPU/RAM.'),
        @('memory', 'Память и файл подкачки', 'Сжатие памяти по выбору; обычные наборы сохраняют Windows. Подкачка по выбору системы. Оформление и NTFS отдельно.'),
        @('storage', 'Параметры NTFS', 'Отключение отметок доступа и новых коротких имён 8.3. Отдельное действие с откатом значений.'),
        @('global-timer', 'Глобальный запрос таймера Windows 11', 'GlobalTimerResolutionRequests=1. Эксперимент отдельно от таймеров BCD, без гарантии эффекта.'),
        @('keyboard', 'Клавиатура и залипание клавиш', 'Быстрый повтор; отключение вызовов залипания, фильтрации и озвучивания клавиш.'),
        @('security', 'Дополнительные параметры защиты', 'VBS, Spectre и пауза обновлений только в ручной настройке по отдельному согласию. Может менять загрузчик.'),
        @('power', 'Питание и USB', 'Меняет постоянную схему, по умолчанию на адаптивную. Схема для игры выбирается отдельно. В ручной настройке, кроме Ryzen X3D, доступен режим 3.0 с отключением парковки ядер. На ПК он меняет питание USB и может отключить гибернацию.'),
        @('network', 'Проводная сеть', 'При наличии проводного адаптера меняются параметры его драйвера, TCP и энергосбережение, а также общие настройки Windows для сети и раздачи обновлений. Драйвер Wi-Fi не меняется. MSI по выбору. Нужна перезагрузка.'),
        @('privacy', 'Реклама, советы и фон Windows', 'Политики телеметрии, рекламы, поиска, виджетов, Copilot и Recall; фон браузеров и приложений — отдельный блок.'),
        @('startup', 'Автозагрузка и фон приложений', 'Явный выбор записей автозагрузки. Фон Windows-приложений, Edge и Chrome ограничивается отдельным ответом. Возврат через откат.'),
        @('tasks', 'Задачи телеметрии', 'Отключение известных задач Windows и Office с сохранением списка для возврата.'),
        @('services', 'Службы', 'Отключение служебного фона и явно ненужных функций по ответам. Сеть и звук остаются.'),
        @('defender', 'Defender и перезагрузки обновлений', 'Средняя нагрузка плановой проверки, исключения только по выбору; политика перезапуска обновлений.'),
        @('video', 'Игровые параметры Windows', 'Общие параметры Game Mode, HAGS по возможностям драйвера и оконных игр. MSI доступен в ручной настройке. Запись клипов по ответу.'),
        @('game-profiles', 'Профили выбранных игр Windows', 'По выбору — высокий приоритет по имени EXE и предпочтение GPU по пути к программе на системах с несколькими GPU. Графика внутри игр сохраняется.'),
        @('nvidia', 'Глобальный профиль NVIDIA', 'Питание, задержка и кэш для всех игр. Изменение качества и Ultra доступны в ручной настройке.'),
        @('amd', 'Глобальный профиль AMD Adrenalin', 'Anti-Lag, Chill, Boost и Enhanced Sync для всех игр. Изменение качества доступно в ручной настройке. Только найденные ключи драйвера.'),
        @('apps', 'Приложения и классический интерфейс', 'Удаление выбранных Appx, OneDrive, классические программы и меню. Удаление не возвращается автоматически.'),
        @('input', 'Мышь и монитор', 'Акселерация мыши и максимальная доступная частота основного монитора — по ответам.'),
        @('timer', 'Таймеры загрузчика', 'Убирает принудительный useplatformclock; dynamic tick меняется по ответу. Проверка BitLocker, перезагрузка.'),
        @('programs', 'Необязательные программы', 'Существующий установщик выбранных утилит. Установка не откатывается.'),
        @('cleanup', 'Очистка временных файлов', 'Штатные папки Temp и неиспользуемый кэш загрузок Windows. Только файлы старше 7 суток. Удаление необратимо, требуется подтверждение.')
    )
    # Use explicit defaults. New blocks stay opt-in, including in Max.
    if ($Preset -eq 'Gaming') {
        $defaults = @('game-profiles')
    } else {
        $defaults = @('interface', 'privacy')
        $adaptSystem = if ($null -ne $Flags) { [bool]$Flags.System } else { $Sys.WeakRam -or $Sys.WeakCpu.Weak }
        if ($adaptSystem) { $defaults += @('appearance', 'browser-memory') }
        if ($Preset -in @('Light','Max')) { $defaults += @('memory', 'startup', 'tasks', 'services', 'defender') }
        if ($Preset -eq 'Max') { $defaults += 'game-profiles' }
    }
    $n = 0
    foreach ($row in $rows) {
        if ($row[0] -eq 'nvidia' -and -not $Sys.IsNvidia) { continue }
        if ($row[0] -eq 'amd' -and -not $Sys.IsAmdGpu) { continue }
        $n++
        [pscustomobject]@{ N = $n; Id = $row[0]; Title = $row[1]; About = $row[2]; Pre = ($defaults -contains $row[0]) }
    }
}

function Select-BoostPlan($Current, [bool]$Empty) {
    $ids = @($Current | ForEach-Object { $_.Id })
    $items = @($script:BoostCatalog | ForEach-Object {
        [pscustomobject]@{ N = $_.N; Text = ($_.Title + ': ' + $_.About); Pre = (-not $Empty -and $ids -contains $_.Id) }
    })
    $pick = @(Ask-Multi 'Какие блоки выполнить?' 'В ручном режиме исходно ничего не выбрано. Служебные бэкапы, откат и игровой переключатель готовятся отдельно.' $items)
    return @($script:BoostCatalog | Where-Object { $pick -contains $_.N })
}

function Get-StartupDescription($It) {
    $text = $It.Name + ' ' + $It.Command
    if ($text -match 'SecurityHealth|Defender|antivirus|avp\.exe|avast|kaspersky|eset|ekrn|mbam|malwarebytes|bitdefender|norton|sophos|mcafee|crowdstrike|sentinel|forti|avguard|RtkAud|Realtek|AMDNoise|NVIDIA|igfx|SynTP|iCUE|Armoury|Logi|Razer|Corsair') { return 'Защита или управление оборудованием; исключено из выбора' }
    if ($text -match 'OneDrive|Dropbox|GoogleDrive|YandexDisk') { return 'Синхронизация файлов; отключение остановит запуск синхронизации при входе' }
    if ($text -match 'steam|EpicGames|Battle.net|RiotClient') { return 'Игровой лаунчер; после отключения запускается вручную' }
    if ($text -match 'Discord|Teams|Telegram|WhatsApp|Skype|Zoom') { return 'Связь и уведомления; после отключения программа не стартует при входе' }
    if ($text -match 'Edge|msedge') { return 'Предварительный запуск браузера' }
    return 'Назначение не определено; решение только вручную'
}
function Test-ProtectedStartup($It) {
    return ((Get-StartupDescription $It) -like 'Защита или*')
}
function Select-Startup($Suggested, [bool]$KeepOneDrive = $false) {
    $entries = @($Suggested | Where-Object {
        -not (Test-ProtectedStartup $_) -and -not ($KeepOneDrive -and ($_.Name + ' ' + $_.Command) -match 'OneDrive')
    })
    if ($entries.Count -eq 0) { return @() }
    $n=0
    $items=@($entries | ForEach-Object { $n++;[pscustomobject]@{ N=$n;Pre=$false;Text=($_.Title+' — '+(Get-StartupDescription $_)+' ['+$_.Appr+'] '+$_.Command) } })
    $pick=@(Ask-Multi 'Что отключить из автозагрузки?' 'Ничего не выбрано. Отключение не удаляет программу. Защита и распознанное управление оборудованием не предлагаются.' $items)
    $n=0;return @($entries | Where-Object { $n++;$pick -contains $n })
}
function Get-GpuPreference([string]$Current, [int]$Value) {
    $parts=@($Current.Split(';') | Where-Object { $_ -and $_ -notmatch '^\s*GpuPreference=' })
    $parts+=('GpuPreference='+$Value)
    return (($parts -join ';')+';')
}
function Get-SingleGameGpu([string]$Exe, $Entry) {
    if (-not $PSBoundParameters.ContainsKey('Entry')) {
        $Entry = Get-RegValue 'HKCU\Software\Microsoft\DirectX\UserGpuPreferences' $Exe
    }
    if ($entry -and $entry.Kind -ne 'String') { throw 'Неизвестный формат профиля GPU.' }
    $tokens = @(([string]$entry.Value).Split(';') | Where-Object { $_ -match '^\s*GpuPreference\s*=' })
    if (-not $tokens.Count) { return -1 }
    if ($tokens.Count -ne 1 -or $tokens[0] -notmatch '^\s*GpuPreference=([012])\s*$') { throw 'Неизвестное значение предпочтения GPU.' }
    return [int]$Matches[1]
}

function Set-SingleGameGpu([string]$Exe, [int]$Value) {
    if ($Value -notin @(-1,0,1,2)) { throw 'Неверное значение GPU.' }
    $key = 'HKCU\Software\Microsoft\DirectX\UserGpuPreferences'
    $entry = Get-RegValue $key $Exe
    if ($entry -and $entry.Kind -ne 'String') { throw 'Неизвестный формат профиля GPU.' }
    if ($Value -ge 0) {
        Set-RawReg $key $Exe 'String' (Get-GpuPreference ([string]$entry.Value) $Value)
    } else {
        $remaining = @(([string]$entry.Value).Split(';') | Where-Object { $_ -and $_ -notmatch '^\s*GpuPreference=' })
        if ($remaining.Count) { Set-RawReg $key $Exe 'String' (($remaining -join ';') + ';') }
        elseif ($entry) { Remove-RawReg $key $Exe }
    }
}

function Get-SingleGameBackup([string]$Exe, [string]$Kind, [string]$Rtss) {
    # Windows uses the full path for GPU. RTSS shares one profile per executable name.
    $identity = $Exe
    if ($Kind -eq 'FPS') { $identity = [IO.Path]::Combine($Rtss,[IO.Path]::GetFileName($Exe)) }
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $id = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($identity.ToUpperInvariant())),0,16).Replace('-','') }
    finally { $sha.Dispose() }
    return Join-Path (Join-Path $env:LOCALAPPDATA 'PLAYSIN333\GameProfiles') ($Kind + '-' + $id + '.json')
}

function Get-SingleGameRestoreInfo([string]$Exe, [ValidateSet('GPU','FPS')][string]$Kind, [string]$Rtss) {
    $file=Get-SingleGameBackup $Exe $Kind $Rtss
    if (-not (Test-Path -LiteralPath $file -PathType Leaf -ErrorAction Stop)) { return $null }
    $record=Read-Json $file
    if (-not $record -or $record -is [array] -or $record.Schema -ne 1 -or $record.Kind -cne $Kind -or
        ($record.Original -isnot [int] -and $record.Original -isnot [long])) { throw 'Не удалось проверить резервную копию профиля.' }
    $value=[long]$record.Original
    $at=''
    if ($record.CapturedAt) {
        try { $at=([datetime]$record.CapturedAt).ToUniversalTime().ToString('o') }
        catch { throw 'Не удалось проверить дату резервной копии профиля.' }
    }
    if ($Kind -eq 'GPU') {
        if ($value -notin @(-1,0,1,2)) { throw 'В копии нет допустимого значения GPU.' }
        $scope='GPU Windows · только предпочтение для полного пути EXE'
        $target=@{'-1'='По выбору Windows, удалить предпочтение'; '0'='По выбору Windows (0)'; '1'='Энергосбережение (1)'; '2'='Высокая производительность (2)'}[[string]$value]
    } else {
        if ($value -lt 0 -or $value -gt [uint32]::MaxValue) { throw 'В копии нет допустимого лимита FPS.' }
        $scope='RTSS · все EXE с именем ' + [IO.Path]::GetFileName($Exe)
        $target=if ($value) { [string]$value + ' FPS' } else { 'Без ограничения (0 FPS)' }
    }
    return @{original=$value; at=$at; scope=$scope; target=$target}
}

function Get-SingleGameValue([string]$Exe, [string]$Kind, [string]$Rtss) {
    if ($Kind -eq 'GPU') { return Get-SingleGameGpu $Exe }
    if ($Kind -ne 'FPS' -or -not $Rtss) { throw 'Профиль RTSS недоступен.' }
    Initialize-BoostGraphicsNative
    return [P3Graphics]::ReadGameLimit($Rtss,[IO.Path]::GetFileName($Exe))
}

function Save-SingleGameValue([string]$Exe, [ValidateSet('GPU','FPS')][string]$Kind, [string]$Rtss, [long]$Expected, [long]$Value, [bool]$Restore) {
    $file = Get-SingleGameBackup $Exe $Kind $Rtss
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file))
    $lock = [IO.File]::Open(($file+'.lock'),[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
    try {
        $current = Get-SingleGameValue $Exe $Kind $Rtss
        if ($current -ne $Expected) { throw 'Настройка изменилась после просмотра. Проверь новое значение.' }
        $history = Get-SingleGameRestoreInfo $Exe $Kind $Rtss
        if ($Restore) {
            if (-not $history) { throw 'Исходное значение ещё не сохранено.' }
            # The user agreed to the original shown in the preview. Another
            # profile editor can replace that copy without changing the live value.
            if ($Value -ne [long]$history.Original) { throw 'Копия изменилась после просмотра. Обнови профиль и проверь исходное значение.' }
        }
        if ($Kind -eq 'GPU' -and $Value -notin @(-1,0,1,2)) { throw 'Неверный выбор GPU.' }
        if ($Kind -eq 'FPS' -and ($Value -lt 0 -or $Value -gt [uint32]::MaxValue -or (-not $Restore -and $Value -gt 1000))) { throw 'Неверный лимит FPS.' }
        if ($Value -ne $current) {
            if (-not $history) { Write-JsonAtomic $file @{Schema=1;Kind=$Kind;Original=$current;CapturedAt=[datetime]::UtcNow.ToString('o')} }
            if ($Kind -eq 'GPU') { Set-SingleGameGpu $Exe $Value }
            else { [P3Graphics]::WriteGameLimit($Rtss,[IO.Path]::GetFileName($Exe),[uint32]$Value) }
            if ((Get-SingleGameValue $Exe $Kind $Rtss) -ne $Value) { throw 'Значение после записи не совпало. Исходное значение сохранено.' }
        }
        if ($Restore) { [IO.File]::Delete($file) }
    } finally { $lock.Dispose() }
}

function Show-SingleGame {
    function Format-RestoreInfo($Info) {
        $date=if ($Info.at) { ([datetime]$Info.at).ToLocalTime().ToString('dd.MM.yyyy HH:mm:ss') } else { 'дата копии неизвестна' }
        return ($Info.scope + ' · ' + $date + ' → ' + $Info.target)
    }
    Write-Host '  Настроить одну игру' -ForegroundColor Cyan
    Write-Host '  Здесь возвращается только выбранный параметр. Общий откат Windows использует отдельную копию всей строки GPU.'
    Write-Host '  Вставь полный путь к EXE игры. Enter откроет выбор файла. Для возврата GPU после удаления игры укажи её старый путь.'
    $path = (Read-Line).Trim().Trim('"')
    if (-not $path) {
        Add-Type -AssemblyName System.Windows.Forms
        $dialog = New-Object Windows.Forms.OpenFileDialog
        try {
            $dialog.Title = 'Выбери исполняемый файл игры'
            $dialog.Filter = 'Приложения Windows (*.exe)|*.exe'
            if ($dialog.ShowDialog() -ne 'OK') { return }
            $path = $dialog.FileName
        } finally { $dialog.Dispose() }
    }
    if ($path -notmatch '^(?:[a-z]:[\\/]|\\\\[^\\]+\\[^\\]+\\)' -or [IO.Path]::GetExtension($path) -ine '.exe') { throw 'Нужен полный путь к EXE игры.' }
    $exe = [IO.Path]::GetFullPath($path)
    $name = [IO.Path]::GetFileName($exe)
    if (-not [IO.File]::Exists($exe)) {
        $backup = Get-SingleGameRestoreInfo $exe 'GPU' ''
        if (-not $backup) { throw 'Файл игры не найден. Для этого пути нет копии настроек GPU.' }
        $gpu = Get-SingleGameValue $exe 'GPU' ''
        Write-Host ('  Файл недоступен. Старый профиль Windows — ' + $exe)
        Write-Host ('  Возврат · ' + (Format-RestoreInfo $backup))
        if (Ask 'Вернуть исходное предпочтение GPU по старому пути?' 'Будет заменён только выбор GPU для указанного пути. Профиль RTSS сохранится.' 'Вернуть GPU' 'Отмена' 2) {
            Save-SingleGameValue $exe 'GPU' '' $gpu $backup.original $true
            Add-BoostHistory 'profile' 'Возврат GPU' 'Восстановлен профиль для прежнего пути.' $exe
            Write-Host '  Исходное предпочтение GPU возвращено.' -ForegroundColor Green
        }
        return
    }
    $labels = @{'-1'='По выбору Windows'; '0'='По выбору Windows (явно)'; '1'='Энергосбережение'; '2'='Высокая производительность'}
    while ($true) {
        Write-Host ''
        Write-Host ('  ' + $name) -ForegroundColor Cyan
        Write-Host ('  ' + $exe)
        $gpu = $null; $fps = $null
        try {
            $gpu = Get-SingleGameValue $exe 'GPU' ''
            Write-Host ('  GPU Windows: ' + $labels[[string]$gpu])
        } catch { Write-Host ('  GPU недоступен: ' + $_.Exception.Message) }
        $rtss = Get-RtssDirectory
        if ($rtss -and [Environment]::Is64BitProcess) {
            try {
                $fps = Get-SingleGameValue $exe 'FPS' $rtss
                Write-Host ('  Лимит RTSS: ' + $fps + ' FPS (0 — выключен). Профиль общий для файлов с именем ' + $name + '.')
            } catch {
                Write-Host '  Личный лимит RTSS недоступен. Открой RTSS и добавь EXE кнопкой Add.'
                try { Write-Host ('  Общий лимит RTSS: ' + (Get-RtssFrameLimit $rtss) + ' FPS (0 — выключен).') } catch {}
            }
        } else { Write-Host '  Лимит FPS: выбери значение в игре или её профиле драйвера. Личный профиль RTSS недоступен.' }
        Write-Host '  Общие лимиты драйвера и RTSS сохраняются.'
        $copies=@{}
        foreach ($field in @('GPU','FPS')) {
            if (($field -eq 'GPU' -and $null -eq $gpu) -or ($field -eq 'FPS' -and $null -eq $fps)) { continue }
            try {
                $copies[$field]=Get-SingleGameRestoreInfo $exe $field $rtss
                if ($copies[$field]) { Write-Host ('  Возврат · ' + (Format-RestoreInfo $copies[$field])) }
            } catch { Write-Host ('  Копия ' + $field + ' недоступна. ' + $_.Exception.Message) -ForegroundColor Yellow }
        }
        $options = @('Вернуться в главное меню')
        if ($null -ne $gpu) { $options += 'Выбрать GPU' }
        if ($null -ne $fps) { $options += 'Изменить лимит FPS' }
        $choice = Ask-Opt 'Что изменить?' '' $options 1
        if ($choice -eq 1) { return }
        $restore = $false
        if ($options[$choice-1] -eq 'Выбрать GPU') {
            $kind = 'GPU'; $expected = $gpu
            $values = @('Назад','По выбору Windows','Энергосбережение','Высокая производительность')
            if ($copies[$kind]) { $values += 'Вернуть исходное значение' }
            $pick = Ask-Opt 'Предпочтение GPU для этой игры' '' $values 1
            if ($pick -eq 1) { continue }
            $restore = $pick -eq 5
            $target = @(-1,-1,1,2,0)[$pick-1]
            $summary = $values[$pick-1]
        } else {
            $kind = 'FPS'; $expected = $fps; $target = 0
            Write-Host '  Введи лимит 1–1000, 0 для снятия или Enter для отмены.'
            if ($copies[$kind]) { Write-Host '  Введи R, чтобы вернуть исходный лимит.' }
            $answer = (Read-Line).Trim()
            if (-not $answer) { continue }
            $restore = $answer -match '^(r|р)$'
            if ($restore) { $summary = 'Вернуть исходный лимит' }
            elseif ($answer -match '^\d{1,4}$' -and [int]$answer -le 1000) { $target = [int]$answer; $summary = "$target FPS" }
            else { Write-Host '  Введи число от 0 до 1000.'; continue }
        }
        if ($restore) {
            if (-not $copies[$kind]) { Write-Host '  Нет доступной копии для возврата.'; continue }
            $target=$copies[$kind].original
            $summary='Возврат · ' + (Format-RestoreInfo $copies[$kind])
        }
        if (-not (Ask ($name + ' · ' + $kind + ' · ' + $summary + '?') '' 'Применить' 'Отмена' 2)) { continue }
        try {
            Save-SingleGameValue $exe $kind $rtss $expected $target $restore
            Add-BoostHistory 'profile' ('Профиль игры · '+$kind) ([string]$expected+' → '+$summary) $exe
            Write-Host '  Значение проверено. Перезапусти игру.' -ForegroundColor Green
            if ($kind -eq 'FPS') { Write-Host '  Для ограничения FPS оставь RTSS запущенным.' }
        } catch { Write-Host ('  Ошибка: ' + $_.Exception.Message) -ForegroundColor Yellow }
    }
}

function Select-GameProfiles($Sys,$Previous=@()) {
    $scan=@{}
    $paths=@(Get-GameExes $scan | Sort-Object -Unique)
    switch ($scan.Result) {
        'empty' { Write-Host '  В проверенных библиотеках Steam, Epic и Riot игр не найдено.' }
        'unrecognized' { Write-Host '  Папки игр найдены, но знакомых EXE в них нет. Выбери файл вручную.' }
        'unavailable' { Write-Host '  Поиск неполный. Часть источников недоступна. Можно добавить EXE вручную.' -ForegroundColor Yellow }
    }
    foreach ($issue in @($scan.Issues | Select-Object -Unique -First 5)) { Write-Host ('  ' + $issue) -ForegroundColor Yellow }
    foreach ($saved in @($Previous)) {
        $file=[string]$saved.Path
        if ($file -match '^(?:[a-z]:[\\/]|\\\\[^\\]+\\[^\\]+\\).+\.exe$' -and (Test-Path -LiteralPath $file -PathType Leaf -ErrorAction SilentlyContinue)) { $paths += $file }
    }
    if (Ask 'Добавить свой EXE игры?' 'Файл не будет запускаться. Можно указать исполняемый файл установленной игры.' 'Добавить' 'Пропустить' 2) {
        Write-Host '  Полный путь к EXE (или пустой Enter для отмены):'
        $path=(Read-Line).Trim('"')
        if ($path) {
            if (-not [IO.Path]::IsPathRooted($path) -or [IO.Path]::GetExtension($path) -ine '.exe' -or -not (Test-Path -LiteralPath $path -PathType Leaf)) { throw 'Нужен полный путь к существующему EXE игры' }
            $paths+=([IO.Path]::GetFullPath($path))
        }
    }
    $paths=@($paths | Sort-Object -Unique)
    if ($paths.Count -eq 0) { Write-Host '  Игры не выбраны.';return @() }
    $n=0;$items=@($paths | ForEach-Object {$n++;[pscustomobject]@{N=$n;Pre=$false;Text=$_}})
    $pick=@(Ask-Multi 'Для каких игр настроить профиль Windows?' 'Пустой выбор ничего не меняет. Это приоритет процесса и выбор GPU, не графические настройки внутри игры.' $items)
    if ($pick.Count -eq 0) { return @() }
    $high=Ask 'Запрашивать высокий приоритет процесса?' 'IFEO применяется по имени EXE, включая одноимённые процессы в других папках. Античит может игнорировать настройку.' 'Высокий' 'Не менять' 2
    $gpu=$false
    if ($Sys.HasDGpu -and ($Sys.IsLaptop -or $Sys.MultiGpu)) { $gpu=Ask 'Предпочитать производительный GPU для выбранных EXE?' 'Остальные параметры профиля Windows сохраняются.' 'Предпочитать' 'Не менять' 2 }
    $n=0
    foreach ($path in $paths) { $n++;if ($pick -contains $n) { [pscustomobject]@{Path=$path;HighPriority=$high;PreferGpu=$gpu} } }
}
function Invoke-GameProfiles($Profiles) {
    foreach ($game in @($Profiles)) {
        if ($game.PreferGpu) {
            $key='HKCU\Software\Microsoft\DirectX\UserGpuPreferences'
            $cur=Get-RegValue $key ([string]$game.Path)
            [void](Get-SingleGameGpu ([string]$game.Path) -Entry $cur)
        }
        if ($game.HighPriority) {
            $exe=[IO.Path]::GetFileName([string]$game.Path)
            Apply-Reg ('Приоритет выбранной игры '+$exe) @("$IFEO\$exe\PerfOptions|CpuPriorityClass|DWord|3")
        }
        if ($game.PreferGpu) {
            $script:RegNote='GPU выбранной игры'
            try {
                $value = Get-GpuPreference ([string]$cur.Value) 2
                Set-Reg $key ([string]$game.Path) 'String' $value
                $actual = Get-RegValue $key ([string]$game.Path)
                if (-not $actual -or $actual.Kind -ne 'String' -or [string]$actual.Value -cne $value) { throw 'Профиль GPU не прошёл проверку записи' }
            }
            finally { $script:RegNote='' }
        }
    }
}
function Test-DesktopGameOptions($Options) {
    if ($Options.force -isnot [bool] -or $Options.purge -isnot [bool] -or $Options.preparePower -isnot [bool] -or
        $Options.downloads -notin 0,10 -or ($Options.downloads -isnot [int] -and $Options.downloads -isnot [long]) -or
        $Options.revision -isnot [string] -or $Options.revision -notmatch '^(missing|[A-F0-9]{64})$' -or
        !(Test-GamePrograms $Options.programs 'close') -or !(Test-GamePrograms $Options.ecoPrograms 'eco') -or
        @($Options.ecoPrograms | Where-Object { $Options.programs -contains $_ }).Count) {
        throw 'Проверь параметры игрового режима.'
    }
    if ($Options.downloads -and !(Get-GameDownloadPolicy)) { throw 'Ограничение загрузок недоступно в этой редакции Windows. Сними отметку и повтори.' }
    if ($Options.ecoPrograms.Count) {
        $build=Get-RegValue 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'CurrentBuildNumber'
        if (!$build -or [int]$build.Value -lt 22000) {throw 'Для EcoQoS нужна Windows 11.'}
    }
    if ($Options.purge) {
        $ram=[math]::Round((Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).TotalPhysicalMemory / 1GB)
        if ($ram -le 0 -or $ram -gt 16) {throw 'Очистка standby-памяти доступна только при подтверждённом объёме RAM до 16 ГБ. Сними отметку и повтори.'}
        return $ram
    }
    return 0
}
function Get-DesktopGameRevision {
    if (-not (Test-Path -LiteralPath $StateFile -ErrorAction Stop)) {return 'missing'}
    $sha=[Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($StateFile))).Replace('-','') }
    finally {$sha.Dispose()}
}


# Item 18 checks the module independently of desktop diagnostics. Never invoke
# setup, change the active plan, toggle game mode or run a scheduled task here.
function Test-GameRepairWorker {
    try {
        $handle=[Threading.Mutex]::OpenExisting(('Local\'+$BR.Tag+'_GAME'))
        $handle.Dispose()
        return $true
    } catch [Threading.WaitHandleCannotBeOpenedException] { return $false }
}

function Assert-GameRepairIdle {
    if ((Test-Path -LiteralPath $GameFile -ErrorAction Stop) -or
        (Test-Path -LiteralPath ($GameFile+'.pending') -ErrorAction Stop) -or
        (Test-Path -LiteralPath ($GameFile+'.snapshot') -ErrorAction Stop) -or
        (Test-Path -LiteralPath $GameFlag -ErrorAction Stop) -or (Test-GameRepairWorker)) {
        throw 'Игровой режим работает или возврат прошлого сеанса не подтверждён. Сначала заверши сеанс и проверь восстановление.'
    }
}

function Get-GameRepairUser {
    $identity=[Security.Principal.WindowsIdentity]::GetCurrent()
    try { return @($identity.Name,$identity.User.Value,($identity.Name -split '\\')[-1]) }
    finally { $identity.Dispose() }
}

function Get-GameRepairTasks {
    $users=@(Get-GameRepairUser)
    $found=@(Get-ScheduledTask -TaskPath '\' -ErrorAction Stop)
    foreach ($spec in @(Get-GameTaskDefinitions)) {
        $match=@($found | Where-Object { $_.TaskName -eq $spec.Name })
        if ($match.Count -gt 1) { throw ('Неоднозначное задание '+$spec.Name+'.') }
        $status='отсутствует, будет создано'
        $changed=$true
        if ($match.Count) {
            $task=$match[0]
            $state=[string]$task.State
            if ($state -in @('Running','Queued')) { throw ('Задание «'+$spec.Label+'» запущено или стоит в очереди. Повтори проверку после завершения.') }
            if ($state -notin @('Ready','Disabled')) { throw ('Не удалось проверить задание «'+$spec.Label+'».') }
            $actions=@($task.Actions | Where-Object { $_ })
            $triggers=@($task.Triggers | Where-Object { $_ })
            $triggerOK=if ($spec.AtLogon) {
                $triggers.Count -eq 1 -and $triggers[0].CimClass.CimClassName -eq 'MSFT_TaskLogonTrigger' -and
                    $triggers[0].Enabled -ne $false -and $triggers[0].UserId -in $users
            } else { $triggers.Count -eq 0 }
            if ($state -eq 'Disabled') { $status='отключено, будет зарегистрировано заново и включено' }
            elseif ($actions.Count -ne 1 -or $actions[0].Execute -ne $spec.Exe -or
                    $actions[0].Arguments -cne $spec.Arg -or $actions[0].WorkingDirectory -ne $P3Root -or
                    $task.Principal.UserId -notin $users -or $task.Principal.RunLevel -ne 'Highest' -or
                    $task.Principal.LogonType -notin @('Interactive','InteractiveToken') -or -not $triggerOK) {
                $status='параметры запуска отличаются, будут восстановлены'
            } else { $changed=$false; $status='в порядке' }
        }
        [pscustomobject]@{Definition=$spec;Status=$status;Change=$changed;Exists=($match.Count -gt 0)}
    }
}

function Get-GameRepairPower($St) {
    $result=[ordered]@{Action='off';Guid='';X3d=$false;Base='';Status='выключено, останется выключенным'}
    if (-not $St) {return $result}
    $hasFlag=$null -ne $St.PSObject.Properties['GamePowerEnabled']
    if ($hasFlag -and $St.GamePowerEnabled -isnot [bool]) { throw 'Проверь значение GamePowerEnabled в сохранённой настройке.' }
    if (($hasFlag -and -not $St.GamePowerEnabled) -or (-not $hasFlag -and -not $St.GameScheme)) { return $result }
    foreach ($id in @($St.GameScheme,$St.X3dGameScheme,$St.AdaptiveGameScheme)) {
        if ($id -and ($id -isnot [string] -or $id -notmatch ('^'+$GuidRx+'$'))) { throw 'В бэкапе неверный идентификатор игровой схемы. Сначала проверь копии в пункте 4.' }
    }
    $result.X3d=Test-RyzenX3d
    $scheme=Get-GamePowerScheme $St
    if ($scheme -and (Test-SchemeExists $scheme)) {
        $result.Action='keep';$result.Guid=$scheme;$result.Status='текущая игровая схема сохранится'
        return $result
    }
    $prior=if ($result.X3d) {$St.X3dGameScheme} else {$St.AdaptiveGameScheme}
    if ($prior -and $prior -ne $scheme -and (Test-SchemeExists $prior)) {
        $result.Action='reuse';$result.Guid=$prior;$result.Status='будет возвращена связь с прежней игровой схемой'
    } else {
        $result.Action='create'
        $result.Base=if ($result.X3d) {'381b4222-f694-41f0-9685-ff5bb260df2e'} else {'8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'}
        $baseName=if ($result.X3d) {'«Сбалансированная» для Ryzen X3D'} else {'«Высокая производительность»'}
        $result.Status='нет подходящей игровой схемы, будет создана копия '+$baseName
    }
    return $result
}

function Get-GameRepairFiles([bool]$GameOnly) {
    $items=@(,@($GameName,'игровой режим',$GameBody,$false))
    if ($GameOnly) {
        $items+=,@($RollbackName,'откат',$RollbackBody,$false)
        $items+=,@($CheckName,'самопроверка',$CheckBody,$true)
    }
    foreach ($item in $items) {
        $path=Join-Path $P3Root ($item[0]+'.bat')
        $exists=Test-Path -LiteralPath $path -ErrorAction Stop
        if ($exists -and $item[0] -ne $GameName) { continue }
        $text=Get-NestedText $item[1] $item[2] $item[3]
        $errors=$null
        [void][Management.Automation.Language.Parser]::ParseInput($text,[ref]$null,[ref]$errors)
        if ($errors.Count) { throw ('В комплекте не удалось проверить скрипт «'+$item[1]+'».') }
        $revision='missing'
        $status='отсутствует, будет создан'
        $change=$true
        if ($exists) {
            $file=Get-Item -LiteralPath $path -Force -ErrorAction Stop
            if ($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw ('Ожидался обычный файл '+$path+'.')
            }
            $revision=(Get-FileHash -LiteralPath $path -Algorithm SHA256 -ErrorAction Stop).Hash
            if ([IO.File]::ReadAllText($path,[Text.Encoding]::UTF8) -ceq $text) {
                $change=$false;$status='в порядке'
            } else { $status='отличается от этой сборки, будет заменён с сохранением .bak' }
        }
        [pscustomobject]@{Path=$path;Text=$text;Status=$status;Label=$item[1];Revision=$revision;Change=$change}
    }
}

function Get-GameRepairPlan {
    Assert-GameRepairIdle
    if (Test-Path -LiteralPath $P3Root -ErrorAction Stop) {
        $dir=Get-Item -LiteralPath $P3Root -Force -ErrorAction Stop
        if (-not $dir.PSIsContainer -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw 'Для модуля нужна обычная локальная папка BOOST.'
        }
    }
    $st=Read-BoostState
    if ($st) {
        [void](Read-RegistryBackup)
        if ($st.RolledBack) {throw 'Выполнен общий откат. Для новой установки игрового модуля с архивом прежних копий выбери пункт 16.'}
        if ($st.PendingRestorePoint -or $st.PendingDefExcl -or $st.PendingAppRemovals -or $st.RunStatus -eq 'Applying') {
            throw 'Предыдущая настройка Windows не завершена. Сначала проверь состояние в пункте 4.'
        }
        if ($st.NvDrs -and -not (Test-NvidiaBackupFiles $DrsBackup)) {throw 'Сначала проверь сохранённую копию NVIDIA в папке BOOST.'}
        if (Test-Path -LiteralPath ($StateFile+'.bak') -ErrorAction Stop) { [void](Read-StateDocument ($StateFile+'.bak')) }
        if (Test-Path -LiteralPath ($RegFile+'.bak') -ErrorAction Stop) { [void](Read-RegistryBackup ($RegFile+'.bak')) }
        if (Test-Path -LiteralPath ($StateFile+'.pair.bak') -ErrorAction Stop) {
            $side=Read-Json ($StateFile+'.pair.bak')
            if (-not $side -or $side.Digest -cne (Get-BoostPairDigest $side)) { throw 'Повреждён запасной снимок state.json.pair.bak. Сначала проверь копии в пункте 4.' }
        }
    } else {
        $other=Read-Json (Join-Path $OtherRoot 'state.json')
        if (($other -and -not $other.RolledBack) -or
            (Test-Path -LiteralPath (Join-Path $P3Root 'backup\registry.json') -ErrorAction Stop) -or
            (Test-Path -LiteralPath (Join-Path $P3Root 'InputLag\backup\registry.json') -ErrorAction Stop)) {
            throw 'Обнаружены исходные копии другой сборки. Проверь их перед установкой.'
        }
    }
    $tasks=@(Get-GameRepairTasks)
    $power=Get-GameRepairPower $st
    $scripts=@(Get-GameRepairFiles (-not $st -or $st.Preset -eq 'GameOnly'))
    $finish=$st -and $st.Preset -eq 'GameOnly' -and $st.RunStatus -ne 'Completed'
    $needed=(-not $st -or $finish -or $power.Action -in @('create','reuse') -or
        @($scripts | Where-Object Change).Count -or @($tasks | Where-Object Change).Count)
    $stamp=[ordered]@{
        State=(Get-DesktopGameRevision);Registry='';Power=$power
        Scripts=@($scripts | ForEach-Object { $_.Revision });Tasks=@($tasks | ForEach-Object { $_.Status })
    }
    if (Test-Path -LiteralPath $RegFile -ErrorAction Stop) { $stamp.Registry=(Get-FileHash -LiteralPath $RegFile -Algorithm SHA256 -ErrorAction Stop).Hash }
    return [pscustomobject]@{State=$st;Power=$power;Scripts=$scripts;Tasks=$tasks;Finish=$finish;Needed=$needed;Stamp=(ConvertTo-Json $stamp -Compress -Depth 4)}
}

function Repair-GamePower($St,$Power) {
    if ($Power.Action -notin @('create','reuse')) {return}
    $id=$Power.Guid
    if ($Power.Action -eq 'create') {
        $id=[guid]::NewGuid().ToString()
        # Persist ownership first. Any new AC copy remains recoverable even
        # when the process stops between powercfg and the final state update.
        $owned=@(@($St.OwnedSchemes)+@($St.GameScheme,$id) | Where-Object { $_ } | Select-Object -Unique)
        Set-StateProp $St 'OwnedSchemes' $owned
        Save-StateObj $St
        $result=Invoke-Native 'powercfg.exe' @('/duplicatescheme',$Power.Base,$id)
        if ($result.Code -ne 0 -or -not (Test-SchemeExists $id)) {throw 'Windows не подтвердила создание игровой схемы. Проверь доступность исходной схемы.'}
        $rename=Invoke-Native 'powercfg.exe' @('/changename',$id,($BR.Tag+' Игра от сети'))
        if ($rename.Code -ne 0) {Write-Host '  Копия создана со стандартным названием Windows.' -ForegroundColor Yellow}
    }
    if ($Power.X3d) { Set-StateProp $St 'X3dGameScheme' $id }
    elseif ($St.AdaptiveGameScheme -and $St.AdaptiveGameScheme -eq $St.GameScheme) { Set-StateProp $St 'AdaptiveGameScheme' $id }
    Set-StateProp $St 'GameScheme' $id
    Save-StateObj $St
}

function Invoke-GameRepair {
    if (-not (Test-Admin) -or -not (Test-SameUser) -or -not (Test-Unpacked)) { throw 'Запусти распакованный комплект из своей учётной записи Windows.' }
    Write-Host '  Проверяю игровой модуль BOOST…' -ForegroundColor Cyan
    $plan=Get-GameRepairPlan
    if (-not $plan.State) {
        Write-Host ('  Установка не найдена. Будет создана папка модуля с новыми журналами в '+$P3Root+'.')
        Write-Host '  Прежние параметры из удалённой папки восстановить нельзя. Закрытие программ и лимит загрузок останутся выключены.'
        if (@($plan.Tasks | Where-Object { $_.Status -notlike 'отсутствует*' }).Count) {
            Write-Host '  В Планировщике остались задания BOOST. Они снова смогут обращаться к модулю.' -ForegroundColor Yellow
        }
    } elseif ($plan.Finish) { Write-Host '  Предыдущая установка игрового модуля будет завершена.' }
    foreach ($entry in $plan.Scripts) { Write-Host ('  Скрипт «'+$entry.Label+'» — '+$entry.Status) }
    foreach ($entry in $plan.Tasks) { Write-Host ('  '+$entry.Definition.Label+' — '+$entry.Status) }
    Write-Host ('  Игровое питание — '+$plan.Power.Status)
    if (-not $plan.Needed) {
        Write-Host '  Проверка пройдена. Ремонт не нужен. Игровой режим не запускался.' -ForegroundColor Green
        return 0
    }
    $question=if ($plan.State) {'Починить только игровой модуль?'} else {'Восстановить установку только игрового модуля?'}
    if (-not (Ask $question 'Изменятся только перечисленные компоненты. Активная схема, пресеты Windows, автозагрузка приложений и ярлыки останутся без изменений.' 'Подтвердить' 'Отмена' 2)) {
        Write-Host '  Отменено. Ничего не изменено.'
        return 2
    }
    Enter-BoostLock
    try {
        $current=Get-GameRepairPlan
        if ($current.Stamp -cne $plan.Stamp) {throw 'За время подтверждения состояние изменилось. Повтори проверку.'}
        $st=$current.State
        if (-not $st) {
            Protect-BoostDirectory
            $State=@{};$RegBackup=New-Object System.Collections.ArrayList;$RegIndex=@{}
            Initialize-Backup
            $State.RunStatus='Prepared';$State.Preset='GameOnly';$State.Plan=@('game-mode')
            $State.GameForceClose=$false;$State.GamePurge=$false;$State.GameDownloadPercent=0
            $State.GamePowerEnabled=$false;$State.AfterReportEnabled=$false
            $State.GameProcs=@(@($IfeoGames)+@($GameExeNames) | Select-Object -Unique)
            $State.GameRoots=@(Get-GameRoots)
            Save-State
            $st=Read-BoostState
        }
        foreach ($entry in $current.Scripts) {
            if ($entry.Change) {Write-BoostTextAtomic $entry.Path $entry.Text}
        }
        foreach ($entry in $current.Tasks) {
            if ($entry.Change) {
                $task=$entry.Definition
                Register-P3Task $task.Name $task.Exe $task.Arg $task.AtLogon 0 $task.Desc
            }
        }
        Repair-GamePower $st $current.Power
        $after=Get-GameRepairPlan
        if (-not $after.State -or @($after.Scripts | Where-Object Change).Count -or
            @($after.Tasks | Where-Object Change).Count -or $after.Power.Action -in @('create','reuse')) {
            throw 'Проверка скрипта, заданий или питания после записи не пройдена. Повтори пункт 18 и сверь каждый компонент.'
        }
        if ($after.Finish) {
            Set-StateProp $after.State 'RunStatus' 'Completed'
            Set-StateProp $after.State 'Finished' (Get-Date).ToString('o')
            Save-StateObj $after.State
            if ((Read-BoostState).RunStatus -ne 'Completed') {throw 'Не удалось подтвердить завершение установки модуля.'}
        }
        $summary=if ($after.Power.Action -eq 'keep') {'Игровая схема доступна.'} else {'Смена схемы выключена.'}
        Add-BoostHistory 'system' 'Игровой модуль восстановлен' ('Проверены скрипт и три задания. '+$summary)
        Write-Host ('  Модуль восстановлен. Скрипт и три задания проверены. '+$summary) -ForegroundColor Green
        Write-Host '  Игровой режим не запускался. Его параметры можно проверить в приложении.'
        return 0
    } finally { Exit-BoostLock }
}

function Show-GameRepair {
    if (-not (Test-Admin)) {
        try {
            $child=Start-Process -FilePath $env:P3_SELF -ArgumentList '18' -Verb RunAs -Wait -PassThru -ErrorAction Stop
            return [int]$child.ExitCode
        } catch {
            if ($_.Exception.GetBaseException().NativeErrorCode -eq 1223) {return 2}
            Write-Host ('  Не удалось открыть проверку модуля. '+$_.Exception.Message) -ForegroundColor Yellow
            Wait-Key
            return 1
        }
    }
    try { return (Invoke-GameRepair) }
    catch {
        Write-Host ('  Восстановление не подтверждено. '+$_.Exception.Message) -ForegroundColor Yellow
        Write-Host '  Если запись уже началась, часть компонентов могла обновиться. До повторной проверки не включай игровой режим.'
        return 1
    } finally {Wait-Key}
}

function Install-GameModule($DesktopOptions=$null) {
    if (-not (Test-Admin) -or -not (Test-SameUser) -or -not (Test-Unpacked)) { throw 'Запусти распакованный комплект из своей учётной записи.' }
    $st=Read-BoostState
    if ((Test-Path -LiteralPath $GameFile -ErrorAction Stop) -or (Test-Path -LiteralPath ($GameFile+'.pending') -ErrorAction Stop) -or
            (Test-Path -LiteralPath ($GameFile+'.snapshot') -ErrorAction Stop)) { throw 'Сначала выключи или восстанови игровой режим.' }
    $existing=($st -and -not $st.RolledBack)
    if ($existing) {
        [void](Read-RegistryBackup)
        if (-not $DesktopOptions) { Write-Host '  Существующая настройка и исходные копии сохранятся. Обновятся скрипты, задачи и ярлыки BOOST.' }
    } elseif (-not $DesktopOptions) {
        Write-Host '  Установятся игровой модуль, служебные скрипты в PLAYSIN333, задачи планировщика и ярлыки для режима и отката.'
    }
    if (-not $DesktopOptions) { Write-Host '  Пресеты Windows не применяются. Для автоматического запуска включи нужные игры в приложении.' }
    $power=$false
    if ($DesktopOptions) {
        $ram=Test-DesktopGameOptions $DesktopOptions
        $power=$DesktopOptions.preparePower
    } elseif (-not $existing -or -not (Test-SchemeExists (Get-GamePowerScheme $st))) {
        $power=Ask 'Подготовить игровую схему питания?' 'Только на время игры от сети. Для Ryzen X3D используется копия сбалансированной схемы, для других CPU — высокой производительности. Сейчас питание не изменится.' 'Подготовить' 'Пропустить' 2
    }
    if (-not $DesktopOptions -and -not (Ask 'Установить игровой модуль?' 'Программы для закрытия и ограничение загрузок выбираются отдельно в пункте 10.' 'Установить' 'Отмена' 2)) { return }
    Enter-BoostLock
    try {
        $now=Read-BoostState
        if ($DesktopOptions -and (Get-DesktopGameRevision) -cne $DesktopOptions.revision) {
            throw 'Параметры изменились. Открой окно настройки повторно.'
        }
        if ((Test-Path -LiteralPath $GameFile) -or [bool]$now -ne [bool]$st -or ($st -and ($st.Created -ne $now.Created -or $st.RolledBack -ne $now.RolledBack))) { throw 'Состояние изменилось. Повтори установку.' }
        Protect-BoostDirectory
        if ($existing) {
            [void](Read-RegistryBackup)
            $State=@{}
            foreach ($prop in $now.PSObject.Properties) { $State[$prop.Name]=$prop.Value }
        } else {
            if ((Test-OldBackups) -eq 'exit') { Wait-Key;return }
            $State=@{};$RegBackup=New-Object System.Collections.ArrayList;$RegIndex=@{}
            Initialize-Backup
            $State.RunStatus='Prepared';$State.Preset='GameOnly';$State.Plan=@('game-mode')
            $State.GameForceClose=$false;$State.GamePurge=$false;$State.GameDownloadPercent=0
            $State.GameProcs=@(@($IfeoGames)+@($GameExeNames) | Select-Object -Unique)
            $State.GameRoots=@(Get-GameRoots)
            $State.AfterReportEnabled=$false
            Save-State
        }
        if (-not (Install-Nested -SkipLinks:([bool]$DesktopOptions))) { throw 'Установка скриптов не завершилась. Не включай режим до повтора установки.' }
        if (-not (Test-SchemeExists (Get-GamePowerScheme $State))) { $State.GamePowerEnabled=$false }
        if ($power -and -not (Get-GamePowerScheme $State)) {
            # Save the intended GUID before creating a copy. Never touch the active plan.
            $guid=[guid]::NewGuid().ToString()
            $State.OwnedSchemes=@((@($State.OwnedSchemes)+@($State.GameScheme,$guid)) | Where-Object { $_ } | Select-Object -Unique)
            Save-State
            $x3d=Test-RyzenX3d
            $base=if ($x3d) {'381b4222-f694-41f0-9685-ff5bb260df2e'} else {'8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'}
            $r=Invoke-Native 'powercfg.exe' @('/duplicatescheme',$base,$guid)
            if ($r.Code -eq 0 -and (Test-SchemeExists $guid)) {
                [void](Invoke-Native 'powercfg.exe' @('/changename',$guid,($BR.Tag+' Игра от сети')))
                if ($x3d) { $State.X3dGameScheme=$guid }
                $State.GameScheme=$guid;$State.GamePowerEnabled=$true
                Save-State
            } else { Write-Host '  Исходная схема недоступна. Модуль будет работать без переключения питания.' -ForegroundColor Yellow }
        }
        Register-GameRecoveryTask $State
        $game=Join-Path $P3Root ($GameName+'.bat')
        Register-P3Task $TaskGame $env:ComSpec ('/c ""'+$game+'""') $false 0 ($BR.Pack+' — игровой режим')
        if ($DesktopOptions) {
            $State.GameClose=@($DesktopOptions.programs)
            $State.GameEco=@($DesktopOptions.ecoPrograms)
            $State.GameForceClose=($State.GameClose.Count -gt 0 -and $DesktopOptions.force)
            $State.GameDownloadPercent=[int]$DesktopOptions.downloads
            $State.GamePurge=$DesktopOptions.purge
            if ($ram -gt 0) { $State.RamGB=$ram }
        } else { New-GameLink }
        if (-not $existing -or $State.Preset -eq 'GameOnly') {$State.RunStatus='Completed';$State.Finished=(Get-Date).ToString('o')}
        $State.Version=$P3Version
        Save-State
        Add-BoostHistory 'system' 'Игровой модуль установлен' ('Версия '+$P3Version+' · отдельное питание '+$(if (Get-GamePowerScheme $State) {'подготовлено'} else {'выключено'}))
        if (-not $DesktopOptions) { Write-Host '  Игровой модуль готов. Выбери игру в приложении или настрой список программ через пункт 10.' -ForegroundColor Green }
    } finally { Exit-BoostLock }
    if (-not $DesktopOptions) { Wait-Key }
}

function Set-GameOptions {
    Enter-BoostLock
    try {
        $st=Read-BoostState
        if (-not $st -or $st.RolledBack) { Write-Host '  Сначала нужна активная установка BOOST.';Wait-Key;return }
        if (Test-Path -LiteralPath $GameFile) {[void](Game-Off $st)}
        $tool = Join-Path $P3Root ($GameName + '.bat')
        if (-not (Test-Path -LiteralPath $tool) -or -not ([IO.File]::ReadAllText($tool, [Text.Encoding]::UTF8).Contains('# BOOST_AUTO_V1'))) { Write-Host '  Сначала обнови служебные скрипты пунктом 9. Настройки режима пока не менялись.'; Wait-Key; return }
        $found=@(Get-ClosableFound | Where-Object { $_ -notmatch 'iCUE|Armoury' })
        $n=0;$items=@($found | ForEach-Object {$n++;[pscustomobject]@{N=$n;Pre=$false;Text=$_}})
        $pick=@(Ask-Multi 'Что закрывать на время игры?' 'Пустой выбор ничего не закрывает. Автоматически обратно программы не запускаются.' $items)
        $close=@();$n=0
        foreach ($name in $found) { $n++;if ($pick -contains $n) {$close+=@($Closable[$name])} }
        $force=$false
        if ($close.Count -gt 0) { $force=Ask 'Принудительно закрывать не ответившие программы?' 'Может привести к потере несохранённых данных. По умолчанию только запрос штатного закрытия.' 'Принудительно' 'Только штатно' 2 }
        $downloads=0
        if (Get-GameDownloadPolicy) {
            if (Ask 'Ограничивать фоновые загрузки Windows во время игрового режима?' 'До 10% измеренной полосы Delivery Optimization. Остальные программы и существующие политики не меняются.' 'Ограничивать' 'Не ограничивать' 2) {$downloads=10}
        }
        $purge=Ask 'Разрешить очистку standby-памяти при её нехватке?' 'Существующий эксперимент для 16 ГБ RAM и меньше. При работающем ISLC не дублируется. Польза не гарантируется.' 'Разрешить' 'Выключить' 2
        if (-not (Ask 'Сохранить настройки игрового режима?' '' 'Сохранить' 'Отмена' 1)) { return }
        Set-StateProp $st 'GameClose' @($close | Select-Object -Unique)
        Set-StateProp $st 'GameForceClose' $force
        if ($purge) {
            # A standalone module may not have RamGB. Check only after explicit consent.
            try { $ram = [math]::Round((Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).TotalPhysicalMemory / 1GB) }
            catch { $ram = 0 }
            if ($ram -le 0 -or $ram -gt 16) {
                $purge = $false
                Write-Host '  Очистка памяти осталась выключена. Нужен подтверждённый объём RAM до 16 ГБ включительно.' -ForegroundColor Yellow
            }
            if ($ram -gt 0) { Set-StateProp $st 'RamGB' $ram }
        }
        Set-StateProp $st 'GamePurge' $purge
        Set-StateProp $st 'GameDownloadPercent' $downloads
        Register-GameRecoveryTask $st
        Save-StateObj $st
        Add-BoostHistory 'system' 'Изменены параметры игрового режима' ('Закрывать · '+($st.GameClose -join ', ')+' / Лимит загрузок · '+$st.GameDownloadPercent+'%')
        Write-Host '  Параметры сохранены. Программы сейчас не закрывались.' -ForegroundColor Green
        Wait-Key
    } finally { Exit-BoostLock }
}


function Show-BoostPlan($Plan, $A) {
    Write-Host ''
    Write-Host '  ПЛАН НАСТРОЙКИ — выполняются только эти блоки' -ForegroundColor Cyan
    foreach ($step in $Plan) { Write-Host ('  + ' + $step.Title); Write-Host ('    ' + $step.About) -ForegroundColor DarkGray }
    if (@($Plan.Id) -contains 'programs' -and @($A.Progs) -contains 1) {
        Write-Host '  Process Lasso. Даже у ранее установленной программы BOOST остановит процессы и службы, переведёт автоматический запуск служб в ручной и отключит автозагрузку и задачи. Сохрани изменения в программе до продолжения.' -ForegroundColor Yellow
    }
    if (@($Plan.Id) -contains 'startup') {
        Write-Host ('  Ограничить фон Windows-приложений, Edge и Chrome: ' + @{ $true='да'; $false='нет' }[[bool]$A.RestrictBackground])
        Write-Host '  Отключение автозагрузки:'
        foreach ($it in @($A.Startup)) { Write-Host ('    ' + $it.Title + ' — ' + $it.Command) }
        if (@($A.Startup).Count -eq 0) { Write-Host '    Нет выбранных записей.' }
    }
    if (@($Plan.Id) -contains 'apps') {
        Write-Host ('  Область Appx: ' + @{CurrentUser='текущий пользователь';AllUsers='все пользователи и provisioning'}[[string]$A.AppScope])
        foreach ($app in @($A.Junk)) { Write-Host ('  Удалить: ' + $app.Title) -ForegroundColor Yellow }
        if ($A.Light) { Write-Host '  Классические замены: Блокнот/медиаплееры удаляются в выбранной области; включение классических компонентов — системное.' -ForegroundColor Yellow }
        if ($A.OneDrive) { Write-Host '  Удалить OneDrive.' -ForegroundColor Yellow }
    }
    foreach ($path in @($A.DefExcl)) { if (@($Plan.Id) -contains 'defender') { Write-Host ('  Исключение Defender: ' + $path) -ForegroundColor Yellow } }
    if (@($Plan.Id) -contains 'video') { Write-Host ('  Сохранить запись клипов Windows: ' + @{ $true='да'; $false='нет' }[[bool]$A.KeepCapture]) }
    if ($A.LegacySystem -and @($Plan.Id) -contains 'system') {
        $defaults = @(Get-DefaultPriorityGames $A)
        if ($defaults.Count) { Write-Host ('  Системный набор повысит приоритет по имени EXE: ' + ($defaults -join ', ')) }
    }
    if (@($Plan.Id) -contains 'game-profiles' -and -not $A.GameProfiles.Count) {
        Write-Host '  Игры не выбраны. Существующие профили сохраняются.' -ForegroundColor Yellow
    }
    foreach ($game in @($A.GameProfiles)) { Write-Host ('  Игра: ' + $game.Path + '. Высокий приоритет по имени EXE: ' + [bool]$game.HighPriority + '. Производительный GPU: ' + [bool]$game.PreferGpu) }
    Write-Host ('  Лимит FPS: '+(Get-FrameLimitText $A.FrameLimit))
    Write-Host ('  Фоновые загрузки Windows: '+$A.GameDownloadPercent+'% только в игровом режиме (0 — не ограничивать)')
    Write-Host '  Дополнительно: бэкап исходных значений, попытка создать точку восстановления при уже включённой защите системы, откат и игровой переключатель.'
    Write-Host ('  Повторный лог после входа: ' + @{ $true='да, один раз после следующего входа'; $false='нет, только ручная самопроверка' }[[bool]$A.AfterReportEnabled])
    Write-Host '  Это настройка Windows. FPS и задержку ввода данный отчёт не измеряет.' -ForegroundColor DarkGray
}

function Show-PcReport {
    Write-Host '  ПРОВЕРКА ПК — без изменения настроек и создания бэкапов' -ForegroundColor Cyan
    try {
        $sys = Get-SystemInfo
        $prof = Get-AutoProfile $sys
        Show-Profile $sys $prof (Get-Flags $sys $prof $false)
    } catch { Write-Host ('  Сбор данных оборудования не завершён: ' + $_.Exception.Message) -ForegroundColor Yellow }
    try {
        Write-Host '  Локальные диски:'
        foreach ($d in @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction Stop)) {
            Write-Host ('    ' + $d.DeviceID + ' свободно ' + [math]::Round($d.FreeSpace / 1GB, 1) + ' из ' + [math]::Round($d.Size / 1GB, 1) + ' ГБ')
        }
    } catch { Write-Host ('  Диски: данные недоступны. ' + $_.Exception.Message) }
    try {
        Write-Host ('  Активная схема: ' + (Get-SchemeName))
        $pages = @(Get-CimInstance Win32_PageFileUsage -ErrorAction Stop)
        foreach ($pf in $pages) { Write-Host ('  Подкачка: ' + $pf.Name + ', выделено ' + $pf.AllocatedBaseSize + ' МБ') }
        if ($pages.Count -eq 0) { Write-Host '  Активный файл подкачки не найден; проверь настройку и необходимость перезагрузки.' }
    } catch { Write-Host ('  Питание/подкачка: данные недоступны. ' + $_.Exception.Message) }
    try {
        Write-Host '  Автозагрузка (не является полным перечнем служб и задач):'
        foreach ($it in @(Get-StartupItems)) { Write-Host ('    ' + $(if ($it.Enabled) { '[вкл] ' } else { '[выкл] ' }) + $it.Title + ' — ' + $it.Command) }
    } catch { Write-Host ('  Автозагрузка: данные недоступны. ' + $_.Exception.Message) }
    Write-Host '  Частота RAM сама по себе не доказывает отключённый XMP/EXPO. Частота дисплея указана для основного экрана.'
    Write-Host '  Изменения не применялись. Результат в играх проверяется отдельно.' -ForegroundColor Green
    Wait-Key
}

# Prepare each child console using the current pack, even when installed tools are older.
# Source scripts and backup/state files are never rewritten just to fix display.
function Get-BoostToolStartInfo([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw 'Installed BOOST tool was not found' }
    $font = 'function Set-BoostConsoleFont {' + (Get-Command Set-BoostConsoleFont).ScriptBlock.ToString() + "`r`n}"
    $command = '$env:P3_SELF=' + (Q $Path) + ';$env:P3_ARG='''';Remove-Item Env:P3_NOMAIN -ErrorAction SilentlyContinue;' + "`r`n" + $font + "`r`n" + @'
$ErrorActionPreference = 'Stop'
try {
    [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
    [Console]::InputEncoding = [Console]::OutputEncoding
    $OutputEncoding = [Console]::OutputEncoding
    Set-BoostConsoleFont
    & ([scriptblock]::Create([IO.File]::ReadAllText($env:P3_SELF, [Text.Encoding]::UTF8)))
} catch {
    $details = $_.ToString() + [Environment]::NewLine + $_.InvocationInfo.PositionMessage + [Environment]::NewLine + $_.ScriptStackTrace
    $log = [IO.Path]::Combine([IO.Path]::GetTempPath(), 'PLAYSIN-BOOST-error.txt')
    try { [IO.File]::WriteAllText($log, $details, [Text.Encoding]::UTF8) } catch {}
    Write-Host $details -ForegroundColor Red
    Write-Host ('Error details: ' + $log)
    if (-not [Console]::IsInputRedirected) { try { [void][Console]::ReadKey($true) } catch {} }
    exit 1
}
'@
    $start = New-Object Diagnostics.ProcessStartInfo
    $start.FileName = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $start.Arguments = '-NoLogo -NoProfile -ExecutionPolicy Bypass -OutputFormat Text -EncodedCommand ' + [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
    $start.UseShellExecute = $true
    $start.WorkingDirectory = Split-Path -Parent $Path
    return $start
}

function Open-BoostTool([string]$Kind) {
    $names = @{ rollback = $RollbackName; game = $GameName; check = $CheckName }
    if (-not $names.ContainsKey($Kind)) { throw 'Unknown BOOST tool' }
    $path = Join-Path $P3Root ($names[$Kind] + '.bat')
    if (-not (Test-Path -LiteralPath $path)) { Write-Host '  После настройки этот инструмент появится здесь.' -ForegroundColor Yellow; Wait-Key; return }
    $child = $null
    try {
        # Main already requests administrator rights before opening these tools.
        $child = [Diagnostics.Process]::Start((Get-BoostToolStartInfo $path))
        $child.WaitForExit()
    } catch {
        Write-Host ('  Не удалось открыть инструмент: ' + $_.Exception.Message) -ForegroundColor Yellow
        Wait-Key
    } finally {
        if ($child) { $child.Dispose() }
        Set-ConsoleLook
    }
}

# A failed or interrupted view update is recovered from the same atomic image.
# Do not combine newer registry entries with a state.json.bak from another run.
function Restore-BoostPair {
    $source = Get-BoostPairPath
    $pair = Read-BoostPair
    $stamp = [guid]::NewGuid().ToString('N')
    $views = @(
        @{ Path=$StateFile; Text=$pair.StateText; Revision=$pair.StateRevision; Temp=($StateFile+'.'+$stamp+'.tmp') },
        @{ Path=$RegFile; Text=$pair.RegistryText; Revision=$pair.RegistryRevision; Temp=($RegFile+'.'+$stamp+'.tmp') }
    )
    try {
        $prior = $null
        if (Test-Path -LiteralPath ($source + '.bak')) { try { $prior = Read-Json ($source + '.bak') } catch {} }
        foreach ($view in $views) {
            [IO.File]::WriteAllText($view.Temp, $view.Text, $Utf8NoBom)
            if (-not (Test-BoostPairView $view.Temp $view.Text)) { throw 'Не удалось подготовить копию снимка.' }
            if ($view.Path -eq $StateFile) { $new = Read-StateDocument $view.Temp; $st = $new; $priorText = $prior.StateText }
            else { $new = Read-RegistryBackup $view.Temp; $priorText = $prior.RegistryText }
            if ($new.OperationId -cne $pair.OperationId -or $new.Revision -ne $view.Revision) { throw 'Архив содержит несовместимые ревизии.' }
            $view.Matches = Test-BoostPairView $view.Path $view.Text
            if ($view.Matches) { continue }
            $view.Exists = Test-Path -LiteralPath $view.Path -ErrorAction Stop
            $label = 'нет файла'
            if ($view.Exists) {
                $view.Old = [IO.File]::ReadAllText($view.Path,[Text.Encoding]::UTF8)
                $current = $null
                try { $current = Read-Json $view.Path } catch {}
                $label = 'повреждён'
                if (($current.Product -and $current.Product -cne 'BOOST') -or ($current.Version -and $current.Version -notmatch '^3\.[01234](?:\.\d+)?$')) {
                    throw 'Обнаружен другой продукт или несовместимая версия. Замена отменена.'
                }
                if ($current.OperationId) {
                    $label = [string]$current.Revision
                    if ($current.Revision -gt $view.Revision -or ($current.OperationId -cne $pair.OperationId -and $view.Old -cne $priorText)) {
                        throw ('Более свежий или посторонний файл ' + $view.Path + ' (ревизия ' + $label + '). Замена отменена.')
                    }
                }
            }
            Write-Host ('  ' + [IO.Path]::GetFileName($view.Path) + ' — сейчас ' + $label + ', в снимке ревизия ' + $view.Revision) -ForegroundColor Yellow
        }
        Write-Host ('  Запуск ' + $pair.OperationId + '. Задач ' + @($st.Tasks | Where-Object { $_ }).Count + ', устройств ' + @($st.PowerDevs | Where-Object { $_ }).Count + '.')
        if (-not (Ask 'Восстановить согласованный снимок BOOST?' 'Изменятся только повреждённые или устаревшие файлы состояния. Прежние копии сохранятся рядом.' 'Восстановить' 'Назад' 2)) { return $null }
        $now = Read-BoostPair
        if ($now.OperationId -cne $pair.OperationId -or $now.StateText -cne $pair.StateText -or $now.RegistryText -cne $pair.RegistryText) { throw 'Снимок изменился. Повтори проверку.' }
        foreach ($view in $views) {
            if ($view.Matches) {
                if (-not (Test-BoostPairView $view.Path $view.Text)) { throw 'За время проверки файл изменился.' }
            } elseif ($view.Exists -and -not (Test-BoostPairView $view.Path $view.Old)) { throw 'За время проверки файл изменился.' }
            if (-not (Test-BoostPairView $view.Temp $view.Text)) { throw 'Подготовленная копия изменилась.' }
        }
        foreach ($view in $views) {
            if ($view.Matches) { continue }
            if ($view.Exists) {
                $saved = $view.Path + '.damaged-' + $stamp
                [IO.File]::Replace($view.Temp,$view.Path,$saved)
                Write-Host ('  Старый файл сохранён в ' + $saved)
            } else { [IO.File]::Move($view.Temp,$view.Path) }
        }
        return Read-BoostState
    } finally { foreach ($view in $views) { if ([IO.File]::Exists($view.Temp)) { [IO.File]::Delete($view.Temp) } } }
}

# Called only from the history menu. Keep both the previous file and the verified backup.
function Restore-BoostState {
    Enter-BoostLock
    try {
        try { return Read-BoostState }
        catch { Write-Host ('  ' + $_.Exception.Message) -ForegroundColor Yellow }
        if (Test-Path -LiteralPath (Get-BoostPairPath) -ErrorAction Stop) { return Restore-BoostPair }
        $backup = $StateFile + '.bak'
        $check = Read-StateDocument $backup
        $reg = Read-RegistryBackup
        if ($check.OperationId -or $reg.OperationId -or (Test-Path -LiteralPath ((Get-BoostPairPath)+'.bak'))) {
            throw 'Нельзя подменять согласованный снимок отдельной копией state.json.bak.'
        }
        Write-Host '  Старый формат без номеров ревизий. Сопоставить поколение двух файлов невозможно.' -ForegroundColor Yellow
        $digest = (Get-FileHash -LiteralPath $backup -Algorithm SHA256 -ErrorAction Stop).Hash
        if (Test-Path -LiteralPath $StateFile) {
            $current = Get-Item -LiteralPath $StateFile -Force -ErrorAction Stop
            if ($current.PSIsContainer -or ($current.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Нужен обычный файл состояния BOOST.' }
            $data = $null
            try { $data = Read-Json $StateFile } catch {}
            if (($data.Product -and $data.Product -cne 'BOOST') -or ($data.Version -and $data.Version -notmatch '^3\.[01234](?:\.\d+)?$')) {
                throw 'Состояние создано другим продуктом или версией. Автоматическая замена недоступна.'
            }
        }
        Write-Host ('  Найдена копия BOOST ' + $check.Version + ', последний запуск ' + $check.Runs[-1]) -ForegroundColor Yellow
        if (-not (Ask 'Восстановить state.json из проверенной копии?' 'В ней могут отсутствовать последние изменения. Повреждённый файл сохранится отдельно. Настройки Windows останутся прежними.' 'Восстановить' 'Назад' 2)) { return $null }
        $stamp = [guid]::NewGuid().ToString('N')
        $temp = $StateFile + '.' + $stamp + '.tmp'
        try {
            [IO.File]::Copy($backup, $temp)
            if ((Get-FileHash -LiteralPath $temp -Algorithm SHA256 -ErrorAction Stop).Hash -ne $digest) { throw 'Копия изменилась во время проверки.' }
            [void](Read-StateDocument $temp)
            if ([IO.File]::Exists($StateFile)) {
                $saved = $StateFile + '.damaged-' + $stamp
                [IO.File]::Replace($temp, $StateFile, $saved)
                Write-Host ('  Прежний файл сохранён в ' + $saved)
            } else { [IO.File]::Move($temp, $StateFile) }
        } finally { if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) } }
        return Read-BoostState
    } finally { Exit-BoostLock }
}

function Show-BoostHistory {
    try { $st = Read-BoostState }
    catch {
        try { $st = Restore-BoostState }
        catch { Write-Host ('  Копия не восстановлена. ' + $_.Exception.Message) -ForegroundColor Yellow; Wait-Key; return }
        if (-not $st) { return }
    }
    if (-not $st) { Write-Host '  Сохранённой настройки пока нет.'; Wait-Key; return }
    Write-Host ('  Первый запуск: ' + $st.Created)
    $statuses = @{ Prepared='Подготовлен'; Applying='Выполняется'; Completed='Завершён'; Failed='Прерван с ошибкой' }
    $status = [string]$st.RunStatus
    if ($statuses.ContainsKey($status)) { $status = $statuses[$status] }
    if (-not $status) { $status = 'Предыдущая сборка без подробного статуса' }
    Write-Host ('  Статус последнего запуска: ' + $status)
    Write-Host '  Последние запуски (с общим исходным бэкапом):'
    foreach ($date in @($st.Runs | Select-Object -Last 10)) { Write-Host ('    ' + $date) }
    Write-Host ('  Откат выполнен: ' + [bool]$st.RolledBack)
    foreach ($r in @($st.Results)) {
        if ($r) {
            $label = 'Обработан (подробности в логе)'
            if ($r.Status -eq 'Failed') { $label = 'Ошибка' }
            Write-Host ('    ' + $r.Title + ': ' + $label)
        }
    }
    Write-Host ('  Бэкап до первой настройки: ' + $P3Root)
    Write-Host '  Откат общий: он возвращает исходные настройки до первого запуска. Удалённые приложения и файлы сам не возвращает.'
    if (Ask 'Открыть откат?' '' 'Открыть' 'Назад' 2) { Open-BoostTool 'rollback' }
}

function Show-BoostLinks {
    $n = Ask-Opt 'Ссылки автора' '' @('YouTube', 'Telegram', 'Discord', 'Назад') 4
    if ($n -le 3) {
        $links = @('https://www.youtube.com/@plays1n', 'https://t.me/playsin333tgk', 'https://discord.gg/brMD3VYUAu')
        Start-Process -FilePath $links[$n - 1]
    }
}

# The desktop bundles this function and the same game worker as the console.
# Refresh an existing installation only. No setup, power, shortcut, profile or
# Windows preference writes are part of a version change.
function Sync-BoostGameModule([string]$ExpectedState,[string]$ExpectedVersion) {
    if (-not (Test-Admin) -or -not (Test-SameUser)) {throw 'Нужны права администратора той же учётной записи Windows.'}
    $game=Join-Path $P3Root ($GameName+'.bat')
    if (-not (Test-Path -LiteralPath $StateFile -PathType Leaf -ErrorAction Stop) -or
        -not (Test-Path -LiteralPath $game -PathType Leaf -ErrorAction Stop)) {return 'missing'}
    foreach ($path in @($P3Root,$StateFile,$game,($game+'.bak'))) {
        if ((Test-Path -LiteralPath $path -ErrorAction Stop) -and
            ((Get-Item -LiteralPath $path -Force -ErrorAction Stop).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw 'Проверь папку игрового модуля. Обновление по ссылкам не поддерживается.'
        }
    }
    Assert-GameRepairIdle
    Enter-BoostLock
    try {
        Assert-GameRepairIdle
        $st=Read-BoostState
        if (-not $st -or $st.RolledBack) {return 'missing'}
        $before=Get-DesktopGameRevision
        if ($ExpectedState -and $before -cne $ExpectedState) {throw 'Параметры модуля изменились. Повтори обновление.'}
        if ($st.PendingRestorePoint -or $st.PendingDefExcl -or $st.PendingAppRemovals -or
            ($st.RunStatus -and $st.RunStatus -ne 'Completed')) {throw 'Сначала заверши предыдущую настройку или восстановление Boost.'}
        [void](Read-RegistryBackup)
        $old=[IO.File]::ReadAllText($game,[Text.Encoding]::UTF8)
        $pattern="(?m)^\x24P3Version\s*=\s*'(\d+\.\d+(?:\.\d+)?)'\s*$"
        $match=[regex]::Match($old,$pattern)
        if (-not $match.Success) {throw 'Не удалось определить версию установленного игрового модуля.'}
        $installed=$match.Groups[1].Value
        if ([version]$installed -ge [version]$P3Version) {return 'current'}
        $owner=[regex]::Match($old,"(?m)^\s*if \(\[Security\.Principal\.WindowsIdentity\]::GetCurrent\(\)\.User\.Value -ne '(S-1-[\d-]+)'")
        if ($owner.Success -and $owner.Groups[1].Value -ne [Security.Principal.WindowsIdentity]::GetCurrent().User.Value) {
            throw 'Обнови игровой модуль из учётной записи, в которой он установлен.'
        }
        if (($ExpectedVersion -and $installed -cne $ExpectedVersion) -or ([version]$installed).Major -ne 3) {
            throw 'Состав модуля изменился. Повтори проверку.'
        }
        $next=Get-NestedText 'игровой режим' $GameBody $false
        $errors=$null
        [void][Management.Automation.Language.Parser]::ParseInput($next,[ref]$null,[ref]$errors)
        if ($errors.Count -or [regex]::Match($next,$pattern).Groups[1].Value -cne $P3Version -or
            -not $next.Contains('# BOOST_AUTO_V1') -or -not $next.Contains('# BOOST_GAME_RECOVERY_V1')) {
            throw 'Не удалось проверить новый игровой модуль.'
        }
        # All existing tasks execute the same installed path. Preserve their
        # settings (including Disabled). Only 3.0 lacks the auto-profile task.
        $tasks=@(Get-GameRepairTasks)
        $legacy=@($tasks | Where-Object { !$_.Exists -and $_.Definition.Name -eq $TaskAuto })
        $migrate=$legacy.Count -eq 1 -and -not $old.Contains('# BOOST_AUTO_V1')
        Assert-GameRepairIdle
        if ((Get-DesktopGameRevision) -cne $before -or [IO.File]::ReadAllText($game,[Text.Encoding]::UTF8) -cne $old) {
            throw 'Установка изменилась во время проверки. Повтори обновление.'
        }
        $priorHash=(Get-FileHash -LiteralPath $game -Algorithm SHA256 -ErrorAction Stop).Hash
        Write-BoostTextAtomic $game $next
        try {
            if ([IO.File]::ReadAllText($game,[Text.Encoding]::UTF8) -cne $next) {throw 'Не удалось подтвердить замену игрового модуля.'}
            if ($migrate) {
                $task=$legacy[0].Definition
                Register-P3Task $task.Name $task.Exe $task.Arg $task.AtLogon 0 $task.Desc
                $actual=@(Get-GameRepairTasks | Where-Object { $_.Definition.Name -eq $TaskAuto -and $_.Exists -and -not $_.Change })
                if ($actual.Count -ne 1) {throw 'Не удалось подтвердить задание автопрофилей.'}
            }
        } catch {
            $failure=$_
            $backup=$game+'.bak'
            if ((Get-FileHash -LiteralPath $backup -Algorithm SHA256 -ErrorAction Stop).Hash -cne $priorHash) {
                throw 'Копия игрового модуля изменилась. Автоматический возврат остановлен.'
            }
            # Windows PowerShell converts a null string argument to an empty
            # path. Keep the failed payload in a distinct non-executable file.
            $failed=$game+'.failed-'+[guid]::NewGuid().ToString('N')
            [IO.File]::Replace($backup,$game,$failed)
            if ((Get-FileHash -LiteralPath $game -Algorithm SHA256 -ErrorAction Stop).Hash -cne $priorHash) {
                throw 'Возврат предыдущей версии игрового модуля не подтверждён.'
            }
            throw $failure
        }
        return 'updated'
    } finally {Exit-BoostLock}
}

function Update-InstalledTools {
    Enter-BoostLock
    try {
        if ((Test-Path -LiteralPath $GameFile -ErrorAction Stop) -or (Test-Path -LiteralPath ($GameFile+'.pending') -ErrorAction Stop) -or
            (Test-Path -LiteralPath ($GameFile+'.snapshot') -ErrorAction Stop)) { throw 'Восстанови прерванный игровой сеанс перед обновлением скриптов.' }
        $st = Read-BoostState
        if (-not $st -or $st.RolledBack) { Write-Host '  Активная установка BOOST не найдена. Обновлять нечего.'; Wait-Key; return }
        Protect-BoostDirectory
        $saved = Join-Path $P3Root ('scripts-before-' + [guid]::NewGuid().ToString('N'))
        [void][IO.Directory]::CreateDirectory($saved)
        $names = @(($RollbackName + '.bat'), ($GameName + '.bat'), ($CheckName + '.bat'))
        foreach ($name in $names) {
            $path = Join-Path $P3Root $name
            if (-not (Test-Path -LiteralPath $path)) { throw ('Исходный скрипт не найден: ' + $path + '. Обновление не начато.') }
            Copy-Item -LiteralPath $path -Destination (Join-Path $saved $name) -ErrorAction Stop
        }
        if (-not (Install-Nested -SkipLinks)) {
            foreach ($name in $names) {
                $prior = [IO.File]::ReadAllText((Join-Path $saved $name), [Text.Encoding]::UTF8)
                Write-BoostTextAtomic (Join-Path $P3Root $name) $prior
            }
            throw ('Обновление скриптов не удалось; прежние файлы возвращены. Резерв: ' + $saved)
        }
        try { Register-GameRecoveryTask $st }
        catch { throw ('Скрипты обновлены, но задачи игрового режима не зарегистрированы. Повтори пункт 9. ' + $_.Exception.Message) }
        Write-Host ('  Служебные скрипты обновлены до ' + $P3Version + '. Обновлены задачи игрового режима. Исходный бэкап сохранён.') -ForegroundColor Green
        Write-Host ('  Предыдущие скрипты сохранены: ' + $saved)
        Wait-Key
    } finally { Exit-BoostLock }
}

function Show-ProgramGuides {
    $index = Join-Path (Join-Path $PackDir 'Программы') 'Открыть гайды.html'
    if (-not (Test-Path -LiteralPath $index -PathType Leaf)) { Write-Host '  Распакуй папку Программы рядом с BAT; её отсутствие не мешает оптимизации.'; Wait-Key; return }
    Start-Process -FilePath $index
}

# Keep the external checker's functions and globals out of the BOOST process.
function Get-TweakCheckerStartInfo {
    $path = Join-Path (Join-Path $PackDir 'checker') 'PLAYSIN TWEAK CHECK.bat'
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw 'Не найден TWEAK CHECK. Распакуй папку checker рядом с BAT.' }
    $command = @'
$ErrorActionPreference = 'Stop'
try {
    [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false); [Console]::InputEncoding = [Console]::OutputEncoding; $OutputEncoding = [Console]::OutputEncoding;
    & ([scriptblock]::Create([IO.File]::ReadAllText($env:TC_SELF, [Text.Encoding]::UTF8)))
} catch {
    Write-Host ('TWEAK CHECK: ' + $_.Exception.Message) -ForegroundColor Red
    if (-not $env:TC_NOWAIT) { try { [void][Console]::ReadKey($true) } catch {} }
    exit 1
}
'@
    $start = New-Object Diagnostics.ProcessStartInfo
    $start.FileName = Join-Path $PSHOME 'powershell.exe'
    $start.Arguments = '-NoLogo -NoProfile -OutputFormat Text -EncodedCommand ' + [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
    $start.UseShellExecute = $false
    $start.WorkingDirectory = $PackDir
    # Pass the literal path through the child environment, never through cmd.exe.
    $start.EnvironmentVariables['TC_SELF'] = $path
    return $start
}

function Show-TweakChecker {
    Write-Host '  TWEAK CHECK проверяет изменения Windows и создаёт отдельный отчёт на рабочем столе.' -ForegroundColor Cyan
    Write-Host '  Настройки не применяются. Оценки чекера не являются замером FPS или задержки.'
    $child = $null
    try {
        $child = [Diagnostics.Process]::Start((Get-TweakCheckerStartInfo))
        $child.WaitForExit()
        if ($child.ExitCode -ne 0) { throw ('Чекер завершился с кодом ' + $child.ExitCode) }
    } catch {
        Write-Host ('  Не удалось выполнить TWEAK CHECK: ' + $_.Exception.Message) -ForegroundColor Yellow
        Wait-Key
    } finally { if ($child) { $child.Dispose(); Set-ConsoleLook } }
}

function Set-AfterReportTask([bool]$Enabled) {
    if ($Enabled) {
        $check = Join-Path $P3Root ($CheckName + '.bat')
        if (-not (Test-Path -LiteralPath $check -PathType Leaf)) { throw 'Скрипт самопроверки не найден. Сначала обнови служебные скрипты пунктом 9.' }
        if (-not ([IO.File]::ReadAllText($check, [Text.Encoding]::UTF8).Contains('# BOOST_REPORT_ONCE_V1'))) { throw 'Сначала обнови служебные скрипты пунктом 9: нужен одноразовый отчёт без автоматического исправления.' }
        Register-P3Task $TaskAfter $env:ComSpec ('/c ""' + $check + '" after"') $true 5 ($BR.Pack + ': один отчёт через 5 минут после следующего входа; без исправления настроек')
        $task = @(Get-AfterReportTask)
        if ($task.Count -ne 1 -or [string]$task[0].State -eq 'Disabled') { throw 'Задача автоотчёта не включилась' }
    } else {
        Remove-AfterReportTask
    }
}
function Set-AfterReportPreference([bool]$Enabled) {
    Enter-BoostLock
    try {
        $st = Read-BoostState
        if (-not $st -or $st.RolledBack) { throw 'Активная установка BOOST не найдена' }
        $previous = @((Get-AfterReportTask) | Where-Object { [string]$_.State -ne 'Disabled' }).Count -gt 0
        try {
            Set-AfterReportTask $Enabled
            Set-StateProp $st 'AfterReportEnabled' $Enabled
            Save-StateObj $st
        } catch {
            $failure = $_
            try { Set-AfterReportTask $previous }
            catch { throw ('Настройка отчёта не завершена; возврат прежней задачи тоже не удался: ' + $_.Exception.Message) }
            throw $failure
        }
    } finally { Exit-BoostLock }
}
function Show-AfterReportOptions {
    $choice = Ask-Opt 'Нужен повторный лог после перезагрузки?' 'Если включено: один отчёт через 5 минут после следующего входа, затем задача удаляется. Можно заново разрешить один отчёт. Настройки сам не исправляет. Ручная самопроверка доступна всегда.' @('Разрешить один отчёт после следующего входа', 'Выключить автоматический отчёт', 'Назад') 3
    if ($choice -eq 3) { return }
    Set-AfterReportPreference ($choice -eq 1)
    Write-Host ('  Автоматический отчёт: ' + @{ $true='включён'; $false='выключен' }[$choice -eq 1]) -ForegroundColor Green
    Wait-Key
}

function Get-BoostPackage([string]$ZipPath) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($ZipPath)
    try {
        $files = @{}; $total = 0L; $prefix = $null
        foreach ($entry in $zip.Entries) {
            $name = $entry.FullName.Replace('\','/')
            if ($name -match '^/|:|(^|/)\.\.?(/|$)' -or $name -match '//') { throw 'Недопустимый путь в архиве' }
            $bits = $name.Split('/')
            if ($bits.Count -lt 2) { throw 'Нужна одна корневая папка комплекта' }
            if (-not $prefix) { $prefix = $bits[0] + '/' }
            if (-not $name.StartsWith($prefix, [StringComparison]::Ordinal)) { throw 'В архиве несколько корневых папок' }
            if ($name.EndsWith('/')) { continue }
            $relative = $name.Substring($prefix.Length)
            if ($relative -match '[<>"|?*]' -or @($relative.Split('/') | Where-Object { $_ -match '[. ]$|^(CON|PRN|AUX|NUL|COM[0-9]|LPT[0-9])(\.|$)' }).Count) { throw 'Недопустимое имя файла Windows' }
            if (($entry.ExternalAttributes -shr 16 -band 61440) -eq 40960) { throw 'Ссылки в архиве не поддерживаются' }
            if ($files.ContainsKey($relative)) { throw 'Повторяющийся путь в архиве' }
            $total += $entry.Length
            if ($entry.Length -gt 16MB -or $total -gt 64MB -or $files.Count -ge 500) { throw 'Архив превышает допустимый размер' }
            $files[$relative] = $entry
        }
        if (-not $files.ContainsKey('BOOST-PACKAGE.json') -or -not $files.ContainsKey('SHA256SUMS.txt') -or -not $files.ContainsKey('PLAYSIN BOOST 3.0.bat')) { throw 'Это не обновляемый комплект BOOST: отсутствует манифест' }
        $reader = New-Object IO.StreamReader($files['BOOST-PACKAGE.json'].Open(), [Text.Encoding]::UTF8)
        try { $meta = ConvertFrom-Json ($reader.ReadToEnd()) -ErrorAction Stop } finally { $reader.Dispose() }
        if ($meta.Schema -ne 1 -or $meta.Product -cne 'PLAYSIN BOOST' -or [string]$meta.Version -notmatch '^\d+\.\d+\.\d+$') { throw 'Неверный продукт или версия обновления' }
        $hashes = @{}
        $reader = New-Object IO.StreamReader($files['SHA256SUMS.txt'].Open(), [Text.Encoding]::UTF8)
        try { $lines = $reader.ReadToEnd() -split '\r?\n' } finally { $reader.Dispose() }
        foreach ($line in $lines) {
            if (-not $line) { continue }
            if ($line -notmatch '^([a-fA-F0-9]{64})  (.+)$') { throw 'Повреждён список контрольных сумм' }
            if ($hashes.ContainsKey($Matches[2])) { throw 'Повтор контрольной суммы' }
            $hashes[$Matches[2]] = $Matches[1]
        }
        if ($hashes.Count -ne $files.Count - 1) { throw 'Состав архива не совпадает со списком сумм' }
        foreach ($name in $files.Keys) {
            if ($name -eq 'SHA256SUMS.txt') { continue }
            if (-not $hashes.ContainsKey($name)) { throw ('Нет контрольной суммы: ' + $name) }
            $stream = $files[$name].Open(); $sha = [Security.Cryptography.SHA256]::Create()
            try { $hash = ([BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-','') } finally { $stream.Dispose(); $sha.Dispose() }
            if ($hash -ine $hashes[$name]) { throw ('Повреждён файл: ' + $name) }
        }
        $reader = New-Object IO.StreamReader($files['PLAYSIN BOOST 3.0.bat'].Open(), [Text.Encoding]::UTF8)
        try { $bat = $reader.ReadToEnd() } finally { $reader.Dispose() }
        if ($bat -notmatch '(?m)^\$P3Version\s*=\s*''(\d+\.\d+\.\d+)''\s*\r?$' -or $Matches[1] -cne [string]$meta.Version) { throw 'Версия BAT не совпадает с манифестом' }
        $tokens = $null; $errors = $null
        [void][Management.Automation.Language.Parser]::ParseInput($bat, [ref]$tokens, [ref]$errors)
        if ($errors.Count) { throw 'Обновление содержит синтаксические ошибки PowerShell' }
        return [pscustomobject]@{ Version=[string]$meta.Version; Prefix=$prefix; Hashes=$hashes }
    } finally { $zip.Dispose() }
}
function Install-BoostPackage([string]$ZipPath, [string]$Parent, [string]$CurrentVersion) {
    $meta = Get-BoostPackage $ZipPath
    if ([version]$meta.Version -le [version]$CurrentVersion) { throw 'В архиве такая же или более старая версия' }
    $parentPath = [IO.Path]::GetFullPath($Parent)
    $lock = $null; $stage = $null
    try {
        $lock = [IO.File]::Open((Join-Path $parentPath '.boost-update.lock'), [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
        $stage = Join-Path $parentPath ('.boost-stage-' + [guid]::NewGuid().ToString('N'))
        [void][IO.Directory]::CreateDirectory($stage)
        $zip = [IO.Compression.ZipFile]::OpenRead($ZipPath)
        try {
            $seen = @{}; $written = 0L
            foreach ($entry in $zip.Entries) {
                $name = $entry.FullName.Replace('\','/')
                if ($name.EndsWith('/')) { continue }
                if (-not $name.StartsWith($meta.Prefix, [StringComparison]::Ordinal)) { throw 'Архив изменился после проверки' }
                $relative = $name.Substring($meta.Prefix.Length)
                if ($seen.ContainsKey($relative) -or ($relative -ne 'SHA256SUMS.txt' -and -not $meta.Hashes.ContainsKey($relative))) { throw 'Архив изменился после проверки' }
                $seen[$relative] = $true
                $dest = [IO.Path]::GetFullPath((Join-Path $stage $relative))
                if (-not $dest.StartsWith($stage + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) { throw 'Выход за папку обновления запрещён' }
                [void][IO.Directory]::CreateDirectory((Split-Path -Parent $dest))
                $inputStream = $entry.Open(); $outputStream = [IO.File]::Create($dest)
                try {
                    $buffer = New-Object byte[] 65536; $fileBytes = 0L
                    while (($readBytes = $inputStream.Read($buffer, 0, $buffer.Length)) -gt 0) {
                        $written += $readBytes; $fileBytes += $readBytes
                        if ($written -gt 64MB -or $fileBytes -gt 16MB) { throw 'Превышен размер извлечённого обновления' }
                        $outputStream.Write($buffer, 0, $readBytes)
                    }
                } finally { $inputStream.Dispose(); $outputStream.Dispose() }
            }
        } finally { $zip.Dispose() }
        if ($seen.Count -ne $meta.Hashes.Count + 1) { throw 'Архив изменился после проверки' }
        foreach ($name in $meta.Hashes.Keys) {
            if ((Get-FileHash -LiteralPath (Join-Path $stage $name) -Algorithm SHA256).Hash -ine $meta.Hashes[$name]) { throw ('Проверка извлечённого файла не пройдена: ' + $name) }
        }
        $target = Join-Path $parentPath ('PLAYSIN BOOST ' + $meta.Version)
        if (Test-Path -LiteralPath $target) { throw ('Эта версия уже есть: ' + $target + '. Существующая папка не перезаписана.') }
        [IO.Directory]::Move($stage, $target); $stage = $null
        return (Join-Path $target 'PLAYSIN BOOST 3.0.bat')
    } finally {
        if ($stage -and (Test-Path -LiteralPath $stage)) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
        if ($lock) { $lock.Dispose() }
    }
}
function Receive-BoostUpdateFile([string]$Url, [string]$Destination, [long]$Limit) {
    $current = [uri]$Url
    $tls = [Net.ServicePointManager]::SecurityProtocol
    try {
        [Net.ServicePointManager]::SecurityProtocol = $tls -bor [Net.SecurityProtocolType]::Tls12
        for ($redirect=0; $redirect -le 5; $redirect++) {
            if ($current.Scheme -ne 'https' -or $current.UserInfo) { throw 'Обновления загружаются только по HTTPS без встроенных паролей' }
            $request = [Net.WebRequest]::Create($current)
            $request.AllowAutoRedirect=$false; $request.Timeout=15000; $request.ReadWriteTimeout=15000
            $response = $request.GetResponse()
            try {
                if ([int]$response.StatusCode -ge 300 -and [int]$response.StatusCode -lt 400) { $current=New-Object Uri($current, $response.Headers['Location']); continue }
                if ($response.ContentLength -gt $Limit) { throw 'Файл обновления слишком большой' }
                $stream=$response.GetResponseStream(); $dest=[IO.File]::Create($Destination)
                try {
                    $buffer=New-Object byte[] 65536; $total=0L
                    while (($count=$stream.Read($buffer,0,$buffer.Length)) -gt 0) { $total+=$count; if ($total -gt $Limit) { throw 'Файл обновления слишком большой' }; $dest.Write($buffer,0,$count) }
                } finally { $stream.Dispose(); $dest.Dispose() }
                return
            } finally { $response.Dispose() }
        }
        throw 'Слишком много перенаправлений источника обновления'
    } finally { [Net.ServicePointManager]::SecurityProtocol=$tls }
}
function Get-BoostUpdateSource {
    # An existing per-installation override remains supported; the bundled source travels with updates.
    foreach ($folder in @((Split-Path -Parent $PackDir), $PackDir)) {
        # A standalone EXE or an extracted bundle can sit at a drive root.
        if ([string]::IsNullOrWhiteSpace($folder)) {continue}
        $file = Join-Path $folder 'PLAYSIN-BOOST-update-source.json'
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { continue }
        $url = [string](Read-Json $file).ManifestUrl
        $uri = $null
        if (-not [uri]::TryCreate($url, [UriKind]::Absolute, [ref]$uri) -or $uri.Scheme -ne 'https' -or $uri.UserInfo) { throw 'В источнике обновлений нужен HTTPS-адрес без встроенного пароля.' }
        # Migrate only the former official channel; retain arbitrary custom sources.
        if ([string]::Equals($url, 'https://raw.githubusercontent.com/playsin333/pc-optimizer/main/boost-release.json', [StringComparison]::OrdinalIgnoreCase)) {
            return 'https://raw.githubusercontent.com/playsin333/playsin-boost/main/boost-release.json'
        }
        return $url
    }
    return $null
}
function Get-OnlineBoostRelease([string]$SourceUrl, [string]$Directory) {
    $manifestPath=Join-Path $Directory 'release.json'
    Receive-BoostUpdateFile $SourceUrl $manifestPath 64KB
    $meta=Read-Json $manifestPath
    if ($meta.Schema -ne 1 -or $meta.Product -cne 'PLAYSIN BOOST' -or [string]$meta.Version -notmatch '^\d+\.\d+\.\d+$' -or [string]$meta.Sha256 -notmatch '^[a-fA-F0-9]{64}$') { throw 'Неверное описание онлайн-обновления' }
    $archiveUri = $null
    if (-not [uri]::TryCreate([string]$meta.ArchiveUrl, [UriKind]::Absolute, [ref]$archiveUri) -or $archiveUri.Scheme -ne 'https' -or $archiveUri.UserInfo) { throw 'Архив обновления должен загружаться по HTTPS без встроенного пароля.' }
    if ([version]$meta.Version -le [version]$P3Version) { return $null }
    return $meta
}
function Save-OnlineBoostRelease($Release, [string]$Directory) {
    $zipPath=Join-Path $Directory 'update.zip'
    Receive-BoostUpdateFile ([string]$Release.ArchiveUrl) $zipPath 32MB
    if ((Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash -ine $Release.Sha256) { throw 'Архив не совпадает с опубликованной контрольной суммой' }
    $package=Get-BoostPackage $zipPath
    if ($package.Version -cne [string]$Release.Version) { throw 'Сервер и архив указывают разные версии' }
    return $zipPath
}
function Get-OnlineBoostUpdate([string]$SourceUrl, [string]$Directory) {
    $release = Get-OnlineBoostRelease $SourceUrl $Directory
    if (-not $release) { return $null }
    return (Save-OnlineBoostRelease $release $Directory)
}
function Select-BoostUpdateArchive {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog=New-Object Windows.Forms.OpenFileDialog
    try {
        $dialog.Filter='BOOST ZIP (*.zip)|*.zip'
        if ($dialog.ShowDialog() -ne 'OK') { return $null }
        return $dialog.FileName
    } finally { $dialog.Dispose() }
}
function Show-PackUpdater([switch]$LocalOnly) {
    if (-not (Test-Unpacked)) { Write-Host '  Сначала распакуй весь комплект в постоянную папку, затем запускай обновление.'; Wait-Key; return $false }
    $parent=Split-Path -Parent $PackDir
    $updateLock=$false
    $temp=Join-Path ([IO.Path]::GetTempPath()) ('boost-update-'+[guid]::NewGuid().ToString('N'))
    [void][IO.Directory]::CreateDirectory($temp)
    try {
        if ((Test-Path -LiteralPath $GameFile -ErrorAction Stop) -or (Test-Path -LiteralPath ($GameFile+'.pending') -ErrorAction Stop) -or
            (Test-Path -LiteralPath ($GameFile+'.snapshot') -ErrorAction Stop)) { throw 'Выключи или восстанови игровой режим перед обновлением.' }
        $source=if ($LocalOnly) { $null } else { Get-BoostUpdateSource }
        $release=$null; $zipPath=$null
        if ($source) {
            Write-Host '  Проверяю обновления...' -ForegroundColor Cyan
            $checked=$false
            try { $release=Get-OnlineBoostRelease $source $temp; $checked=$true }
            catch { Write-Host ('  Не удалось проверить обновления: '+$_.Exception.Message) -ForegroundColor Yellow }
            if ($checked) {
                if (-not $release) { Write-Host '  У тебя актуальная версия.' -ForegroundColor Green; Wait-Key; return $false }
                Write-Host ('  Текущая версия: '+$P3Version+' → новая: '+$release.Version)
                if (-not (Ask 'Скачать и установить обновление?' 'Установленный игровой модуль обновится вместе с Boost. Старая папка и настройки Windows сохранятся.' 'Обновить' 'Отмена' 2)) { return $false }
                Write-Host '  Скачиваю и проверяю комплект...' -ForegroundColor Cyan
                $zipPath=Save-OnlineBoostRelease $release $temp
            }
        } elseif (-not $LocalOnly) { Write-Host '  Интернет-источник ещё не подключён.' -ForegroundColor Yellow }
        if (-not $zipPath) {
            if (-not $LocalOnly -and -not (Ask 'Установить уже скачанный ZIP?' 'Можно вернуться в меню и проверить интернет-обновление позже.' 'Выбрать ZIP' 'Назад' 2)) { return $false }
            $selected=Select-BoostUpdateArchive
            if (-not $selected) { return $false }
            if ((Get-Item -LiteralPath $selected -ErrorAction Stop).Length -gt 32MB) { throw 'Архив превышает допустимый размер 32 МБ' }
            $zipPath=Join-Path $temp 'update.zip'; Copy-Item -LiteralPath $selected -Destination $zipPath -ErrorAction Stop
            $meta=Get-BoostPackage $zipPath
            Write-Host ('  Текущая версия: '+$P3Version+' → новая: '+$meta.Version)
            if ([version]$meta.Version -le [version]$P3Version) { Write-Host '  В архиве нет более новой версии.'; Wait-Key; return $false }
            if (-not (Ask 'Установить обновление?' 'Установленный игровой модуль обновится вместе с Boost. Старая папка и настройки Windows сохранятся.' 'Установить' 'Отмена' 2)) { return $false }
        }
        if (-not $script:BoostLock -and (Test-Path -LiteralPath $P3Root -PathType Container -ErrorAction Stop)) {
            Enter-BoostLock
            $updateLock=$true
        }
        if ((Test-Path -LiteralPath $GameFile -ErrorAction Stop) -or (Test-Path -LiteralPath ($GameFile+'.pending') -ErrorAction Stop) -or
            (Test-Path -LiteralPath ($GameFile+'.snapshot') -ErrorAction Stop)) { throw 'Во время выбора обновления включился игровой режим. Дождись его завершения.' }
        $newBat=Install-BoostPackage $zipPath $parent $P3Version
        $newApp=Join-Path (Split-Path -Parent $newBat) 'playsin boost.exe'
        $launch=if (Test-Path -LiteralPath $newApp -PathType Leaf) {$newApp} else {$newBat}
        try { New-Shortcut (Join-Path $Desktop 'PLAYSIN BOOST.lnk') $launch '' (Split-Path -Parent $newBat) '' 'PLAYSIN BOOST — актуальная установленная версия' }
        catch { Write-Host ('  Ярлык не создан. Новая версия: '+$newBat) -ForegroundColor Yellow }
        $args=@()
        if (Test-Path -LiteralPath $StateFile) {
            try { $st=Read-Json $StateFile; if ($st -and -not $st.RolledBack) { $args=@('9') } }
            catch { Write-Host '  Новая версия установлена, но бэкап состояния не прочитан. Служебные скрипты автоматически не обновляются.' -ForegroundColor Yellow }
        }
        $start=@{FilePath=$newBat;ErrorAction='Stop'}; if ($args.Count) { $start.ArgumentList=$args }
        if ($updateLock) {Exit-BoostLock;$updateLock=$false}
        if ($args.Count) {
            $child=Start-Process @start -Wait -PassThru
            if ($child.ExitCode -ne 0) {Write-Host '  Для завершения обновления игрового модуля открой новую версию приложения.' -ForegroundColor Yellow}
        }
        if (Test-Path -LiteralPath $newApp -PathType Leaf) {
            Write-Host '  Для перехода на новое приложение выключи игровой режим и выйди из старой версии через трей.'
            Write-Host ('  Запусти из новой папки: '+$newApp) -ForegroundColor Cyan
        }
        Write-Host ('  Установлена новая версия: '+$launch+'; предыдущая сохранена: '+$PackDir)
        return $true
    } catch {
        Write-Host ('  Обновление не завершено: '+$_.Exception.Message) -ForegroundColor Yellow
        Write-Host '  Текущий комплект и бэкап настроек сохранены.'
        Wait-Key
        return $false
    } finally {
        if ($updateLock) {Exit-BoostLock}
        Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Main {
    if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT -or -not [Environment]::Is64BitOperatingSystem) {
        Write-Host '  Нужна Windows 10/11 x64.'; return 1
    }
    # Versions through 3.4.0 start the newly unpacked BAT with argument 9.
    # This is an update hand-off, not an interactive trip to the service menu.
    if ($env:P3_ARG -eq '9') {
        if (-not (Test-Admin)) {Request-Admin;return 0}
        try {
            [void](Sync-BoostGameModule)
            return 0
        } catch {
            Write-Host ('  Открой новую версию Boost, чтобы завершить обновление. '+$_.Exception.Message) -ForegroundColor Yellow
            return 1
        }
    }
    Set-ConsoleLook
    $choice = 0
    if ($env:P3_ARG -eq 'tools') { $choice=9 }
    $directRepair=$env:P3_ARG -eq '18'
    if ($env:P3_ARG -match '^(1|2|4|5|6|7|9|10|12|13|14|15|16|17|18)$') { $choice = [int]$env:P3_ARG }
    while ($true) {
        if ($choice -eq 0) {
            Show-Banner
            $choice = Ask-Opt 'Что сделать?' 'Проверка ПК не меняет настройки. Автонастройка предлагает набор, который можно поправить.' @('Настроить автоматически', 'Настроить вручную', 'Проверить ПК', 'История и откат', 'Игровой режим', 'Самопроверка', 'Ссылки автора', 'Выход', 'Обновить служебные скрипты из этой версии', 'Параметры игрового режима', 'Программы и гайды', 'Отчёт после перезагрузки — вкл/выкл', 'Обновить сам пак', 'TWEAK CHECK — проверить изменения Windows', 'Настроить одну игру', 'Установить только игровой модуль', 'Обновить из локального ZIP', 'Починить только игровой модуль') 8
        }
        $env:P3_ARG = [string]$choice
        if (@(1, 2, 4, 5, 6, 9, 10, 12, 13, 16, 17) -contains $choice) {
            if ($choice -eq 9) { $env:P3_ARG='tools' }
            if (-not (Test-Admin)) { Request-Admin; return 0 }
            if (-not (Test-SameUser)) { return (Stop-Nothing 'Запусти BOOST из своей учётной записи Windows.') }
        }
        if ($choice -in @(1,2,4,9,16) -and (Test-Path -LiteralPath $StateFile)) {
            $pending = $null
            try { $pending = (Read-Json $StateFile).PendingRestorePoint } catch {}
            if ($pending) {
                Enter-BoostLock
                try {
                    $resume = Read-BoostState
                    if ($resume.PendingRestorePoint) {
                        Resume-BoostRestorePoint $resume
                        Write-Host '  Завершена прерванная операция с точкой восстановления.' -ForegroundColor Yellow
                    }
                } catch {
                    if ($choice -ne 4) { throw }
                    Write-Host ('  Не удалось завершить создание точки. ' + $_.Exception.Message) -ForegroundColor Yellow
                } finally { Exit-BoostLock }
            }
        }
        switch ($choice) {
            1 {
                $n = Ask-Opt 'Выбери автоматический набор' 'Наборы Windows могут упростить оформление и включить экономию памяти в браузерах при ограниченных ресурсах. В игровом наборе проверим частоту монитора и предложим выбрать EXE. «Максимум» объединяет Windows, облегчение фона и профили игр. Питание, драйверы и таймеры только по отдельному выбору.' @('Windows — меню, реклама и поиск', 'Облегчить фон — Windows, память, службы и автозагрузка', 'Игры и стриминг — профили игр', 'Максимум — Windows, фон и профили игр', 'Назад') 1
                if ($n -le 4) {
                    $preset = @('Keep', 'Light', 'Gaming', 'Max')[$n - 1]
                    $mode = 'Rec'; if ($preset -eq 'Max') { $mode = 'Max' }
                    try { return (Invoke-Setup $mode $preset) } finally { Exit-BoostLock }
                }
            }
            2 { try { return (Invoke-Setup 'Manual' 'Keep') } finally { Exit-BoostLock } }
            3 { Show-PcReport }
            4 { Show-BoostHistory }
            5 { Open-BoostTool 'game' }
            6 { Open-BoostTool 'check' }
            7 { Show-BoostLinks }
            8 { return 0 }
            9 { Update-InstalledTools }
            10 { Set-GameOptions }
            11 { Show-ProgramGuides }
            12 { Show-AfterReportOptions }
            13 { if (Show-PackUpdater) { return 0 } }
            14 { Show-TweakChecker }
            16 { Install-GameModule }
            17 { if (Show-PackUpdater -LocalOnly) { return 0 } }
            18 { $result=Show-GameRepair; if ($directRepair) {return $result} }
            15 { try { Show-SingleGame } catch { Write-Host ('  ' + $_.Exception.Message) -ForegroundColor Yellow; Wait-Key } }
        }
        $choice = 0
    }
}


if ($env:P3_NOMAIN -ne '1') {
    $code = 1
    try { $code = Main | Select-Object -Last 1 }
    catch {
        Write-Host ''
        try {
            $errorPath = [IO.Path]::Combine([IO.Path]::GetTempPath(), 'PLAYSIN-BOOST-error.txt')
            $details = $_.ToString() + [Environment]::NewLine + $_.InvocationInfo.PositionMessage + [Environment]::NewLine + $_.ScriptStackTrace
            [IO.File]::WriteAllText($errorPath, $details, [Text.Encoding]::UTF8)
            Write-Host ('  Подробности ошибки: ' + $errorPath) -ForegroundColor Yellow
        } catch {}
        Write-Host ('  Непредвиденная ошибка: ' + $_.Exception.Message) -ForegroundColor Red
        Write-Host ('  Настройка прервана. Сохрани лог; откат доступен ярлыком «' + $RollbackName + '» или в папке ' + $P3Root + '.') -ForegroundColor Yellow
        Write-LogFile ('[ОШИБ] Прервано: ' + $_.Exception.Message)
        Wait-Key
        $code = 1
    }
    [Environment]::Exit([int]$code)
}
