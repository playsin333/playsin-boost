using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Management.Automation;
using System.Security.Cryptography;
using System.Security.Principal;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using System.Windows.Forms;

// Separate, short-lived command for one confirmed set of options. The helper
// never executes a supplied script, app path, command line or output file.
internal static class GameSettings
{
    private const string Command="--game-settings";
    private const string CurrentVersion=@"HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion";
    private static int WindowsBuild()
    {
        try
        {
            int build;
            var value=Microsoft.Win32.Registry.GetValue(CurrentVersion,"CurrentBuildNumber","");
            return Int32.TryParse(value as string,out build)?build:0;
        }
        catch{return 0;}
    }
    private static bool EcoSupported(){return WindowsBuild()>=22000;}
    private static bool DownloadsSupported()
    {
        try
        {
            string edition=Microsoft.Win32.Registry.GetValue(CurrentVersion,"EditionID","") as string;
            if(WindowsBuild()<17134||!Regex.IsMatch(edition??"","^(Professional|Enterprise|Education|IoTEnterprise)",RegexOptions.IgnoreCase))return false;
            var xml=new System.Xml.XmlDocument{XmlResolver=null};
            xml.Load(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows),"PolicyDefinitions","DeliveryOptimization.admx"));
            return xml.SelectSingleNode("//*[@valueName='DOPercentageMaxBackgroundBandwidth' or @valueName='PercentageMaxBackgroundBandwidth']")!=null;
        }
        catch{return false;}
    }
    private static bool PurgeSupported()
    {
        long bytes;
        if(!Int64.TryParse(Hardware.Query("Win32_ComputerSystem","TotalPhysicalMemory"),out bytes))return false;
        var gb=Math.Round(bytes/1073741824.0);
        return gb>0&&gb<=16;
    }

    internal static string Revision(string root)
    {
        string path=Path.Combine(root,"state.json");
        if(!File.Exists(path))return "missing";
        var file=new FileInfo(path);
        if(file.Length>8388608||(file.Attributes&FileAttributes.ReparsePoint)!=0)
            throw new InvalidDataException("Проверь файл состояния игрового модуля.");
        using(var stream=new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.ReadWrite|FileShare.Delete))
        using(var sha=SHA256.Create())return BitConverter.ToString(sha.ComputeHash(stream)).Replace("-","");
    }
    internal static object Snapshot(InstalledGameMode engine,string root,string warning="")
    {
        var names=new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        int session;
        using(var current=Process.GetCurrentProcess())session=current.SessionId;
        foreach(var p in Process.GetProcesses())
        {
            using(p)try {if(p.SessionId==session)names.Add(p.ProcessName);}
            catch(InvalidOperationException){}catch(Win32Exception){}catch(NotSupportedException){}
        }
        var choices=GamePrograms.Closable.Union(GamePrograms.Eco,StringComparer.OrdinalIgnoreCase)
            .Select(name=>new {name,running=names.Contains(name),eco=GamePrograms.Eco.Contains(name),close=GamePrograms.Closable.Contains(name)})
            .OrderByDescending(p=>p.running).ThenBy(p=>p.name).ToArray();
        string revision="";
        ModeState state;
        try
        {
            revision=Revision(root);
            state=engine.Read();
            if(revision!=Revision(root))throw new IOException("Конфигурация изменилась. Обнови параметры.");
        }
        catch(Exception ex){revision="";warning=ex.Message;state=engine.Read();}
        return new {state,choices,ecoSupported=EcoSupported(),downloadsSupported=DownloadsSupported(),purgeSupported=PurgeSupported(),revision,warning};
    }
    private static object Value(Dictionary<string,object> data,string key)
    {
        object value;
        if(!data.TryGetValue(key,out value))throw new InvalidDataException("Нет поля параметров "+key+".");
        return value;
    }
    private static bool Flag(Dictionary<string,object> data,string key)
    {
        object value=Value(data,key);
        if(!(value is bool))throw new InvalidDataException("Проверь параметр "+key+".");
        return (bool)value;
    }
    internal static Dictionary<string,object> Validate(Dictionary<string,object> data,bool supportsEco)
    {
        var programs=GamePrograms.Validate(Value(data,"programs"),false);
        var eco=GamePrograms.Validate(Value(data,"ecoPrograms"),true);
        if(eco.Length>0&&!supportsEco)throw new InvalidDataException("EcoQoS доступен в Windows 11.");
        if(programs.Intersect(eco,StringComparer.OrdinalIgnoreCase).Any())
            throw new InvalidDataException("Выбери для каждой программы только одно действие.");
        var revision=Value(data,"revision") as string;
        var limit=Value(data,"downloads");
        if(!Regex.IsMatch(revision??"",@"\A(?:[A-F0-9]{64}|missing)\z")||!(limit is int)||((int)limit!=0&&(int)limit!=10))
            throw new InvalidDataException("Обнови параметры режима и повтори выбор.");
        return new Dictionary<string,object>{
            {"programs",programs},{"ecoPrograms",eco},{"revision",revision},{"downloads",limit},
            {"force",Flag(data,"force")&&programs.Length>0},{"purge",Flag(data,"purge")},{"preparePower",Flag(data,"preparePower")}
        };
    }
    private static string Describe(Dictionary<string,object> options)
    {
        var text=new List<string>{"Установить или обновить игровой модуль и сохранить параметры?",
            "BOOST обновит служебные файлы и задачи планировщика. Ярлыки рабочего стола сохранятся без изменений."};
        var close=(string[])options["programs"];
        var eco=(string[])options["ecoPrograms"];
        text.Add("\nЗакрывать · "+(close.Length==0?"ничего":String.Join(", ",close)));
        if((bool)options["force"])text.Add("При ручном запуске программы могут быть закрыты принудительно. Несохранённые данные можно потерять.");
        if(close.Length>0)text.Add("После игры программы автоматически не откроются.");
        text.Add("EcoQoS · "+(eco.Length==0?"выключен":String.Join(", ",eco)));
        text.Add("Фоновые загрузки Windows · "+((int)options["downloads"]==0?"без лимита":"10%"));
        text.Add("Очистка standby-памяти при нехватке · "+((bool)options["purge"]?"разрешена до 16 ГБ RAM":"выключена"));
        if((bool)options["preparePower"])text.Add("Подготовить отдельное питание от сети на время игры.");
        return String.Join("\n",text);
    }

    internal static int Launch(Dictionary<string,object> data)
    {
        var options=Validate(data,EcoSupported());
        string sid=WindowsIdentity.GetCurrent().User.Value;
        var request=Convert.ToBase64String(Encoding.UTF8.GetBytes(new JavaScriptSerializer().Serialize(options)));
        var info=new ProcessStartInfo(Application.ExecutablePath,Command+" "+sid+" "+request){
            UseShellExecute=true, Verb="runas", WorkingDirectory=AppDomain.CurrentDomain.BaseDirectory
        };
        try
        {
            using(var p=Process.Start(info))
            {
                if(p==null)throw new IOException("Не удалось открыть подтверждение игрового модуля.");
                p.WaitForExit();
                return p.ExitCode;
            }
        }
        catch(Win32Exception ex){if(ex.NativeErrorCode==1223)return 2;throw;}
    }

    internal static bool TryHandleCommand(string[] args)
    {
        if(args.Length<2||args[1]!=Command)return false;
        Environment.ExitCode=1;
        try
        {
            var me=WindowsIdentity.GetCurrent();
            if(args.Length!=4||me.User.Value!=args[2]||!new WindowsPrincipal(me).IsInRole(WindowsBuiltInRole.Administrator))
                throw new InvalidOperationException("Повышение прав требуется в той же учётной записи.");
            if(args[3].Length>8192)throw new InvalidDataException("Слишком большой запрос.");
            var json=new JavaScriptSerializer();
            var options=Validate(json.Deserialize<Dictionary<string,object>>(Encoding.UTF8.GetString(Convert.FromBase64String(args[3]))),EcoSupported());
            string launcher=Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"PLAYSIN BOOST 3.0.bat");
            // Verify and parse the very same bytes, with no second read by path.
            byte[] bytes=File.ReadAllBytes(launcher);
            using(var sha=SHA256.Create())
                if(!sha.ComputeHash(bytes).SequenceEqual(Program.Resource("launcher.sha256")))
                    throw new InvalidDataException("Комплект изменился. Распакуй BAT и приложение из одного ZIP.");
            if(MessageBox.Show(Describe(options),"playsin boost · игровой режим",MessageBoxButtons.OKCancel,MessageBoxIcon.Question,
                MessageBoxDefaultButton.Button2)!=DialogResult.OK){Environment.ExitCode=2;return true;}
            Environment.SetEnvironmentVariable("P3_NOMAIN","1");
            Environment.SetEnvironmentVariable("P3_SELF",launcher);
            using(var ps=PowerShell.Create())
            {
                ps.Runspace.SessionStateProxy.SetVariable("BoostDesktopRequest",json.Serialize(options));
                string source=Encoding.UTF8.GetString(bytes);
                // Get-NestedText also copies the header into each generated
                // script. Read that header from the verified bytes as well.
                var signature=Regex.Match(source,@"(?ms)^:: =+.*?^:: =+[^\r\n]*");
                ps.Runspace.SessionStateProxy.SetVariable("BoostDesktopHeader",signature.Success?
                    Regex.Split(signature.Value,@"\r?\n"):new string[0]);
                string script=source+@"
$LogPath=$null
function Get-SignBlock {return $BoostDesktopHeader}
function Ask {throw 'Операция требует отдельного подтверждения в консоли.'}
function Ask-Opt {throw 'Найдена прежняя установка. Сначала проверь её резервные копии в консоли.'}
function Wait-Key {throw 'Установка не завершена. Проверь резервные копии.'}
$choice=ConvertFrom-Json -InputObject $BoostDesktopRequest -ErrorAction Stop
Install-GameModule -DesktopOptions $choice
";
                ps.AddScript(script).Invoke();
                // The BAT deliberately probes optional, sometimes missing files
                // with SilentlyContinue. Only an uncaught failure aborts this call.
                if(ps.InvocationStateInfo.State!=PSInvocationState.Completed)
                    throw ps.InvocationStateInfo.Reason??new InvalidOperationException("Настройки не сохранены.");
            }
            Environment.ExitCode=0;
        }
        catch(Exception ex)
        {
            MessageBox.Show(ex.GetBaseException().Message,"playsin boost · игровой режим",MessageBoxButtons.OK,MessageBoxIcon.Warning);
        }
        return true;
    }
}

