// Compile the production update controller with a minimal resource reader.
// Restart tests only ever launch a second copy of this test, never Boost.
using System;
using System.IO;
using System.Diagnostics;
using System.Management.Automation;
using System.Reflection;
using System.Threading;
using System.Web.Script.Serialization;

internal static class Program
{
    internal static string Version;
    internal static string Data;
    private static Assembly image;
    private static int checks;
    internal static string Text(string name)
    {
        using(var reader=new StreamReader(image.GetManifestResourceStream(name)))return reader.ReadToEnd();
    }
    private static void Check(bool success,string label)
    {
        if(!success)throw new InvalidOperationException(label);
        checks++;
    }

    private static void TestStates()
    {
        var config=new GameConfiguration{version="3.4.0",knownVersion=true};
        var state=new ModeState{phase="off",options=config};
        Check(BoostUpdates.CanSync(state),"upgrade older installation");
        foreach(string phase in new[]{"starting","on","stopping","transition","error","recovering","recovery","updating-app"})
        {
            state.phase=phase;
            Check(!BoostUpdates.CanSync(state)&&!BoostUpdates.Idle(state),"non-idle: "+phase);
        }
        state.phase="off";state.unconfirmedReturn=true;
        Check(!BoostUpdates.CanSync(state)&&!BoostUpdates.Idle(state),"interrupted recovery");
        state.unconfirmedReturn=false;state.canStop=true;
        Check(!BoostUpdates.Idle(state),"worker takes priority");
        state.canStop=false;state.phase="missing";state.options=null;
        Check(BoostUpdates.Idle(state)&&!BoostUpdates.CanSync(state),"no module is not an error");
        state.phase="off";state.options=config;config.knownVersion=false;
        Check(!BoostUpdates.CanSync(state),"backup metadata cannot trigger an upgrade");
        config.knownVersion=true;
        foreach(string version in new[]{"",null,"other","3.4.99","4.1.0",Version})
        {
            config.version=version;
            Check(!BoostUpdates.CanSync(state),"no downgrade or repeated UAC for "+version);
        }
        Check(BoostUpdates.Older("3.4.9","3.4.10"),"numeric comparison");
    }

    private static void TestDelivery(string archive,string work)
    {
        string app=Path.Combine(work,"old");
        Data=Path.Combine(work,"userdata");
        string system=Path.Combine(work,"uninstalled");
        Directory.CreateDirectory(app);
        Check(BoostUpdates.Destination(app)==app,"standalone destination");
        foreach(string file in new[]{"BOOST-PACKAGE.json","PLAYSIN BOOST 3.0.bat"})File.WriteAllText(Path.Combine(app,file),"test");
        Check(BoostUpdates.Destination(app+Path.DirectorySeparatorChar)==work,"package destination");
        var plan=BoostUpdates.Check(app,system,"3.4.0",archive);
        Check(plan.Version==Version&&plan.File==archive&&plan.Token.Length==32,"preview current release with native bridge");
        var json=new JavaScriptSerializer().Serialize(plan.Preview());
        Check(!json.Contains("\\")&&!json.Contains(plan.Hash)&&json.Contains(plan.Token),"preview contains no local path or installer data");
        string installed=BoostUpdates.Install(app,system,"3.4.0",plan);
        Check(AssemblyName.GetAssemblyName(installed).Version.ToString(3)==Version,"native controller verified downloaded EXE");
        Check(!Directory.Exists(system)&&File.ReadAllText(Path.Combine(app,"BOOST-PACKAGE.json"))=="test","no worker installation or old folder overwrite");
        Check(BoostUpdates.Install(app,system,"3.4.0",plan)==installed,"interrupted restart can be resumed");
        Check(!Directory.Exists(Data),"writable installation needs no user fallback");
        string standalone=Path.Combine(work,"readonly");
        Directory.CreateDirectory(standalone);
        string readOnlyLock=Path.Combine(standalone,".boost-update.lock");
        File.WriteAllText(readOnlyLock,"keep");
        try
        {
            File.SetAttributes(readOnlyLock,FileAttributes.ReadOnly);
            var localPlan=BoostUpdates.Check(standalone,system,"3.4.1",archive);
            string moved=BoostUpdates.Install(standalone,system,"3.4.1",localPlan);
            Check(moved==Path.Combine(Data,"versions","PLAYSIN BOOST "+Version,"playsin boost.exe"),"user folder destination");
            Check(AssemblyName.GetAssemblyName(moved).Version.ToString(3)==Version&&File.ReadAllText(readOnlyLock)=="keep","fallback verified and old files preserved");
        }
        finally{File.SetAttributes(readOnlyLock,FileAttributes.Normal);}
        string original=Path.Combine(app,"playsin boost.exe");
        Check(BoostUpdates.PointsToCurrent(original,"",original),"existing shortcut");
        Check(BoostUpdates.PointsToCurrent(Path.Combine(app,"PLAYSIN BOOST 3.0.bat"),"",original),"legacy shortcut");
        Check(!BoostUpdates.PointsToCurrent(installed,"",original)&&!BoostUpdates.PointsToCurrent(original,"custom",original),"preserve other shortcuts");
    }
    private static void TestFirstUpdater(string baseline,string archive,string work)
    {
        var old=Assembly.Load(File.ReadAllBytes(baseline));
        string version=old.GetName().Version.ToString(3);
        string app=Path.Combine(work,"first-client"),system=Path.Combine(work,"no-worker");
        Directory.CreateDirectory(app);
        var updater=old.GetType("BoostUpdates",true);
        const BindingFlags flags=BindingFlags.NonPublic|BindingFlags.Static;
        var plan=updater.GetMethod("Check",flags).Invoke(null,new object[]{app,system,version,archive});
        Check(version=="3.4.1"&&plan!=null,"original 3.4.1 updater accepts current ZIP");
        string file=(string)updater.GetMethod("Install",flags).Invoke(null,new object[]{app,system,version,plan});
        Check(file==Path.Combine(app,"PLAYSIN BOOST "+Version,"playsin boost.exe")&&
            AssemblyName.GetAssemblyName(file).Version.ToString(3)==Version,"original GUI updater staged the current app");
        Check(!Directory.Exists(system),"staging from 3.4.1 creates no worker");
    }

