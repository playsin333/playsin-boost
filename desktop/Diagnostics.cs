using Microsoft.Win32;
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Collections;
using System.Globalization;
using System.Text.RegularExpressions;
using System.Linq;
using System.Threading;
using System.Runtime.InteropServices;
using System.Web.Script.Serialization;
using System.Windows.Forms;

internal sealed class Finding
{
    public string level {get;set;}
    public string title {get;set;}
    public string value {get;set;}
    public string advice {get;set;}
}

internal static class Diagnostics
{
    [StructLayout(LayoutKind.Sequential)]
    private struct MemoryStatus
    {
        public uint Size,Load;
        public ulong Total,Available,Page,PageAvailable,Virtual,VirtualAvailable,Extended;
    }
    [DllImport("kernel32.dll")] private static extern bool GlobalMemoryStatusEx(ref MemoryStatus data);

    // DEVMODEW fields needed for current and supported display modes.
    [StructLayout(LayoutKind.Explicit,Size=220)]
    private struct DisplayMode
    {
        [FieldOffset(68)] public ushort Size;
        [FieldOffset(172)] public uint Width;
        [FieldOffset(176)] public uint Height;
        [FieldOffset(184)] public uint Hz;
    }
    [DllImport("user32.dll",CharSet=CharSet.Unicode)]
    private static extern bool EnumDisplaySettings(string name,int index,ref DisplayMode mode);

    internal static Finding Result(string level,string value,string advice)
    {
        return new Finding{level=level,value=value,advice=advice};
    }
    internal static Finding Disk(long available,long total)
    {
        if(total<=0||available<0)throw new IOException();
        var low=available<Math.Min(total*.10,20L*1024*1024*1024);
        return Result(low?"warn":"ok",Math.Round(available/1073741824d,1)+" ГБ свободно",
            low?"Проверь «Система → Память» и освободи место для обновлений и временных файлов.":"На системном диске есть запас места.");
    }
    internal static Finding Refresh(uint current,uint maximum)
    {
        if(current<2||maximum<current)throw new InvalidDataException();
        var low=maximum-current>=5;
        return Result(low?"warn":"ok",current+" Гц из "+maximum,
            low?"При этом разрешении доступна более высокая частота. Проверь «Дисплей → Расширенный дисплей» и ограничения подключения.":"Основной монитор использует доступную частоту с учётом округления.");
    }
    private static Finding Display()
    {
        var mode=new DisplayMode{Size=220};
        string screen=Screen.PrimaryScreen.DeviceName;
        if(!EnumDisplaySettings(screen,-1,ref mode))throw new IOException();
        uint highest=mode.Hz;
        var test=new DisplayMode{Size=220};
        for(int i=0;i<2000&&EnumDisplaySettings(screen,i,ref test);i++)
            if(test.Width==mode.Width&&test.Height==mode.Height)highest=Math.Max(highest,test.Hz);
        return Refresh(mode.Hz,highest);
    }
    internal static bool Running(string name)
    {
        var list=Process.GetProcessesByName(name);
        foreach(var p in list)p.Dispose();
        return list.Length>0;
    }
    [DllImport("kernel32.dll")]
    private static extern bool GetSystemTimes(out ulong idle,out ulong kernel,out ulong user);

