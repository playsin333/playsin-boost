using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Management;
using System.Management.Automation;
using System.Reflection;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using System.Windows.Forms;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

[assembly: AssemblyTitle("playsin boost")]
[assembly: AssemblyProduct("playsin boost")]
[assembly: AssemblyDescription("Настройка профилей игр и управление игровым режимом BOOST")]
[assembly: AssemblyVersion("3.4.3.0")]
[assembly: AssemblyFileVersion("3.4.3.0")]

internal static class Program
{
    internal static bool JustUpdated;
    internal static readonly string Version=Assembly.GetExecutingAssembly().GetName().Version.ToString(3);
    internal static readonly string Data = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "playsin boost");
    internal static byte[] Resource(string name)
    {
        using (var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream(name))
        using (var buffer = new MemoryStream())
        {
            if (stream == null) throw new FileNotFoundException("Компонент отсутствует", name);
            stream.CopyTo(buffer);
            return buffer.ToArray();
        }
    }
    internal static string Text(string name) { return Encoding.UTF8.GetString(Resource(name)); }

    [STAThread]
    private static void Main()
    {
        AppDomain.CurrentDomain.AssemblyResolve += delegate(object sender, ResolveEventArgs e) {
            var name = new AssemblyName(e.Name).Name;
            if (name != "Microsoft.Web.WebView2.Core" && name != "Microsoft.Web.WebView2.WinForms") return null;
            return Assembly.Load(Resource(name + ".dll"));
        };
        var commands=Environment.GetCommandLineArgs();
        if(BoostUpdates.HandleModule(commands))return;
        if(!BoostUpdates.AcceptRestart(commands))return;
        JustUpdated=commands.Length>1&&commands[1]==BoostUpdates.RestartCommand;
        if(Tuning33.RunHelper())return;
        if(GameSettings.TryHandleCommand(Environment.GetCommandLineArgs()))return;
        try { Start(); }
        catch (Exception ex) { MessageBox.Show(ex.GetBaseException().Message, "playsin boost", MessageBoxButtons.OK, MessageBoxIcon.Error); }
    }
    [MethodImpl(MethodImplOptions.NoInlining)]
    private static void Start()
    {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        bool first;
        string sid=System.Security.Principal.WindowsIdentity.GetCurrent().User.Value;
        string channel=@"Local\playsin-boost-show-"+sid;
        bool switching=false;
        while(true)
        {
            using(var show=new EventWaitHandle(false,EventResetMode.AutoReset,channel,out first))
            {
                if(first)
                {
                    if(switching&&MessageBox.Show("Предыдущее окно закрыто. Открыть playsin boost "+Version+"?\n\n"+
                       AppDomain.CurrentDomain.BaseDirectory,"Смена версии BOOST",MessageBoxButtons.YesNo,MessageBoxIcon.Question)!=DialogResult.Yes)return;
                    using(var window=new BoostWindow(new InstalledGameMode{ProtectX3d=Power33.IsX3d()}))
                    {
                        var handle=window.Handle;
                        var listener=ThreadPool.RegisterWaitForSingleObject(show,(state,timeout)=>{
                            try{window.BeginInvoke((Action)window.ShowFromTray);}catch(InvalidOperationException){}
                        },null,Timeout.Infinite,false);
                        try{Application.Run(window);}finally{listener.Unregister(null);}
                    }
                    return;
                }
                show.Set();
            }
            // Release our copy of the event before asking the other window to exit.
            string oldPath,oldVersion;
            FindOpenCopy(out oldPath,out oldVersion);
            if(String.Equals(oldPath,Application.ExecutablePath,StringComparison.OrdinalIgnoreCase)&&oldVersion==Version)return;
            string message=DesktopSwitch.Describe(oldPath,oldVersion,Application.ExecutablePath,Version,new InstalledGameMode().Read());
            if(MessageBox.Show(message,"Смена версии BOOST",MessageBoxButtons.RetryCancel,MessageBoxIcon.Information,
                MessageBoxDefaultButton.Button2)!=DialogResult.Retry)return;
            switching=true;
        }
    }
    private static void FindOpenCopy(out string path,out string version)
    {
        path=null;version=null;
        using(var current=Process.GetCurrentProcess())
        {
            var candidates=Process.GetProcessesByName(current.ProcessName);
            try
            {
                foreach(var candidate in candidates)
                {
                    try
                    {
                        if(candidate.Id==current.Id||candidate.SessionId!=current.SessionId)continue;
                        var module=candidate.MainModule;
                        var info=module.FileVersionInfo;
                        if(!String.Equals(info.ProductName,"playsin boost",StringComparison.OrdinalIgnoreCase))continue;
                        version=info.FileMajorPart+"."+info.FileMinorPart+"."+info.FileBuildPart;
                        path=module.FileName;
                        return;
                    }
                    catch(System.ComponentModel.Win32Exception){}
                    catch(InvalidOperationException){}
                    catch(IOException){}
                }
            }
            finally {foreach(var candidate in candidates)candidate.Dispose();}
        }
    }

    internal static string PrepareLoader()
    {
        var bytes = Resource("WebView2Loader.dll");
        using (var sha = SHA256.Create())
        {
            byte[] hash = sha.ComputeHash(bytes);
            string dir = Path.Combine(Data,"runtime",BitConverter.ToString(hash).Replace("-",""));
            Directory.CreateDirectory(dir);
            string file = Path.Combine(dir,"WebView2Loader.dll");
            if (!File.Exists(file))
            {
                string tmp = file + "." + Guid.NewGuid().ToString("N");
                try
                {
                    File.WriteAllBytes(tmp,bytes);
                    try { File.Move(tmp,file); } catch (IOException) { if (!File.Exists(file)) throw; }
                }
                finally { if (File.Exists(tmp)) File.Delete(tmp); }
            }
            using (var stream = File.OpenRead(file))
                if (!hash.SequenceEqual(sha.ComputeHash(stream))) throw new IOException("Повреждён компонент WebView2. Закрой приложение и удали файл " + file);
            return dir;
        }
    }
}

