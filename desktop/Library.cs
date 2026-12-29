using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Web.Script.Serialization;

internal sealed class PackStatus
{
    public string state {get;set;}
    public string detail {get;set;}
    public string folder {get;set;}
    public string version {get;set;}
    internal static PackStatus Check(string path,byte[] expected,string version)
    {
        var result=new PackStatus{folder=Path.GetDirectoryName(path),version=version};
        try
        {
            using(var file=File.OpenRead(path))
            using(var sha=SHA256.Create())
            {
                bool ok=sha.ComputeHash(file).SequenceEqual(expected);
                result.state=ok?"ready":"mismatch";
                result.detail=ok?"Комплект проверен.":"BAT отличается от комплекта "+version+". Распакуй EXE и BAT из одного архива.";
            }
        }
        catch(Exception ex)
        {
            if(ex is FileNotFoundException||ex is DirectoryNotFoundException)
            {
                result.state="missing";result.detail="Рядом с приложением нет BAT. Распакуй весь комплект "+version+".";
            }
            else if(ex is IOException||ex is UnauthorizedAccessException||ex is System.Security.SecurityException)
            {
                result.state="unreadable";result.detail="Не удалось прочитать BAT. Проверь доступ к файлу и повтори проверку.";
            }
            else throw;
        }
        return result;
    }
}

internal sealed class ProfileResult
{
    public object values {get;set;}
    public GamePreferences options {get;set;}
    public List<string> changes {get;private set;}
    public List<string> applied {get;private set;}
    public string warning {get;private set;}
    public bool partial {get;private set;}
    internal ProfileResult(){changes=new List<string>();applied=new List<string>();warning="";}
    internal void Saved(string field,string detail){applied.Add(field);changes.Add(detail);}
    internal void Failed(string message)
    {
        if(applied.Count==0)throw new InvalidOperationException(message);
        partial=true;
        warning=(warning+"\n"+message).Trim();
    }
    internal void ReadBack(Func<object> readValues,Func<GamePreferences> readOptions,string historyWarning)
    {
        try {values=readValues();}
        catch(Exception ex){Failed("Не удалось перечитать профиль. "+ex.GetBaseException().Message);}
        try {options=readOptions();}
        catch(Exception ex){Failed("Не удалось перечитать автопрофиль. "+ex.GetBaseException().Message);}
        if(!String.IsNullOrEmpty(historyWarning))warning=(warning+"\n"+historyWarning).Trim();
    }
}

internal sealed class GamePreferences
{
    public bool enabled {get;set;}
    public bool power {get;set;}
    public bool downloads {get;set;}
    public bool close {get;set;}
    // null inherits the module's list. Older profiles have no such field.
    public string[] closePrograms {get;set;}
    public bool eco {get;set;}
    public bool keepBrowsers {get;set;}
    public AutoSkip skip {get;set;}
    internal string Describe()
    {
        if(!enabled)return "Автоматический режим выключен";
        var parts=new List<string>();
        if(power)parts.Add("питание");
        if(downloads)parts.Add("ограничение загрузок");
        if(close)parts.Add(closePrograms==null?"общий список закрытия":"попросить закрыться "+String.Join(", ",closePrograms));
        if(eco)parts.Add(keepBrowsers?"EcoQoS без браузеров":"EcoQoS для фоновых программ");
        return "Автоматический режим включён · "+(parts.Count==0?"только отслеживание":String.Join(", ",parts));
    }
}

internal sealed class GameSessionSummary
{
    public bool partial {get;set;}
    public string note {get;set;}
    public string[] skipped {get;set;}
    public Dictionary<string,string> actions {get;set;}
    public Dictionary<string,string> returned {get;set;}
    public Dictionary<string,string> issues {get;set;}
}
internal sealed class Change
{
    public long at {get;set;}
    public string category {get;set;}
    public string title {get;set;}
    public string detail {get;set;}
    public string game {get;set;}
    public string outcome {get;set;}
    public string sessionId {get;set;}
    public string stage {get;set;}
    public long? durationSeconds {get;set;}
    public Change[] events {get;set;}
    public GameSessionSummary summary {get;set;}
}
internal sealed class ChangeList
{
    public int schema {get;set;}
    public Change[] items {get;set;}
}

