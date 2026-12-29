using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading;
using System.Web.Script.Serialization;

// No application window, real games, live processes, clipboard or system settings.
internal static class Features34Tests
{
    private static int checks;
    private static void Check(bool value,string label){if(!value)throw new Exception(label);checks++;}
    private static void Reject<T>(Action action,string label) where T:Exception
    {
        try{action();}catch(T){checks++;return;}
        throw new Exception(label);
    }
    private static string Game(string folder,string file)
    {
        var path=Path.Combine(folder,file);
        Directory.CreateDirectory(Path.GetDirectoryName(path));
        File.WriteAllText(path,"fixture");
        return path;
    }
    private static void Search(string root)
    {
        var a=Path.Combine(root,"А","Dota 2");
        var b=Path.Combine(root,"Б","Dota 2");
        var epic=Path.Combine(root,"Epic");
        var riot=Path.Combine(root,"Riot");
        string first=Game(a,@"bin\win64\dota2.exe"),second=Game(b,"DOTA2.EXE");
        var launch=Game(epic,@"path\My Game.exe");
        var valorant=Game(riot,@"live\ShooterGame\Binaries\Win64\VALORANT-Win64-Shipping.exe");
        Game(a,@"a\b\c\d\e\f\dota2.exe");
        Game(epic,"Launcher.exe");
        Game(epic,@"Engine\CrashReportClient.exe");
        Game(epic,@"redist\dota2.exe");
        Game(riot,"other.exe");
        var json=new JavaScriptSerializer();
        var inventory=json.Deserialize<GameDiscovery.Inventory>(json.Serialize(new {
            folders=new[]{
                new {Path=a,Source="Steam",Title="A",Launch=""},
                new {Path=b,Source="Steam",Title="B",Launch=""},
                new {Path=a.ToUpperInvariant(),Source="Steam",Title="A",Launch=""},
                new {Path=Path.Combine(root,"absent"),Source="Steam",Title="D",Launch=""},
                new {Path=epic,Source="Epic",Title="Another Game",Launch="path/My Game.exe"},
                new {Path=riot,Source="Riot",Title="Riot",Launch=""}
            },names=new[]{"dota2.exe","VALORANT-Win64-Shipping.exe"},issues=1
        }));
        var result=GameDiscovery.Find(inventory,CancellationToken.None);
        Check(result.items.Length==4&&result.folders==4&&result.issues==2&&!result.limited,"disconnected folder is isolated and duplicate roots are merged");
        Check(result.items.Count(x=>x.title=="Dota 2")==2&&result.items.Any(x=>x.path==first)&&result.items.Any(x=>x.path==second),"two same-name EXEs have distinct absolute paths");
        Check(result.items.Any(x=>x.path==launch&&x.title=="Another Game"&&x.source=="Epic"),"Epic relative command");
        Check(result.items.Any(x=>x.path==valorant&&x.source=="Riot"),"Riot nested path");
        Check(result.unrecognized.Length==0,"recognized folders are not listed twice");
        var candidate=Path.Combine(root,"Unrecognized");
        Game(candidate,"Launcher.exe");
        Game(candidate,"NotTheGame.exe");
        var extra=GameDiscovery.Find(new GameDiscovery.Inventory{names=inventory.names,folders=new[]{
            new GameDiscovery.Folder{Path=candidate,Source="Epic",Title="Unknown",Launch=@"..\NotTheGame.exe"}
        }},CancellationToken.None);
        Check(extra.items.Length==0&&extra.unrecognized.Length==1&&extra.SelectFolder(candidate)==candidate,"unknown game offers a file dialog, not the launcher or a guessing match");
        Reject<InvalidDataException>(()=>extra.SelectFolder(a),"only a discovered folder may seed the chooser");
        Check(result.Select(first.ToLowerInvariant())==first,"selection uses the exact discovered file");
        Reject<InvalidDataException>(()=>result.Select(Path.Combine(epic,"Launcher.exe")),"reject undiscovered file");
        File.Delete(second);
        Reject<InvalidDataException>(()=>result.Select(second),"reject a stale result");
        Reject<OperationCanceledException>(()=>GameDiscovery.Find(inventory,new CancellationToken(true)),"cancel before discovery");
        inventory.folders=new GameDiscovery.Folder[0];
        Check(GameDiscovery.Find(inventory,CancellationToken.None).items.Length==0,"empty library");
        var lib=new GameLibrary(Path.Combine(root,"library"),Path.Combine(root,"system"));
        Check(lib.Paths().Length==0,"search did not save games");
        lib.ChangePath(null,result.Select(first));
        Check(lib.Paths().Length==1&&lib.AutoProfiles().Length==0,"user selection only, no automatic changes");
    }
    private static void DiagnosticsAndReport()
    {
        Func<int,Finding> cpu=load=>Diagnostics.ProcessorSample((ulong)(100-load),100,0);
        var samples=new Queue<int>(new[]{96,31,24});
        var spike=Diagnostics.ProcessorTrend(()=>cpu(samples.Dequeue()));
        Check(spike.level=="ok"&&spike.value.Contains("24%")&&spike.advice.Contains("снизилась")&&samples.Count==0,"short spike subsides");
        samples=new Queue<int>(new[]{96,95,94});
        var sustained=Diagnostics.ProcessorTrend(()=>cpu(samples.Dequeue()));
        Check(sustained.level=="warn"&&sustained.value.Contains("94%")&&samples.Count==0,"sustained load");
        samples=new Queue<int>(new[]{20,99});
        Check(Diagnostics.ProcessorTrend(()=>cpu(samples.Dequeue())).level=="ok"&&samples.Count==1,"idle CPU has no extra reads");
        Check(Diagnostics.ProcessorTrend(()=>Diagnostics.Result("unknown","","")).level=="unknown","no assumed zero");
        samples=new Queue<int>(new[]{90,31,90});
        Check(Diagnostics.ProcessorTrend(()=>cpu(samples.Dequeue())).level=="info","fluctuating CPU");
        Func<uint,Graphics33.Mode> m=hz=>new Graphics33.Mode{width=1920,height=1080,bits=32,hz=hz};
        var other=m(240);other.width=1280;
        var interlaced=m(200);interlaced.flags=2;
        Check(Graphics33.Rates(m(60),new[]{m(144),m(60),m(120),m(60),other,interlaced}).SequenceEqual(new uint[]{60,120,144}),"only aligned display rates at native color depth");
        var f=Diagnostics.Display(new[]{new Graphics33.DisplayInfo{primary=true,name="Monitor A",hz=60,maxHz=144}});
        Check(f.level=="warn"&&f.value.Contains("Monitor A"),"advice names the monitor");
        string raw=@"C:\Users\PrivateUser\Games\PrivateGame.exe https://example.invalid/?name=SecretUser";
        var config=new GameConfiguration{version="3.4.0",programs=new[]{raw},ecoPrograms=new[]{raw}};
        var mode=new ModeState{phase="on",options=config,detail=raw,autoPath=raw,gamePath=raw,processName=raw};
        var list=new List<Finding>{
            new Finding{title="Процессор",value=raw,advice=raw,level="warn"},
            new Finding{title="Питание",value=raw,advice=raw,level="unknown"},
            new Finding{title=raw,level="warn"},new Finding{title="Системный диск",level=raw}
        };
        string report=SupportReport.Create("3.4.0","ready",mode,list,"apply");
        Check(report.Contains("3.4.0")&&report.Contains("Процессор")&&report.Contains("Питание")&&report.Contains("профиль игры"),"report contains allowed facts");
        Check(!report.Contains("Private")&&!report.Contains("Secret")&&!report.Contains(@":\")&&!report.Contains("http"),"private data excluded");
        config.version="3.4.0\n"+raw;mode.phase=raw;
        report=SupportReport.Create(raw,raw,mode,null,raw);
        Check(!report.Contains("Private")&&report.Contains("неизвестна")&&report.Contains("ещё не завершалась"),"invalid versions and missing scan");
        mode.unconfirmedReturn=true;
        Check(SupportReport.Create("3.4.0","ready",mode,null,"recover").Contains("не подтверждён"),"warning survives redaction");
    }
    private static void History()
    {
        var id=Guid.NewGuid();
        var summary=new GameSessionSummary{partial=true,issues=new Dictionary<string,string>{{"Power","retry"}},returned=new Dictionary<string,string>{{"Downloads","done"}}};
        var events=new[]{
            new Change{at=1,category="mode",title="start",sessionId=id.ToString("N"),game="a.exe",stage="start"},
            new Change{at=2,category="game",title="start",sessionId=id.ToString(),stage="start"},
            new Change{at=3001,category="game",title="error",sessionId=id.ToString(),stage="end",outcome="error",summary=summary},
            new Change{at=4001,category="mode",title="ended",sessionId=id.ToString("N"),stage="end",outcome="ok"}
        };
        var json=new JavaScriptSerializer();
        var grouped=GameLibrary.GroupSessions(json.Deserialize<Change[]>(json.Serialize(events)));
        var ongoing=GameLibrary.GroupSessions(events.Take(2));
        Check(ongoing.Length==1&&ongoing[0].stage=="start"&&ongoing[0].events.Length==2&&ongoing[0].durationSeconds==null,"ongoing game has one row with no fabricated end");
        Check(grouped.Length==1&&grouped[0].events.Length==4&&grouped[0].outcome=="error"&&grouped[0].durationSeconds==3,"single match, worker takes priority");
        Check(grouped[0].summary.issues["Power"]=="retry"&&grouped[0].summary.returned["Downloads"]=="done","partial failure survives history round trip");
        events[2].summary=null;
        Check(GameLibrary.GroupSessions(events)[0].summary==null,"legacy log is not assigned fabricated results");
    }
    public static void Main()
    {
        string root=Path.Combine(Path.GetTempPath(),"Boost34-"+Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(root);
        try{Search(root);DiagnosticsAndReport();History();Console.WriteLine("PASS: "+checks+" isolated feature checks.");}
        finally{Directory.Delete(root,true);}
    }
}
