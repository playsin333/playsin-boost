using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Security.AccessControl;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Globalization;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;

internal sealed class GameConfiguration
{
    public string version {get;set;}
    internal bool knownVersion {get;set;}
    public string stateVersion {get;set;}
    public string[] programs {get;set;}
    public string[] ecoPrograms {get;set;}
    public bool purge {get;set;}
    public bool force {get;set;}
    public bool power {get;set;}
    // Used only by the explicit diagnostic. The UI receives no scheme identifier.
    internal string PowerScheme {get;set;}
    public int downloads {get;set;}
}

internal sealed class ModeState
{
    public string phase {get;set;}
    public string detail {get;set;}
    public GameConfiguration options {get;set;}
    public bool supportsAuto {get;set;}
    public bool supportsLists {get;set;}
    public bool supportsBrowserExclusion {get;set;}
    public bool automatic {get;set;}
    public string autoPath {get;set;}
    public string gamePath {get;set;}
    public string processName {get;set;}
    public int processId {get;set;}
    public string[] detected {get;set;}
    public string[] skipNext {get;set;}
    public string[] skipActive {get;set;}
    public string autoDetail {get;set;}
    public string sessionId {get;set;}
    public string finishedSessionId {get;set;}
    public string startedAt {get;set;}
    public bool partial {get;set;}
    public bool unconfirmedReturn {get;set;}
    public bool canStop {get;set;}
    public bool appUpdated {get;set;}
    public string moduleUpdate {get;set;}
    public string moduleMessage {get;set;}
    public Dictionary<string,string> actions {get;set;}
    internal long ticket;
    internal ModeState Copy(){return (ModeState)MemberwiseClone();}
    internal bool sessionEnded;
    internal string RecoveryDigest;
}

internal static class DesktopSwitch
{
    internal static string Describe(string previousPath,string previousVersion,string nextPath,string nextVersion,ModeState state)
    {
        string status=state.phase=="on"||state.phase=="starting"||state.phase=="transition"?
            "Идёт игровой сеанс или переключение. В предыдущем окне выключи режим и дождись возврата параметров.":
            state.unconfirmedReturn||state.phase=="recovery"||state.phase=="error"?
            "Сначала проверь восстановление игрового режима в предыдущем окне. "+state.detail:
            "Активного игрового сеанса нет.";
        return "Открыто приложение "+(previousVersion??"(версия недоступна)")+"\n"+(previousPath??"Путь к прежней копии недоступен.")+
            "\n\nНовая копия "+nextVersion+"\n"+nextPath+
            "\n\nУстановленный игровой модуль · "+(state.options==null?"нет данных":state.options.version)+"\n"+status+
            "\n\nВыйди из предыдущего приложения через меню в трее и нажми «Повторить».";
    }
}

// Keep in sync with Read-StateDocument in the console. Both readers use the same test fixtures.
internal static class BoostStateValidator
{
    private static bool ValidDate(object stamp)
    {
        DateTime date;
        return stamp is DateTime || DateTime.TryParse(stamp as string,CultureInfo.InvariantCulture,DateTimeStyles.RoundtripKind,out date);
    }
    internal static bool Valid(Dictionary<string,object> data)
    {
        if(data==null)return false;
        object raw;
        if(!data.TryGetValue("Product",out raw)||!Object.Equals(raw,"BOOST")||
           !data.TryGetValue("RolledBack",out raw)||!(raw is bool)||
           !data.TryGetValue("Version",out raw)||!Regex.IsMatch(raw as string??"", @"^3\.[01234](?:\.\d+)?$")||
           !data.TryGetValue("Created",out raw)||!ValidDate(raw)||
           !data.TryGetValue("Runs",out raw))return false;
        var runs=raw as IList;
        if(runs==null||runs.Count==0||!runs.Cast<object>().All(ValidDate))return false;
        if(data.TryGetValue("PendingDefExcl",out raw)&&raw!=null&&!Regex.IsMatch(raw as string??"", @"^[A-Za-z]:\\.+"))return false;
        foreach(var key in new[]{"Tasks","DefExcl","PowerDevs","OwnedSchemes","RemovedPkgs","NvSet","LassoServices"})
            if(data.TryGetValue(key,out raw)&&raw!=null&&!(raw is IList))return false;
        return true;
    }

