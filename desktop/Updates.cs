using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Management.Automation;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Security.Principal;
using System.Text.RegularExpressions;
using System.Threading;
using System.Web.Script.Serialization;
using System.Windows.Forms;

// Only a version, source label and per-preview identifier reach the WebView.
// A path or URL posted by a web control can never select an installer.
internal sealed class UpdatePlan
{
    internal string Token=Guid.NewGuid().ToString("N");
    internal string File,Version,Hash,Url,Source;
    internal object Preview()
    {
        return new {token=Token,version=Version,source=Source,local=File!=null};
    }
}

internal static class BoostUpdates
{
    internal const string ModuleCommand="--sync-installed-module";
    internal const string RestartCommand="--after-boost-update";
    internal static bool Older(string worker,string app)
    {
        if(worker==app||String.IsNullOrEmpty(worker))return false;
        Version installed,target;
        return Version.TryParse(worker,out installed)&&Version.TryParse(app,out target)&&
            installed.Major==3&&installed.Major==target.Major&&installed<target;
    }
    internal static bool Idle(ModeState state)
    {
        return state!=null&&!state.canStop&&!state.unconfirmedReturn&&(state.phase=="off"||state.phase=="missing");
    }
    internal static bool CanSync(ModeState state)
    {
        return Idle(state)&&state.phase=="off"&&state.options!=null&&state.options.knownVersion&&Older(state.options.version,Program.Version);
    }
    private static string Sid(){using(var id=WindowsIdentity.GetCurrent())return id.User.Value;}
    internal static int Sync(string version,string revision)
    {
        if(!Older(version,Program.Version)||!Regex.IsMatch(revision??"",@"\A[A-F0-9]{64}\z"))
            throw new InvalidDataException("Проверь установленный модуль.");
        try
        {
            var info=new ProcessStartInfo(Application.ExecutablePath,ModuleCommand+" "+Sid()+" "+version+" "+revision){
                UseShellExecute=true,Verb="runas",WorkingDirectory=AppDomain.CurrentDomain.BaseDirectory
            };
            using(var child=Process.Start(info))
            {
                if(child==null)throw new IOException("Windows не запустила обновление модуля.");
                child.WaitForExit();
                return child.ExitCode;
            }
        }
        catch(Win32Exception error){if(error.NativeErrorCode==1223)return 2;throw;}
    }

    // No user-supplied path, script text, output file or configuration is
    // accepted. The fixed, embedded helper can only refresh an older worker.
    internal static bool HandleModule(string[] args)
    {
        if(args.Length<2||args[1]!=ModuleCommand)return false;
        Environment.ExitCode=1;
        try
        {
            using(var me=WindowsIdentity.GetCurrent())
            {
                if(args.Length!=5||!Older(args[3],Program.Version)||!Regex.IsMatch(args[4],@"\A[A-F0-9]{64}\z"))return true;
                if(args[2]!=me.User.Value||!new WindowsPrincipal(me).IsInRole(WindowsBuiltInRole.Administrator))
                {
                    Environment.ExitCode=4;
                    return true;
                }
            }
            using(var ps=PowerShell.Create())
            {
                ps.AddScript(Program.Text("module-update.ps1"))
                    .AddParameter("ImageDirectory",AppDomain.CurrentDomain.BaseDirectory)
                    .AddParameter("InstallRoot",Path.Combine(Path.GetPathRoot(Environment.SystemDirectory),"PLAYSIN333"))
                    .AddParameter("ExpectedVersion",args[3]).AddParameter("ExpectedState",args[4]);
                string result=Run(ps);
                if(result=="current"||result=="updated")Environment.ExitCode=0;
                else if(result=="missing")Environment.ExitCode=3;
            }
        }
        catch(Exception) {Environment.ExitCode=1;}
        return true;
    }

