using Microsoft.Win32;
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Threading;
using System.Runtime.InteropServices;
using System.Windows.Forms;

internal sealed class Finding
{
    public string level {get;set;}
    public string title {get;set;}
    public string value {get;set;}
    public string advice {get;set;}
}

internal static partial class Diagnostics
{
    [StructLayout(LayoutKind.Sequential)]
    private struct MemoryStatus
    {
        public uint Size,Load;
        public ulong Total,Available,Page,PageAvailable,Virtual,VirtualAvailable,Extended;
    }
    [DllImport("kernel32.dll")] private static extern bool GlobalMemoryStatusEx(ref MemoryStatus data);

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
    internal static Finding Display(IEnumerable<Graphics33.DisplayInfo> displays)
    {
        var primary=displays.Where(d=>d.primary).ToArray();
        if(primary.Length!=1||primary[0].hz<2||primary[0].maxHz<primary[0].hz)
            return Result("unknown","Нет сравнения","Не удалось определить максимум для основного экрана. Проверь частоты в разделе «Мой ПК».");
        var panel=primary[0];
        var finding=Refresh(panel.hz,panel.maxHz);
        if(!String.IsNullOrWhiteSpace(panel.name))finding.value=panel.name+" · "+finding.value;
        if(finding.level=="warn")finding.advice+=" Более высокая частота делает движение плавнее, но может быстрее расходовать батарею. FPS игры зависит и от её настроек.";
        return finding;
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
    internal static Finding ProcessorTrend(Func<Finding> read)
    {
        var first=read();
        if(first.level!="warn")return first;
        var second=read();
        var last=read();
        if(last.level=="unknown"||second.level=="unknown")return Result("unknown","Нет данных","Проверить длительность нагрузки не удалось. Повтори проверку.");
        if(second.level=="warn"&&last.level=="warn")return Result("warn",last.value,
            "Нагрузка держалась на уровне 90% и выше три замера подряд. Повтори проверку в простое и отсортируй процессы по ЦП в диспетчере задач.");
        return last.level=="warn"?Result("info",last.value,"Нагрузка менялась во время проверки. Повтори замер в простое."):
            Result("ok",last.value,"Нагрузка уже снизилась. Высокое значение при первом замере было кратковременным.");
    }
    private static Finding Processor(CancellationToken cancel)
    {
        ulong i0,k0,u0,i1,k1,u1;
        if(!GetSystemTimes(out i0,out k0,out u0))throw new IOException();
        if(cancel.WaitHandle.WaitOne(500))cancel.ThrowIfCancellationRequested();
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
    internal static Finding Backup(string root)
    {
        try
        {
            var data=BoostStateValidator.Read(root,true);
            if(data==null)return Result("info","Нет общего снимка","Общий снимок появится после установки модуля или настройки из консоли. У окна Windows и профилей игр свои копии.");
            if((bool)data["RolledBack"])return Result("info","Общий откат выполнен","Это относится только к консольному набору. Настройки из окна Windows и профили игр возвращаются отдельно.");
            if(data.ContainsKey("RunStatus")&&new[]{"Applying","Prepared","Failed"}.Contains(Convert.ToString(data["RunStatus"])))
                return Result("warn","Запуск не завершён","Если настройка уже закрыта, проверь последний блок в журнале и доступность отката.");
            return Result("ok","Файлы читаются","Проверены состояние и копия реестра. Данные нового формата сверены с общим снимком. Текущие значения Windows не проверялись.");
        }
        catch(UnauthorizedAccessException){throw;}
        catch(Exception){return Result("warn","Проверь копии","Не запускай настройку повторно. Сохрани папку PLAYSIN333 и открой пункт 4 в BAT для проверки восстановления.");}
    }
    internal static Finding WindowBackup(Func<TuneBackup[]> read)
    {
        try
        {
            var records=read();
            if(records.Length==0)return Result("info","Нет записей","В разделе Windows пока нечего возвращать. Копии GPU и FPS находятся в профилях игр.");
            int pending=records.Count(b=>b.pending);
            if(pending>0)return Result("warn","Не подтверждено · "+pending,"Если применение завершено, обнови список в разделе «Windows → Возврат» и проверь незавершённые изменения.");
            return Result("ok","Сохранено · "+records.Length,"Копии отдельных параметров читаются. Для сравнения с текущими значениями открой «Windows → Возврат».");
        }
        catch(Exception){return Result("warn","Проверь копии","Не меняй параметры повторно. Сохрани windows-v1.json и его копию .bak в папке %LOCALAPPDATA%\\playsin boost.");}
    }
    internal static Finding Library(string[] paths,string warning)
    {
        if(!String.IsNullOrEmpty(warning))return Result("warn","Не удалось прочитать",warning);
        var missing=paths.Where(p=>!File.Exists(p)).Select(p=>Path.GetFileName(p)).ToArray();
        if(missing.Length>0)return Result("warn","Не найдено · "+missing.Length,"Проверь путь или подключение диска для "+String.Join(", ",missing.Take(6))+".");
        return paths.Length==0?Result("info","Пока пусто","Добавь EXE в «Мои игры», чтобы настроить профиль."):
            Result("ok","Доступно · "+paths.Length,"Все файлы из библиотеки найдены.");
    }
    internal static List<Finding> Scan(string[] paths,string systemRoot,string libraryWarning,Func<TuneBackup[]> readBackups,Func<ModeState> readMode,CancellationToken cancel=default(CancellationToken))
    {
        var results=new List<Finding>();
        Action<string,Func<Finding>> check=(name,read)=>{
            cancel.ThrowIfCancellationRequested();
            Finding f;
            try {f=read();}catch(OperationCanceledException){throw;}catch(Exception){f=Result("unknown","Нет данных","Проверка недоступна. Повтори позже или проверь вручную.");}
            f.title=name;results.Add(f);
        };
        check("Оперативная память",()=>{
            var mem=new MemoryStatus{Size=(uint)Marshal.SizeOf(typeof(MemoryStatus))};
            if(!GlobalMemoryStatusEx(ref mem))throw new IOException();
            return Result(mem.Load>=90?"warn":"ok",mem.Load+"% занято · "+Math.Round(mem.Available/1073741824d,1)+" ГБ доступно",
                mem.Load>=90?"Закрой ненужные тяжёлые программы и повтори проверку. Сверь расход памяти в диспетчере задач.":"Память системы в момент проверки.");
        });
        check("Процессор",()=>ProcessorTrend(()=>Processor(cancel)));
        check("Системный диск",()=>{var d=new DriveInfo(Path.GetPathRoot(Environment.SystemDirectory));return Disk(d.AvailableFreeSpace,d.TotalSize);});
        check("Частота монитора",()=>Display(Graphics33.Displays()));
        check("Питание",()=>{
            var ac=SystemInformation.PowerStatus.PowerLineStatus;
            if(ac==PowerLineStatus.Unknown)throw new IOException();
            return ac==PowerLineStatus.Online?Result("ok","От сети","Игровая схема доступна при наличии настройки."):
                Result("info","От батареи","Подключи зарядное устройство для игровой схемы питания.");
        });
        check("Обновления Windows",Restart);
        check("Общий откат BAT",()=>Backup(systemRoot));
        check("Возврат настроек Windows",()=>WindowBackup(readBackups));
        check("Игровой модуль Boost",()=>ModuleReadiness.Check(readMode()));
        check("RTSS",()=>Running("RTSS")?Result("ok","Процесс запущен","Проверь личный лимит в профиле нужной игры."):
            Result("info","Не запущен","Для лимита через RTSS запусти RivaTuner Statistics Server. Другие ограничители работают отдельно."));
        check("Библиотека игр",()=>Library(paths,libraryWarning));
        var duplicates=paths.GroupBy(p=>Path.GetFileName(p),StringComparer.OrdinalIgnoreCase).Where(g=>g.Count()>1).Select(g=>g.Key).ToArray();
        if(duplicates.Length>0)check("Совпадение имён EXE",()=>Result("info",String.Join(", ",duplicates.Take(6)),"Одноимённые файлы используют общий лимит RTSS. Выбор видеокарты индивидуален."));
        return results.OrderBy(f=>Array.IndexOf(new[]{"warn","unknown","info","ok"},f.level)).ToList();
    }
}
