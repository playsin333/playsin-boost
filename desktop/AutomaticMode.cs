using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;

internal sealed class AutoGameProfile
{
    public string Path {get;set;}
    public bool Power {get;set;}
    public bool Downloads {get;set;}
    public bool Close {get;set;}
    public string[] ClosePrograms {get;set;}
    public bool Eco {get;set;}
}
// Only a fixed set of ordinary applications is eligible. EcoQoS skips
// dedicated gaming, voice, recording and system processes.
internal static class GamePrograms
{
    internal static readonly string[] Closable={"Telegram","WhatsApp","WhatsApp.Root","Viber","Skype","ms-teams","Teams","Zoom","Spotify","Яндекс Музыка","YandexMusic","OneDrive","YandexDisk2","GoogleDriveFS","Dropbox","qbittorrent","uTorrent","BitTorrent","wallpaper32","wallpaper64"};
    internal static readonly string[] Eco={"OneDrive","YandexDisk2","GoogleDriveFS","Dropbox","qbittorrent","uTorrent","BitTorrent","wallpaper32","wallpaper64","chrome","msedge","firefox","brave","opera","vivaldi","Yandex"};
    internal static string[] Validate(object input,bool eco)
    {
        var list=input as System.Collections.IList;
        string[] allowed=eco?Eco:Closable;
        if(list==null||list.Count>allowed.Length)throw new InvalidDataException("Проверь список программ игрового режима.");
        var names=new List<string>();
        foreach(var item in list)
        {
            var name=allowed.FirstOrDefault(p=>String.Equals(p,item as string,StringComparison.OrdinalIgnoreCase));
            if(name==null || names.Contains(name))throw new InvalidDataException("Недопустимая или повторяющаяся программа игрового режима.");
            names.Add(name);
        }
        return names.ToArray();
    }
}
internal sealed class GameProcessScan
{
    internal readonly Dictionary<int,string> paths=new Dictionary<int,string>();
    internal readonly HashSet<int> uncertain=new HashSet<int>();
}

// Detection never starts a game. The scheduled worker independently checks the
// full path and owns restoration, even if the desktop application disappears.
internal sealed class AutomaticMode
{
    private static readonly StringComparer Paths=StringComparer.OrdinalIgnoreCase;
    private readonly HashSet<string> attempted=new HashSet<string>(Paths);
    private string[] detected=new string[0];
    private string lastOwner, failure="", scanError="";
    private bool paused, configured;
    private Dictionary<int,string> previous=new Dictionary<int,string>();
    private HashSet<int> missed=new HashSet<int>();

