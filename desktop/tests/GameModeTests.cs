using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;
using System.Web.Script.Serialization;

// Compile with InstalledGameMode.cs and AutomaticMode.cs. All tasks, processes
// and game paths are simulated. No live scheduled task or game is invoked.
internal static class GameModeTests
{
    private static int checks;
    private static void Check(bool ok,string label){if(!ok)throw new Exception(label);checks++;}
    public static int Main()
    {
        var root=Path.Combine(Path.GetTempPath(),"playsin-mode-test-"+Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(root);
        try{Run(root).GetAwaiter().GetResult();TestDetection();Console.WriteLine("PASS: "+checks+" game mode checks, including automation and recovery.");return 0;}
        finally{Directory.Delete(root,true);}
    }
    private static async Task Run(string root)
    {
        string journal=Path.Combine(root,"game.json"),flag=Path.Combine(root,"game-off.flag"),state=Path.Combine(root,"state.json");
        bool running=false; int starts=0;
        int autos=0,resets=0;
        var json=new JavaScriptSerializer();
        string request=Path.Combine(root,"auto-request.json");
        var profile=new AutoGameProfile{Path=@"D:\Мои игры\racer.exe",Power=true,Downloads=false,Close=true};
        var mode=new InstalledGameMode(root,()=>running,()=>{starts++;File.WriteAllText(journal,"{}");running=true;},()=>{
            autos++;
            var data=json.Deserialize<Dictionary<string,object>>(File.ReadAllText(request));
            Check((int)data["Schema"]==1&&(string)data["Path"]==profile.Path,"auto request identity and encoding");
            Check((bool)data["Power"]&&!(bool)data["Downloads"]&&(bool)data["Close"],"auto request opt-ins");
            Check((bool)data["Eco"]&&GamePrograms.Validate(data["ClosePrograms"],false)[0]=="Spotify","personal list and background consent in request");
            Check(Directory.GetFiles(root,"*.tmp").Length==0,"request published atomically before task");
            File.Delete(request);
            File.WriteAllText(journal,json.Serialize(new {AutoPath=profile.Path,GamePath=profile.Path,ProcessName="racer",ProcessId=123}));
            running=true;
        },()=>{resets++;File.Delete(journal);});
        Check(mode.Read().phase=="missing","clean system");
        File.WriteAllText(Path.Combine(root,"Игровой режим PLAYSIN.bat"),"fixture");
        File.WriteAllText(state,json.Serialize(new {Product="BOOST",Version="3.0.1",GameClose=new[]{"Example"},
            RolledBack=false,Created="2026-01-01",Runs=new[]{"2026-01-01"}}));
        Check(mode.Read().phase=="off"&&mode.Read().options.force&&mode.Read().options.programs.Length==1,"legacy settings");
        bool blocked=false;
        try{await mode.StartAutomaticAsync(profile);}catch(InvalidOperationException){blocked=true;}
        Check(blocked&&!mode.Read().supportsAuto&&autos==0&&!File.Exists(request),"legacy module never receives an automatic request");
        await mode.SetAsync(true);
        await mode.SetAsync(true);
        Check(starts==1&&mode.Read().phase=="on","idempotent start");
        var stop=mode.SetAsync(false);
        Check(File.Exists(flag),"explicit stop signal");
        File.Delete(flag);File.Delete(journal);running=false;
        await stop;
        await mode.SetAsync(false);
        Check(starts==1&&mode.Read().phase=="off","stop does not toggle worker");
        await mode.SetAsync(true);
        File.Delete(journal);running=false;
        Check(mode.Read().phase=="off","worker automatic stop");
        File.WriteAllText(journal,"{}");
        Check(mode.Read().phase=="recovery","interrupted session");
        bool refused=false;try{await mode.SetAsync(true);}catch(InvalidOperationException){refused=true;}
        Check(refused&&starts==2,"interrupted session is not started silently");
        await mode.RecoverAsync();
        await mode.RecoverAsync();
        Check(resets==1&&starts==2&&mode.Read().phase=="off","recovery runs the reset task once without starting a new game");
        running=true;Check(mode.Read().phase=="transition","worker finishing");
        running=false;
        string script=Path.Combine(root,"Игровой режим PLAYSIN.bat");
        File.WriteAllText(script,"# BOOST_AUTO_V1");
        File.SetLastWriteTimeUtc(script,DateTime.UtcNow.AddSeconds(3));
        Check(mode.Read().supportsAuto,"upgrading just the installed script invalidates cache");
        profile.ClosePrograms=new[]{"Spotify"};profile.Eco=true;
        bool needsLists=false;
        try{await mode.StartAutomaticAsync(profile);}catch(InvalidOperationException){needsLists=true;}
        Check(needsLists&&!File.Exists(request)&&autos==0,"legacy worker cannot silently inherit the wrong list");
        File.WriteAllText(script,"# BOOST_AUTO_V1\n# BOOST_GAME_LISTS_V1");
        File.WriteAllText(state,json.Serialize(new {Product="BOOST",Version="3.3.0",GameClose=new[]{"Telegram"},GameEco=new[]{"chrome"},GamePurge=true,
            RolledBack=false,Created="2026-01-01",Runs=new[]{"2026-01-01"}}));
        Check(mode.Read().supportsLists&&mode.Read().options.purge&&mode.Read().options.ecoPrograms[0]=="chrome","desktop settings reloaded");
        var dual=new InstalledGameMode(root,()=>false,()=>{throw new Exception("unexpected task");}){ProtectX3d=true};
        File.WriteAllText(state,json.Serialize(new {Product="BOOST",Version="3.3.0",GameScheme="old-high-performance",
            RolledBack=false,Created="2026-01-01",Runs=new[]{"2026-01-01"}}));
        Check(!dual.Read().options.power&&mode.Read().options.power,"old power profile not offered on dual-CCD X3D");
        File.WriteAllText(state,json.Serialize(new {Product="BOOST",Version="3.3.0",GameScheme="balanced",X3dGameScheme="balanced",
            RolledBack=false,Created="2026-01-01",Runs=new[]{"2026-01-01"}}));
        Check(dual.Read().options.power,"X3D-safe copy re-enabled");
        foreach(var invalidList in new[]{new[]{"cmd"},new[]{"chrome","Chrome"},new[]{"cs2"},new[]{"Discord"},new[]{"obs64"}})
        {
            bool failedList=false;
            try{GamePrograms.Validate(invalidList,true);}catch(InvalidDataException){failedList=true;}
            Check(failedList,"reject dangerous, repeated, gaming, voice and recording names");
        }
        bool invalid=false;
        try{await mode.StartAutomaticAsync(new AutoGameProfile{Path="racer.exe"});}catch(InvalidDataException){invalid=true;}
        Check(invalid&&autos==0,"relative game path refused");
        File.WriteAllText(request,"pending");
        bool busy=false;
        try{await mode.StartAutomaticAsync(profile);}catch(IOException){busy=true;}
        Check(busy&&File.ReadAllText(request)=="pending"&&autos==0,"pending request preserved");
        File.SetLastWriteTimeUtc(request,DateTime.UtcNow.AddMinutes(-2));
        await mode.StartAutomaticAsync(profile);
        var current=mode.Read();
        Check(autos==1&&!File.Exists(request)&&current.phase=="on"&&current.automatic&&current.autoPath==profile.Path,"expired request replaced and auto session confirmed");
        Check(current.gamePath==profile.Path&&current.processName=="racer"&&current.processId==123,"active process details");
        bool rejected=false;
        try{await mode.RecoverAsync();}catch(InvalidOperationException){rejected=true;}
        Check(rejected&&resets==1&&running,"recovery cannot interrupt a running game");
        rejected=false;
        try{await mode.StartAutomaticAsync(profile);}catch(InvalidOperationException){rejected=true;}
        Check(rejected&&autos==1,"second profile cannot toggle off a running session");
        File.WriteAllText(journal,json.Serialize(new {AutoPath="bad:\"path"}));
        current=mode.Read();
        new AutomaticMode().Describe(current);
        Check(current.phase=="error"&&current.canStop&&!current.automatic&&current.detail.Length>0,"invalid journal path still leaves manual stop available");
        File.Delete(journal);running=false;
        var fail=new InstalledGameMode(root,()=>false,()=>{throw new Exception("unexpected manual launch");},()=>{throw new IOException("test scheduler failure");});
        bool failed=false;
        try{await fail.StartAutomaticAsync(profile);}catch(IOException){failed=true;}
        Check(failed&&!File.Exists(request)&&Directory.GetFiles(root,"*.tmp").Length==0,"scheduler failure cleans owned request");
        File.WriteAllText(state,json.Serialize(new {Product="BOOST",Version="3.1.0",RolledBack=true,
            Created="2026-01-01",Runs=new[]{"2026-01-01"}}));
        File.SetLastWriteTimeUtc(state,DateTime.UtcNow.AddSeconds(3));
        Check(mode.Read().phase=="missing"&&!mode.Read().supportsAuto,"rolled back installation");
    }

    private static void TestDetection()
    {
        var first=new AutoGameProfile{Path=@"C:\A\Game.exe",Power=true};
        var second=new AutoGameProfile{Path=@"D:\B\Game.exe",Downloads=true};
        var profiles=new[]{first,second};
        var a=new[]{first.Path.ToUpperInvariant()};
        var b=new[]{second.Path};
        var both=new[]{first.Path,second.Path};
        var empty=new string[0];
        var off=new ModeState{phase="off",supportsAuto=true};
        var on=new ModeState{phase="on",automatic=true,autoPath=first.Path,supportsAuto=true};
        var manual=new ModeState{phase="on",automatic=false,supportsAuto=true};
        var detector=new AutomaticMode();
        Check(detector.Observe(off,profiles,new[]{@"C:\Other\Game.exe"})==null,"same name elsewhere is ignored");
        Check(detector.Observe(off,new[]{first},b)==null,"disabled game cannot trigger mode");
        Check(detector.Observe(new ModeState{phase="off"},profiles,a)==null,"legacy module ignored");
        Check(detector.Observe(new ModeState{phase="recovery",supportsAuto=true},profiles,a)==null,"interrupted session never auto-starts");
        Check(detector.Observe(off,profiles,a)==first,"case-insensitive exact path match");
        Check(detector.Observe(off,profiles,a)==null,"one attempt per running game");
        Check(detector.Observe(on,profiles,both)==null,"second game never interrupts first");
        detector.Describe(on);
        Check(on.detected.Length==2&&on.autoDetail.Contains("Game.exe"),"detected paths and active game are visible");
        Check(detector.Observe(new ModeState{phase="transition",supportsAuto=true},profiles,b)==null,"wait for worker completion");
        Check(detector.Observe(off,profiles,b)==second,"remaining game starts after worker has restored previous profile");
        detector.PauseUntilExit();
        Check(detector.Observe(off,profiles,both)==null,"manual off pauses automation during play");
        detector.Observe(off,profiles,empty);
        Check(detector.Observe(off,profiles,both)==first,"automation resumes after exit, preserving library priority");
        detector=new AutomaticMode();
        Check(detector.Observe(manual,profiles,a)==null,"manual session takes precedence");
        Check(detector.Observe(off,profiles,a)==null,"external manual stop respected while game runs");
        detector.Observe(off,profiles,empty);
        Check(detector.Observe(off,profiles,a)==first,"next launch re-arms auto mode");
        detector.Failed("test failure");
        Check(detector.Observe(off,profiles,a)==null,"task failure does not retry in a loop");
        detector.Describe(off);
        Check(off.autoDetail.Contains("test failure"),"task error visible while game runs");
        detector.Observe(off,profiles,empty);
        Check(detector.Observe(off,profiles,a)==first,"fresh launch after a failed task");
    }
}