internal sealed partial class BoostWindow : Form
{
    private const string AppUrl = "https://playsin-boost.invalid/";
    private readonly WebView2 web = new WebView2();
    private readonly JavaScriptSerializer json = new JavaScriptSerializer{MaxJsonLength=8388608};
    private bool diagnosticsBusy;
    private bool profileBusy;
    private bool maximized;
    private readonly string worker = Program.Text("profile.ps1");

    private readonly Func<string,string,int> refreshModule;
    internal BoostWindow(InstalledGameMode gameMode):this(gameMode,BoostUpdates.Sync){}
    internal BoostWindow(InstalledGameMode gameMode,Func<string,string,int> refresh)
    {
        engine=gameMode;
        refreshModule=refresh;
        Text = "playsin boost";
        Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        BackColor = Color.Black;
        StartPosition = FormStartPosition.CenterScreen;
        var bounds = Screen.PrimaryScreen.WorkingArea;
        Size = new Size(Math.Min(1220,bounds.Width),Math.Min(820,bounds.Height));
        MinimumSize = new Size(360,400);
        web.Dock = DockStyle.Fill;
        web.DefaultBackgroundColor = BackColor;
        Controls.Add(web);
        StartTray();
        Activated+=async (sender,args)=>await CheckPackOnFocus();
        Shown += Open;
    }

    protected override CreateParams CreateParams
    {
        get
        {
            const int WS_CAPTION = 0x00C00000;
            var frame = base.CreateParams;
            frame.Style &= ~WS_CAPTION; // Keep the native resizing frame and system menu.
            return frame;
        }
    }

    protected override void OnResize(EventArgs e)
    {
        base.OnResize(e);
        bool next = WindowState == FormWindowState.Maximized;
        if (next == maximized) return;
        maximized = next;
        if (web != null && !web.IsDisposed && web.CoreWebView2 != null)
            web.CoreWebView2.PostWebMessageAsJson(json.Serialize(new { type="windowState", maximized }));
    }

    // Unsupported DWM attributes are ignored on older Windows builds.
    [DllImport("dwmapi.dll")]
    private static extern int DwmSetWindowAttribute(IntPtr window, int attribute, ref int value, int size);
    protected override void OnHandleCreated(EventArgs e)
    {
        base.OnHandleCreated(e);
        const int immersiveDarkMode=20, cornerPreference=33, borderColor=34, captionColor=35;
        int dark=1, square=1, noBorder=unchecked((int)0xFFFFFFFE), black=0;
        DwmSetWindowAttribute(Handle,immersiveDarkMode,ref dark,sizeof(int));
        DwmSetWindowAttribute(Handle,cornerPreference,ref square,sizeof(int));
        DwmSetWindowAttribute(Handle,borderColor,ref noBorder,sizeof(int));
        DwmSetWindowAttribute(Handle,captionColor,ref black,sizeof(int));
    }