internal sealed partial class BoostWindow
{
    private bool savingGameSettings;
    private async Task<object> SaveModeSettings(Dictionary<string,object> data)
    {
        if(profileBusy||closingFromMenu||savingGameSettings||tuningBusy||pendingOperation!=null)
            throw new InvalidOperationException("Дождись завершения текущего действия.");
        savingGameSettings=true;
        try
        {
            var pack=await Task.Run((Func<PackStatus>)InspectPack);
            if(pack.state!="ready")throw new InvalidDataException(pack.detail);
            var current=await engine.ReadAsync();
            if(current.unconfirmedReturn)throw new InvalidOperationException(current.detail);
            if(current.phase!="missing"&&current.phase!="off")
                throw new InvalidOperationException("Выключи режим и дождись восстановления настроек.");
            if(await Task.Run(()=>GameSettings.Revision(systemFolder))!=data["revision"] as string)
                throw new InvalidOperationException("Параметры изменились. Обнови их перед сохранением.");
            int code=await Task.Run(()=>GameSettings.Launch(data));
            if(code==2)return null;
            if(code!=0)throw new InvalidOperationException("Сохранение не подтверждено. Проверь актуальные параметры.");
            engine.Invalidate();
            var state=await engine.ReadAsync();
            var actual=state.options;
            if(actual==null||!state.supportsLists)throw new IOException("Не удалось проверить запись. Обнови параметры режима.");
            var expected=GameSettings.Validate(data,true);
            if(!actual.programs.SequenceEqual((string[])expected["programs"],StringComparer.OrdinalIgnoreCase)||
               !actual.ecoPrograms.SequenceEqual((string[])expected["ecoPrograms"],StringComparer.OrdinalIgnoreCase)||
               actual.force!=(bool)expected["force"]||actual.purge!=(bool)expected["purge"]||actual.downloads!=(int)expected["downloads"])
                throw new IOException("Параметры изменились после записи. Обнови их для проверки.");
            string warning=(!actual.power&&(bool)expected["preparePower"])?"Список сохранён. Отдельное питание не поддерживается на этом ПК.":"";
            var saved=await Task.Run(()=>GameSettings.Snapshot(engine,systemFolder,warning));
            await RefreshTrayAsync();
            return saved;
        }
        finally
        {
            savingGameSettings=false;
            engine.Invalidate();
        }
    }
}