    internal static Finding ProcessorSample(ulong idle,ulong kernel,ulong user)
    {
        // Windows includes idle time in the kernel counter.
        ulong total=checked(kernel+user);
        if(total==0||idle>total)throw new InvalidDataException();
        int load=(int)Math.Round(100d*(total-idle)/total);
        return Result(load>=90?"warn":"ok",load+"% занято",load>=90?
            "Высокая нагрузка в момент проверки. Повтори замер в простое и отсортируй процессы по ЦП в диспетчере задач.":"Средняя загрузка за полсекунды по счётчикам Windows.");
    }
    private static Finding Processor()
    {
        ulong i0,k0,u0,i1,k1,u1;
        if(!GetSystemTimes(out i0,out k0,out u0))throw new IOException();
        Thread.Sleep(500);
        if(!GetSystemTimes(out i1,out k1,out u1))throw new IOException();
        return ProcessorSample(checked(i1-i0),checked(k1-k0),checked(u1-u0));
    }
    private static Finding Restart()
    {
        foreach(var key in new[]{@"SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending",
                                 @"SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired"})
            using(var value=Registry.LocalMachine.OpenSubKey(key))
                if(value!=null)return Result("warn","Ожидается перезапуск","Заверши работу с файлами и перезагрузи ПК перед новой настройкой.");
        return Result("ok","Нет запросов","В двух проверенных разделах Центра обновления и обслуживания перезагрузка не запрошена.");
    }
    private static bool ValidDate(object stamp)
    {
        DateTime date;
        return stamp is DateTime || DateTime.TryParse(stamp as string,CultureInfo.InvariantCulture,DateTimeStyles.RoundtripKind,out date);
    }
    private static bool ValidState(Dictionary<string,object> data)
    {
        if(!Object.Equals(data["Product"],"BOOST")||!(data["RolledBack"] is bool)
            ||!Regex.IsMatch(data["Version"] as string??"", @"^3\.[01](?:\.\d+)?$")
            ||!ValidDate(data["Created"]))return false;
        var runs=data["Runs"] as IList;
        if(runs==null||runs.Count==0||!runs.Cast<object>().All(ValidDate))return false;
        object raw;
        if(data.TryGetValue("PendingDefExcl",out raw)&&raw!=null&&!Regex.IsMatch(raw as string??"", @"^[A-Za-z]:\\.+"))return false;
        foreach(var key in new[]{"Tasks","DefExcl","PowerDevs","OwnedSchemes","RemovedPkgs","NvSet"})
            if(data.TryGetValue(key,out raw)&&raw!=null&&!(raw is IList))return false;
        return true;
    }
    private static bool ValidRegistry(Dictionary<string,object> reg)
    {
        var items=reg["Items"] as IList;
        if(items==null)return false;
        foreach(var raw in items)
        {
            var entry=raw as IDictionary<string,object>;
            if(entry==null||String.IsNullOrEmpty(entry["Path"] as string)||entry["Name"]==null||
                entry["Existed"]==null||String.IsNullOrEmpty(Convert.ToString(entry["NewKind"])))return false;
        }
        return true;
    }
    internal static Finding Backup(string root)
    {
        string state=Path.Combine(root,"state.json"), registry=Path.Combine(root,"registry.json");
        if(!File.Exists(state)&&!File.Exists(registry)&&!File.Exists(state+".bak")&&!File.Exists(registry+".bak"))
            return Result("info","Нет установки","Резервная копия появится после установки модуля или настройки Windows.");
        try
        {
            var json=new JavaScriptSerializer{MaxJsonLength=8388608};
            if(new FileInfo(state).Length>8388608 || new FileInfo(registry).Length>8388608)throw new InvalidDataException();
            var data=json.Deserialize<Dictionary<string,object>>(File.ReadAllText(state));
            var reg=json.Deserialize<Dictionary<string,object>>(File.ReadAllText(registry));
            if(!ValidState(data)||!ValidRegistry(reg))
                throw new InvalidDataException();
            if((bool)data["RolledBack"])return Result("info","Откат выполнен","Активных настроек из последнего запуска нет.");
            if(data.ContainsKey("RunStatus")&&new[]{"Applying","Prepared","Failed"}.Contains(Convert.ToString(data["RunStatus"])))
                return Result("warn","Запуск не завершён","Если настройка уже закрыта, проверь последний блок в журнале и доступность отката.");
            return Result("ok","Файлы читаются","Проверена базовая структура состояния и копии реестра. Драйверы и сами значения не проверялись.");
        }
        catch(UnauthorizedAccessException){throw;}
        catch(Exception){return Result("warn","Проверь копии","Не запускай настройку повторно. Сохрани папку PLAYSIN333 и открой пункт 4 в BAT для проверки восстановления.");}
    }
    internal static List<Finding> Scan(string[] paths,string systemRoot)
    {
        var results=new List<Finding>();
        Action<string,Func<Finding>> check=(name,read)=>{
            Finding f;
            try {f=read();}catch(Exception){f=Result("unknown","Нет данных","Проверка недоступна. Повтори позже или проверь вручную.");}
            f.title=name;results.Add(f);
        };
        check("Оперативная память",()=>{
            var mem=new MemoryStatus{Size=(uint)Marshal.SizeOf(typeof(MemoryStatus))};
            if(!GlobalMemoryStatusEx(ref mem))throw new IOException();
            return Result(mem.Load>=90?"warn":"ok",mem.Load+"% занято · "+Math.Round(mem.Available/1073741824d,1)+" ГБ доступно",
                mem.Load>=90?"Закрой ненужные тяжёлые программы и повтори проверку. Сверь расход памяти в диспетчере задач.":"Память системы в момент проверки.");
        });
        check("Процессор",Processor);
        check("Системный диск",()=>{var d=new DriveInfo(Path.GetPathRoot(Environment.SystemDirectory));return Disk(d.AvailableFreeSpace,d.TotalSize);});
        check("Частота монитора",Display);
        check("Питание",()=>{
            var ac=SystemInformation.PowerStatus.PowerLineStatus;
            if(ac==PowerLineStatus.Unknown)throw new IOException();
            return ac==PowerLineStatus.Online?Result("ok","От сети","Игровая схема доступна при наличии настройки."):
                Result("info","От батареи","Подключи зарядное устройство для игровой схемы питания.");
        });
        check("Обновления Windows",Restart);
        check("Восстановление BOOST",()=>Backup(systemRoot));
        check("RTSS",()=>Running("RTSS")?Result("ok","Процесс запущен","Проверь личный лимит в профиле нужной игры."):
            Result("info","Не запущен","Для лимита через RTSS запусти RivaTuner Statistics Server. Другие ограничители работают отдельно."));
        check("Библиотека игр",()=>{
            var missing=paths.Where(p=>!File.Exists(p)).Select(p=>Path.GetFileName(p)).ToArray();
            if(missing.Length>0)return Result("warn","Не найдено · "+missing.Length,"Проверь путь или подключение диска для "+String.Join(", ",missing.Take(6))+".");
            return paths.Length==0?Result("info","Пока пусто","Добавь EXE в «Мои игры», чтобы настроить профиль."):
                Result("ok","Доступно · "+paths.Length,"Все файлы из библиотеки найдены.");
        });
        var duplicates=paths.GroupBy(p=>Path.GetFileName(p),StringComparer.OrdinalIgnoreCase).Where(g=>g.Count()>1).Select(g=>g.Key).ToArray();
        if(duplicates.Length>0)check("Совпадение имён EXE",()=>Result("info",String.Join(", ",duplicates.Take(6)),"Одноимённые файлы используют общий лимит RTSS. Выбор видеокарты индивидуален."));
        return results.OrderBy(f=>Array.IndexOf(new[]{"warn","unknown","info","ok"},f.level)).ToList();
    }
}
