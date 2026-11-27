using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Security.AccessControl;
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
}

internal sealed class InstalledGameMode
{
    private readonly string root;
    private readonly Func<bool> workerExists;
    private readonly Action startTask;
    private readonly JavaScriptSerializer json=new JavaScriptSerializer();
    private GameConfiguration config;
    private DateTime stamp;

    internal InstalledGameMode() : this(Path.Combine(Path.GetPathRoot(Environment.SystemDirectory),"PLAYSIN333"),WorkerExists,StartTask) {}
    internal InstalledGameMode(string root,Func<bool> workerExists,Action startTask)
    {
        this.root=root; this.workerExists=workerExists; this.startTask=startTask;
    }
    private static bool WorkerExists()
    {
        try {using(Mutex.OpenExisting(@"Local\PLAYSIN333_GAME",MutexRights.Synchronize))return true;}
        catch(WaitHandleCannotBeOpenedException){return false;}
        catch(UnauthorizedAccessException){return true;}
    }
    private static void StartTask()
    {
        var info=new ProcessStartInfo(Path.Combine(Environment.SystemDirectory,"schtasks.exe"),@"/Run /TN \PLAYSIN333_BOOST_game"){
            UseShellExecute=false, CreateNoWindow=true, WindowStyle=ProcessWindowStyle.Hidden
        };
        using(var process=Process.Start(info))
        {
            if(!process.WaitForExit(7000))throw new IOException("Планировщик не ответил. Проверь состояние режима перед повторным запуском.");
            if(process.ExitCode!=0)throw new IOException("Задача игрового режима не запустилась. Проверь установку игрового модуля BOOST и его ярлык.");
        }
    }
    private static object Field(Dictionary<string,object> state,string key)
    {
        object value;return state.TryGetValue(key,out value)?value:null;
    }
    private GameConfiguration Configuration()
    {
        var path=Path.Combine(root,"state.json");
        if(!File.Exists(path)||!File.Exists(Path.Combine(root,"Игровой режим PLAYSIN.bat"))){config=null;return null;}
        var modified=File.GetLastWriteTimeUtc(path);
        if(config!=null && stamp==modified)return config;
        var state=json.Deserialize<Dictionary<string,object>>(File.ReadAllText(path));
        if(state==null || !Object.Equals(Field(state,"Product"),"BOOST") || Convert.ToBoolean(Field(state,"RolledBack"))){config=null;return null;}
        var list=Field(state,"GameClose") as IEnumerable;
        var names=list==null?new string[0]:list.Cast<object>().Select(Convert.ToString).Where(n=>!String.IsNullOrWhiteSpace(n)).Distinct(StringComparer.OrdinalIgnoreCase).ToArray();
        config=new GameConfiguration{
            version=Convert.ToString(Field(state,"Version")), programs=names,
            force=!state.ContainsKey("GameForceClose")||Convert.ToBoolean(Field(state,"GameForceClose")),
            power=!String.IsNullOrWhiteSpace(Convert.ToString(Field(state,"GameScheme"))) && (!state.ContainsKey("GamePowerEnabled")||Convert.ToBoolean(Field(state,"GamePowerEnabled"))),
            downloads=Convert.ToInt32(Field(state,"GameDownloadPercent"))
        };
        stamp=modified;return config;
    }
    internal ModeState Read()
    {
        try
        {
            bool journal=File.Exists(Path.Combine(root,"game.json"));
            bool worker=workerExists();
            var settings=Configuration();
            string phase=worker?(journal?"on":"transition"):journal?"recovery":settings==null?"missing":"off";
            string detail=phase=="recovery"?"Осталась запись прерванного сеанса. Штатный игровой модуль BOOST восстановит настройки при следующем запуске.":
                phase=="missing"?"Сначала установи игровой модуль из комплекта BOOST для Windows.":"";
            return new ModeState{phase=phase,detail=detail,options=settings};
        }
        catch(Exception ex){return new ModeState{phase="error",detail="Не удалось прочитать состояние BOOST: "+ex.Message};}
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
                if(token!=null && File.Exists(flag) && File.ReadAllText(flag)==token) File.Delete(flag);
                return;
            }
            if(state.phase=="recovery"||state.phase=="error"||(enable && state.phase=="missing"))
                throw new InvalidOperationException(state.detail);
            await Task.Delay(250);
        }
        throw new IOException(enable?"Игровой модуль не подтвердил включение. Проверь его журнал.":"Модуль не подтвердил возврат настроек. Запрос выключения отправлен.");
    }
}