    private static string Run(PowerShell ps)
    {
        var result=ps.Invoke();
        if(ps.InvocationStateInfo.State!=PSInvocationState.Completed||result.Count!=1||result[0]==null)
            throw ps.InvocationStateInfo.Reason??new InvalidDataException("Не удалось подтвердить результат обновления.");
        return result[0].ToString();
    }

    private static string UserDestination {get{return Path.Combine(Program.Data,"versions");}}
    private static Dictionary<string,string> Call(string directory,string systemRoot,string current,UpdatePlan plan,string destination)
    {
        bool install=destination!=null;
        string work=Path.Combine(Path.GetTempPath(),"playsin-update-"+Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(work);
        try
        {
            using(var ps=PowerShell.Create())
            {
                string folder=new DirectoryInfo(directory).FullName;
                if(folder.Length>Path.GetPathRoot(folder).Length)folder=folder.TrimEnd(Path.DirectorySeparatorChar);
                ps.AddScript(Program.Text("updater.ps1"))
                    .AddParameter("Action",install?"install":"check").AddParameter("PackDir",folder)
                    .AddParameter("P3Root",systemRoot).AddParameter("P3Version",current)
                    .AddParameter("Directory",work).AddParameter("LocalFile",plan.File);
                if(install)
                {
                    ps.AddParameter("TargetVersion",plan.Version).AddParameter("ArchiveUrl",plan.Url)
                        .AddParameter("Sha256",plan.Hash).AddParameter("Destination",destination)
                        .AddParameter("UserDestination",UserDestination);
                }
                return new JavaScriptSerializer().Deserialize<Dictionary<string,string>>(Run(ps));
            }
        }
        finally
        {
            // The updater owns only these transport files in its private directory.
            try
            {
                foreach(string file in new[]{"release.json","update.zip","local.zip"})File.Delete(Path.Combine(work,file));
                Directory.Delete(work,false);
            }
            catch(IOException){}catch(UnauthorizedAccessException){}
        }
    }

    internal static string Destination(string folder)
    {
        var directory=new DirectoryInfo(folder);
        // An EXE in Downloads or on the Desktop is not an installation directory.
        bool pack=File.Exists(Path.Combine(folder,"BOOST-PACKAGE.json"))&&File.Exists(Path.Combine(folder,"PLAYSIN BOOST 3.0.bat"));
        return pack&&directory.Parent!=null?directory.Parent.FullName:directory.FullName;
    }
    internal static UpdatePlan Check(string directory,string root,string current,string file)
    {
        var plan=new UpdatePlan{File=file};
        var data=Call(directory,root,current,plan,null);
        if(data["Version"]==current)return null;
        plan.Version=data["Version"];
        plan.Hash=data["Sha256"];
        plan.Url=data["ArchiveUrl"];
        string host=file==null?new Uri(plan.Url).Host:"";
        plan.Source=file==null?data["Source"]+(data["Source"]==host?"":" → "+host):Path.GetFileName(file);
        return plan;
    }
    internal static string Install(string directory,string root,string current,UpdatePlan plan)
    {
        string destination=Destination(directory);
        var data=Call(directory,root,current,plan,destination);
        string file=Path.GetFullPath(data["Executable"]);
        string relative=Path.Combine("PLAYSIN BOOST "+plan.Version,"playsin boost.exe");
        if(!String.Equals(file,Path.Combine(destination,relative),StringComparison.OrdinalIgnoreCase)&&
           !String.Equals(file,Path.Combine(UserDestination,relative),StringComparison.OrdinalIgnoreCase))
            throw new InvalidDataException("Проверь папку обновления.");
        using(var stream=File.OpenRead(file))
        using(var sha=SHA256.Create())
        {
            string hash=BitConverter.ToString(sha.ComputeHash(stream)).Replace("-","");
            if(!String.Equals(data["Sha256"],hash,StringComparison.OrdinalIgnoreCase)||
               AssemblyName.GetAssemblyName(file).Version.ToString(3)!=plan.Version||
               !String.Equals(FileVersionInfo.GetVersionInfo(file).ProductName,"playsin boost",StringComparison.OrdinalIgnoreCase))
                throw new InvalidDataException("Версия приложения не соответствует комплекту. Прежняя версия сохранена.");
        }
        return file;
    }

    private static string EventName(string token){return @"Local\playsin-boost-update-"+token;}
    // The existing instance stays open unless the new process acknowledges the
    // hand-off. A failed launch can be retried from the same package.
    internal static bool AcceptRestart(string[] args)
    {
        if(args.Length<2||args[1]!=RestartCommand)return true;
        int pid;Guid token;
        if(args.Length!=4||!Int32.TryParse(args[2],out pid)||!Guid.TryParseExact(args[3],"N",out token))return false;
        string name=EventName(token.ToString("N"));
        try
        {
            using(var previous=Process.GetProcessById(pid))
            using(var ready=EventWaitHandle.OpenExisting(name))
            using(var proceed=EventWaitHandle.OpenExisting(name+"-continue"))
            {
                ready.Set();
                return proceed.WaitOne(20000)&&previous.WaitForExit(30000);
            }
        }
        catch(ArgumentException){return false;}
        catch(WaitHandleCannotBeOpenedException){return false;}
    }
    internal static void Restart(string exe,Func<bool> stillIdle)
    {
        string token=Guid.NewGuid().ToString("N"),name=EventName(token);
        using(var ready=new EventWaitHandle(false,EventResetMode.AutoReset,name))
        using(var proceed=new EventWaitHandle(false,EventResetMode.AutoReset,name+"-continue"))
        using(var current=Process.GetCurrentProcess())
        using(var child=Process.Start(new ProcessStartInfo(exe,RestartCommand+" "+current.Id+" "+token){
            UseShellExecute=false,WorkingDirectory=Path.GetDirectoryName(exe)
        }))
        {
            if(child==null)throw new IOException("Не удалось открыть новую версию.");
            var clock=Stopwatch.StartNew();
            while(!ready.WaitOne(150))
                if(child.HasExited||clock.ElapsedMilliseconds>15000)throw new IOException("Новая версия не ответила. Открой её вручную из папки "+Path.GetDirectoryName(exe));
            if(!stillIdle())throw new InvalidOperationException("Начался игровой сеанс. Дождись возврата параметров и повтори обновление.");
            proceed.Set();
        }
    }

    internal static bool PointsToCurrent(string target,string arguments,string current)
    {
        return String.IsNullOrWhiteSpace(arguments)&&
            (String.Equals(target,current,StringComparison.OrdinalIgnoreCase)||
             String.Equals(target,Path.Combine(Path.GetDirectoryName(current),"PLAYSIN BOOST 3.0.bat"),StringComparison.OrdinalIgnoreCase));
    }
    internal static void RefreshExistingShortcut(string exe)
    {
        // Only follow the standard Boost shortcut for this exact installation.
        // Leave renamed links, links to other builds and custom arguments alone.
        object shell=null,link=null;
        try
        {
            string desktop=Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory);
            if(String.IsNullOrWhiteSpace(desktop))return;
            string file=Path.Combine(desktop,"PLAYSIN BOOST.lnk");
            if(!File.Exists(file))return;
            shell=Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell"));
            link=((dynamic)shell).CreateShortcut(file);
            dynamic shortcut=link;
            if(!PointsToCurrent((string)shortcut.TargetPath,(string)shortcut.Arguments,Application.ExecutablePath))return;
            shortcut.TargetPath=exe;
            shortcut.WorkingDirectory=Path.GetDirectoryName(exe);
            shortcut.Save();
        }
        catch(Exception){} // An optional link cannot invalidate the installed copy.
        finally
        {
            if(link!=null)Marshal.ReleaseComObject(link);
            if(shell!=null)Marshal.ReleaseComObject(shell);
        }
    }
}