// Local files only. Keep the path array compatible with the console and older versions.
internal sealed class GameLibrary
{
    private readonly string folder, library, legacy, preferences, history, systemRoot;
    private JavaScriptSerializer json {get{return new JavaScriptSerializer();}}
    private readonly object historyGate=new object();
    private static readonly StringComparer comparer=StringComparer.OrdinalIgnoreCase;
    private static readonly DateTime epoch=new DateTime(1970,1,1,0,0,0,DateTimeKind.Utc);
    internal string historyWarning="";
    private string backupWarning="";
    internal GameLibrary(string data,string systemFolder)
    {
        folder=data; systemRoot=systemFolder;
        library=Path.Combine(data,"library.json");
        legacy=Path.Combine(Path.GetDirectoryName(data),"Placing Boost","library.json");
        preferences=Path.Combine(data,"profiles.json");
        history=Path.Combine(data,"history.json");
    }
    private T Read<T>(string file)
    {
        return json.Deserialize<T>(ReadSnapshotText(file));
    }
    internal static string ReadSnapshotText(string file)
    {
        // A reader should keep its old snapshot without blocking atomic publication.
        using(var stream=new FileStream(file,FileMode.Open,FileAccess.Read,FileShare.Read|FileShare.Delete))
        {
            if(stream.Length>2*1024*1024)throw new InvalidDataException("Слишком большой файл "+Path.GetFileName(file));
            using(var reader=new StreamReader(stream,Encoding.UTF8))return reader.ReadToEnd();
        }
    }
    internal static void ReplaceSnapshot(string tmp,string file,string previous,Action<int> wait)
    {
        var original=new FileInfo(file);
        long length=original.Length;
        DateTime changed=original.LastWriteTimeUtc;
        for(int attempt=0;;attempt++)
        {
            try {File.Replace(tmp,file,previous);return;}
            catch(IOException ex)
            {
                // Brief sharing/lock conflicts on the main file or its .bak.
                // Never fall back to deleting the backup or a non-atomic copy.
                int code=ex.HResult&0xffff;
                if(attempt>=3||(code!=32&&code!=33&&code!=1175))throw;
                wait(20<<attempt);
                var now=new FileInfo(file);
                if(!File.Exists(tmp)||!now.Exists||now.Length!=length||now.LastWriteTimeUtc!=changed)throw;
            }
        }
    }
    internal static void WriteAtomic(string file,string content,string previous=null)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(file));
        string tmp=file+"."+Guid.NewGuid().ToString("N")+".tmp";
        try
        {
            File.WriteAllText(tmp,content,new UTF8Encoding(false));
            if(File.Exists(file))ReplaceSnapshot(tmp,file,previous??file+".bak",Thread.Sleep);
            else File.Move(tmp,file);
        }
        finally {if(File.Exists(tmp))File.Delete(tmp);}
    }
    internal static bool IsExe(string path)
    {
        return !String.IsNullOrWhiteSpace(path) && path.Length>=7 && Char.IsLetter(path[0]) &&
            path[1]==':' && path[2]=='\\' && path.IndexOf(':',2)<0 &&
            comparer.Equals(Path.GetExtension(path),".exe") && comparer.Equals(Path.GetFullPath(path),path);
    }
    internal string[] Paths()
    {
        var file=File.Exists(library)?library:legacy;
        if(!File.Exists(file))return new string[0];
        var paths=Read<string[]>(file);
        if(paths==null||paths.Any(p=>!IsExe(p)))throw new InvalidDataException("Проверь library.json. В списке есть неверный путь к игре.");
        return paths.Distinct(comparer).ToArray();
    }
    private Dictionary<string,GamePreferences> Settings()
    {
        if(!File.Exists(preferences))return new Dictionary<string,GamePreferences>(comparer);
        var map=Read<Dictionary<string,GamePreferences>>(preferences);
        if(map==null||map.Any(e=>!IsExe(e.Key)||e.Value==null))throw new InvalidDataException("Не удалось прочитать profiles.json.");
        return new Dictionary<string,GamePreferences>(map,comparer);
    }
    internal GamePreferences Get(string path)
    {
        GamePreferences value;
        return Settings().TryGetValue(path,out value)?value:new GamePreferences();
    }
    internal AutoGameProfile[] AutoProfiles()
    {
        return AutoProfiles(Paths(),Settings());
    }
    private static AutoGameProfile[] AutoProfiles(string[] paths,Dictionary<string,GamePreferences> settings)
    {
        return paths.Where(p=>settings.ContainsKey(p)&&settings[p].enabled).Select(p=>new AutoGameProfile{
            Path=p,Power=settings[p].power,Downloads=settings[p].downloads,Close=settings[p].close,
            ClosePrograms=settings[p].closePrograms,Eco=settings[p].eco,KeepBrowsers=settings[p].keepBrowsers,Skip=settings[p].skip
        }).ToArray();
    }
    internal void SetSkipNext(string path,bool enabled,long requestedAt)
    {
        if(requestedAt<=0)throw new ArgumentOutOfRangeException("requestedAt");
        Directory.CreateDirectory(folder);
        using(var gate=new FileStream(library+".lock",FileMode.OpenOrCreate,FileAccess.Write,FileShare.None))
        {
            var map=Settings();
            GamePreferences game;
            if(!Paths().Contains(path,comparer)||!map.TryGetValue(path,out game)||!game.enabled)
                throw new InvalidDataException("Сначала сохрани включённый автопрофиль игры.");
            var current=game.skip;
            if(enabled==(current!=null&&current.after>0))return;
            var active=current==null?null:current.active;
            game.skip=enabled||active!=null?new AutoSkip{after=enabled?requestedAt:0,active=active}:null;
            WriteAtomic(preferences,json.Serialize(map));
        }
    }
    // The common case does no file I/O. Only publish confirmed transitions,
    // with the same lock used by profile edits, relocation and removal.
    internal AutoGameProfile[] ObserveSkips(AutoGameProfile[] profiles,GameProcessScan scan)
    {
        Dictionary<string,AutoSkip> changes=null;
        foreach(var profile in profiles)
        {
            if(profile.Skip==null)continue;
            var next=profile.Skip.Observe(profile.Path,scan);
            if(ReferenceEquals(next,profile.Skip))continue;
            if(changes==null)changes=new Dictionary<string,AutoSkip>(comparer);
            changes.Add(profile.Path,next);
        }
        if(changes==null)return profiles;
        using(var gate=new FileStream(library+".lock",FileMode.OpenOrCreate,FileAccess.Write,FileShare.None))
        {
            var paths=Paths();
            var map=Settings();
            foreach(var profile in profiles)
            {
                AutoSkip next;
                if(!changes.TryGetValue(profile.Path,out next))continue;
                GamePreferences saved;
                if(!paths.Contains(profile.Path,comparer)||!map.TryGetValue(profile.Path,out saved)||!saved.enabled||!profile.Skip.Same(saved.skip))
                    throw new InvalidOperationException("Параметры автопрофиля изменились. Повторяем проверку.");
                saved.skip=next;
            }
            WriteAtomic(preferences,json.Serialize(map));
            return AutoProfiles(paths,map);
        }
    }
    internal string[] AutomaticPaths()
    {
        var settings=Settings();
        return Paths().Where(p=>settings.ContainsKey(p)&&settings[p].enabled).ToArray();
    }
    // A damaged display source must not take unrelated console actions and diagnostics offline.
    // Mutations and automatic launch continue to use the strict readers above.
    internal string[] VisiblePaths(out string warning)
    {
        warning="";
        try {return Paths();}
        catch(Exception ex)
        {
            warning="Библиотека игр недоступна. Проверь library.json и его копию. "+ex.Message;
            return new string[0];
        }
    }
    internal object Snapshot(bool pack,PackStatus packStatus=null)
    {
        string warning;
        var paths=VisiblePaths(out warning);
        var automatic=new string[0];
        var skipNext=new string[0];
        if(warning.Length==0)
        {
            try
            {
                var map=Settings();
                automatic=paths.Where(p=>map.ContainsKey(p)&&map[p].enabled).ToArray();
                skipNext=automatic.Where(p=>map[p].skip!=null&&map[p].skip.after>0).ToArray();
            }
            catch(Exception ex){warning="Не удалось прочитать автопрофили. Проверь profiles.json. "+ex.Message;}
        }
        warning=String.Join("\n",new[]{warning,backupWarning,historyWarning}.Where(w=>w.Length>0));
        return new {paths,automatic,skipNext,pack,packStatus,warning};
    }
    internal void Set(string path,GamePreferences value)
    {
        Directory.CreateDirectory(folder);
        using(var gate=new FileStream(library+".lock",FileMode.OpenOrCreate,FileAccess.Write,FileShare.None))
        {
            if(!Paths().Contains(path,comparer))throw new InvalidDataException("Игра отсутствует в библиотеке.");
            var map=Settings();
            GamePreferences old;
            value.skip=value.enabled&&map.TryGetValue(path,out old)?old.skip:null;
            map[path]=value;
            WriteAtomic(preferences,json.Serialize(map));
        }
    }
    internal void ChangePath(string oldPath,string newPath)
    {
        Directory.CreateDirectory(folder);
        using(var gate=new FileStream(library+".lock",FileMode.OpenOrCreate,FileAccess.Write,FileShare.None))
        {
            var paths=Paths().ToList();
            var map=Settings();
            if(newPath!=null && (!IsExe(newPath)||!File.Exists(newPath)))throw new InvalidDataException("Выбери существующий локальный EXE игры.");
            if(newPath!=null && paths.Contains(newPath,comparer))
            {
                if(oldPath==null || comparer.Equals(oldPath,newPath))return;
                throw new InvalidDataException("Этот EXE уже есть в библиотеке.");
            }
            if(oldPath!=null)
            {
                int index=paths.FindIndex(p=>comparer.Equals(oldPath,p));
                if(index<0)throw new InvalidDataException("Запись уже удалена.");
                if(newPath==null)paths.RemoveAt(index);else paths[index]=newPath;
                if(newPath!=null)map.Remove(newPath); // Never inherit an orphaned opt-in.
                GamePreferences saved;
                if(map.TryGetValue(oldPath,out saved))
                {
                    map.Remove(oldPath);
                    if(newPath!=null){saved.enabled=false;saved.skip=null;map[newPath]=saved;}
                }
            }
            else if(newPath!=null){paths.Add(newPath);map.Remove(newPath);}
            // If either write fails, never arm a new path automatically.
            bool hadSettings=File.Exists(preferences);
            string undo=preferences+"."+Guid.NewGuid().ToString("N")+".previous";
            WriteAtomic(preferences,json.Serialize(map),undo);
            try {WriteAtomic(library,json.Serialize(paths));}
            catch(Exception writeError)
            {
                // WriteAtomic retained the previous bytes. The shared lock also covers Set().
                try
                {
                    if(hadSettings)File.Replace(undo,preferences,null);
                    else File.Delete(preferences);
                }
                catch(Exception rollbackError)
                {
                    throw new IOException("Список игр не сохранён. Проверь profiles.json"+
                        (hadSettings?" и "+Path.GetFileName(undo):"")+". "+
                        writeError.Message+" "+rollbackError.Message);
                }
                throw;
            }
            if(hadSettings)
            {
                string backup=preferences+".bak";
                try
                {
                    if(File.Exists(backup))File.Replace(undo,backup,null);
                    else File.Move(undo,backup);
                    backupWarning="";
                }
                catch(Exception ex)
                {
                    if(!(ex is IOException||ex is UnauthorizedAccessException))throw;
                    backupWarning="Игры сохранены. Предыдущая копия профилей осталась в "+Path.GetFileName(undo)+". "+ex.Message;
                }
            }
        }
    }
    private Change[] ReadEvents(string file)
    {
        if(!File.Exists(file))return new Change[0];
        ChangeList data=Read<ChangeList>(file);
        if(data==null||data.schema!=1||data.items==null||data.items.Any(e=>e==null||e.at<=0||e.at>253402300799999L||String.IsNullOrWhiteSpace(e.title)))
            throw new InvalidDataException("Не удалось прочитать журнал "+Path.GetFileName(file));
        return data.items;
    }
    internal void Record(string category,string title,string detail,string path="",string outcome="ok",string sessionId=null,string stage=null)
    {
        lock(historyGate)
        try
        {
            var change=new Change{at=(long)(DateTime.UtcNow-epoch).TotalMilliseconds,category=category,
                title=title,detail=detail.Length>1024?detail.Substring(0,1024):detail,game=path,outcome=outcome,
                sessionId=sessionId,stage=stage};
            var events=new[]{change}.Concat(ReadEvents(history)).Take(300).ToArray();
            WriteAtomic(history,json.Serialize(new ChangeList{schema=1,items=events}));
            historyWarning="";
        }
        catch(Exception ex){historyWarning="Не удалось дополнить историю. "+ex.Message;}
    }
    internal object History()
    {
        lock(historyGate)return HistorySnapshot();
    }
    internal static Change[] GroupSessions(IEnumerable<Change> entries)
    {
        var plain=new List<Change>();
        var sessions=new Dictionary<Guid,List<Change>>();
        foreach(var entry in entries)
        {
            Guid id;
            if((entry.category!="game"&&entry.category!="mode")||!Guid.TryParse(entry.sessionId,out id)||id==Guid.Empty)
            {
                plain.Add(entry);continue;
            }
            List<Change> session;
            if(!sessions.TryGetValue(id,out session))sessions[id]=session=new List<Change>();
            session.Add(entry);
        }
        foreach(var pair in sessions)
        {
            var events=pair.Value.OrderBy(e=>e.at).ToArray();
            var end=events.LastOrDefault(e=>e.stage=="end"&&e.category=="game")??events.LastOrDefault(e=>e.stage=="end");
            if(end==null)
            {
                if(events.Length==1){plain.Add(events[0]);continue;}
                var latest=events.Last();
                plain.Add(new Change{sessionId=pair.Key.ToString("N"),stage=latest.stage,category="mode",at=latest.at,
                    title=latest.title,detail=latest.detail,game=events.Select(e=>e.game).LastOrDefault(p=>!String.IsNullOrEmpty(p)),
                    outcome=events.Any(e=>e.outcome=="error")?"error":latest.outcome,events=events});
                continue;
            }
            var start=events.FirstOrDefault(e=>e.stage=="start");
            long? duration=end.durationSeconds;
            if(!duration.HasValue&&start!=null&&end.at>=start.at)duration=(end.at-start.at)/1000;
            plain.Add(new Change{sessionId=pair.Key.ToString("N"),stage="end",category="mode",at=end.at,
                title=end.title,detail=end.detail,game=String.IsNullOrEmpty(end.game)&&start!=null?start.game:end.game,
                outcome=events.Any(e=>e.outcome=="error")?"error":end.outcome,durationSeconds=duration,events=events,summary=end.summary});
        }
        return plain.OrderByDescending(c=>c.at).ToArray();
    }
    private object HistorySnapshot()
    {
        var entries=new List<Change>();
        var errors=new List<string>();
        if(historyWarning.Length>0)errors.Add(historyWarning);
        foreach(var file in new[]{history,Path.Combine(systemRoot,"history.json"),Path.Combine(folder,"console-history.json")})
        {
            try {entries.AddRange(ReadEvents(file));}
            catch(Exception ex){errors.Add("Журнал недоступен. "+ex.Message);}
        }
        return new {items=GroupSessions(entries),warning=String.Join("\n",errors)};
    }
}
