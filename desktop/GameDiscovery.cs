using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;
using System.Threading;

// The BAT supplies the same library locations and known EXE names to both clients.
// Never start an executable or infer consent to create an automatic profile.
internal static class GameDiscovery
{
    internal sealed class Folder
    {
        public string Path {get;set;}
        public string Title {get;set;}
        public string Source {get;set;}
        public string Launch {get;set;}
    }
    internal sealed class Inventory
    {
        public Folder[] folders {get;set;}
        public string[] names {get;set;}
        public int issues {get;set;}
    }
    internal sealed class Match
    {
        public string title {get;set;}
        public string source {get;set;}
        public string path {get;set;}
    }
    internal sealed class Result
    {
        public Match[] items {get;set;}
        public Match[] unrecognized {get;set;}
        public int issues {get;set;}
        public bool limited {get;set;}
        public int folders {get;set;}
        internal string Select(string requested)
        {
            var item=items.SingleOrDefault(x=>comparer.Equals(x.path,requested));
            if(item==null||!GameLibrary.IsExe(item.path)||!File.Exists(item.path)||!Local(new FileInfo(item.path)))
                throw new InvalidDataException("Игры уже нет в результатах. Повтори поиск или выбери файл вручную.");
            return item.path;
        }
        internal string SelectFolder(string requested)
        {
            var item=unrecognized.SingleOrDefault(x=>comparer.Equals(x.path,requested));
            if(item==null||!Directory.Exists(item.path)||!Local(new DirectoryInfo(item.path)))
                throw new InvalidDataException("Папка игры недоступна. Повтори поиск или выбери файл вручную.");
            return item.path;
        }
    }
    private static readonly StringComparer comparer=StringComparer.OrdinalIgnoreCase;
    private static readonly Regex excluded=new Regex("launcher|bootstrap|crash|helper|unins|redist|setup|installer|anticheat|anti-cheat|battleye|prereq|reporter|server$",RegexOptions.IgnoreCase|RegexOptions.CultureInvariant);
    private static readonly Regex skipDirectory=new Regex(@"^(_CommonRedist|Redist|DirectX|Engine|EasyAntiCheat|BattlEye|node_modules|Steamworks Shared|\.egstore)$",RegexOptions.IgnoreCase|RegexOptions.CultureInvariant);
    private static bool Local(FileSystemInfo value)
    {
        string p=value.FullName;
        if(p.Length<4||p[1]!=':'||p[2]!='\\'||!Char.IsLetter(p[0])||new DriveInfo(p.Substring(0,3)).DriveType!=DriveType.Fixed)return false;
        if((value.Attributes&FileAttributes.ReparsePoint)!=0)return false;
        var parent=value is DirectoryInfo?((DirectoryInfo)value).Parent:((FileInfo)value).Directory;
        for(;parent!=null;parent=parent.Parent)
            if((parent.Attributes&FileAttributes.ReparsePoint)!=0)return false;
        return true;
    }
    private static string Title(Folder game,string exe)
    {
        switch(exe.ToLowerInvariant())
        {
            case "dota2.exe":return "Dota 2";
            case "cs2.exe":return "Counter-Strike 2";
            case "tslgame.exe":return "PUBG: Battlegrounds";
            case "r5apex.exe":case "r5apex_dx12.exe":return "Apex Legends";
            case "valorant-win64-shipping.exe":return "VALORANT";
        }
        var name=String.IsNullOrWhiteSpace(game.Title)?Path.GetFileNameWithoutExtension(exe):game.Title.Trim();
        name=Regex.Replace(name,@"[\p{Cc}\p{Cf}]"," ");
        return name.Length>120?name.Substring(0,120):name;
    }
    private static string Slug(string name)
    {
        return Regex.Replace(name??"",@"[^\p{L}\d]","").ToLowerInvariant();
    }
    private static string RelativeLaunch(string value)
    {
        string path=(value??"").Replace('/','\\');
        if(path.StartsWith(@".\",StringComparison.Ordinal))path=path.Substring(2);
        if(path.Contains(":")||path.StartsWith("\\",StringComparison.Ordinal)||path.Split('\\').Contains(".."))return "";
        return path;
    }
    internal static Result Find(Inventory inventory,CancellationToken cancel)
    {
        cancel.ThrowIfCancellationRequested();
        if(inventory==null||inventory.folders==null||inventory.names==null)throw new InvalidDataException("Не удалось прочитать список игр.");
        var known=new HashSet<string>(inventory.names,comparer);
        var found=new Dictionary<string,Match>(comparer);
        var unrecognized=new List<Match>();
        var visited=new HashSet<string>(comparer);
        var result=new Result{issues=inventory.issues};
        int remaining=24000;
        foreach(var game in inventory.folders)
        {
            cancel.ThrowIfCancellationRequested();
            if(remaining<=0||found.Count>=300){result.limited=true;break;}
            if(game==null||String.IsNullOrEmpty(game.Path)||game.Path.Length<4||game.Path[1]!=':'||game.Path[2]!='\\'){result.issues++;continue;}
            string root;
            var queue=new Queue<Tuple<DirectoryInfo,int>>();
            try
            {
                var dir=new DirectoryInfo(game.Path);
                if(!dir.Exists||dir.Parent==null||!Local(dir)){result.issues++;continue;}
                root=dir.FullName.TrimEnd('\\')+"\\";
                if(!visited.Add(root))continue;
                result.folders++;
                queue.Enqueue(Tuple.Create(dir,0));
            }
            catch(Exception){result.issues++;continue;}
            int before=found.Count;
            string launch=RelativeLaunch(game.Launch);
            var folder=queue.Peek().Item1;
            var folderName=Slug(folder.Name);
            int budget=800;
            bool incomplete=false;
            while(queue.Count>0)
            {
                cancel.ThrowIfCancellationRequested();
                if(remaining--<=0||budget--<=0||found.Count>=300){result.limited=true;break;}
                var next=queue.Dequeue();
                try
                {
                    if((next.Item1.Attributes&FileAttributes.ReparsePoint)!=0){incomplete=true;continue;}
                    foreach(var f in next.Item1.EnumerateFiles("*.exe"))
                    {
                        cancel.ThrowIfCancellationRequested();
                        if(found.Count>=300){result.limited=true;break;}
                        var baseName=Path.GetFileNameWithoutExtension(f.Name);
                        if(!GameLibrary.IsExe(f.FullName)||(f.Attributes&FileAttributes.ReparsePoint)!=0||excluded.IsMatch(baseName))continue;
                        // Match an Epic command only against a file we reached inside its game folder.
                        if(!known.Contains(f.Name)&&!comparer.Equals(launch,f.FullName.Substring(root.Length))&&
                            !baseName.EndsWith("-Win64-Shipping",StringComparison.OrdinalIgnoreCase)&&
                            (folderName.Length<3||Slug(baseName)!=folderName))continue;
                        found[f.FullName]=new Match{title=Title(game,f.Name),path=f.FullName,source=game.Source};
                    }
                    if(next.Item2>=5)continue;
                    foreach(var dir in next.Item1.EnumerateDirectories())
                    {
                        cancel.ThrowIfCancellationRequested();
                        if(queue.Count>=budget||queue.Count>=remaining){result.limited=true;break;}
                        if((dir.Attributes&FileAttributes.ReparsePoint)!=0||skipDirectory.IsMatch(dir.Name))continue;
                        queue.Enqueue(Tuple.Create(dir,next.Item2+1));
                    }
                }
                catch(OperationCanceledException){throw;}
                catch(Exception){incomplete=true;}
            }
            if(incomplete)result.issues++;
            if(found.Count==before)
            {
                if(unrecognized.Count<200)
                    unrecognized.Add(new Match{path=folder.FullName,title=Title(game,folder.Name+".exe"),source=game.Source});
                else result.limited=true;
            }
        }
        result.items=found.Values.OrderBy(x=>x.title,StringComparer.CurrentCultureIgnoreCase).ThenBy(x=>x.path,comparer).ToArray();
        result.unrecognized=unrecognized.OrderBy(x=>x.title,StringComparer.CurrentCultureIgnoreCase).ThenBy(x=>x.path,comparer).ToArray();
        return result;
    }
}