    private static object Field(Dictionary<string,object> data,string key)
    {
        object value;
        return data!=null&&data.TryGetValue(key,out value)?value:null;
    }
    private static bool ValidRegistry(Dictionary<string,object> reg)
    {
        var items=Field(reg,"Items") as IList;
        if(items==null)return false;
        foreach(var raw in items)
        {
            var entry=raw as Dictionary<string,object>;
            if(String.IsNullOrEmpty(Field(entry,"Path") as string)||!(Field(entry,"Name") is string)||
               !(Field(entry,"Existed") is bool)||String.IsNullOrEmpty(Field(entry,"NewKind") as string)||
               Field(entry,"NewValue")==null||((bool)entry["Existed"]&&
               (String.IsNullOrEmpty(Field(entry,"Kind") as string)||Field(entry,"Value")==null)))return false;
        }
        return true;
    }

    // BAT publishes the pair first and then atomically replaces each view.
    // Read the exact text, including whitespace, without locking out a replacement.
    private static string ReadText(string path,int limit=8388608)
    {
        var info=new FileInfo(path);
        if((int)info.Attributes==-1)return null;
        if((info.Attributes&(FileAttributes.Directory|FileAttributes.ReparsePoint))!=0||info.Length>limit)
            throw new InvalidDataException("Не удалось проверить "+info.Name+".");
        using(var file=new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.ReadWrite|FileShare.Delete))
        using(var reader=new StreamReader(file,Encoding.UTF8))return reader.ReadToEnd();
    }
    private static Dictionary<string,object> Parse(string text)
    {
        if(text==null)return null;
        try
        {
            var data=new JavaScriptSerializer{MaxJsonLength=33554432}.Deserialize<Dictionary<string,object>>(text);
            if(data!=null)return data;
        }
        catch(ArgumentException){}
        catch(InvalidOperationException){}
        throw new InvalidDataException("Неверная структура журнала BOOST.");
    }
    private static long Revision(object number)
    {
        return number is int||number is long?Convert.ToInt64(number):0;
    }
    private static bool ValidPair(Dictionary<string,object> pair)
    {
        if(!Object.Equals(Field(pair,"Product"),"BOOST")||Revision(Field(pair,"Schema"))!=1||
           !Regex.IsMatch(Field(pair,"OperationId") as string??"","^[0-9a-fA-F]{32}$")||
           !(Field(pair,"Initial") is bool)||Revision(Field(pair,"StateRevision"))<1||
           Revision(Field(pair,"RegistryRevision"))<1||!(Field(pair,"StateText") is string)||
           !(Field(pair,"RegistryText") is string))return false;
        var fields=new[]{"OperationId","StateRevision","RegistryRevision","Initial","StateText","RegistryText"};
        string text=String.Join("\0",fields.Select(key=>Convert.ToString(pair[key],CultureInfo.InvariantCulture)));
        using(var sha=SHA256.Create())
            return Object.Equals(Field(pair,"Digest"),Convert.ToBase64String(sha.ComputeHash(Encoding.UTF8.GetBytes(text))));
    }
    private static bool EmptyValue(object value)
    {
        return value==null||Object.Equals(value,false)||Object.Equals(value,"")||(value is IList&&((IList)value).Count==0);
    }
    internal static Dictionary<string,object> Read(string root,bool requireRegistry)
    {
        string path=Path.Combine(root,"state.json"),registry=Path.Combine(root,"registry.json");
        string stateText=ReadText(path),regText=ReadText(registry);
        var pair=Parse(ReadText(path+".pair",33554432));
        bool backup=File.Exists(path+".bak")||File.Exists(registry+".bak");
        bool pairBackup=File.Exists(path+".pair.bak");
        if(pair==null)
        {
            if(pairBackup)throw new InvalidDataException("Нет основного state.json.pair. Проверь копии в пункте 4 консоли.");
            if(stateText==null&&regText==null&&!backup)return null;
            var legacy=Parse(stateText);
            var oldRegistry=Parse(regText);
            if(!Valid(legacy)||!EmptyValue(Field(legacy,"OperationId"))||!EmptyValue(Field(oldRegistry,"OperationId"))||
                (requireRegistry&&!ValidRegistry(oldRegistry)))
                throw new InvalidDataException("Неверное состояние BOOST или утрачен общий снимок. Проверь копии в пункте 4 консоли.");
            return legacy;
        }
        if(!ValidPair(pair))throw new InvalidDataException("Повреждён общий снимок BOOST. Проверь копии в пункте 4 консоли.");
        var state=Parse((string)pair["StateText"]);
        var reg=Parse((string)pair["RegistryText"]);
        if(!Valid(state)||!ValidRegistry(reg)||!Object.Equals(Field(state,"OperationId"),pair["OperationId"])||
           !Object.Equals(Field(reg,"OperationId"),pair["OperationId"])||
           Revision(Field(state,"Revision"))!=Revision(pair["StateRevision"])||
           Revision(Field(reg,"Revision"))!=Revision(pair["RegistryRevision"])||
           (stateText!=null&&!Object.Equals(stateText,pair["StateText"]))||(regText!=null&&!Object.Equals(regText,pair["RegistryText"])))
            throw new InvalidDataException("Состояние и копия реестра не совпали со снимком. Проверь пункт 4 консоли.");
        if(stateText==null||regText==null)
        {
            // Test-InitialBoostPair: first launch stopped before making any changes.
            if((bool)pair["Initial"]&&!backup&&!pairBackup&&Revision(pair["StateRevision"])==1&&
               Revision(pair["RegistryRevision"])==1&&((IList)state["Runs"]).Count==1&&!(bool)state["RolledBack"]&&
               ((IList)reg["Items"]).Count==0&&new[]{"RunStatus","Tasks","PowerDevs","OwnedSchemes","PendingRestorePoint"}
               .All(key=>EmptyValue(Field(state,key))))return null;
            throw new InvalidDataException("Нет файла состояния или копии реестра. Проверь пункт 4 консоли.");
        }
        return state;
    }
}

