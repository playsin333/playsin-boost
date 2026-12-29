using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;

internal static class ReliabilityTests
{
    private static int checks;
    private static readonly JavaScriptSerializer json=new JavaScriptSerializer();
    private static void Check(bool ok,string name)
    {
        if(!ok)throw new Exception(name);
        checks++;
    }
    private static int Main(string[] args)
    {
        var root=Path.Combine(Path.GetTempPath(),"BoostRegression-"+Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(root);
        try
        {
            TestCompatibility(args[0],root);
            TestPairs(args[0]).GetAwaiter().GetResult();
            TestProcessIdentity();
            TestRecoveryCopy(Path.Combine(args[0],"session")).GetAwaiter().GetResult();
            TestReady(root).GetAwaiter().GetResult();
            TestProfile();
            TestPack(root);
            TestSwitch();
            TestHistory();
            TestReader(root).GetAwaiter().GetResult();
            Console.WriteLine("PASS: "+checks+" desktop reliability checks.");
            return 0;
        }
        finally {Directory.Delete(root,true);}
    }
    static void TestCompatibility(string fixtures,string root)
    {
        int count=0;
        File.WriteAllText(Path.Combine(root,"Игровой режим PLAYSIN.bat"),"$P3Version = '3.2.0'\n# BOOST_AUTO_V1");
        foreach(var file in Directory.GetFiles(fixtures,"*.json"))
        {
            var raw=File.ReadAllText(file);
            var state=json.Deserialize<Dictionary<string,object>>(raw);
            var valid=Path.GetFileName(file).StartsWith("True-");
            Check(BoostStateValidator.Valid(state)==valid,"shared fixture "+Path.GetFileName(file));
            File.WriteAllText(Path.Combine(root,"state.json"),raw);
            var engine=new InstalledGameMode(root,()=>false,()=>{throw new Exception("unexpected task");});
            string expected=valid?((bool)state["RolledBack"]?"missing":"off"):"error";
            var status=engine.Read();
            Check(status.phase==expected,"module readiness "+Path.GetFileName(file));
            if(expected=="off")Check(status.options.version=="3.2.0"&&status.options.stateVersion==(string)state["Version"],"script version independent from initial setup");
            count++;
        }
        Check(count>=21,"both parsers received all fixtures");
    }
    static async Task TestPairs(string fixtures)
    {
        int count=0;
        foreach(var dir in Directory.GetDirectories(fixtures))
        {
            var name=Path.GetFileName(dir);
            if(name=="session")continue;
            string phase=name.Split('-')[0];
            string level=phase=="off"?"ok":phase=="missing"?"info":"warn";
            File.WriteAllText(Path.Combine(dir,"Игровой режим PLAYSIN.bat"),"# BOOST_AUTO_V1");
            var installed=new InstalledGameMode(dir,()=>false,()=>{throw new Exception("unexpected task");});
            var status=installed.Read();
            Check(status.phase==phase,"BAT snapshot "+name+" expected "+phase+": "+status.detail);
            Check(Diagnostics.Backup(dir).level==level,"backup diagnostic "+name);
            count++;
        }
        Check(count==13,"shared snapshot fixture count");
        string root=Path.Combine(fixtures,"off-valid");
        bool running=false;
        var engine=new InstalledGameMode(root,()=>running,()=>{throw new Exception("unexpected task");});
        var first=engine.Read();
        string reg=Path.Combine(root,"registry.json"),pair=Path.Combine(root,"state.json.pair");
        using(var held=File.Open(pair,FileMode.Open,FileAccess.Read,FileShare.None))
            Check(engine.Read().options==first.options,"unchanged snapshot uses cached configuration");
        var bytes=File.ReadAllBytes(reg);
        File.AppendAllText(reg," ");
        Check(engine.Read().phase=="error","registry alone invalidates cache");
        File.WriteAllBytes(reg,bytes);
        Check(engine.Read().phase=="off","corrected registry restores readiness");
        File.WriteAllText(pair,"{}");
        Check(engine.Read().phase=="error","pair alone invalidates cache");
        running=true;
        string journal=Path.Combine(root,"game.json");
        File.WriteAllText(journal,"{\"Phase\":\"ready\"}");
        var active=engine.Read();
        Check(active.canStop&&active.detail.Length>0&&!active.supportsAuto,"damaged pair still allows manual stop");
        var stop=engine.SetAsync(false);
        Check(File.Exists(Path.Combine(root,"game-off.flag")),"manual stop requested with invalid pair");
        File.Delete(journal);running=false;
        await stop;
        Check(engine.Read().phase=="error","invalid pair prevents next start");
    }
    static GameProcessScan Scan(int pid,string path)
    {
        var scan=new GameProcessScan();
        if(pid>0)
        {
            if(path==null)scan.uncertain.Add(pid);
            else scan.paths.Add(pid,path);
        }
        return scan;
    }
    static void TestProcessIdentity()
    {
        var p=new AutoGameProfile{Path=@"D:\Test\Game.exe"};
        var profiles=new[]{p};
        var off=new ModeState{phase="off",supportsAuto=true};
        var on=new ModeState{phase="on",automatic=true,autoPath=p.Path};
        var mode=new AutomaticMode();
        Check(mode.ObserveScan(off,profiles,Scan(13,null))==null,"cannot arm from an unreadable path");
        Check(mode.ObserveScan(off,profiles,Scan(13,p.Path))==p,"full path observed");
        mode.ObserveScan(on,profiles,Scan(13,p.Path));
        mode.PauseUntilExit();
        for(int i=0;i<3;i++)Check(mode.ObserveScan(off,profiles,Scan(13,null))==null,"hold pause across unknown path");
        Check(mode.ObserveScan(off,profiles,Scan(13,p.Path))==null,"same PID did not rearm");
        mode.ObserveScan(off,profiles,Scan(0,null));
        Check(mode.ObserveScan(off,profiles,Scan(13,p.Path))==null,"a missed poll does not clear pause");
        Check(mode.ObserveScan(off,profiles,Scan(14,p.Path))==p,"fast restart with a different PID");
        mode.Failed("fake");
        mode.ObserveScan(off,profiles,Scan(14,null));
        Check(mode.ObserveScan(off,profiles,Scan(14,p.Path))==null,"unknown path did not clear failed attempt");
        mode.PauseUntilExit();
        mode.ObserveScan(off,profiles,Scan(0,null));
        mode.ObserveScan(off,profiles,Scan(0,null));
        Check(mode.ObserveScan(off,profiles,Scan(14,p.Path))==p,"confirmed exit permits PID reuse");
        var other=new AutoGameProfile{Path=@"E:\Games\other.exe"};
        var both=new[]{p,other};
        var scan=Scan(14,p.Path);
        scan.paths[22]=other.Path;
        mode.ObserveScan(off,both,scan);
        mode.PauseUntilExit();
        scan.paths.Remove(14);scan.paths.Add(15,p.Path);
        Check(mode.ObserveScan(off,both,scan)==null,"other game still holds pause");
        mode=new AutomaticMode();
        Check(mode.ObserveScan(off,both,scan)==p,"first game wins by library order");
        mode.ObserveScan(on,both,scan);
        var remaining=Scan(22,other.Path);
        Check(mode.ObserveScan(off,both,remaining)==null,"wait for exit confirmation before switching");
        Check(mode.ObserveScan(off,both,remaining)==other,"normal game exit permits the second profile");
        mode=new AutomaticMode();
        mode.ObserveScan(on,both,scan);
        Check(mode.ObserveScan(off,both,remaining)==null,"do not switch on a missed scan");
        Check(mode.ObserveScan(off,both,scan)==null,"confirmed manual stop holds other profiles");
        mode=new AutomaticMode();
        Check(mode.ObserveScan(off,both,scan)==p,"first profile chosen before shortcut race");
        mode.SessionStarted(p.Path);
        Check(mode.ObserveScan(off,both,scan)==null,"shortcut stop before next poll still holds other profiles");
        mode.Describe(off);
        Check(off.autoDetail.Contains("Пауза"),"shortcut stop between polls is visible");
    }
    static async Task TestRecoveryCopy(string root)
    {
        string path=Path.Combine(root,"game.json"),module=Path.Combine(root,"Игровой режим PLAYSIN.bat");
        string flag=path+".pending",copy=path+".snapshot",request=path+".restore";
        string text=File.ReadAllText(flag),image=File.ReadAllText(copy);
        var expected=json.Deserialize<Dictionary<string,object>>(text);
        int tasks=0;
        Action forbidden=()=>{throw new Exception("unexpected launch");};
        var engine=new InstalledGameMode(root,()=>false,forbidden,forbidden,()=>{
            var command=json.Deserialize<Dictionary<string,object>>(File.ReadAllText(request));
            Check(expected["SessionId"].Equals(command["SessionId"])&&expected["Digest"].Equals(command["Digest"])&&
                ((string)command["Token"]).Length==32,"restore intent identifies only the checked copy");
            tasks++;
            File.Delete(request);File.Delete(copy);File.Delete(flag);
        });
        File.WriteAllText(module,"# BOOST_AUTO_V1");
        Check(engine.Read().unconfirmedReturn,"legacy module cannot recover a side copy");
        File.AppendAllText(module,"\n# BOOST_GAME_RECOVERY_V1");
        var state=engine.Read();
        Check(state.phase=="recovery"&&!state.unconfirmedReturn&&state.sessionId.Equals(expected["SessionId"])&&
            state.RecoveryDigest.Equals(expected["Digest"]),"snapshot written by PowerShell is recoverable after process and journal loss");
        var game=new AutoGameProfile{Path=@"D:\Test\Game.exe"};
        Check(new AutomaticMode().Observe(state,new[]{game},new[]{game.Path})==null,"saved copy never restarts a game");
        File.WriteAllText(copy,File.ReadAllText(copy+".bak"));
        Check(engine.Read().unconfirmedReturn,"previous revision is not a fallback");
        File.WriteAllText(copy,image);
        File.WriteAllText(flag,text.Replace((string)expected["SessionId"],Guid.NewGuid().ToString("N")));
        Check(engine.Read().unconfirmedReturn,"foreign session cannot use another copy");
        File.WriteAllText(flag,text);
        File.AppendAllText(copy," ");
        Check(engine.Read().unconfirmedReturn,"copy digest mismatch pauses game mode");
        File.Delete(flag);
        Check(engine.Read().unconfirmedReturn,"orphan copy without a marker remains blocked");
        foreach(bool enable in new[]{true,false})
        {
            bool refused=false;
            try {await engine.SetAsync(enable);}catch(InvalidOperationException){refused=true;}
            Check(refused,"both manual directions blocked on an unconfirmed return");
        }
        File.WriteAllText(flag,text);File.WriteAllText(copy,image);
        using(File.Open(Path.Combine(root,"operation.lock"),FileMode.OpenOrCreate,FileAccess.ReadWrite,FileShare.None))
        {
            bool busy=false;
            try{await engine.RecoverAsync();}catch(IOException){busy=true;}
            Check(busy&&!File.Exists(request)&&tasks==0,"another operation owns recovery");
        }
        var interrupted=new InstalledGameMode(root,()=>false,forbidden,forbidden,()=>{throw new IOException("test scheduler refusal");});
        bool failed=false;
        try{await interrupted.RecoverAsync();}catch(IOException){failed=true;}
        Check(failed&&!File.Exists(request)&&engine.Read().phase=="recovery","a rejected task leaves no live request");
        await engine.RecoverAsync();
        Check(tasks==1&&!File.Exists(request)&&engine.Read().phase=="off","one explicit request completes without starting a game");
        Check(File.Exists(path+".bak")&&File.Exists(copy+".bak"),"old backup files are ignored");
    }
    static async Task TestReady(string root)
    {
        string state=Path.Combine(root,"state.json"),journal=Path.Combine(root,"game.json");
        File.WriteAllText(state,json.Serialize(new {Product="BOOST",Version="3.2.0",Created="2026-01-01",Runs=new[]{"2026-01-01"},RolledBack=false}));
        bool running=false;
        string session=Guid.NewGuid().ToString("N");
        Action<string> write=phase=>GameLibrary.WriteAtomic(journal,json.Serialize(new {SessionId=session,Phase=phase,Detail="test result",
            Partial=true,At="2026-12-25T01:03:00Z",Actions=new{Power="AC",Close="none"}}));
        var mode=new InstalledGameMode(root,()=>running,()=>{write("starting");running=true;});
        var task=mode.SetAsync(true);
        for(int i=0;i<100&&!running;i++)await Task.Delay(20);
        var starting=mode.Read();
        Check(starting.phase=="starting"&&!task.IsCompleted,"journal alone cannot confirm readiness");
        write("ready");
        await task;
        var ready=mode.Read();
        Check(ready.phase=="on"&&ready.sessionId==session&&ready.partial&&ready.detail=="test result","readiness and partial outcome");
        Check(ready.actions["Power"]=="AC"&&ready.actions["Close"]=="none","action details");
        write("failed");Check(mode.Read().phase=="error","failed startup never reported as on");
        write("unexpected");Check(mode.Read().phase=="error"&&mode.Read().canStop,"unknown phase remains unconfirmed");
        File.WriteAllText(journal,"{broken");Check(mode.Read().phase=="error"&&mode.Read().canStop,"damaged journal cannot signal success");
        File.WriteAllText(journal,json.Serialize(new {SessionId=session}));
        Check(mode.Read().phase=="error","session journals require a readiness marker even if the script was replaced");
        File.WriteAllText(journal,"{}");Check(mode.Read().phase=="on","legacy journal supported");
        var module=Path.Combine(root,"Игровой режим PLAYSIN.bat");
        File.AppendAllText(module,"\n# BOOST_GAME_STATUS_V1");
        File.SetLastWriteTimeUtc(module,DateTime.UtcNow.AddSeconds(3));
        Check(mode.Read().phase=="error"&&mode.Read().canStop,"new worker must explicitly acknowledge readiness");
        var stopping=mode.SetAsync(false);
        Check(File.Exists(Path.Combine(root,"game-off.flag")),"manual stop while the journal is damaged");
        File.Delete(journal);running=false;
        await stopping;
        Check(!File.Exists(Path.Combine(root,"game-off.flag")),"cleanup after manual stop");
        write("ready");running=false;
        Check(mode.Read().phase=="recovery"&&mode.Read().sessionId==session,"session identity survives worker interruption");
        string flag=journal+".pending";
        File.WriteAllText(flag,json.Serialize(new {SessionId=session}));
        Check(mode.Read().phase=="recovery"&&!mode.Read().unconfirmedReturn,"primary journal has priority over pending marker");
        running=true;
        var lost=mode.SetAsync(false);
        File.Delete(journal);
        running=false;
        bool unconfirmed=false;
        try{await lost;}catch(InvalidOperationException){unconfirmed=true;}
        var orphan=new InstalledGameMode(root,()=>false,()=>{}).Read();
        Check(unconfirmed&&orphan.unconfirmedReturn&&!File.Exists(Path.Combine(root,"game-off.flag")),"missing worker and journal do not confirm a return, even after restart");
        var game=new AutoGameProfile{Path=@"D:\Test\Game.exe"};
        orphan.supportsAuto=true;
        Check(orphan.phase=="off"&&new AutomaticMode().Observe(orphan,new[]{game},new[]{game.Path})==null,"no automatic launch over an unconfirmed return");
        unconfirmed=false;
        try{await mode.RecoverAsync();}catch(InvalidOperationException){unconfirmed=true;}
        Check(unconfirmed,"recovery cannot report success on a missing journal");
        File.Delete(flag);
        Check(!mode.Read().unconfirmedReturn,"old installations without pending markers remain usable");
        foreach(bool automatic in new[]{false,true})
        {
            bool launched=false,observed=false,failed=false;
            Action begin=()=>{write("starting");launched=true;};
            var interrupted=new InstalledGameMode(root,()=>{
                if(!launched)return false;
                if(!observed){observed=true;return true;}
                File.Delete(journal);return false;
            },begin,begin);
            try
            {
                if(automatic)await interrupted.StartAutomaticAsync(new AutoGameProfile{Path=@"D:\Test\Game.exe"});
                else await interrupted.SetAsync(true);
            }
            catch(InvalidOperationException){failed=true;}
            Check(failed&&observed,"startup ended before readiness, automatic="+automatic);
        }
    }
    static void TestProfile()
    {
        var result=new ProfileResult();
        result.Saved("GPU","GPU · 2");
        result.Failed("FPS unavailable");
        result.ReadBack(()=>{throw new IOException("read error");},()=>new GamePreferences(),"");
        Check(result.partial&&result.values==null&&result.options!=null,"partial read failure handled");
        Check(result.applied.SequenceEqual(new[]{"GPU"})&&result.changes.Single()=="GPU · 2","successful fields retained");
        Check(result.warning.Contains("FPS unavailable")&&result.warning.Contains("read error"),"both failures returned");
        result=new ProfileResult();result.Saved("options","saved");
        result.ReadBack(()=>new{gpu=2,unknown="kept"},()=>{throw new IOException("preferences unavailable");},"history");
        Check(result.partial&&result.options==null&&json.Serialize(result.values).Contains("kept")&&result.warning.Contains("history"),"preserve raw profile and multiple warnings");
        bool failed=false;
        try {new ProfileResult().ReadBack(()=>{throw new IOException("read");},()=>new GamePreferences(),"");}
        catch(InvalidOperationException){failed=true;}
        Check(failed,"a plain profile read still returns an error");
    }
    static void TestPack(string root)
    {
        var file=Path.Combine(root,"never-run.bat");
        byte[] expected;
        using(var sha=SHA256.Create())expected=sha.ComputeHash(new byte[]{1,2});
        Func<PackStatus> inspect=()=>PackStatus.Check(file,expected,"3.2.0");
        Check(inspect().state=="missing","missing BAT");
        File.WriteAllBytes(file,new byte[]{1});Check(inspect().state=="mismatch","mismatched BAT");
        File.WriteAllBytes(file,new byte[]{1,2});Check(inspect().state=="ready"&&inspect().folder==root,"valid BAT after add");
        using(var held=File.Open(file,FileMode.Open,FileAccess.Read,FileShare.None))
            Check(inspect().state=="unreadable","busy BAT");
        File.Delete(file);Check(inspect().state=="missing","BAT removed");
    }
    static void TestSwitch()
    {
        var mode=new ModeState{phase="on",options=new GameConfiguration{version="3.0.18"}};
        var prompt=DesktopSwitch.Describe(@"D:\old\playsin boost.exe","3.1.0",@"D:\new\playsin boost.exe","3.2.0",mode);
        Check(prompt.Contains("3.1.0")&&prompt.Contains("3.2.0")&&prompt.Contains("3.0.18")&&prompt.Contains(@"D:\new"),"show both folders and module version");
        Check(prompt.Contains("дождись возврата"),"active session warning");
        mode.phase="off";
        Check(DesktopSwitch.Describe(null,null,"app","3.2.0",mode).Contains("сеанса нет"),"quiet transition with stopped worker");
    }
    static void TestHistory()
    {
        string id=Guid.NewGuid().ToString("N");
        var entries=new[]{
            new Change{at=1000,category="mode",sessionId=id,stage="start",game="A",title="started"},
            new Change{at=5400,category="mode",sessionId=id,stage="end",title="observed end"},
            new Change{at=5100,category="game",sessionId=id,stage="end",title="module end",detail="restored",durationSeconds=5},
            new Change{at=6100,category="mode",sessionId=null,stage="end",title="legacy"},
            new Change{at=6200,category="mode",sessionId=Guid.NewGuid().ToString(),stage="start",title="still running"}};
        var grouped=GameLibrary.GroupSessions(entries);
        var row=grouped.Single(c=>c.sessionId==id);
        Check(grouped.Length==3&&row.title=="module end"&&row.detail=="restored"&&row.game=="A","grouped session prioritizes actual return");
        Check(row.durationSeconds==5&&row.events.Length==3&&row.events[0].stage=="start","technical details and duration");
        var shortRow=GameLibrary.GroupSessions(entries.Take(2)).Single();
        Check(shortRow.durationSeconds==4,"duration fallback for missing report");
        Check(json.Serialize(grouped).Contains("observed end"),"technical events serialized");
    }
    static async Task TestReader(string root)
    {
        using(var gate=new ManualResetEventSlim(false))
        using(var entered=new ManualResetEventSlim(false))
        {
            int calls=0;
            var mode=new InstalledGameMode(root,()=>{
                Interlocked.Increment(ref calls);entered.Set();gate.Wait(5000);return false;
            },()=>{throw new Exception("unexpected task");});
            var clock=Stopwatch.StartNew();
            var first=mode.LatestAsync();
            var elapsed=clock.ElapsedMilliseconds;
            Check(entered.Wait(2000)&&!first.IsCompleted,"background reader returns before simulated storage completes");
            var second=mode.LatestAsync();
            await Task.Delay(150);
            Check(calls==1,"one physical read at a time");
            gate.Set();
            Check(await first==null,"ignored stale status");
            var latest=await second;
            Check(mode.IsCurrent(latest)&&latest.phase=="off","latest snapshot published");
            mode.Invalidate();
            Check(!mode.IsCurrent(latest),"new operation rejects queued callbacks");
            Console.WriteLine("Simulated storage delay 150 ms. Synchronous dispatch "+elapsed+" ms.");
        }
    }
}
