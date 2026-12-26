using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using System.Web.Script.Serialization;

// No UI, scheduler, process enumeration, hardware scan, registry access or game.
internal static class NativeRegressionTests
{
    static int checks, failures;
    static readonly JavaScriptSerializer json=new JavaScriptSerializer();
    static void Check(bool test,string name)
    {
        checks++;
        if(!test)failures++;
        Console.WriteLine((test?"PASS ":"FAIL ")+name);
    }
    static bool Blocked(Action work)
    {
        try {work();return false;}
        catch(IOException){return true;}
        catch(UnauthorizedAccessException){return true;}
    }
    static string FakeGame(string folder,string name)
    {
        Directory.CreateDirectory(folder);
        var path=Path.Combine(folder,name+".exe");
        File.WriteAllText(path,"Plain-text fixture only");
        return path;
    }
    static void TestMutation(string root,bool relocate)
    {
        string folder=Path.Combine(root,relocate?"move":"forget");
        string a=FakeGame(folder,"Original"),b=FakeGame(folder,"Next");
        var games=new GameLibrary(folder,folder);
        var library=Path.Combine(folder,"library.json");
        var preferences=Path.Combine(folder,"profiles.json");
        games.ChangePath(null,a);
        games.Set(a,new GamePreferences{enabled=true,power=true,downloads=true,close=true});
        byte[] before=File.ReadAllBytes(preferences);
        byte[] beforeBackup=File.ReadAllBytes(preferences+".bak");
        string operation=relocate?"move":"forget";
        using(var held=File.Open(library,FileMode.Open,FileAccess.Read,FileShare.Read))
            Check(Blocked(()=>games.ChangePath(a,relocate?b:null)),operation+" refused when library cannot be replaced");
        Check(games.Paths().SequenceEqual(new[]{a}),operation+" kept old path");
        Check(File.ReadAllBytes(preferences).SequenceEqual(before),operation+" kept original preferences byte-for-byte");
        Check(File.Exists(preferences+".bak")&&File.ReadAllBytes(preferences+".bak").SequenceEqual(beforeBackup),operation+" retained previous backup");
        Check(games.AutomaticPaths().SequenceEqual(new[]{a})&&!games.Get(b).enabled,operation+" kept original opt-in");
        Check(!Directory.EnumerateFiles(folder,"*.tmp").Any(),operation+" left no staged files");
        Check(!Directory.EnumerateFiles(folder,"*.previous").Any(),operation+" left no recovery file");
        games.Set(a,new GamePreferences{enabled=true,power=true,downloads=true,close=true});
        byte[] beforeRetry=File.ReadAllBytes(preferences);
        games.ChangePath(a,relocate?b:null);
        Check(File.ReadAllBytes(preferences+".bak").SequenceEqual(beforeRetry),operation+" promoted previous settings to backup on success");
        Check(!games.AutoProfiles().Any(),operation+" successful change deactivates original opt-in");
    }
    static void TestConcurrentEdit(string root)
    {
        string folder=Path.Combine(root,"lock");
        string a=FakeGame(folder,"Example");
        var games=new GameLibrary(folder,folder);
        games.ChangePath(null,a);
        using(var held=File.Open(Path.Combine(folder,"library.json.lock"),FileMode.OpenOrCreate,FileAccess.Write,FileShare.None))
            Check(Blocked(()=>games.Set(a,new GamePreferences{enabled=true})),"serializes profile writes and library changes");
    }
    static void TestOrphan(string root)
    {
        string folder=Path.Combine(root,"orphan");
        string a=FakeGame(folder,"Old"),b=FakeGame(folder,"New");
        var games=new GameLibrary(folder,folder);
        games.ChangePath(null,a);
        var file=Path.Combine(folder,"profiles.json");
        File.WriteAllText(file,json.Serialize(new Dictionary<string,GamePreferences>{{b,new GamePreferences{enabled=true,close=true}}}));
        Check(games.AutoProfiles().Length==0,"orphan is initially dormant");
        games.ChangePath(a,b);
        Check(games.AutoProfiles().Length==0&&!games.Get(b).enabled,"moving to a stale path requires renewed opt-in");
    }
    static void TestInitialWrite(string root)
    {
        string folder=Path.Combine(root,"first");
        string a=FakeGame(folder,"Initial"),b=FakeGame(folder,"Next");
        var games=new GameLibrary(folder,folder);
        var file=Path.Combine(folder,"library.json");
        File.WriteAllText(file,json.Serialize(new[]{a}));
        using(var held=File.Open(file,FileMode.Open,FileAccess.Read,FileShare.Read))
            Check(Blocked(()=>games.ChangePath(a,b)),"failed move with no previous profiles");
        Check(!File.Exists(Path.Combine(folder,"profiles.json")),"failed move creates no new preferences");
    }
    static async Task TestStop(string root)
    {
        string d=Directory.CreateDirectory(Path.Combine(root,"session")).FullName;
        var state=Path.Combine(d,"state.json");
        var journal=Path.Combine(d,"game.json");
        var flag=Path.Combine(d,"game-off.flag");
        File.WriteAllText(Path.Combine(d,"Игровой режим PLAYSIN.bat"),"# BOOST_AUTO_V1");
        File.WriteAllText(state,"{broken");
        bool running=true;int calls=0;
        var mode=new InstalledGameMode(d,()=>running,()=>calls++,()=>calls++,()=>calls++);
        File.WriteAllText(journal,json.Serialize(new {AutoPath=@"C:\text\sample.exe",ProcessId=7}));
        var s=mode.Read();
        Check(s.phase=="on"&&s.automatic&&s.detail.Length>0&&!s.supportsAuto,"active session still controllable with damaged settings");
        var stop=mode.SetAsync(false);
        Check(File.Exists(flag),"stop signal posted");
        File.Delete(journal);running=false;
        try {await stop;Check(true,"stop accepted after worker and journal disappeared");}
        catch(InvalidOperationException){Check(false,"stop accepted after worker and journal disappeared");}
        Check(mode.Read().phase=="error"&&!File.Exists(flag),"configuration error remains visible, owned stop flag gone");
        bool failed=false;
        try{await mode.SetAsync(true);}catch(InvalidOperationException){failed=true;}
        Check(failed&&calls==0,"no startup with invalid settings");
        File.WriteAllText(journal,"{}");
        failed=false;
        try{await mode.SetAsync(false);}catch(InvalidOperationException){failed=true;}
        Check(failed&&File.Exists(journal)&&calls==0,"do not treat a remaining journal as a confirmed stop");
    }
    static void TestDisplay(string root)
    {
        string folder=Path.Combine(root,"display"),a=FakeGame(folder,"Example");
        var games=new GameLibrary(folder,folder);
        var file=Path.Combine(folder,"library.json");
        var prefs=Path.Combine(folder,"profiles.json");
        File.WriteAllText(file,"{broken");
        bool readFailed=false;
        try{games.Paths();}catch(Exception){readFailed=true;}
        Check(readFailed,"damaged library still rejected by strict reader");
#if !BASELINE
        string warning;
        var paths=games.VisiblePaths(out warning);
        var view=json.Deserialize<Dictionary<string,object>>(json.Serialize(games.Snapshot(true)));
        Check((bool)view["pack"]&&((string)view["warning"]).Contains("library.json"),"BAT remains available even when library is damaged");
        Check(paths.Length==0&&Diagnostics.Library(paths,warning).level=="warn","only library check reports a warning");
        Check(File.ReadAllText(file)=="{broken","display did not rewrite the broken file");
        File.WriteAllText(file,json.Serialize(new[]{a}));
        File.WriteAllText(prefs,"{broken");
        view=json.Deserialize<Dictionary<string,object>>(json.Serialize(games.Snapshot(false)));
        Check(!(bool)view["pack"]&&((string)view["warning"]).Contains("profiles.json")&&json.Serialize(view["paths"])==json.Serialize(new[]{a}),"bad profiles preserve paths and correct BAT availability");
        Check(games.VisiblePaths(out warning).Length==1&&warning==""&&Diagnostics.Library(new[]{a},"").level=="ok","library readable despite profile issue");
        Check(Diagnostics.Library(new string[0],"").level=="info","valid empty library distinguished from corrupt library");
        File.Delete(prefs);
        games.Set(a,new GamePreferences{enabled=true});
        games.Set(a,new GamePreferences{enabled=true,power=true});
        using(var held=File.Open(prefs+".bak",FileMode.Open,FileAccess.Read,FileShare.Read))
            games.ChangePath(a,null);
        view=json.Deserialize<Dictionary<string,object>>(json.Serialize(games.Snapshot(false)));
        Check(games.Paths().Length==0&&((string)view["warning"]).Contains(".previous")&&
            Directory.EnumerateFiles(folder,"*.previous").Count()==1,"backup lock leaves a named recovery file and a visible warning after successful edit");
#endif
    }
    static int Main()
    {
        var root=AppDomain.CurrentDomain.BaseDirectory;
        TestMutation(root,true);TestMutation(root,false);TestOrphan(root);TestInitialWrite(root);TestConcurrentEdit(root);
        TestStop(root).GetAwaiter().GetResult();
        TestDisplay(root);
        Console.WriteLine("Passed "+(checks-failures)+"/"+checks);
        return failures==0?0:1;
    }
}