    [DllImport("kernel32.dll",SetLastError=true)]
    private static extern IntPtr OpenProcess(uint access,bool inherit,int id);
    [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
    private static extern bool QueryFullProcessImageName(IntPtr process,uint flags,StringBuilder name,ref int length);
    [DllImport("kernel32.dll")]
    private static extern bool CloseHandle(IntPtr handle);

    internal static GameProcessScan RunningGames(AutoGameProfile[] profiles)
    {
        var names=new HashSet<string>(profiles.Select(p=>Path.GetFileNameWithoutExtension(p.Path)),Paths);
        var found=new GameProcessScan();
        if(names.Count==0)return found;
        int session;
        using(var current=Process.GetCurrentProcess())session=current.SessionId;
        foreach(var process in Process.GetProcesses())
        using(process)
        {
            int pid=process.Id;
            try
            {
                if(!names.Contains(process.ProcessName)||process.SessionId!=session)continue;
                // PROCESS_QUERY_LIMITED_INFORMATION works without reading process memory.
                var handle=OpenProcess(0x1000,false,pid);
                if(handle==IntPtr.Zero){found.uncertain.Add(pid);continue;}
                try
                {
                    int length=32768;
                    var name=new StringBuilder(length);
                    if(QueryFullProcessImageName(handle,0,name,ref length))found.paths[pid]=name.ToString();
                    else found.uncertain.Add(pid);
                }
                finally {CloseHandle(handle);}
            }
            catch(InvalidOperationException){found.uncertain.Add(pid);}
            catch(Win32Exception){found.uncertain.Add(pid);}
        }
        return found;
    }

    // Unknown paths may keep a pause alive but can never start a profile.
    // A replacement PID for the same path confirms a fast restart between ticks.
    internal AutoGameProfile ObserveScan(ModeState state,AutoGameProfile[] profiles,GameProcessScan scan)
    {
        var configuredPaths=new HashSet<string>(profiles.Select(p=>p.Path),Paths);
        var confirmed=scan.paths.Where(p=>configuredPaths.Contains(p.Value)).ToDictionary(p=>p.Key,p=>p.Value);
        var current=new Dictionary<int,string>(confirmed);
        var skipped=new HashSet<int>();
        bool survivor=false;
        foreach(var old in previous)
        {
            if(!configuredPaths.Contains(old.Value))continue;
            string path;
            if(scan.paths.TryGetValue(old.Key,out path))
            {
                if(Paths.Equals(path,old.Value))survivor=true;
                continue;
            }
            if(scan.uncertain.Contains(old.Key)||
               (!confirmed.Values.Contains(old.Value,Paths)&&!missed.Contains(old.Key)))
            {
                current[old.Key]=old.Value;
                if(!scan.uncertain.Contains(old.Key))skipped.Add(old.Key);
                survivor=true;
            }
        }
        foreach(var path in previous.Values.Distinct(Paths))
        {
            if(!confirmed.Values.Contains(path,Paths))continue;
            if(previous.Any(p=>Paths.Equals(p.Value,path)&&current.ContainsKey(p.Key)&&Paths.Equals(current[p.Key],path)))continue;
            attempted.Remove(path);
            if(Paths.Equals(lastOwner,path))lastOwner=null;
        }
        if(previous.Count>0&&!survivor)
        {
            paused=false;
            if(lastOwner=="")lastOwner=null;
        }
        previous=current;missed=skipped;
        var candidate=Observe(state,profiles,current.Values.ToArray(),new HashSet<string>(confirmed.Values,Paths));
        if(current.Count>confirmed.Count)scanError="Ждём подтверждения завершения игры. Предыдущая пауза сохраняется.";
        return candidate;
    }

    // Called on the UI thread after a scan. Library order breaks ties between
    // simultaneous launches. Never toggle off a worker to switch games.
    internal AutoGameProfile Observe(ModeState state,AutoGameProfile[] profiles,string[] running,HashSet<string> confirmed=null)
    {
        configured=profiles.Length>0;
        scanError="";
        var paths=new HashSet<string>(running,Paths);
        var games=profiles.Where(p=>paths.Contains(p.Path)).ToArray();
        detected=games.Select(p=>p.Path).Distinct(Paths).ToArray();
        attempted.IntersectWith(detected);
        if(attempted.Count==0)failure="";
        if(state.phase=="on")lastOwner=state.autoPath??"";
        else if(state.phase=="off"||state.phase=="recovery"||state.phase=="missing")
        {
            // A shortcut can also switch the mode off. Respect that manual
            // decision while the game is still running. A cached PID alone
            // cannot distinguish a manual stop from a normal exit yet.
            if(!String.IsNullOrEmpty(lastOwner)&&confirmed!=null&&
               detected.Contains(lastOwner,Paths)&&!confirmed.Contains(lastOwner))return null;
            if(lastOwner!=null&&(lastOwner==""||detected.Contains(lastOwner,Paths)))paused=true;
            lastOwner=null;
        }
        if(detected.Length==0)paused=false;
        if(paused||state.phase!="off"||!state.supportsAuto)return null;
        var next=games.FirstOrDefault(g=>!attempted.Contains(g.Path)&&(confirmed==null||confirmed.Contains(g.Path)));
        if(next!=null)attempted.Add(next.Path);
        return next;
    }

    internal void PauseUntilExit(){paused=true;}
    internal void Failed(string message){failure=message;}
    internal void ScanFailed(string message){scanError=message;}
    internal void Describe(ModeState state)
    {
        state.detected=detected;
        if(scanError.Length>0)state.autoDetail="Не удалось проверить запущенные игры. "+scanError;
        else if(state.phase=="recovery")state.autoDetail="Автозапуск приостановлен до восстановления режима.";
        else if(state.phase=="on"&&state.automatic)state.autoDetail="Автоматический режим для "+Path.GetFileName(state.autoPath)+".";
        else if(state.phase=="on")state.autoDetail="Активен ручной режим. Автопереключение приостановлено.";
        else if(!configured)state.autoDetail="Автоматическое включение можно настроить в профиле игры.";
        else if(!state.supportsAuto)state.autoDetail=state.options==null?"Сначала установи игровой модуль BOOST.":"Для автоматического режима обнови служебные скрипты в пункте 9 консольного меню BOOST.";
        else if(paused)state.autoDetail="Пауза до выхода из запущенных игр.";
        else if(failure.Length>0)state.autoDetail=failure+" Повторим после перезапуска игры.";
        else if(detected.Length==0)state.autoDetail="Ожидаем запуска игры с автопрофилем.";
        else state.autoDetail="Обнаружено игр с автопрофилем: "+detected.Length+".";
    }
}