    private async void Open(object sender, EventArgs args)
    {
        try
        {
            CoreWebView2Environment.SetLoaderDllFolderPath(Program.PrepareLoader());
            var environment = await CoreWebView2Environment.CreateAsync(null, Path.Combine(Program.Data,"WebView"));
            if (IsDisposed) return;
            await web.EnsureCoreWebView2Async(environment);
            var core = web.CoreWebView2;
            core.Settings.AreDefaultContextMenusEnabled = false;
            core.Settings.AreDevToolsEnabled = false;
            core.Settings.AreHostObjectsAllowed = false;
            core.Settings.IsStatusBarEnabled = false;
            core.Settings.IsNonClientRegionSupportEnabled = true;
            byte[] page = Program.Resource("interface.html");
            core.AddWebResourceRequestedFilter(AppUrl+"*", CoreWebView2WebResourceContext.All);
            core.WebResourceRequested += (s,e) => {
                bool home=IsApp(e.Request.Uri);
                e.Response=environment.CreateWebResourceResponse(new MemoryStream(home?page:new byte[0],false),
                    home?200:404,home?"OK":"Not Found","Content-Type: text/html; charset=utf-8\r\nCache-Control: no-store");
            };
            core.NavigationStarting += (s,e) => { if (!IsApp(e.Uri)) e.Cancel=true; };
            core.NewWindowRequested += (s,e) => {
                e.Handled=true;
                Uri uri;
                if (e.IsUserInitiated && Uri.TryCreate(e.Uri,UriKind.Absolute,out uri) && uri.Scheme=="https")
                    try { Process.Start(new ProcessStartInfo(uri.AbsoluteUri){UseShellExecute=true}); }
                    catch (Exception ex) { MessageBox.Show(this,ex.Message,Text); }
            };
            core.WebMessageReceived += MessageReceived;
            core.Navigate(AppUrl);
        }
        catch (Exception ex)
        {
            if (IsDisposed) return;
            MessageBox.Show(this,"Не удалось открыть окно приложения.\n\n" + ex.GetBaseException().Message,Text,MessageBoxButtons.OK,MessageBoxIcon.Error);
            allowExit=true;
            Close();
        }
    }
    private static bool IsApp(string url) { return url==AppUrl || url.StartsWith(AppUrl+"#",StringComparison.Ordinal); }
    private static string Str(Dictionary<string,object> data,string key)
    {
        object value;
        if(!data.TryGetValue(key,out value) || !(value is string)) throw new InvalidDataException("Неполный запрос приложения.");
        return (string)value;
    }
    private static long Number(Dictionary<string,object> data,string key)
    {
        object v;
        if(!data.TryGetValue(key,out v) || !(v is int || v is long)) throw new InvalidDataException("Некорректное значение.");
        return Convert.ToInt64(v);
    }
    private async void MessageReceived(object sender,CoreWebView2WebMessageReceivedEventArgs e)
    {
        if (!IsApp(e.Source) || IsDisposed) return;
        long id=0; object result=null; string error=null,action=null;
        try
        {
            var data=json.Deserialize<Dictionary<string,object>>(e.WebMessageAsJson);
            id=Number(data,"id");
            action=Str(data,"action");
            if((pendingOperation=="updating-app"||pendingOperation=="updating-module")&&
               new[]{"menu","apply","restore","forget","pick","pickFolder","addFound","relocate","repairMode","tuneChange","saveModeSettings","skipNext","installUpdate"}.Contains(action))
                throw new InvalidOperationException("Дождись завершения обновления Boost.");
            switch(action)
            {
                case "system": result=await Task.Run((Func<object>)Hardware.Read); break;
                case "devices": result=await Task.Run((Func<object>)Tuning33.Devices); break;
                case "tuneList": result=await Task.Run((Func<object>)Tuning33.Settings); break;
                case "tuneChange": result=await ChangeSettings(data); break;
                case "pulse": result=ReadPulse(); break;
                case "library": result=await Task.Run((Func<object>)LibraryData); break;
                case "findGames": result=await FindGames(); break;
                case "cancelFind": CancelDiscovery(); result=true; break;
                case "skipNext": result=await SetSkipNext(KnownGame(data),Flag(data,"enabled")); break;
                case "repairMode": result=await RepairModule(); await RefreshTrayAsync(); break;
                case "startupUpdate": result=await StartupUpdate(); break;
                case "checkUpdate": result=await PreviewUpdate(false); break;
                case "chooseUpdate": result=await PreviewUpdate(true); break;
                case "installUpdate": await InstallUpdate(Str(data,"token")); result=true; break;
                case "syncModule": result=await RetryModule(); break;
                case "previewReport": result=await PreviewReport(); break;
                case "copyReport": result=CopyReport(Str(data,"token")); break;
                case "screenSettings":
                    Process.Start(new ProcessStartInfo("ms-settings:display-advanced"){UseShellExecute=true});
                    result=true;
                    break;
                case "menu": OpenMenu(checked((int)Number(data,"item"))); result=true; break;
                case "history": await historyQueue; result=await Task.Run((Func<object>)games.History); break;
                case "diagnostics":
                    if(diagnosticsBusy)throw new InvalidOperationException("Проверка уже запущена.");
                    diagnosticsBusy=true;
                    try {
                        string warning;
                        var paths=games.VisiblePaths(out warning);
                        lastScan=await Task.Run(()=>Diagnostics.Scan(paths,systemFolder,warning,Tuning33.Backups,engine.Read,stopBackground.Token));
                        result=lastScan;
                    } finally {diagnosticsBusy=false;}
                    break;
                case "recover": await RecoverMode(); result=lastMode; break;
                case "pickFolder": case "addFound": case "pick": case "forget": case "relocate": result=EditLibrary(action,data); break;
                case "profile": case "apply": case "restore": result=await Game(action,data); break;
                case "license": result=Program.Text("notices.txt"); break;
                case "gameMode": await RefreshTrayAsync(); clientReady=true; result=lastMode; break;
                case "modeSettings": result=await Task.Run(()=>GameSettings.Snapshot(engine,systemFolder)); break;
                case "saveModeSettings": result=await SaveModeSettings(data); break;
                case "modeOn": case "modeOff":
                    await ChangeMode(action=="modeOn");
                    result=lastMode;
                    break;
                case "exit": await ExitFromMenu(); return;
                case "windowState": result=WindowState==FormWindowState.Maximized; break;
                case "minimize": WindowState=FormWindowState.Minimized; break;
                case "toggleMaximize":
                    WindowState=WindowState==FormWindowState.Maximized?FormWindowState.Normal:FormWindowState.Maximized;
                    break;
                case "close": HideToTray(); break;
                default: throw new InvalidDataException("Неизвестная команда.");
            }
        }
        catch(Exception ex) { lastFailure=action; error=ex.GetBaseException().Message; }
        if(!IsDisposed && web.CoreWebView2!=null)
            web.CoreWebView2.PostWebMessageAsJson(json.Serialize(new {id,result,error}));
    }
    private static readonly string systemFolder=Path.Combine(Path.GetPathRoot(Environment.SystemDirectory),"PLAYSIN333");
    private readonly GameLibrary games=new GameLibrary(Program.Data,systemFolder);
    private string scriptPath { get {return Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"PLAYSIN BOOST 3.0.bat");} }
    private readonly Stopwatch packTimer=new Stopwatch();
    private bool checkingPack, checkAgain;
    private PackStatus InspectPack()
    {
        return PackStatus.Check(scriptPath,Program.Resource("launcher.sha256"),Program.Version);
    }
    private async Task CheckPackOnFocus()
    {
        if(IsDisposed||Disposing||web.CoreWebView2==null)return;
        if(checkingPack){checkAgain=true;return;}
        checkingPack=true;
        try
        {
            // A quick return from Explorer must not leave the previous result
            // visible until another focus event. Coalesce bursts of activations.
            do
            {
                if(packTimer.IsRunning&&packTimer.ElapsedMilliseconds<2000)
                    await Task.Delay(Math.Max(1,2000-(int)packTimer.ElapsedMilliseconds));
                if(IsDisposed||Disposing||web.CoreWebView2==null)return;
                checkAgain=false;
                packTimer.Restart();
                var packStatus=await Task.Run((Func<PackStatus>)InspectPack);
                if(IsDisposed||Disposing||web.CoreWebView2==null)return;
                web.CoreWebView2.PostWebMessageAsJson(json.Serialize(new {type="packStatus",packStatus}));
            }while(checkAgain);
        }
        catch(COMException){}catch(InvalidOperationException){}
        finally {checkingPack=false;}
    }
    private void OpenMenu(int item)
    {
        if(!new[]{1,2,4,6,10,12,16}.Contains(item))throw new InvalidOperationException("Неизвестный пункт меню.");
        var status=InspectPack();
        if(status.state!="ready")throw new InvalidOperationException(status.detail);
        Process.Start(new ProcessStartInfo(scriptPath,item.ToString()){UseShellExecute=true,WorkingDirectory=Path.GetDirectoryName(scriptPath)});
    }
    private AutoGameProfile[] AutoGameProfiles()
    {
        return games.AutoProfiles();
    }
    private Task historyQueue=Task.FromResult(0);
    private void RecordModeEvent(string title,string detail,bool failed=false,string sessionId=null,string stage=null,string game="")
    {
        historyQueue=historyQueue.ContinueWith(_=>games.Record("mode",title,detail??"",game,failed?"error":"ok",sessionId,stage),
            TaskScheduler.Default);
    }
    private object LibraryData()
    {
        var status=InspectPack();
        return games.Snapshot(status.state=="ready",status);
    }
    private string KnownGame(Dictionary<string,object> data)
    {
        string path=Str(data,"path");
        if(!GameLibrary.IsExe(path)||!games.Paths().Contains(path,StringComparer.OrdinalIgnoreCase))throw new InvalidDataException("Сначала выбери EXE в библиотеке.");
        return path;
    }
    private object EditLibrary(string action,Dictionary<string,object> data)
    {
        if(profileBusy||savingGameSettings||pendingOperation=="repairing")throw new InvalidOperationException("Дождись завершения операции с профилем.");
        string old=action=="relocate"||action=="forget"?KnownGame(data):null,path=null;
        if(action!="forget")
        {
            if(action=="addFound")
            {
                if(foundGames==null)throw new InvalidOperationException("Сначала выполни поиск игр.");
                path=foundGames.Select(Str(data,"path"));
            }
            else using(var dialog=new OpenFileDialog{Title="Выбери EXE игры",Filter="Приложения Windows (*.exe)|*.exe",CheckFileExists=true,RestoreDirectory=true})
            {
                if(action=="pickFolder")
                {
                    if(foundGames==null)throw new InvalidOperationException("Сначала выполни поиск игр.");
                    dialog.InitialDirectory=foundGames.SelectFolder(Str(data,"path"));
                }
                if(dialog.ShowDialog(this)!=DialogResult.OK)return null;
                path=Path.GetFullPath(dialog.FileName);
            }
            if(games.Paths().Contains(path,StringComparer.OrdinalIgnoreCase)&&old==null)return new {path,library=LibraryData()};
        }
        if(old!=null)
        {
            var choice=path==null?"Убрать игру из библиотеки?":"Сменить путь? Автоматический режим для нового файла нужно включить заново.";
            if(!Confirm(choice+"\n\n"+old+"\n\nНастройки Windows и RTSS останутся. Если нужен возврат GPU, сначала восстанови его в профиле. Копии сохранятся."))return null;
        }
        try {games.ChangePath(old,path);}
        finally {InvalidateAutoProfiles();}
        historyQueue=historyQueue.ContinueWith(_=>games.Record("profile",old==null?"Игра добавлена":path==null?"Игра убрана из библиотеки":"Изменён путь игры",
            old!=null&&path!=null?old+" → "+path:path??old,path??old),TaskScheduler.Default);
        return new {path,library=LibraryData()};
    }
    private bool Confirm(string message)
    {
        return MessageBox.Show(this,message,Text,MessageBoxButtons.OKCancel,MessageBoxIcon.Question,MessageBoxDefaultButton.Button2)==DialogResult.OK;
    }
    private static bool Flag(Dictionary<string,object> data,string key)
    {
        object item;
        if(!data.TryGetValue(key,out item)||!(item is bool))throw new InvalidDataException("Некорректная настройка.");
        return (bool)item;
    }
    private static string Label(string kind,long value)
    {
        if(kind=="FPS")return value==0?"без лимита":value+" FPS";
        return value==2?"высокая производительность":value==1?"энергосбережение":value==0?"выбор Windows (явно)":"выбор Windows";
    }
    private async Task<object> Game(string action,Dictionary<string,object> data)
    {
        if(profileBusy||savingGameSettings||pendingOperation=="repairing")throw new InvalidOperationException("Дождись завершения операции с профилем.");
        string path=KnownGame(data);
        profileBusy=true;
        try
        {
            var changes=new List<string>();
            var targets=new Dictionary<string,long>();
            var before=new Dictionary<string,long>();
            GamePreferences options=null;
            bool restore=action=="restore";
            if(action!="profile")
            {
                foreach(string kind in new[]{"GPU","FPS"})
                {
                    if(restore?Str(data,"kind")!=kind:!data.ContainsKey(kind))continue;
                    long expected=Number(data,"old"+kind),target=Number(data,restore?"original":kind);
                    if(kind=="FPS"?target<0||target>(restore?(long)UInt32.MaxValue:1000L):target< -1||target>2)throw new InvalidDataException("Значение вне диапазона.");
                    if(!restore&&expected==target)continue;
                    targets[kind]=target;before[kind]=expected;
                    changes.Add((restore?"Вернуть · ":"")+kind+" · "+Label(kind,expected)+" → "+Label(kind,target));
                    if(kind=="FPS"&&games.Paths().Count(p=>String.Equals(Path.GetFileName(p),Path.GetFileName(path),StringComparison.OrdinalIgnoreCase))>1)
                        changes.Add("Лимит RTSS общий для всех файлов с именем "+Path.GetFileName(path)+".");
                }
                if(action=="apply"&&data.ContainsKey("enabled"))
                {
                    options=new GamePreferences{enabled=Flag(data,"enabled"),power=Flag(data,"power"),downloads=Flag(data,"downloads"),close=Flag(data,"close")};
                    if(data.ContainsKey("closePrograms")&&data["closePrograms"]!=null)
                        options.closePrograms=GamePrograms.Validate(data["closePrograms"],false);
                    if(data.ContainsKey("eco"))options.eco=Flag(data,"eco");
                    if(data.ContainsKey("keepBrowsers"))options.keepBrowsers=Flag(data,"keepBrowsers");
                    if(options.enabled&&options.close&&options.closePrograms!=null&&options.closePrograms.Length==0)
                        throw new InvalidDataException("Выбери программы для закрытия или отключи закрытие.");
                    if(options.enabled&&!File.Exists(path))throw new InvalidDataException("Проверь путь к игре.");
                    changes.Add(options.Describe());
                    var mode=await engine.ReadAsync();
                    if(options.enabled&&options.close&&options.closePrograms==null)
                    {
                        if(mode.options==null||mode.options.programs==null||mode.options.programs.Length==0)
                            throw new InvalidDataException("Общий список пуст. Выбери программы для этой игры или отключи закрытие.");
                        changes.Add("При запуске игры BOOST попросит закрыться программы из списка игрового модуля. Сейчас в нём "+String.Join(", ",mode.options.programs)+".");
                    }
                    if(options.enabled&&options.eco&&mode.options!=null)
                    {
                        var ecoTargets=mode.options.ecoPrograms.Except(options.close?(options.closePrograms??mode.options.programs):new string[0],StringComparer.OrdinalIgnoreCase)
                            .Except(options.keepBrowsers?GamePrograms.Browsers:new string[0],StringComparer.OrdinalIgnoreCase).ToArray();
                        changes.Add(ecoTargets.Length>0?"EcoQoS · "+String.Join(", ",ecoTargets):"В текущем списке для EcoQoS не осталось программ.");
                    }
                    if(options.enabled&&((options.eco||options.close&&options.closePrograms!=null)&&!mode.supportsLists||
                        options.eco&&options.keepBrowsers&&!mode.supportsBrowserExclusion))
                        changes.Add("Для запуска проверь игровой модуль в разделе «Обновления».");
                }
                if(changes.Count==0)throw new InvalidDataException("Нет изменений.");
                if(!Confirm(String.Join("\n",changes)+"\n\n"+path+"\n\nПодтвердить изменения?"))return null;
            }
            var result=new ProfileResult();
            foreach(var pair in targets)
            {
                var kind=pair.Key;
                try
                {
                    var updated=json.Deserialize<Dictionary<string,object>>(await Task.Run(()=>RunWorker(path,restore?"restore":"save",kind,before[kind],pair.Value)));
                    var raw=updated[kind.ToLowerInvariant()];
                    string summary=kind+" · "+Label(kind,before[kind])+" → "+(raw==null?"повторное чтение недоступно":Label(kind,Convert.ToInt64(raw)));
                    result.Saved(kind,summary);
                    await Task.Run(()=>games.Record("profile",restore?"Возврат "+kind:"Изменение "+kind,summary,path));
                }
                catch(Exception ex)
                {
                    string reason=kind+" · "+ex.GetBaseException().Message;
                    historyQueue=historyQueue.ContinueWith(_=>games.Record("profile","Ошибка сохранения",reason,path,"error"),TaskScheduler.Default);
                    result.Failed(reason);
                    break;
                }
            }
            if(options!=null&&!result.partial)
            {
                try
                {
                    var old=games.Get(path);
                    games.Set(path,options); InvalidateAutoProfiles();
                    result.Saved("options",options.Describe());
                    await Task.Run(()=>games.Record("profile","Параметры игры",old.Describe()+" → "+options.Describe(),path));
                }
                catch(Exception ex)
                {
                    string message="Автоматический режим не сохранён. "+ex.Message;
                    historyQueue=historyQueue.ContinueWith(_=>games.Record("profile","Ошибка профиля",message,path,"error"),TaskScheduler.Default);
                    result.Failed(message);
                }
            }
            await Task.Run(()=>result.ReadBack(
                ()=>new JavaScriptSerializer().DeserializeObject(RunWorker(path,"read","GPU",0,0)),
                ()=>games.Get(path),games.historyWarning));
            if(result.partial)lastFailure=action;
            return result;
        }
        finally {profileBusy=false;}
    }
    private string RunWorker(string path,string action,string kind,long expected,long target)
    {
        using(var ps=PowerShell.Create())
        {
            ps.AddScript(worker).AddParameter("GamePath",path).AddParameter("Action",action).AddParameter("Kind",kind).AddParameter("Expected",expected).AddParameter("Target",target);
            var output=ps.Invoke();
            // Caught per-field errors also set HadErrors. The worker returns them
            // as notes so that the other fields can still be read independently.
            if(ps.Streams.Error.Count>0 || output.Count!=1)throw new InvalidOperationException(ps.Streams.Error.Count>0?ps.Streams.Error[0].ToString():"Не удалось прочитать профиль.");
            return output[0].ToString();
        }
    }
}

