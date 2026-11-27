using System;
using System.IO;
using System.Threading.Tasks;

// Compile together with InstalledGameMode.cs. Only temporary files represent the game worker.
internal static class GameModeTests
{
    private static void Check(bool ok,string label){if(!ok)throw new Exception(label);}
    public static int Main()
    {
        var root=Path.Combine(Path.GetTempPath(),"playsin-mode-test-"+Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(root);
        try{Run(root).GetAwaiter().GetResult();Console.WriteLine("PASS: installed game mode lifecycle, recovery, missing installation and legacy settings.");return 0;}
        finally{Directory.Delete(root,true);}
    }
    private static async Task Run(string root)
    {
        string journal=Path.Combine(root,"game.json"),flag=Path.Combine(root,"game-off.flag"),state=Path.Combine(root,"state.json");
        bool running=false; int starts=0;
        var mode=new InstalledGameMode(root,()=>running,()=>{starts++;File.WriteAllText(journal,"{}");running=true;});
        Check(mode.Read().phase=="missing","clean system");
        File.WriteAllText(Path.Combine(root,"Игровой режим PLAYSIN.bat"),"fixture");
        File.WriteAllText(state,"{\"Product\":\"BOOST\",\"Version\":\"3.0.1\",\"GameClose\":[\"Example\"]}");
        Check(mode.Read().phase=="off"&&mode.Read().options.force&&mode.Read().options.programs.Length==1,"legacy settings");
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
        File.Delete(journal);running=true;Check(mode.Read().phase=="transition","worker finishing");
        running=false;
        File.WriteAllText(state,"{\"Product\":\"BOOST\",\"RolledBack\":true}");
        File.SetLastWriteTimeUtc(state,DateTime.UtcNow.AddSeconds(3));
        Check(mode.Read().phase=="missing","rolled back installation");
    }
}
