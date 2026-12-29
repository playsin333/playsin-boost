using System;
using System.Collections.Generic;
using System.ComponentModel;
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
    public bool KeepBrowsers {get;set;}
    internal AutoSkip Skip {get;set;}
}

// All times are UTC FILETIME values. An already running instance is older
// than the request, even if the tray has not observed that process yet.
internal sealed class AutoSkip
{
    public long after {get;set;}
    public string[] active {get;set;}
    internal bool Same(AutoSkip other)
    {
        return other!=null&&after==other.after&&(active??new string[0]).SequenceEqual(other.active??new string[0]);
    }
    internal AutoSkip Observe(string path,GameProcessScan scan)
    {
        var matches=scan.paths.Where(p=>String.Equals(p.Value,path,StringComparison.OrdinalIgnoreCase)).ToArray();
        if(matches.Length==0)return this;
        var ids=new List<string>();
        bool older=false,unknown=false;
        foreach(var p in matches)
        {
            long born;
            if(!scan.started.TryGetValue(p.Key,out born)||born<=0){unknown=true;continue;}
            if(born<=after)older=true;
            ids.Add(p.Key.ToString(System.Globalization.CultureInfo.InvariantCulture)+"/"+born.ToString(System.Globalization.CultureInfo.InvariantCulture));
        }
        bool continuing=active!=null&&ids.Any(id=>active.Contains(id));
        // A second instance may be visible while the first one's path is
        // briefly inaccessible. Do not mistake it for a new launch.
        bool uncertainOwner=active!=null&&!continuing&&scan.uncertain.Any(pid=>
            active.Any(id=>id!=null&&id.StartsWith(pid.ToString(System.Globalization.CultureInfo.InvariantCulture)+"/",StringComparison.Ordinal)));
        if(unknown||uncertainOwner)
        {
            // Never consume a request on a guessed identity, or activate a
            // potentially skipped game merely because one query failed.
            if(continuing||uncertainOwner||!older)scan.blocked.Add(path);
            return this;
        }
        if(continuing||(!older&&after>0))
        {
            scan.skipped.Add(path);
            scan.blocked.Add(path);
            // Overlapping instances belong to a single launch. Retain their
            // identities across brief gaps and a restart of the tray.
            if(continuing&&ids.All(id=>active.Contains(id)))return this;
            return new AutoSkip{after=continuing?after:0,active=ids.ToArray()};
        }
        if(active!=null)return after>0?new AutoSkip{after=after}:null;
        return this;
    }
}
// Only a fixed set of ordinary applications is eligible. EcoQoS skips
// dedicated gaming, voice, recording and system processes.
internal static class GamePrograms
{
    internal static readonly string[] Browsers={"chrome","msedge","firefox","brave","opera","vivaldi","Yandex"};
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
    internal readonly Dictionary<int,long> started=new Dictionary<int,long>();
    internal readonly HashSet<int> uncertain=new HashSet<int>();
    internal readonly HashSet<string> skipped=new HashSet<string>(StringComparer.OrdinalIgnoreCase);
    internal readonly HashSet<string> blocked=new HashSet<string>(StringComparer.OrdinalIgnoreCase);
}

// Detection never starts a game. The scheduled worker independently checks the
// full path and owns restoration, even if the desktop application disappears.
internal sealed class AutomaticMode
{
    private static readonly StringComparer Paths=StringComparer.OrdinalIgnoreCase;
    private readonly HashSet<string> attempted=new HashSet<string>(Paths);
    private string[] detected=new string[0];
    private string[] skipActive=new string[0];
    private string lastOwner, failure="", scanError="";
    private bool paused, configured;
    private Dictionary<int,string> previous=new Dictionary<int,string>();
    private Dictionary<int,long> previousStarts=new Dictionary<int,long>();
    private HashSet<int> missed=new HashSet<int>();

