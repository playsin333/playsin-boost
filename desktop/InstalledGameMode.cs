using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Security.AccessControl;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;

internal sealed class GameConfiguration
{
    public string version {get;set;}
    public string[] programs {get;set;}
    public bool force {get;set;}
    public bool power {get;set;}
    public int downloads {get;set;}
}

internal sealed class ModeState
{
    public string phase {get;set;}
    public string detail {get;set;}
    public GameConfiguration options {get;set;}
    public bool supportsAuto {get;set;}
    public bool automatic {get;set;}
    public string autoPath {get;set;}
    public string gamePath {get;set;}
    public string processName {get;set;}
    public int processId {get;set;}
    public string[] detected {get;set;}
    public string autoDetail {get;set;}
}

internal sealed class InstalledGameMode
{
    private readonly string root;
    private readonly Func<bool> workerExists;
    private readonly Action startTask,autoTask,resetTask;
    private readonly JavaScriptSerializer json=new JavaScriptSerializer();
    private GameConfiguration config;
    private DateTime stamp,scriptStamp;
    private bool supportsAuto;

    internal InstalledGameMode() : this(Path.Combine(Path.GetPathRoot(Environment.SystemDirectory),"PLAYSIN333"),WorkerExists,
        ()=>StartTask("game"),()=>StartTask("auto"),()=>StartTask("gamereset")) {}
    internal InstalledGameMode(string root,Func<bool> workerExists,Action startTask,Action autoTask=null,Action resetTask=null)
    {
        this.root=root; this.workerExists=workerExists; this.startTask=startTask;
        this.autoTask=autoTask; this.resetTask=resetTask;
    }
    private static bool WorkerExists()
    {
        try {using(Mutex.OpenExisting(@"Local\PLAYSIN333_GAME",MutexRights.Synchronize))return true;}
        catch(WaitHandleCannotBeOpenedException){return false;}
        catch(UnauthorizedAccessException){return true;}
    }
    private static void StartTask(string task)
    {
        var info=new ProcessStartInfo(Path.Combine(Environment.SystemDirectory,"schtasks.exe"),@"/Run /TN \PLAYSIN333_BOOST_"+task){
            UseShellExecute=false, CreateNoWindow=true, WindowStyle=ProcessWindowStyle.Hidden
        };
        using(var process=Process.Start(info))
        {
            if(!process.WaitForExit(7000))throw new IOException("Планировщик не ответил. Проверь состояние режима перед повторным запуском.");
            if(process.ExitCode!=0)throw new IOException("Не удалось запустить задачу BOOST ("+task+"). Проверь установку модуля и обнови служебные скрипты в пункте 9 консольного меню.");
        }
    }
    private static object Field(Dictionary<string,object> state,string key)
    {
        object value;return state.TryGetValue(key,out value)?value:null;
    }
    private Dictionary<string,object> ReadObject(string path)
    {
        // The worker replaces its files atomically. Do not block a replacement
        // when a timer tick happens to read the old version.
        using(var file=new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.ReadWrite|FileShare.Delete))
        using(var reader=new StreamReader(file,Encoding.UTF8))
            return json.Deserialize<Dictionary<string,object>>(reader.ReadToEnd());
    }
    private GameConfiguration Configuration()
    {
        var path=Path.Combine(root,"state.json");
        var script=Path.Combine(root,"Игровой режим PLAYSIN.bat");
        if(!File.Exists(path)||!File.Exists(script)){config=null;return null;}
        var modified=File.GetLastWriteTimeUtc(path);
        var scriptModified=File.GetLastWriteTimeUtc(script);
        if(config!=null && stamp==modified && scriptStamp==scriptModified)return config;
        var state=ReadObject(path);
        if(state==null || !Object.Equals(Field(state,"Product"),"BOOST") || Convert.ToBoolean(Field(state,"RolledBack"))){config=null;return null;}
        supportsAuto=File.ReadAllText(script,Encoding.UTF8).Contains("# BOOST_AUTO_V1");
        var list=Field(state,"GameClose") as IEnumerable;
        var names=list==null?new string[0]:list.Cast<object>().Select(Convert.ToString).Where(n=>!String.IsNullOrWhiteSpace(n)).Distinct(StringComparer.OrdinalIgnoreCase).ToArray();
        config=new GameConfiguration{
            version=Convert.ToString(Field(state,"Version")), programs=names,
            force=state.ContainsKey("GameForceClose")?Convert.ToBoolean(Field(state,"GameForceClose")):!supportsAuto,
            power=!String.IsNullOrWhiteSpace(Convert.ToString(Field(state,"GameScheme"))) && (!state.ContainsKey("GamePowerEnabled")||Convert.ToBoolean(Field(state,"GamePowerEnabled"))),
            downloads=Convert.ToInt32(Field(state,"GameDownloadPercent"))
        };
        stamp=modified;scriptStamp=scriptModified;return config;
    }
    internal ModeState Read()
    {
        try
        {
            string journalPath=Path.Combine(root,"game.json");
            bool worker=workerExists();
            bool journal=File.Exists(journalPath);
            if(journal&&!worker)worker=workerExists();
            var settings=Configuration();
            string phase=worker?(journal?"on":"transition"):journal?"recovery":settings==null?"missing":"off";
            string detail=phase=="recovery"?"Прошлый сеанс прервался. Восстанови настройки без включения игрового режима.":
                phase=="missing"?"Сначала установи игровой модуль из комплекта BOOST для Windows.":"";
            var state=new ModeState{phase=phase,detail=detail,options=settings,supportsAuto=settings!=null&&supportsAuto};
            if(phase=="on")
            {
                try
                {
                    var game=ReadObject(journalPath);
                    string autoPath=Convert.ToString(Field(game,"AutoPath"));
                    if(!String.IsNullOrEmpty(autoPath)&&(!Path.IsPathRooted(autoPath)||
                        !String.Equals(Path.GetExtension(autoPath),".exe",StringComparison.OrdinalIgnoreCase)))
                        throw new InvalidDataException("Проверь путь к игре в game.json.");
                    state.autoPath=autoPath;
                    state.automatic=!String.IsNullOrWhiteSpace(state.autoPath);
                    state.gamePath=Convert.ToString(Field(game,"GamePath"));
                    state.processName=Convert.ToString(Field(game,"ProcessName"));
                    state.processId=Convert.ToInt32(Field(game,"ProcessId"));
                }
                catch(FileNotFoundException){state.phase="transition";}
                catch(Exception ex){state.detail="Не удалось прочитать журнал игрового режима. "+ex.Message;}
            }
            return state;
        }
        catch(Exception ex){return new ModeState{phase="error",detail="Не удалось прочитать состояние BOOST: "+ex.Message};}
    }
    internal async Task RecoverAsync()
    {
        var state=Read();
        if(state.phase=="off"||state.phase=="missing")return;
        if(state.phase!="recovery")throw new InvalidOperationException("Восстановление возможно только после прерванного сеанса.");
        if(resetTask==null)throw new InvalidOperationException("Задача восстановления недоступна.");
        await Task.Run(resetTask);
        var timer=Stopwatch.StartNew();
        while(timer.ElapsedMilliseconds<20000)
        {
            state=Read();
            if(state.phase=="off"||state.phase=="missing")return;
            if(state.phase!="recovery")throw new InvalidOperationException("Состояние режима изменилось. Проверь журнал BOOST.");
            await Task.Delay(250);
        }
        throw new IOException("Возврат настроек не подтверждён. Журнал восстановления сохранён. Проверь лог BOOST.");
    }

    internal async Task StartAutomaticAsync(AutoGameProfile profile)
    {
        var state=Read();
        if(state.phase!="off")throw new InvalidOperationException("Модуль уже занят. Автопрофиль не запущен.");
        if(!state.supportsAuto||autoTask==null)throw new InvalidOperationException("Для автопрофилей обнови служебные скрипты в пункте 9 консольного меню BOOST.");
        if(profile==null||String.IsNullOrWhiteSpace(profile.Path)||!Path.IsPathRooted(profile.Path)
            ||!String.Equals(Path.GetExtension(profile.Path),".exe",StringComparison.OrdinalIgnoreCase)
            ||!String.Equals(Path.GetFullPath(profile.Path),profile.Path,StringComparison.OrdinalIgnoreCase))
            throw new InvalidDataException("Профиль должен содержать полный путь к EXE игры.");
        string request=Path.Combine(root,"auto-request.json");
        string temp=request+"."+Guid.NewGuid().ToString("N")+".tmp";
        string payload=json.Serialize(new {Schema=1,profile.Path,profile.Power,profile.Downloads,profile.Close});
        bool published=false;
        try
        {
            File.WriteAllText(temp,payload,new UTF8Encoding(false));
            if(File.Exists(request)&&File.GetLastWriteTimeUtc(request)<DateTime.UtcNow.AddSeconds(-60))
                File.Delete(request);
            File.Move(temp,request);
            published=true;
            await Task.Run(autoTask);
            var timer=Stopwatch.StartNew();
            while(timer.ElapsedMilliseconds<20000)
            {
                state=Read();
                if(state.phase=="on")
                {
                    if(String.Equals(state.autoPath,profile.Path,StringComparison.OrdinalIgnoreCase))return;
                    throw new InvalidOperationException("Уже включён другой игровой сеанс.");
                }
                if(state.phase!="off"&&state.phase!="transition")throw new InvalidOperationException(state.detail);
                await Task.Delay(250);
            }
            throw new IOException("Игровой модуль не подтвердил запуск автопрофиля. Проверь журнал BOOST.");
        }
        finally
        {
            if(File.Exists(temp))File.Delete(temp);
            if(published)
            {
                try {if(File.Exists(request)&&File.ReadAllText(request)==payload)File.Delete(request);}
                catch(IOException){} // The worker may consume it between checks.
            }
        }
    }
    internal async Task SetAsync(bool enable)
    {
        var state=Read();
        if((enable && state.phase=="on")||(!enable && (state.phase=="off"||state.phase=="missing")))return;
        if(enable && state.phase!="off")throw new InvalidOperationException(state.detail.Length>0?state.detail:"Дождись завершения предыдущей операции.");
        if(!enable && state.phase!="on")throw new InvalidOperationException(state.detail.Length>0?state.detail:"Модуль меняет состояние. Повтори через несколько секунд.");
        string flag=Path.Combine(root,"game-off.flag");
        string token=null;
        if(enable)await Task.Run(startTask);
        else
        {
            // A stop request cannot accidentally start a new session, even when the game just exited.
            try {
                using(var file=new FileStream(flag,FileMode.CreateNew,FileAccess.Write,FileShare.Read))
                using(var writer=new StreamWriter(file)){token=Guid.NewGuid().ToString("N");writer.Write(token);}
            }catch(IOException){if(!File.Exists(flag))throw;}
        }
        var timer=Stopwatch.StartNew();
        while(timer.ElapsedMilliseconds<20000)
        {
            state=Read();
            if(enable?state.phase=="on":state.phase=="off"||state.phase=="missing")
            {
                try {if(token!=null && File.Exists(flag) && File.ReadAllText(flag)==token) File.Delete(flag);}
                catch(FileNotFoundException){} // The worker consumed the stop signal.
                return;
            }
            if(state.phase=="recovery"||state.phase=="error"||(enable && state.phase=="missing"))
                throw new InvalidOperationException(state.detail);
            await Task.Delay(250);
        }
        throw new IOException(enable?"Игровой модуль не подтвердил включение. Проверь его журнал.":"Модуль не подтвердил возврат настроек. Запрос выключения отправлен.");
    }
}
