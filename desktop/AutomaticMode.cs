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

    [DllImport("kernel32.dll",SetLastError=true)]
    private static extern IntPtr OpenProcess(uint access,bool inherit,int id);
    [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
    private static extern bool QueryFullProcessImageName(IntPtr process,uint flags,StringBuilder name,ref int length);
    [DllImport("kernel32.dll")]
    private static extern bool CloseHandle(IntPtr handle);

    internal static string[] RunningPaths(AutoGameProfile[] profiles)
    {
        var names=new HashSet<string>(profiles.Select(p=>Path.GetFileNameWithoutExtension(p.Path)),Paths);
        var found=new HashSet<string>(Paths);
        if(names.Count==0)return new string[0];
        int session;
        using(var current=Process.GetCurrentProcess())session=current.SessionId;
        foreach(var process in Process.GetProcesses())
        using(process)
        {
            try
            {
                if(!names.Contains(process.ProcessName)||process.SessionId!=session)continue;
                // PROCESS_QUERY_LIMITED_INFORMATION works without reading process memory.
                var handle=OpenProcess(0x1000,false,process.Id);
                if(handle==IntPtr.Zero)continue;
                try
                {
                    int length=32768;
                    var name=new StringBuilder(length);
                    if(QueryFullProcessImageName(handle,0,name,ref length))found.Add(name.ToString());
                }
                finally {CloseHandle(handle);}
            }
            catch(InvalidOperationException){} // Process exited while enumerating.
            catch(Win32Exception){}
        }
        return found.ToArray();
    }

    // Called on the UI thread after a scan. Library order breaks ties between
    // simultaneous launches. Never toggle off a worker to switch games.
    internal AutoGameProfile Observe(ModeState state,AutoGameProfile[] profiles,string[] running)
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
            // decision while the game is still running.
            if(lastOwner!=null&&(lastOwner==""||detected.Contains(lastOwner,Paths)))paused=true;
            lastOwner=null;
        }
        if(detected.Length==0)paused=false;
        if(paused||state.phase!="off"||!state.supportsAuto)return null;
        var next=games.FirstOrDefault(g=>!attempted.Contains(g.Path));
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
