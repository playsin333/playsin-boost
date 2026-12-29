using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Security.Principal;
using System.Text;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using System.Windows.Forms;

internal static class Tuning33
{
    internal static bool Valid(string id,int v)
    {
        if(id=="boost")return v>=0&&v<=6;
        if(id=="minCpu"||id=="epp")return v>=0&&v<=100;
        if(id=="nvBackground")return v==-1||v==0||(v>=20&&v<=200);
        return UserSettings.Allows(id,v);
    }
    private static IEnumerable<TuneItem> Active()
    {
        var items=UserSettings.Items().ToList();
        try{items.AddRange(Power33.Items().ToArray());}
        catch(Exception e){foreach(string key in new[]{"boost","minCpu","epp"})items.Add(new TuneItem(key,"",null,e.Message));}
        try{items.AddRange(Graphics33.Items().ToArray());}
        catch(Exception e){items.Add(new TuneItem("nvBackground","",null,e.Message));}
        return items;
    }
    private static TuneItem Read(string id,string scope)
    {
        if(TunePlan.Power(id))return Power33.Read(id,scope);
        if(id=="nvBackground")return Graphics33.Items().Single(t=>t.id==id&&t.scope==scope);
        if(!String.IsNullOrEmpty(scope))throw new InvalidDataException("Неизвестная область настройки.");
        return UserSettings.Read(id);
    }
    private static TuneJournal Store(){return new TuneJournal(Program.Data,Active,Read,Valid);}
    internal static TuneBackup[] Backups(){return Store().Backups();}
    internal static object Settings(){return new {rows=Store().Rows(),cpu=Power33.CpuInfo(),maxHardwareChanges=TunePlan.MaxHardwareChanges};}
    internal static object Devices()
    {
        object[] displays=new object[0],bars=new object[0];
        var warnings=new List<string>();
        try{displays=Graphics33.Displays();}catch(Exception e){warnings.Add("Экраны. "+e.Message);}
        try{bars=Graphics33.Bars();}catch(Exception e){warnings.Add("Resizable BAR. "+e.Message);}
        return new {displays,bars,warnings,cpu=Power33.CpuInfo()};
    }
    private static readonly Dictionary<string,string> labels=new Dictionary<string,string>{
        {"boost","CPU Boost"},{"minCpu","Минимум CPU"},{"epp","Энергоэффективность CPU"},{"nvBackground","Фоновый FPS NVIDIA"},
        {"animations","Анимации Windows"},{"minimize","Сворачивание окон"},{"fadeMenus","Анимации меню"},{"drag","Содержимое при перемещении"},
        {"menuDelay","Задержка подменю"},{"repeatDelay","Задержка повтора"},{"repeatSpeed","Скорость повтора"},
        {"transparency","Прозрачность"},{"taskbar","Анимации панели задач"},{"thumbnails","Только значки вместо эскизов"},
        {"extensions","Скрывать расширения"},{"suggestions","Подсказки Проводника"},{"gameMode","Игровой режим Windows"},
        {"capture","Фоновая запись Xbox"},{"welcome","Экран приветствия после обновлений"}
    };
    private static string Value(string id,int? raw)
    {
        if(!raw.HasValue)throw new InvalidDataException();
        int value=raw.Value;
        if(!Valid(id,value))throw new InvalidDataException("Настройка вне диапазона.");
        if(value==-1)return "по умолчанию";
        if(id=="boost")return new[]{"выкл.","вкл.","агрессивный","эффективный","эффективный агрессивный","агрессивный до гарантированной частоты","эффективный до гарантированной частоты"}[value];
        if(id=="nvBackground")return value==0?"без лимита":value+" FPS";
        if(id=="menuDelay")return value+" мс";
        if(id=="minCpu"||id=="epp")return value+"%";
        if(id.StartsWith("repeat"))return value.ToString();
        return value==0?"выкл.":"вкл.";
    }
    internal static string Label(TuneStep s)
    {
        if(s==null||!labels.ContainsKey(s.id))throw new InvalidDataException("Неизвестный параметр.");
        string scheme=TunePlan.Power(s.id)?" · "+Power33.SchemeLabel(s.scope):"";
        return labels[s.id]+scheme+" · "+Value(s.id,s.expected)+" → "+Value(s.id,s.target);
    }
    internal static string Preview(TuneStep[] steps)
    {
        TunePlan.CheckSize(steps);
        string warning=steps.Any(s=>s.id=="capture"&&s.target==1)?UserSettings.CaptureWarning():"";
        return "Подтвердить изменения?\n\n"+String.Join("\n",steps.Select(s=>(s.restore?"Возврат · ":"")+Label(s)))+
            (warning.Length>0?"\n\n"+warning:"")+
            (steps.Any(TunePlan.NeedsAdmin)?"\n\nПитание и драйвер могут запросить права администратора.":"")+
            "\n\nУ каждой настройки своя копия для возврата. Параметры питания действуют только от сети.";
    }
    private static bool IsAdmin()
    {
        using(var id=WindowsIdentity.GetCurrent())return new WindowsPrincipal(id).IsInRole(WindowsBuiltInRole.Administrator);
    }
    private static string Account()
    {
        using(var id=WindowsIdentity.GetCurrent())return id.User.Value;
    }
    // Only a fixed set of numeric driver/power parameters can cross this boundary.
    private static int ApplyHardware(TuneStep[] steps)
    {
        if(steps==null||steps.Length<1||steps.Length>TunePlan.MaxHardwareChanges||!IsAdmin())return 256;
        int failures=0;
        for(int i=0;i<steps.Length;i++)
        {
            var s=steps[i];
            try
            {
                if(s==null||!TunePlan.NeedsAdmin(s)||!s.expected.HasValue||!s.target.HasValue||
                   !Valid(s.id,s.expected.Value)||!Valid(s.id,s.target.Value))throw new InvalidDataException();
                if(s.id=="nvBackground"&&s.scope=="")
                    Graphics33.Set(s.id,s.scope,s.expected.Value,s.target.Value);
                else if(TunePlan.Power(s.id))
                    Power33.Set(s.id,s.scope,s.expected.Value,s.target.Value,s.restore);
                else throw new InvalidDataException();
            }
            catch(Exception){failures|=1<<i;}
        }
        return failures;
    }
    internal static bool RunHelper()
    {
        var args=Environment.GetCommandLineArgs();
        if(args.Length<2||args[1]!="--tune")return false;
        Environment.ExitCode=256;
        try
        {
            if(args.Length==4&&args[2]==Account()&&args[3].Length<=16000)
            {
                var text=Encoding.UTF8.GetString(Convert.FromBase64String(args[3]));
                Environment.ExitCode=ApplyHardware(new JavaScriptSerializer().Deserialize<TuneStep[]>(text));
            }
        }
        catch(Exception){Environment.ExitCode=256;}
        return true;
    }
    private static int Hardware(TuneStep[] steps)
    {
        if(IsAdmin())return ApplyHardware(steps);
        string payload=Convert.ToBase64String(Encoding.UTF8.GetBytes(new JavaScriptSerializer().Serialize(steps)));
        var info=new ProcessStartInfo(Application.ExecutablePath,"--tune "+Account()+" "+payload)
            {UseShellExecute=true,Verb="runas",WorkingDirectory=AppDomain.CurrentDomain.BaseDirectory};
        try
        {
            using(var worker=Process.Start(info))
            {
                if(worker==null)throw new IOException("Не получилось открыть помощник Windows.");
                worker.WaitForExit();
                return worker.ExitCode;
            }
        }
        catch(Win32Exception e)
        {
            if(e.NativeErrorCode==1223)throw new OperationCanceledException("Запрос прав отменён. Изменения не применялись.");
            throw;
        }
    }
    private static Dictionary<string,string> Dispatch(TuneStep[] steps)
    {
        var errors=new Dictionary<string,string>();
        var privileged=steps.Where(TunePlan.NeedsAdmin).ToArray();
        if(privileged.Length>0)
        {
            int result=Hardware(privileged);
            if(result<0||result>=(1<<privileged.Length))throw new InvalidOperationException("Проверь права текущей учётной записи и состояние помощника Boost.");
            for(int i=0;i<privileged.Length;i++)
                if((result&(1<<i))!=0)
                    errors[TuneJournal.Key(privileged[i].id,privileged[i].scope)]=privileged[i].id=="minCpu"?
                        "Не удалось подтвердить минимум CPU. Проверь максимум CPU и права на изменение этой схемы.":
                        "Система не подтвердила параметр. Перепроверь схему питания или драйвер.";
        }
        foreach(var s in steps.Where(x=>!TunePlan.NeedsAdmin(x)))
        {
            try{UserSettings.Set(s.id,s.expected.Value,s.target.Value);}
            catch(Exception ex){errors[TuneJournal.Key(s.id,s.scope)]=ex.Message;}
        }
        return errors;
    }
    internal static TuneResult[] Apply(TuneStep[] steps){return Store().Apply(steps,Dispatch);}
}

internal sealed partial class BoostWindow
{
    private bool tuningBusy;
    private async Task<object> ChangeSettings(Dictionary<string,object> data)
    {
        if(tuningBusy||savingGameSettings||closingFromMenu||pendingOperation!=null)throw new InvalidOperationException("Дождись завершения настройки.");
        tuningBusy=true;
        try
        {
            var steps=json.ConvertToType<TuneStep[]>(data["changes"]);
            if(!Confirm(Tuning33.Preview(steps)))return null;
            return await Task.Run(()=>{
                var results=Tuning33.Apply(steps);
                for(int i=0;i<results.Length;i++)
                {
                    var result=results[i];
                    if(result.ok&&steps[i].id=="capture"&&steps[i].target==1)
                    {
                        string warning=UserSettings.CaptureWarning();
                        if(warning.Length>0)result.message="Пользовательская настройка сохранена. "+warning;
                    }
                    games.Record("system",steps[i].restore?"Возврат параметра":"Настройка Windows",
                        Tuning33.Label(steps[i])+" · "+result.message,"",result.ok?"ok":"error");
                }
                return results;
            });
        }
        finally{tuningBusy=false;}
    }
}