    private static void TestWorkerHost(string work)
    {
        string source=Text("module-update.ps1");
        const string entry="Sync-BoostGameModule $ExpectedState $ExpectedVersion";
        Check(source.TrimEnd().EndsWith(entry,StringComparison.Ordinal),"fixed helper entry");
        // Verify the exact in-process Windows PowerShell environment, including
        // when started from pwsh. Do not query or change any scheduled task.
        source=source.Substring(0,source.LastIndexOf(entry,StringComparison.Ordinal))+
            "foreach($name in 'Get-CimInstance','Get-FileHash','Get-ScheduledTask','Register-ScheduledTask') { [void](Get-Command $name -ErrorAction Stop) };"+
            "[string]$P3Version";
        using(var ps=PowerShell.Create())
        {
            ps.AddScript(source).AddParameter("ImageDirectory",work).AddParameter("InstallRoot",Path.Combine(work,"uninstalled"));
            var result=ps.Invoke();
            Check(result.Count==1&&result[0].ToString()==Version&&ps.Streams.Error.Count==0,"module dependencies available to embedded PowerShell");
        }
    }
    private static int Main(string[] args)
    {
        string own=Assembly.GetExecutingAssembly().Location;
        string folder=Path.GetDirectoryName(own);
        string done=Path.Combine(folder,"ready.txt");
        try
        {
            if(args.Length>0&&args[0]==BoostUpdates.RestartCommand)
            {
                if(!BoostUpdates.AcceptRestart(Environment.GetCommandLineArgs()))return 2;
                File.WriteAllText(done,"ready");
                return 0;
            }
            if(args.Length==1&&args[0]=="--parent")
            {
                BoostUpdates.Restart(own,()=>true);
                return 0;
            }
            image=Assembly.Load(File.ReadAllBytes(args[0]));
            Version=image.GetName().Version.ToString(3);
            TestStates();
            TestWorkerHost(folder);
            TestDelivery(args[1],folder);
            TestFirstUpdater(args[2],args[1],folder);
            Check(!BoostUpdates.AcceptRestart(new[]{own,BoostUpdates.RestartCommand,"invalid","invalid"}),"invalid hand-off");
            using(var child=Process.Start(new ProcessStartInfo(own,"--parent"){UseShellExecute=false,CreateNoWindow=true}))
                Check(child.WaitForExit(25000)&&child.ExitCode==0,"old process acknowledged new instance");
            for(int i=0;i<200&&!File.Exists(done);i++)Thread.Sleep(25);
            Check(File.Exists(done)&&File.ReadAllText(done)=="ready","new instance waited until old process exited");
            Console.WriteLine("PASS: "+checks+" native checks, including package verification and two-process restart.");
            return 0;
        }
        catch(Exception ex){Console.Error.WriteLine(ex.ToString());return 1;}
    }
}