    [DllImport("kernel32.dll",SetLastError=true)]
    private static extern IntPtr OpenProcess(uint access,bool inherit,int id);
    [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
    private static extern bool QueryFullProcessImageName(IntPtr process,uint flags,StringBuilder name,ref int length);
    [DllImport("kernel32.dll")]
    private static extern bool CloseHandle(IntPtr handle);
    [DllImport("kernel32.dll",SetLastError=true)]
    private static extern bool GetProcessTimes(IntPtr process,out long created,out long exited,out long kernel,out long user);

    [StructLayout(LayoutKind.Sequential,CharSet=CharSet.Unicode)]
    private struct ProcessEntry
    {
        internal uint size,usage;
        internal int id;
        internal UIntPtr defaultHeap;
        internal uint module,threads,parent;
        internal int priority;
        internal uint flags;
        [MarshalAs(UnmanagedType.ByValTStr,SizeConst=260)] internal string file;
    }
    [DllImport("kernel32.dll",SetLastError=true)]
    private static extern IntPtr CreateToolhelp32Snapshot(uint flags,uint id);
    [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
    private static extern bool Process32First(IntPtr snapshot,IntPtr entry);
    [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
    private static extern bool Process32Next(IntPtr snapshot,IntPtr entry);
    [DllImport("kernel32.dll",SetLastError=true)]
    private static extern bool ProcessIdToSessionId(int pid,out int session);
    [DllImport("kernel32.dll")]
    private static extern int GetCurrentProcessId();

    // One lightweight process list per poll, independent of the number of
    // profiles. Do not query identities or allocate path buffers for other apps.
    internal sealed class ProcessFilter
    {
        private readonly HashSet<string> names;
        internal ProcessFilter(AutoGameProfile[] profiles)
        {
            names=new HashSet<string>(profiles.Select(p=>Path.GetFileName(p.Path)),Paths);
        }
        internal GameProcessScan Read()
        {
            var found=new GameProcessScan();
            if(names.Count==0)return found;
            int session;
            if(!ProcessIdToSessionId(GetCurrentProcessId(),out session))throw new Win32Exception();
            int size=Marshal.SizeOf(typeof(ProcessEntry));
            int file=(int)Marshal.OffsetOf(typeof(ProcessEntry),"file");
            int id=(int)Marshal.OffsetOf(typeof(ProcessEntry),"id");
            var snapshot=CreateToolhelp32Snapshot(2,0); // TH32CS_SNAPPROCESS
            if(snapshot==new IntPtr(-1))throw new Win32Exception();
            IntPtr entry=IntPtr.Zero;
            try
            {
                entry=Marshal.AllocHGlobal(size);
                Marshal.WriteInt32(entry,size);
                var name=IntPtr.Add(entry,file);
                if(!Process32First(snapshot,entry))throw new Win32Exception();
                do
                {
                    if(names.Contains(Marshal.PtrToStringUni(name)))ReadIdentity(found,Marshal.ReadInt32(entry,id),session);
                }
                while(Process32Next(snapshot,entry));
                int error=Marshal.GetLastWin32Error();
                if(error!=18)throw new Win32Exception(error); // ERROR_NO_MORE_FILES
                return found;
            }
            finally {Marshal.FreeHGlobal(entry);CloseHandle(snapshot);}
        }
        private static void ReadIdentity(GameProcessScan found,int pid,int session)
        {
            var handle=OpenProcess(0x1000,false,pid); // PROCESS_QUERY_LIMITED_INFORMATION
            if(handle==IntPtr.Zero){found.uncertain.Add(pid);return;}
            try
            {
                int other;
                if(!ProcessIdToSessionId(pid,out other)){found.uncertain.Add(pid);return;}
                if(other!=session)return;
                int length=512;
                var name=new StringBuilder(length);
                bool ok=QueryFullProcessImageName(handle,0,name,ref length);
                if(!ok&&Marshal.GetLastWin32Error()==122)
                {
                    length=32768;
                    name.EnsureCapacity(length);
                    ok=QueryFullProcessImageName(handle,0,name,ref length);
                }
                if(!ok){found.uncertain.Add(pid);return;}
                long created,exited,kernel,user;
                if(GetProcessTimes(handle,out created,out exited,out kernel,out user))
                {
                    if(exited!=0)return;
                    found.started[pid]=created;
                }
                found.paths[pid]=name.ToString();
            }
            finally {CloseHandle(handle);}
        }
    }

    // Unknown paths may keep a pause alive but can never start a profile.
    // A replacement PID for the same path confirms a fast restart between ticks.
    internal AutoGameProfile ObserveScan(ModeState state,AutoGameProfile[] profiles,GameProcessScan scan)
    {
        var configuredPaths=new HashSet<string>(profiles.Select(p=>p.Path),Paths);
        var confirmed=scan.paths.Where(p=>configuredPaths.Contains(p.Value)).ToDictionary(p=>p.Key,p=>p.Value);
        var current=new Dictionary<int,string>(confirmed);
        var starts=new Dictionary<int,long>(scan.started);
        var replaced=new HashSet<int>();
        var skipped=new HashSet<int>();
        bool survivor=false;
        foreach(var old in previous)
        {
            if(!configuredPaths.Contains(old.Value))continue;
            string path;
            if(scan.paths.TryGetValue(old.Key,out path))
            {
                long before,now;
                if(previousStarts.TryGetValue(old.Key,out before)&&starts.TryGetValue(old.Key,out now)&&before!=now)replaced.Add(old.Key);
                else if(Paths.Equals(path,old.Value))
                {
                    survivor=true;
                    if(previousStarts.TryGetValue(old.Key,out before)&&!starts.ContainsKey(old.Key))starts[old.Key]=before;
                }
                continue;
            }
            if(scan.uncertain.Contains(old.Key)||
               (!confirmed.Values.Contains(old.Value,Paths)&&!missed.Contains(old.Key)))
            {
                current[old.Key]=old.Value;
                long prior;
                if(previousStarts.TryGetValue(old.Key,out prior))starts[old.Key]=prior;
                if(!scan.uncertain.Contains(old.Key))skipped.Add(old.Key);
                survivor=true;
            }
        }
        foreach(var path in previous.Values.Distinct(Paths))
        {
            if(!confirmed.Values.Contains(path,Paths))continue;
            if(previous.Any(p=>!replaced.Contains(p.Key)&&Paths.Equals(p.Value,path)&&current.ContainsKey(p.Key)&&Paths.Equals(current[p.Key],path)))continue;
            attempted.Remove(path);
            if(Paths.Equals(lastOwner,path))lastOwner=null;
        }
        if(previous.Count>0&&!survivor)
        {
            paused=false;
            if(lastOwner=="")lastOwner=null;
        }
        previous=current;previousStarts=starts;missed=skipped;
        skipActive=scan.skipped.ToArray();
        var candidate=Observe(state,profiles,current.Values.ToArray(),new HashSet<string>(confirmed.Values,Paths),scan.blocked);
        if(current.Count>confirmed.Count)scanError="Ждём подтверждения завершения игры. Предыдущая пауза сохраняется.";
        return candidate;
    }

    // Called on the UI thread after a scan. Library order breaks ties between
    // simultaneous launches. Never toggle off a worker to switch games.
    internal AutoGameProfile Observe(ModeState state,AutoGameProfile[] profiles,string[] running,HashSet<string> confirmed=null,HashSet<string> blocked=null)
    {
        configured=profiles.Length>0;
        scanError="";
        var paths=new HashSet<string>(running,Paths);
        var games=profiles.Where(p=>paths.Contains(p.Path)).ToArray();
        detected=games.Select(p=>p.Path).Distinct(Paths).ToArray();
        attempted.IntersectWith(detected);
        if(attempted.Count==0)failure="";
        if(state.phase=="on")SessionStarted(state.autoPath);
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
        if(paused||state.unconfirmedReturn||state.phase!="off"||!state.supportsAuto)return null;
        var next=games.FirstOrDefault(g=>!attempted.Contains(g.Path)&&(confirmed==null||confirmed.Contains(g.Path))&&(blocked==null||!blocked.Contains(g.Path)));
        if(next!=null)attempted.Add(next.Path);
        return next;
    }

    // A shortcut can stop a confirmed launch before the next process poll.
    internal void SessionStarted(string path){lastOwner=path??"";}
    internal void PauseUntilExit(){paused=true;}
    internal void Failed(string message){failure=message;}
    internal void ScanFailed(string message){scanError=message;}
    internal void Describe(ModeState state)
    {
        state.detected=detected;
        state.skipActive=skipActive;
        if(state.unconfirmedReturn)state.autoDetail="Новые запуски приостановлены. Проверь возврат параметров прошлого сеанса.";
        else if(scanError.Length>0)state.autoDetail="Не удалось проверить запущенные игры. "+scanError;
        else if(state.phase=="recovery")state.autoDetail="Автозапуск приостановлен до восстановления режима.";
        else if(state.phase=="on"&&state.automatic)state.autoDetail="Автоматический режим для "+Path.GetFileName(state.autoPath)+".";
        else if(state.phase=="on")state.autoDetail="Активен ручной режим. Автопереключение приостановлено.";
        else if(!configured)state.autoDetail="Автоматическое включение можно настроить в профиле игры.";
        else if(!state.supportsAuto)state.autoDetail=state.options==null?"Сначала установи игровой модуль BOOST.":"Для автоматического режима обнови служебные скрипты в пункте 9 консольного меню BOOST.";
        else if(paused)state.autoDetail="Пауза до выхода из запущенных игр.";
        else if(skipActive.Length>0)state.autoDetail="Пропускаем автопрофиль до выхода из игры: "+String.Join(", ",skipActive.Select(Path.GetFileName))+".";
        else if(failure.Length>0)state.autoDetail=failure+" Повторим после перезапуска игры.";
        else if(detected.Length==0)state.autoDetail="Ожидаем запуска игры с автопрофилем.";
        else state.autoDetail="Обнаружено игр с автопрофилем: "+detected.Length+".";
    }
}
