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
[assembly: AssemblyVersion("3.0.18.0")]
[assembly: AssemblyFileVersion("3.0.18.0")]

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
    private readonly JavaScriptSerializer json = new JavaScriptSerializer();
    private readonly string library = Path.Combine(Program.Data,"library.json");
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
                case "library": result=ReadLibrary(); break;
                case "pick": result=Pick(); break;
                case "profile": case "save": case "restore": result=await Game(action,data); break;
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
    private string[] ReadLibrary()
    {
        string saved=library;
        if(!File.Exists(saved))
        {
            // The first release used a different product name. Read its library until the next save.
            saved=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"Placing Boost","library.json");
            if(!File.Exists(saved))return new string[0];
        }
        var paths=json.Deserialize<string[]>(File.ReadAllText(saved));
        if(paths==null || paths.Any(p=>String.IsNullOrWhiteSpace(p)))throw new InvalidDataException("Не удалось прочитать библиотеку игр.");
        return paths;
    }
    private object Pick()
    {
        using(var dialog=new OpenFileDialog { Title="Выбери EXE игры",Filter="Приложения Windows (*.exe)|*.exe",CheckFileExists=true,RestoreDirectory=true })
        {
            if(dialog.ShowDialog(this)!=DialogResult.OK)return null;
            string path=Path.GetFullPath(dialog.FileName);
            if(!String.Equals(Path.GetExtension(path),".exe",StringComparison.OrdinalIgnoreCase))throw new InvalidDataException("Выбери файл с расширением .exe.");
            using(var gate=new FileStream(library+".lock",FileMode.OpenOrCreate,FileAccess.Write,FileShare.None))
            {
                var paths=ReadLibrary().ToList();
                if(!paths.Contains(path,StringComparer.OrdinalIgnoreCase))
                {
                    paths.Add(path);string tmp=library+"."+Guid.NewGuid().ToString("N");
                    try
                    {
                        File.WriteAllText(tmp,json.Serialize(paths),new UTF8Encoding(false));
                        if(File.Exists(library))File.Replace(tmp,library,null);else File.Move(tmp,library);
                    }
                    finally {if(File.Exists(tmp))File.Delete(tmp);}
                }
                return new {path,paths};
            }
        }
    }
    private async Task<object> Game(string action,Dictionary<string,object> data)
    {
        if(profileBusy)throw new InvalidOperationException("Дождись завершения операции с профилем.");
        string path=Path.GetFullPath(Str(data,"path"));
        if(!ReadLibrary().Contains(path,StringComparer.OrdinalIgnoreCase))throw new InvalidDataException("Сначала выбери EXE в библиотеке.");
        string kind="GPU";long expected=0,target=0;
        profileBusy=true;
        try
        {
            if(action!="profile")
            {
                kind=Str(data,"kind");expected=Number(data,"expected");target=Number(data,"target");
                if(kind!="GPU" && kind!="FPS")throw new InvalidDataException("Неизвестный параметр.");
                if(action=="save" && (kind=="FPS" ? target<0 || target>1000 : target != -1 && target!=0 && target!=1 && target!=2))throw new InvalidDataException("Значение вне диапазона.");
                string change=action=="restore"?"Вернуть исходное значение "+kind:kind=="FPS"?(target==0?"Снять лимит FPS":"Установить лимит "+target+" FPS"):
                    "Видеокарта: "+(target==2?"высокая производительность":target==1?"энергосбережение":"по выбору Windows");
                if(MessageBox.Show(this,change+"?\n\n"+path,Text,MessageBoxButtons.OKCancel,MessageBoxIcon.Question,MessageBoxDefaultButton.Button2)!=DialogResult.OK)return null;
            }
            var text=await Task.Run(()=>RunWorker(path,action=="profile"?"read":action,kind,expected,target));
            return json.DeserializeObject(text);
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
