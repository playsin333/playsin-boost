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
[assembly: AssemblyVersion("3.1.0.0")]
[assembly: AssemblyFileVersion("3.1.0.0")]

internal static class Program
{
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
        using(var show=new EventWaitHandle(false,EventResetMode.AutoReset,@"Local\playsin-boost-show-"+sid,out first))
        {
            if(!first){show.Set();return;}
            using(var window=new BoostWindow(new InstalledGameMode()))
            {
                var handle=window.Handle;
                var listener=ThreadPool.RegisterWaitForSingleObject(show,(state,timeout)=>{
                    try{window.BeginInvoke((Action)window.ShowFromTray);}catch(InvalidOperationException){}
                },null,Timeout.Infinite,false);
                try{Application.Run(window);}finally{listener.Unregister(null);}
            }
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

    internal BoostWindow(InstalledGameMode gameMode)
    {
        engine=gameMode;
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
        long id=0; object result=null; string error=null;
        try
        {
            var data=json.Deserialize<Dictionary<string,object>>(e.WebMessageAsJson);
            id=Number(data,"id");
            var action=Str(data,"action");
            switch(action)
            {
                case "system": result=await Task.Run((Func<object>)Hardware.Read); break;
                case "library": result=LibraryData(); break;
                case "menu": OpenMenu(checked((int)Number(data,"item"))); result=true; break;
                case "history": result=games.History(); break;
                case "diagnostics":
                    if(diagnosticsBusy)throw new InvalidOperationException("Проверка уже запущена.");
                    diagnosticsBusy=true;
                    try {
                        var paths=games.Paths();
                        result=await Task.Run(()=>Diagnostics.Scan(paths,systemFolder));
                    } finally {diagnosticsBusy=false;}
                    break;
                case "recover": await RecoverMode(); result=lastMode; break;
                case "pick": case "forget": case "relocate": result=EditLibrary(action,data); break;
                case "profile": case "apply": case "restore": result=await Game(action,data); break;
                case "license": result=Program.Text("notices.txt"); break;
                case "gameMode": UpdateTray(); result=lastMode; break;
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
        catch(Exception ex) { error=ex.GetBaseException().Message; }
        if(!IsDisposed && web.CoreWebView2!=null)
            web.CoreWebView2.PostWebMessageAsJson(json.Serialize(new {id,result,error}));
    }
    private static readonly string systemFolder=Path.Combine(Path.GetPathRoot(Environment.SystemDirectory),"PLAYSIN333");
    private readonly GameLibrary games=new GameLibrary(Program.Data,systemFolder);
    private string scriptPath { get {return Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"PLAYSIN BOOST 3.0.bat");} }
    private bool PackReady()
    {
        try {
            using(var f=File.OpenRead(scriptPath))
            using(var sha=SHA256.Create())return sha.ComputeHash(f).SequenceEqual(Program.Resource("launcher.sha256"));
        }catch(IOException){return false;}catch(UnauthorizedAccessException){return false;}
    }
    private void OpenMenu(int item)
    {
        if(!new[]{1,2,4,6,9,10,12,13,16}.Contains(item)||!PackReady())
            throw new InvalidOperationException("Распакуй комплект 3.1.0 целиком и запусти приложение рядом с его BAT.");
        Process.Start(new ProcessStartInfo(scriptPath,item.ToString()){UseShellExecute=true,WorkingDirectory=Path.GetDirectoryName(scriptPath)});
    }
    private AutoGameProfile[] AutoGameProfiles()
    {
        return games.AutoProfiles();
    }
    private void RecordModeEvent(string title,string detail,bool failed=false)
    {
        games.Record("mode",title,detail??"","",failed?"error":"ok");
    }
    private object LibraryData()
    {
        return new {paths=games.Paths(),automatic=games.AutomaticPaths(),pack=PackReady(),warning=games.historyWarning};
    }
    private string KnownGame(Dictionary<string,object> data)
    {
        string path=Str(data,"path");
        if(!GameLibrary.IsExe(path)||!games.Paths().Contains(path,StringComparer.OrdinalIgnoreCase))throw new InvalidDataException("Сначала выбери EXE в библиотеке.");
        return path;
    }
    private object EditLibrary(string action,Dictionary<string,object> data)
    {
        if(profileBusy)throw new InvalidOperationException("Дождись завершения операции с профилем.");
        string old=action=="pick"?null:KnownGame(data),path=null;
        if(action!="forget")
        {
            using(var dialog=new OpenFileDialog{Title="Выбери EXE игры",Filter="Приложения Windows (*.exe)|*.exe",CheckFileExists=true,RestoreDirectory=true})
            {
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
        games.ChangePath(old,path); InvalidateAutoProfiles();
        games.Record("profile",old==null?"Игра добавлена":path==null?"Игра убрана из библиотеки":"Изменён путь игры",
            old!=null&&path!=null?old+" → "+path:path??old,path??old);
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
        if(profileBusy)throw new InvalidOperationException("Дождись завершения операции с профилем.");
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
                    long expected=Number(data,"old"+kind),target=restore?0:Number(data,kind);
                    if(!restore&&(kind=="FPS"?target<0||target>1000:target< -1||target>2))throw new InvalidDataException("Значение вне диапазона.");
                    if(!restore&&expected==target)continue;
                    targets[kind]=target;before[kind]=expected;
                    changes.Add(kind+" · "+Label(kind,expected)+" → "+(restore?"исходное значение":Label(kind,target)));
                    if(kind=="FPS"&&games.Paths().Count(p=>String.Equals(Path.GetFileName(p),Path.GetFileName(path),StringComparison.OrdinalIgnoreCase))>1)
                        changes.Add("Лимит RTSS общий для всех файлов с именем "+Path.GetFileName(path)+".");
                }
                if(action=="apply"&&data.ContainsKey("enabled"))
                {
                    options=new GamePreferences{enabled=Flag(data,"enabled"),power=Flag(data,"power"),downloads=Flag(data,"downloads"),close=Flag(data,"close")};
                    if(options.enabled&&!File.Exists(path))throw new InvalidDataException("Проверь путь к игре.");
                    changes.Add(options.Describe());
                    var mode=engine.Read();
                    if(options.enabled&&options.close&&mode.options!=null)
                        changes.Add("При запуске игры BOOST попросит закрыться программы из списка игрового модуля. Сейчас в нём "+String.Join(", ",mode.options.programs)+".");
                }
                if(changes.Count==0)throw new InvalidDataException("Нет изменений.");
                if(!Confirm(String.Join("\n",changes)+"\n\n"+path+"\n\nПодтвердить изменения?"))return null;
            }
            var completed=new List<string>();
            foreach(var pair in targets)
            {
                var kind=pair.Key;
                try
                {
                    var updated=json.Deserialize<Dictionary<string,object>>(await Task.Run(()=>RunWorker(path,restore?"restore":"save",kind,before[kind],pair.Value)));
                    var raw=updated[kind.ToLowerInvariant()];
                    string summary=kind+" · "+Label(kind,before[kind])+" → "+(raw==null?"повторное чтение недоступно":Label(kind,Convert.ToInt64(raw)));
                    completed.Add(summary);
                    games.Record("profile",restore?"Возврат "+kind:"Изменение "+kind,summary,path);
                }
                catch(Exception ex)
                {
                    string reason=(completed.Count>0?"Уже сохранено "+String.Join(", ",completed)+". ":"")+kind+" · "+ex.GetBaseException().Message;
                    games.Record("profile","Ошибка сохранения",reason,path,"error");
                    throw new InvalidOperationException(reason);
                }
            }
            if(options!=null)
            {
                var old=games.Get(path);
                try {games.Set(path,options); InvalidateAutoProfiles();}
                catch(Exception ex)
                {
                    string message=(completed.Count>0?"Уже сохранено "+String.Join(", ",completed)+". ":"")+"Автоматический режим не сохранён. "+ex.Message;
                    games.Record("profile","Ошибка профиля",message,path,"error");
                    throw new InvalidOperationException(message);
                }
                games.Record("profile","Параметры игры",old.Describe()+" → "+options.Describe(),path);
                completed.Add(options.Describe());
            }
            var rawProfile=await Task.Run(()=>RunWorker(path,"read","GPU",0,0));
            return new {values=json.DeserializeObject(rawProfile),options=games.Get(path),changes=completed,warning=games.historyWarning};
        }
        finally {profileBusy=false;}
    }
    private string RunWorker(string path,string action,string kind,long expected,long target)
    {
        using(var ps=PowerShell.Create())
        {
            ps.AddScript(worker).AddParameter("GamePath",path).AddParameter("Action",action).AddParameter("Kind",kind).AddParameter("Expected",expected).AddParameter("Target",target);
            var output=ps.Invoke();
            if(ps.HadErrors || output.Count!=1)throw new InvalidOperationException(ps.Streams.Error.Count>0?ps.Streams.Error[0].ToString():"Не удалось прочитать профиль.");
            return output[0].ToString();
        }
    }
}

internal static class Hardware
{
    private static string Query(string table,string key)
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