internal sealed class InstalledGameMode
{
    internal bool ProtectX3d {get;set;}
    private readonly string root;
    private readonly Func<bool> workerExists;
    private readonly Action startTask,autoTask,resetTask;
    private readonly JavaScriptSerializer json=new JavaScriptSerializer{MaxJsonLength=8388608};
    private readonly object readGate=new object();
    private long revision;
    private GameConfiguration config;
    private string stamp,configurationError;
    private bool supportsAuto,requiresStatus,supportsLists,supportsBrowserExclusion,supportsRecovery;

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
            if(process.ExitCode!=0)throw new IOException("Не удалось запустить задачу BOOST ("+task+"). Проверь игровой модуль в разделе «Диагностика».");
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
        var reg=Path.Combine(root,"registry.json");
        var script=Path.Combine(root,"Игровой режим PLAYSIN.bat");
        // A registry-only update or a newly committed snapshot does not change
        // state.json. Poll metadata only, including for incomplete installations.
        var signature=new StringBuilder();
        foreach(var file in new[]{path,reg,path+".pair",path+".pair.bak",path+".bak",reg+".bak",script})
        {
            var info=new FileInfo(file);
            signature.Append('|').Append((int)info.Attributes);
            if(info.Exists)signature.Append(':').Append(info.LastWriteTimeUtc.Ticks).Append(':')
                .Append(info.CreationTimeUtc.Ticks).Append(':').Append(info.Length);
        }
        string current=signature.ToString();
        if(current!=stamp)
        {
            configurationError=null;
            stamp=null;
            try {config=LoadConfiguration(script);}
            catch(InvalidDataException ex){config=null;configurationError=ex.Message;}
            stamp=current;
        }
        if(configurationError!=null)throw new InvalidDataException(configurationError);
        return config;
    }
    private GameConfiguration LoadConfiguration(string script)
    {
        var state=BoostStateValidator.Read(root,false);
        if(state==null||(bool)state["RolledBack"]||!File.Exists(script))return null;
        var scriptText=File.ReadAllText(script,Encoding.UTF8);
        supportsAuto=scriptText.Contains("# BOOST_AUTO_V1");
        supportsLists=scriptText.Contains("# BOOST_GAME_LISTS_V1");
        supportsBrowserExclusion=scriptText.Contains("# BOOST_KEEP_BROWSERS_V1");
        requiresStatus=scriptText.Contains("# BOOST_GAME_STATUS_V1");
        supportsRecovery=scriptText.Contains("# BOOST_GAME_RECOVERY_V1");
        var version=Regex.Match(scriptText,@"(?m)^\$P3Version\s*=\s*'(\d+\.\d+(?:\.\d+)?)'\s*$");
        var list=Field(state,"GameClose") as IEnumerable;
        var names=list==null?new string[0]:list.Cast<object>().Select(Convert.ToString).Where(n=>!String.IsNullOrWhiteSpace(n)).Distinct(StringComparer.OrdinalIgnoreCase).ToArray();
        return new GameConfiguration{
            version=version.Success?version.Groups[1].Value:Convert.ToString(state["Version"]),
            knownVersion=version.Success,
            stateVersion=Convert.ToString(state["Version"]),programs=names,
            purge=Object.Equals(Field(state,"GamePurge"),true),
            ecoPrograms=Field(state,"GameEco")==null?new string[0]:GamePrograms.Validate(Field(state,"GameEco"),true),
            force=state.ContainsKey("GameForceClose")?Convert.ToBoolean(Field(state,"GameForceClose")):!supportsAuto,
            PowerScheme=Field(state,"GameScheme") as string,
            power=!String.IsNullOrWhiteSpace(Convert.ToString(Field(state,"GameScheme"))) &&
                (!ProtectX3d||String.Equals(Field(state,"GameScheme") as string,Field(state,"X3dGameScheme") as string,StringComparison.OrdinalIgnoreCase)) &&
                (!state.ContainsKey("GamePowerEnabled")||Convert.ToBoolean(Field(state,"GamePowerEnabled"))),
            downloads=Convert.ToInt32(Field(state,"GameDownloadPercent"))
        };
    }
    internal ModeState Read()
    {
        lock(readGate)return ReadSnapshot();
    }
    internal Task<ModeState> ReadAsync(){return Task.Run((Func<ModeState>)Read);}
    internal void Invalidate(){Interlocked.Increment(ref revision);}
    internal bool IsCurrent(ModeState state){return state!=null&&state.ticket==Interlocked.Read(ref revision);}
    internal async Task<ModeState> LatestAsync()
    {
        long ticket=Interlocked.Increment(ref revision);
        var snapshot=await ReadAsync().ConfigureAwait(false);
        snapshot.ticket=ticket;
        return IsCurrent(snapshot)?snapshot:null;
    }
    private static string Digest(byte[] bytes)
    {
        using(var sha=SHA256.Create())return BitConverter.ToString(sha.ComputeHash(bytes)).Replace("-","");
    }
    private static byte[] ReadRecoveryFile(string path)
    {
        var info=new FileInfo(path);
        if(!info.Exists||info.Length>4*1024*1024||(info.Attributes&FileAttributes.ReparsePoint)!=0)
            throw new InvalidDataException("Проверь копию сеанса.");
        using(var stream=new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.ReadWrite|FileShare.Delete))
        using(var bytes=new MemoryStream()){stream.CopyTo(bytes);return bytes.ToArray();}
    }
    private bool ReadRecoveryCopy(ModeState state,string journal)
    {
        if(state.options==null||!supportsRecovery)return false;
        var marker=json.Deserialize<Dictionary<string,object>>(Encoding.UTF8.GetString(ReadRecoveryFile(journal+".pending")));
        string id=Field(marker,"SessionId") as string;
        if(!Object.Equals(Field(marker,"Schema"),1)||!Regex.IsMatch(id??"",@"\A[a-f0-9]{32}\z")||
            !(Field(marker,"Revision") is int)||(int)marker["Revision"]<1)return false;
        var bytes=ReadRecoveryFile(journal+".snapshot");
        string digest=Digest(bytes);
        if(!Object.Equals(Field(marker,"Digest"),digest))return false;
        var saved=json.Deserialize<Dictionary<string,object>>(Encoding.UTF8.GetString(bytes));
        if(!Object.Equals(Field(saved,"SessionId"),id)||!Object.Equals(Field(saved,"RecoverySchema"),1)||
           !Object.Equals(Field(saved,"RecoveryRevision"),marker["Revision"])||!Object.Equals(Field(saved,"On"),true)||
           !new[]{"starting","ready","failed"}.Contains(Field(saved,"Phase") as string)||
           !Object.Equals(Field(saved,"RecoveryState"),Digest(File.ReadAllBytes(Path.Combine(root,"state.json")))))return false;
        string game=Field(saved,"GameScheme") as string,original=Field(saved,"OldScheme") as string;
        Guid from,to;
        if(game==null||original==null||(game.Length>0&&(!Guid.TryParseExact(game,"D",out to)||
           !Guid.TryParseExact(original,"D",out from)||from==to||
           !String.Equals(game,state.options.PowerScheme,StringComparison.OrdinalIgnoreCase))))return false;
        if(Field(saved,"DownloadPolicy")!=null)
        {
            var limit=saved["DownloadPolicy"] as Dictionary<string,object>;
            if(limit==null||!Object.Equals(Field(limit,"Path"),@"HKLM\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization")||
               !new[]{"DOPercentageMaxBackgroundBandwidth","PercentageMaxBackgroundBandwidth"}.Contains(Field(limit,"Name") as string)||
               !Object.Equals(Field(limit,"Existed"),false)||!(Field(limit,"Applied") is int)||
               (int)limit["Applied"]<1||(int)limit["Applied"]>100)return false;
        }
        if(Field(saved,"Eco")!=null)
        {
            var entries=saved["Eco"] as IList;
            if(entries==null)return false;
            foreach(var value in entries)
            {
                var item=value as Dictionary<string,object>;
                if(item==null||!GamePrograms.Eco.Contains(Field(item,"Name") as string,StringComparer.OrdinalIgnoreCase)||
                   !(Field(item,"Id") is int)||(int)item["Id"]<=0||Convert.ToInt64(Field(item,"Created"))<=0||
                   !(Field(item,"Original") is int)||!new[]{0,1}.Contains((int)item["Original"]))return false;
            }
        }
        state.sessionId=id;
        state.RecoveryDigest=digest;
        state.phase="recovery";
        state.detail="Основной журнал потерян. Копия этого сеанса проверена. Восстанови настройки без включения игрового режима.";
        return true;
    }
    private string RequestRecovery(ModeState expected,string path)
    {
        // The worker consumes this one-shot request under the same operation lock.
        // Its regular logon trigger must never opt in to restoring an orphan.
        using(File.Open(Path.Combine(root,"operation.lock"),FileMode.OpenOrCreate,FileAccess.ReadWrite,FileShare.None))
        {
            var current=Read();
            if(current.phase!="recovery"||current.sessionId!=expected.sessionId||current.RecoveryDigest!=expected.RecoveryDigest)
                throw new InvalidOperationException("Сеанс изменился. Повтори проверку.");
            if(File.Exists(path))
            {
                if((File.GetAttributes(path)&FileAttributes.ReparsePoint)!=0||
                   (DateTime.UtcNow-File.GetLastWriteTimeUtc(path)).TotalSeconds<=30)
                    throw new IOException("Запрос восстановления уже отправлен. Подожди и повтори проверку.");
                File.Delete(path);
            }
            string payload=json.Serialize(new {SessionId=current.sessionId,Digest=current.RecoveryDigest,Token=Guid.NewGuid().ToString("N")});
            using(var file=new FileStream(path,FileMode.CreateNew,FileAccess.Write,FileShare.None))
            using(var writer=new StreamWriter(file,new UTF8Encoding(false)))writer.Write(payload);
            return payload;
        }
    }
    private ModeState ReadSnapshot()
    {
        try
        {
            string journalPath=Path.Combine(root,"game.json");
            bool worker=workerExists();
            bool journal=File.Exists(journalPath);
            if(journal&&!worker)worker=workerExists();
            bool orphan=!worker&&!journal&&(File.Exists(journalPath+".pending")||File.Exists(journalPath+".snapshot"));
            const string warning="Журнал прошлого сеанса пропал. Возврат не подтверждён. Проверь схему питания, ограничения загрузок и фоновые программы. Автозапуск на паузе.";
            GameConfiguration settings=null;
            string configurationWarning="";
            try {settings=Configuration();}
            catch(Exception ex)
            {
                configurationWarning="Не удалось прочитать состояние BOOST: "+ex.Message;
                // A running worker owns restoration independently of the current configuration.
                if(!worker)return new ModeState{phase="error",detail=orphan?warning+" "+configurationWarning:configurationWarning,
                    sessionEnded=!journal&&!orphan,unconfirmedReturn=orphan};
            }
            string phase=worker?(journal?"on":"transition"):journal?"recovery":settings==null?"missing":"off";
            string detail=phase=="recovery"?"Прошлый сеанс прервался. Восстанови настройки без включения игрового режима.":
                phase=="missing"?"Сначала установи игровой модуль из комплекта BOOST для Windows.":"";
            var state=new ModeState{phase=phase,detail=detail,options=settings,supportsAuto=settings!=null&&supportsAuto,
                supportsLists=settings!=null&&supportsLists,supportsBrowserExclusion=settings!=null&&supportsBrowserExclusion};
            if(orphan)
            {
                try {if(ReadRecoveryCopy(state,journalPath))return state;}
                catch(Exception){} // Missing, unreadable or malformed copies never permit a new launch.
                state.unconfirmedReturn=true;
                state.detail=(warning+" "+detail).Trim();
            }
            if(journal)
            {
                try
                {
                    var game=ReadObject(journalPath);
                    Guid id;
                    if(Guid.TryParse(Convert.ToString(Field(game,"SessionId")),out id))state.sessionId=id.ToString("N");
                    state.startedAt=Convert.ToString(Field(game,"At"),CultureInfo.InvariantCulture);
                    var step=Convert.ToString(Field(game,"Phase"));
                    var message=Convert.ToString(Field(game,"Detail"));
                    state.partial=Object.Equals(Field(game,"Partial"),true);
                    var actions=Field(game,"Actions") as Dictionary<string,object>;
                    if(actions!=null)state.actions=actions.Where(x=>x.Value is string)
                        .ToDictionary(x=>x.Key,x=>(string)x.Value);
                    if(worker)
                    {
                        if(step=="starting"){state.phase="starting";state.detail="Применяем параметры игрового режима…";}
                        else if(step=="failed"){state.phase="error";state.detail="Не удалось применить настройки. Проверяем возврат.";}
                        else if(step!="ready"&&(step!=""||requiresStatus||state.sessionId!=null))
                        {
                            state.phase="error";state.detail="Модуль не подтвердил готовность. Проверь журнал или выключи режим.";
                        }
                    }
                    if(!String.IsNullOrWhiteSpace(message))state.detail=(state.detail+"\n"+message).Trim();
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
                catch(Exception ex)
                {
                    if(worker)state.phase="error";
                    state.detail=(state.detail+"\nНе удалось прочитать журнал игрового режима. "+ex.Message).Trim();
                }
            }
            state.canStop=worker&&journal&&(state.phase=="on"||state.phase=="error");
            if(configurationWarning.Length>0)state.detail=state.detail.Length==0?configurationWarning:state.detail+"\n"+configurationWarning;
            return state;
        }
        catch(Exception ex){return new ModeState{phase="error",detail="Не удалось прочитать состояние BOOST: "+ex.Message};}
    }
    internal async Task RecoverAsync()
    {
        var state=Read();
        if(state.unconfirmedReturn)throw new InvalidOperationException(state.detail);
        if(state.phase=="off"||state.phase=="missing")return;
        if(state.phase!="recovery")throw new InvalidOperationException("Восстановление возможно только после прерванного сеанса.");
        if(resetTask==null)throw new InvalidOperationException("Задача восстановления недоступна.");
        string request=Path.Combine(root,"game.json.restore");
        string payload=state.RecoveryDigest==null?null:RequestRecovery(state,request);
        try
        {
            await Task.Run(resetTask);
            var timer=Stopwatch.StartNew();
            while(timer.ElapsedMilliseconds<20000)
            {
                state=Read();
                if(state.unconfirmedReturn)throw new InvalidOperationException(state.detail);
                if(state.phase=="off"||state.phase=="missing")return;
                if(state.phase!="recovery")throw new InvalidOperationException("Состояние режима изменилось. Проверь журнал BOOST.");
                await Task.Delay(250);
            }
            throw new IOException("Возврат настроек не подтверждён. Журнал восстановления сохранён. Проверь лог BOOST.");
        }
        finally
        {
            if(payload!=null)
            {
                try {if(File.Exists(request)&&File.ReadAllText(request)==payload)File.Delete(request);}
                catch(IOException){} // Consumed by the task, or still owned by the worker.
            }
        }
    }

    private static void CheckStartup(ModeState state,ref bool acknowledged)
    {
        // A scheduled task may initially be queued. Once the recovery record
        // has been observed, an idle module means the launch already ended.
        if(state.phase=="starting")acknowledged=true;
        if(acknowledged&&state.phase=="off")
            throw new InvalidOperationException("Сеанс завершился до подтверждения запуска. Проверь результат в истории BOOST.");
    }

    internal async Task StartAutomaticAsync(AutoGameProfile profile)
    {
        var state=Read();
        if(state.unconfirmedReturn)throw new InvalidOperationException(state.detail);
        if(state.phase!="off")throw new InvalidOperationException("Модуль уже занят. Автопрофиль не запущен.");
        if(!state.supportsAuto||autoTask==null)throw new InvalidOperationException("Для автопрофилей проверь игровой модуль в разделе «Обновления».");
        if(profile==null||String.IsNullOrWhiteSpace(profile.Path)||!Path.IsPathRooted(profile.Path)
            ||!String.Equals(Path.GetExtension(profile.Path),".exe",StringComparison.OrdinalIgnoreCase)
            ||!String.Equals(Path.GetFullPath(profile.Path),profile.Path,StringComparison.OrdinalIgnoreCase))
            throw new InvalidDataException("Профиль должен содержать полный путь к EXE игры.");
        string request=Path.Combine(root,"auto-request.json");
        string temp=request+"."+Guid.NewGuid().ToString("N")+".tmp";
        if((profile.Eco||(profile.Close&&profile.ClosePrograms!=null))&&!state.supportsLists)
            throw new InvalidOperationException("Для личного списка и EcoQoS проверь модуль в разделе «Обновления».");
        if(profile.Eco&&profile.KeepBrowsers&&!state.supportsBrowserExclusion)
            throw new InvalidOperationException("Автопрофиль пропущен. Проверь обновление игрового модуля в разделе «Обновления».");
        var personal=profile.Close&&profile.ClosePrograms!=null?GamePrograms.Validate(profile.ClosePrograms,false):null;
        if(personal!=null&&personal.Length==0)throw new InvalidDataException("Список программ для закрытия пуст.");
        string payload=new JavaScriptSerializer().Serialize(new {Schema=1,profile.Path,profile.Power,profile.Downloads,profile.Close,ClosePrograms=personal,profile.Eco,profile.KeepBrowsers});
        bool published=false;
        try
        {
            File.WriteAllText(temp,payload,new UTF8Encoding(false));
            if(File.Exists(request)&&File.GetLastWriteTimeUtc(request)<DateTime.UtcNow.AddSeconds(-60))
                File.Delete(request);
            File.Move(temp,request);
            published=true;
            await Task.Run(autoTask);
            bool acknowledged=false;
            var timer=Stopwatch.StartNew();
            while(timer.ElapsedMilliseconds<20000)
            {
                state=Read();
                CheckStartup(state,ref acknowledged);
                if(state.phase=="on")
                {
                    if(String.Equals(state.autoPath,profile.Path,StringComparison.OrdinalIgnoreCase))return;
                    throw new InvalidOperationException("Уже включён другой игровой сеанс.");
                }
                if(state.phase!="off"&&state.phase!="transition"&&state.phase!="starting")throw new InvalidOperationException(state.detail);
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
        if(state.unconfirmedReturn)throw new InvalidOperationException(state.detail);
        if((enable && state.phase=="on")||(!enable && (state.phase=="off"||state.phase=="missing"||state.sessionEnded)))return;
        if(enable && state.phase!="off")throw new InvalidOperationException(state.detail.Length>0?state.detail:"Дождись завершения предыдущей операции.");
        if(!enable && !state.canStop)throw new InvalidOperationException(state.detail.Length>0?state.detail:"Модуль меняет состояние. Повтори через несколько секунд.");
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
        bool acknowledged=false;
        var timer=Stopwatch.StartNew();
        while(timer.ElapsedMilliseconds<20000)
        {
            state=Read();
            if(enable)CheckStartup(state,ref acknowledged);
            if(enable?state.phase=="on":state.phase=="off"||state.phase=="missing"||state.sessionEnded||state.unconfirmedReturn)
            {
                try {if(token!=null && File.Exists(flag) && File.ReadAllText(flag)==token) File.Delete(flag);}
                catch(FileNotFoundException){} // The worker consumed the stop signal.
                if(state.unconfirmedReturn)throw new InvalidOperationException(state.detail);
                return;
            }
            if(state.unconfirmedReturn||state.phase=="recovery"||(state.phase=="error"&&(enable||!state.canStop))||(enable && state.phase=="missing"))
            {
                try {if(token!=null&&File.Exists(flag)&&File.ReadAllText(flag)==token)File.Delete(flag);}
                catch(FileNotFoundException){}
                throw new InvalidOperationException(state.detail);
            }
            await Task.Delay(250);
        }
        throw new IOException(enable?"Игровой модуль не подтвердил включение. Проверь его журнал.":"Модуль не подтвердил возврат настроек. Запрос выключения отправлен.");
    }
}
