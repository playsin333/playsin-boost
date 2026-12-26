using System;
using System.IO;
using System.Linq;
using System.Web.Script.Serialization;

#if WITH_PULSE
// Supply the partial type for Pulse.cs without constructing a window.
internal sealed partial class BoostWindow : System.Windows.Forms.Form {}
#endif

// Use a disposable library and fictitious backup files only. In particular,
// Diagnostics.Scan, real process discovery and scheduled tasks are never called.
internal static class LibraryTests
{
    private static readonly JavaScriptSerializer json=new JavaScriptSerializer();
    private static int checks;
    private sealed class HistoryView
    {
        public Change[] items {get;set;}
        public string warning {get;set;}
    }

    private static void Check(bool value,string label)
    {
        if(!value)throw new Exception(label);
        checks++;
    }
    private static void Raises<T>(Action action,string label) where T:Exception
    {
        try {action();}
        catch(T){checks++;return;}
        throw new Exception(label);
    }
    private static void Save(string file,object data)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(file));
        File.WriteAllText(file,json.Serialize(data));
    }
    private static string Game(string root,string group)
    {
        string folder=Path.Combine(root,group);
        Directory.CreateDirectory(folder);
        string path=Path.Combine(folder,"Game.exe");
        File.WriteAllText(path,"Game path fixture only");
        return path;
    }
    private static HistoryView History(GameLibrary library)
    {
        return json.Deserialize<HistoryView>(json.Serialize(library.History()));
    }

    public static int Main(string[] args)
    {
        string root=Path.Combine(Path.GetTempPath(),"playsin-library-"+Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(root);
        try
        {
            string data=Path.Combine(root,"playsin boost"),system=Path.Combine(root,"PLAYSIN333");
            TestProfiles(root,data,system);
            TestHistory(data,system);
            TestDiagnostics(system);
#if WITH_PULSE
            TestPulse(args.Contains("--read-pulse"));
#endif
            Check(Directory.GetFiles(root,"*.tmp",SearchOption.AllDirectories).Length==0,"no temporary writes left behind");
            Console.WriteLine("PASS: "+checks+" library, history and diagnostics checks.");
            return 0;
        }
        finally {Directory.Delete(root,true);}
    }
#if WITH_PULSE
    private static void TestPulse(bool readCounters)
    {
        var pulse=new Diagnostics.PulseSampler();
        long t=System.Diagnostics.Stopwatch.Frequency;
        Check(pulse.Sample(t,100,150,50)==null,"no result at startup");
        Check(pulse.Sample(2*t,150,200,100)==50,"kernel includes idle");
        Check(pulse.Sample(10*t,160,210,100)==0,"eight-second upper boundary");
        Check(pulse.Sample(18*t+1,160,250,150)==null,"discard long gap");
        Check(pulse.Sample(19*t,160,275,175)==100,"resume using fresh sample");
        Check(pulse.Sample(19*t,170,290,180)==null,"equal timestamp");
        Check(pulse.Sample(18*t,180,310,190)==null,"nonmonotonic time");
        Check(pulse.Sample(20*t,1,1,1)==null,"counter reset");
        Check(pulse.Sample(21*t,500,2,2)==null,"impossible idle delta");
        Check(pulse.Sample(22*t,500,2,2)==null,"no elapsed counter time");
        Check(pulse.Sample(23*t,500,UInt64.MaxValue,UInt64.MaxValue)==null,"overflowing counter sum");
        if(!readCounters)return;
        var live=new Diagnostics.PulseSampler();
        var initial=json.Deserialize<System.Collections.Generic.Dictionary<string,object>>(json.Serialize(live.Read()));
        Check(initial["cpu"]==null,"first real reading has no fabricated CPU load");
        System.Threading.Thread.Sleep(300);
        var sample=json.Deserialize<System.Collections.Generic.Dictionary<string,object>>(json.Serialize(live.Read()));
        Check(sample["cpu"]!=null&&Convert.ToInt32(sample["cpu"])>=0&&Convert.ToInt32(sample["cpu"])<=100,"live CPU counter range");
        Check(sample["ram"]!=null&&Convert.ToInt32(sample["ram"])>=0&&Convert.ToInt32(sample["ram"])<=100,"live memory counter range");
        Check(sample["free"]!=null&&Convert.ToDouble(sample["free"])>=0,"live available memory range");
        Console.WriteLine("PASS: Read-only GetSystemTimes and GlobalMemoryStatusEx counters returned valid data.");
    }
#endif
    private static void TestProfiles(string root,string data,string system)
    {
        var library=new GameLibrary(data,system);
        string legacy=Path.Combine(root,"Placing Boost","library.json");
        string current=Path.Combine(data,"library.json");
        string a=Game(root,"Моя игра"),b=Game(root,"Second"),moved=Game(root,"Новый путь");
        Check(library.Paths().Length==0&&library.AutoProfiles().Length==0,"empty library");
        Check(GameLibrary.IsExe(a)&&GameLibrary.IsExe(a.ToUpperInvariant()),"canonical local EXE");
        Check(!GameLibrary.IsExe("game.exe")&&!GameLibrary.IsExe(@"\\server\games\a.exe")&&
              !GameLibrary.IsExe(@"D:\Games\..\other.exe")&&!GameLibrary.IsExe(@"C:\games\tool.cmd")&&
              !GameLibrary.IsExe(@"C:\games\image.png:data.exe"),"reject non-local and non-canonical paths");
        Save(legacy,new[]{a,a.ToUpperInvariant()});
        var original=File.ReadAllText(legacy);
        Check(library.Paths().SequenceEqual(new[]{a})&&!File.Exists(current),"legacy names de-duplicated without modifying disk");
        Check(!library.Get(a).enabled&&!library.Get(a).power&&!library.Get(a).close,"automation defaults off");
        library.ChangePath(null,b);
        library.ChangePath(null,b.ToUpperInvariant());
        Check(library.Paths().SequenceEqual(new[]{a,b})&&File.ReadAllText(legacy)==original,"first edit migrates library, duplicate add is harmless");
        Check(json.Deserialize<string[]>(File.ReadAllText(current)).SequenceEqual(new[]{a,b}),"BAT-compatible path list");
        Raises<InvalidDataException>(()=>library.ChangePath(a,b),"cannot replace a different game");
        Raises<InvalidDataException>(()=>library.ChangePath(null,Path.Combine(root,"missing.exe")),"missing file rejected");
        Raises<InvalidDataException>(()=>library.Set(moved,new GamePreferences{enabled=true}),"cannot enable unregistered games");
        library.Set(a,new GamePreferences{enabled=true,power=true,downloads=false,close=true});
        library.Set(b,new GamePreferences{enabled=false,power=false,downloads=true,close=false});
        library=new GameLibrary(data,system);
        var active=library.AutoProfiles().Single();
        Check(active.Path==a&&active.Power&&!active.Downloads&&active.Close,"only opted-in settings persisted");
        Check(active.ClosePrograms==null&&!active.Eco,"existing profile inherits the module list without EcoQoS");
        library.Set(a,new GamePreferences{enabled=true,power=true,close=true,closePrograms=new[]{"Spotify"},eco=true});
        active=library.AutoProfiles().Single();
        Check(active.ClosePrograms.SequenceEqual(new[]{"Spotify"})&&active.Eco,"per-game list and EcoQoS persisted");
        Check(library.Get(b).closePrograms==null&&!library.Get(b).eco,"no leakage to a different profile");
        Check(library.Get(a.ToUpperInvariant()).close&&library.AutomaticPaths().SequenceEqual(new[]{a}),"case-insensitive lookup");
        Check(!library.Get(b).enabled&&library.Get(b).downloads,"disabled profile keeps preferences");
        File.Delete(a);
        Check(library.Paths().Contains(a),"relocation possible for a missing original file");
        library.ChangePath(a,moved);
        Check(library.Paths().SequenceEqual(new[]{moved,b})&&!library.Get(a).enabled,"replace missing EXE in place");
        Check(library.Get(moved).power&&library.Get(moved).close&&!library.Get(moved).enabled&&library.AutoProfiles().Length==0,
            "new file keeps preferences but requires renewed opt-in");
        library.Set(moved,new GamePreferences{enabled=true,downloads=true});
        library.ChangePath(moved,null);
        Check(library.AutomaticPaths().Length==0&&!library.Get(moved).enabled&&library.Paths().SequenceEqual(new[]{b}),"remove entry and automation");
        Check(File.Exists(moved)&&File.Exists(b),"remove does not delete EXEs");
        Check(File.Exists(current+".bak")&&json.Deserialize<string[]>(File.ReadAllText(current+".bak")).Contains(moved),"previous library retained");
        library.ChangePath(null,moved);
        Check(!library.Get(moved).enabled&&!library.Get(moved).downloads,"re-adding does not restore stale auto settings");
        Save(current,new[]{"relative.exe"});
        Raises<InvalidDataException>(()=>library.Paths(),"reject malformed saved path");
        Save(current,new[]{moved});
        Save(Path.Combine(data,"profiles.json"),new System.Collections.Generic.Dictionary<string,GamePreferences>{
            {b,new GamePreferences{enabled=true}}
        });
        Check(library.AutoProfiles().Length==0,"profiles not in library cannot launch");
    }

    private static void TestHistory(string data,string system)
    {
        var library=new GameLibrary(data,system);
        string local=Path.Combine(data,"history.json"),console=Path.Combine(data,"console-history.json");
        string machine=Path.Combine(system,"history.json");
        Check(History(library).items.Length==0,"empty history");
        Save(machine,new ChangeList{schema=1,items=new[]{new Change{at=10,title="System"}}});
        Save(console,new ChangeList{schema=1,items=new[]{new Change{at=20,title="Console"}}});
        library.Record("game","Смена профиля",new string('x',1100),@"C:\games\test.exe","error");
        var view=History(library);
        Check(view.warning==""&&view.items.Select(x=>x.title).SequenceEqual(new[]{"Смена профиля","Console","System"}),"newest first across all journals");
        var entry=view.items.First();
        Check(entry.detail.Length==1024&&entry.outcome=="error"&&entry.game==@"C:\games\test.exe"&&entry.category=="game","history metadata and detail cap");
        Save(local,new ChangeList{schema=1,items=Enumerable.Range(1,300).Reverse().Select(i=>new Change{at=i,title="Existing "+i}).ToArray()});
        library.Record("mode","Newest","Started");
        var saved=json.Deserialize<ChangeList>(File.ReadAllText(local));
        Check(saved.items.Length==300&&saved.items.First().title=="Newest"&&saved.items.Last().at==2,"history bounded without losing latest event");
        File.WriteAllText(local,"{broken");
        library.Record("game","Should not overwrite","Read error");
        view=History(library);
        Check(File.ReadAllText(local)=="{broken"&&view.warning.Length>0&&view.items.Length==2,"unreadable local history preserved, healthy journals still shown");
        Save(machine,new ChangeList{schema=1,items=new[]{new Change{at=-1,title="Invalid"}}});
        Check(History(library).items.Single().title=="Console","invalid timestamps ignored with a warning");
    }

    private static void TestDiagnostics(string system)
    {
        const long gb=1073741824L;
        Check(Diagnostics.Disk(9*gb,100*gb).level=="warn"&&Diagnostics.Disk(10*gb,100*gb).level=="ok","disk threshold at ten percent");
        Check(Diagnostics.Disk(19*gb,1000*gb).level=="warn"&&Diagnostics.Disk(20*gb,1000*gb).level=="ok","disk threshold capped at twenty GiB");
        Raises<IOException>(()=>Diagnostics.Disk(-1,500),"invalid disk availability");
        Raises<IOException>(()=>Diagnostics.Disk(0,0),"unknown disk size");
        Check(Diagnostics.Refresh(59,60).level=="ok"&&Diagnostics.Refresh(60,64).level=="ok","display rounding tolerance");
        Check(Diagnostics.Refresh(60,65).level=="warn"&&Diagnostics.Refresh(60,144).level=="warn","higher refresh available");
        Check(Diagnostics.ProcessorSample(20,35,65).level=="ok","kernel counter includes idle time");
        Check(Diagnostics.ProcessorSample(10,25,75).level=="warn","processor threshold");
        Raises<InvalidDataException>(()=>Diagnostics.ProcessorSample(0,0,0),"no sample interval");
        Raises<InvalidDataException>(()=>Diagnostics.ProcessorSample(10,2,2),"invalid CPU sample");
        Raises<InvalidDataException>(()=>Diagnostics.Refresh(0,60),"unknown refresh rate");
        Raises<InvalidDataException>(()=>Diagnostics.Refresh(144,60),"inconsistent display modes");
        string state=Path.Combine(system,"state.json"),registry=Path.Combine(system,"registry.json");
        Check(Diagnostics.Backup(system).level=="info","not installed");
        Save(registry+".bak",new {Items=new object[0]});
        Check(Diagnostics.Backup(system).level=="warn","only registry.bak remains");
        File.Delete(registry+".bak");
        Save(state+".bak",new {Product="BOOST"});
        Check(Diagnostics.Backup(system).level=="warn","orphaned rollback file");
        Save(state,new {Product="BOOST",Version="3.1",RolledBack=false,Created="2026-01-01",Runs=new[]{"2026-01-01"},RunStatus="Completed"});
        Check(Diagnostics.Backup(system).level=="warn","missing registry backup");
        Save(registry,new {Items=new object[0]});
        Check(Diagnostics.Backup(system).level=="ok","completed installation");
        foreach(var stamps in new[]{new string[0],new[]{"not-a-date"}})
        {
            Save(state,new {Product="BOOST",Version="3.1",RolledBack=false,Created="2026-01-01",Runs=stamps});
            Check(Diagnostics.Backup(system).level=="warn","unusable run history");
        }
        Save(state,new {Product="BOOST",Version="4.0",RolledBack=false,Created="2026-01-01",Runs=new[]{"2026-01-01"}});
        Check(Diagnostics.Backup(system).level=="warn","incompatible version");
        foreach(var status in new[]{"Applying","Prepared","Failed"})
        {
            Save(state,new {Product="BOOST",Version="3.1",RolledBack=false,Created="2026-01-01",Runs=new[]{"2026-01-01"},RunStatus=status});
            Check(Diagnostics.Backup(system).level=="warn","incomplete run: "+status);
        }
        Save(state,new {Product="BOOST",Version="3.1",RolledBack=true,Created="2026-01-01",Runs=new[]{"2026-01-01"}});
        Check(Diagnostics.Backup(system).level=="info","rolled back installation");
        Save(registry,new {Items=new[]{new {Path=@"HKCU\Test",Name="",Existed=false,NewKind="DWord",NewValue=0}}});
        Check(Diagnostics.Backup(system).level=="info","valid registry entry");
        Save(registry,new {Items=new[]{new {Path=@"HKCU\Test",Name="",Existed=false,NewKind="DWord"}}});
        Check(Diagnostics.Backup(system).level=="warn","registry entry requires new value");
        Save(registry,new {Items=new[]{new {Path=@"HKCU\Test"}}});
        Check(Diagnostics.Backup(system).level=="warn","incomplete registry entry");
        Save(registry,new {Items="unexpected"});
        Check(Diagnostics.Backup(system).level=="warn","registry backup requires an array");
        File.WriteAllText(state,"{broken");
        Check(Diagnostics.Backup(system).level=="warn"&&File.ReadAllText(state)=="{broken","damaged backup reported without repair");
    }
}