internal static class Hardware
{
    internal static string Query(string table,string key)
    {
        try
        {
            var values=new List<string>();
            using(var search=new ManagementObjectSearcher("SELECT "+key+" FROM "+table))
            {
                search.Options.Timeout=TimeSpan.FromSeconds(5);
                using(var rows=search.Get())
                    foreach(ManagementObject row in rows)
                        using(row){var v=Convert.ToString(row[key]).Trim();if(v.Length>0&&!values.Contains(v))values.Add(v);}
            }
            if(values.Count>0)return String.Join(" · ",values);
        }catch(ManagementException){} catch(UnauthorizedAccessException){} catch(COMException){}
        return "Недоступно";
    }
    private static string GB(long bytes) {return Math.Round((double)bytes/(1024*1024*1024))+" ГБ";}
    internal static object Read()
    {
        var drive=new DriveInfo(Path.GetPathRoot(Environment.SystemDirectory));
        long ram; var display=Screen.PrimaryScreen.Bounds;
        return new {os=Query("Win32_OperatingSystem","Caption"),cpu=Query("Win32_Processor","Name"),gpu=Query("Win32_VideoController","Name"),
            ram=Int64.TryParse(Query("Win32_ComputerSystem","TotalPhysicalMemory"),out ram)?GB(ram):"Недоступно",
            display=display.Width+" × "+display.Height,drive=drive.Name,free=GB(drive.AvailableFreeSpace)};
    }
}
