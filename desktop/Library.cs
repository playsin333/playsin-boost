using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Web.Script.Serialization;

internal sealed class GamePreferences
{
    public bool enabled {get;set;}
    public bool power {get;set;}
    public bool downloads {get;set;}
    public bool close {get;set;}
    internal string Describe()
    {
        if(!enabled)return "Автоматический режим выключен";
        var parts=new List<string>();
        if(power)parts.Add("питание");
        if(downloads)parts.Add("ограничение загрузок");
        if(close)parts.Add("штатное закрытие программ");
        return "Автоматический режим включён · "+(parts.Count==0?"только отслеживание":String.Join(", ",parts));
    }
}

internal sealed class Change
{
    public long at {get;set;}
    public string category {get;set;}
    public string title {get;set;}
    public string detail {get;set;}
    public string game {get;set;}
    public string outcome {get;set;}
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
    private readonly JavaScriptSerializer json=new JavaScriptSerializer();
    private static readonly StringComparer comparer=StringComparer.OrdinalIgnoreCase;
    private static readonly DateTime epoch=new DateTime(1970,1,1,0,0,0,DateTimeKind.Utc);
    internal string historyWarning="";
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
        if(new FileInfo(file).Length>2*1024*1024)throw new InvalidDataException("Слишком большой файл "+Path.GetFileName(file));
        return json.Deserialize<T>(File.ReadAllText(file));
    }
    internal static void WriteAtomic(string file,string content)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(file));
        string tmp=file+"."+Guid.NewGuid().ToString("N")+".tmp";
        try
        {
            File.WriteAllText(tmp,content,new UTF8Encoding(false));
            if(File.Exists(file))File.Replace(tmp,file,file+".bak");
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
        var settings=Settings();
        return Paths().Where(p=>settings.ContainsKey(p)&&settings[p].enabled).Select(p=>new AutoGameProfile{
            Path=p,Power=settings[p].power,Downloads=settings[p].downloads,Close=settings[p].close
        }).ToArray();
    }
    internal string[] AutomaticPaths()
    {
        var settings=Settings();
        return Paths().Where(p=>settings.ContainsKey(p)&&settings[p].enabled).ToArray();
    }
    internal void Set(string path,GamePreferences value)
    {
        if(!Paths().Contains(path,comparer))throw new InvalidDataException("Игра отсутствует в библиотеке.");
        var map=Settings();
        map[path]=value;
        WriteAtomic(preferences,json.Serialize(map));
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
                GamePreferences saved;
                if(map.TryGetValue(oldPath,out saved))
                {
                    map.Remove(oldPath);
                    if(newPath!=null){saved.enabled=false;map[newPath]=saved;}
                }
            }
            else if(newPath!=null){paths.Add(newPath);map.Remove(newPath);}
            // If either write fails, never arm a new path automatically.
            WriteAtomic(preferences,json.Serialize(map));
            WriteAtomic(library,json.Serialize(paths));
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
    internal void Record(string category,string title,string detail,string path="",string outcome="ok")
    {
        try
        {
            var change=new Change{at=(long)(DateTime.UtcNow-epoch).TotalMilliseconds,category=category,
                title=title,detail=detail.Length>1024?detail.Substring(0,1024):detail,game=path,outcome=outcome};
            var events=new[]{change}.Concat(ReadEvents(history)).Take(300).ToArray();
            WriteAtomic(history,json.Serialize(new ChangeList{schema=1,items=events}));
            historyWarning="";
        }
        catch(Exception ex){historyWarning="Не удалось дополнить историю. "+ex.Message;}
    }
    internal object History()
    {
        var entries=new List<Change>();
        var errors=new List<string>();
        if(historyWarning.Length>0)errors.Add(historyWarning);
        foreach(var file in new[]{history,Path.Combine(systemRoot,"history.json"),Path.Combine(folder,"console-history.json")})
        {
            try {entries.AddRange(ReadEvents(file));}
            catch(Exception ex){errors.Add("Журнал недоступен. "+ex.Message);}
        }
        return new {items=entries.OrderByDescending(c=>c.at).ToArray(),warning=String.Join("\n",errors)};
    }
}
