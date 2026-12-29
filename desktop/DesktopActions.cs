using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Management.Automation;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using System.Windows.Forms;

internal sealed partial class BoostWindow
{
    private readonly CancellationTokenSource stopBackground=new CancellationTokenSource();
    private CancellationTokenSource searchToken;
    private GameDiscovery.Result foundGames;
    private List<Finding> lastScan;
    private string lastFailure,reportText,reportToken;

    private void CancelDiscovery()
    {
        if(searchToken!=null)searchToken.Cancel();
        foundGames=null;
    }
    private static GameDiscovery.Result Discover(CancellationToken token)
    {
        token.ThrowIfCancellationRequested();
        using(var ps=PowerShell.Create())
        {
            var drives=DriveInfo.GetDrives().Where(d=>d.DriveType==DriveType.Fixed).Select(d=>d.Name.Substring(0,2)).ToArray();
            ps.AddScript(Program.Text("discovery.ps1")).AddParameter("Drives",drives).AddParameter("Token",token);
            var output=ps.Invoke();
            token.ThrowIfCancellationRequested();
            if(output.Count!=1||ps.Streams.Error.Count!=0)throw new IOException("Не удалось прочитать папки игр. Можно выбрать EXE вручную.");
            var inventory=new JavaScriptSerializer{MaxJsonLength=8388608}.Deserialize<GameDiscovery.Inventory>(output[0].ToString());
            return GameDiscovery.Find(inventory,token);
        }
    }
    private async Task<object> FindGames()
    {
        if(searchToken!=null)throw new InvalidOperationException("Предыдущий поиск ещё завершается.");
        foundGames=null;
        using(var source=searchToken=new CancellationTokenSource())
        {
            try
            {
                var result=await Task.Run(()=>Discover(source.Token));
                if(source.IsCancellationRequested)return null;
                foundGames=result;
                return result;
            }
            catch(OperationCanceledException){return null;}
            finally {searchToken=null;}
        }
    }
    private async Task<object> PreviewReport()
    {
        var mode=await engine.ReadAsync();
        var pack=await Task.Run((Func<PackStatus>)InspectPack);
        reportText=SupportReport.Create(Program.Version,pack.state,mode,lastScan,lastFailure);
        reportToken=Guid.NewGuid().ToString("N");
        return new {text=reportText,token=reportToken};
    }
    private bool CopyReport(string token)
    {
        if(reportText==null||token!=reportToken)throw new InvalidOperationException("Обнови предварительный просмотр отчёта.");
        // The native side always owns the exact text that the user previewed.
        try {Clipboard.SetText(reportText,TextDataFormat.UnicodeText);return true;}
        catch(System.Runtime.InteropServices.ExternalException){throw new IOException("Буфер обмена занят. Выдели текст отчёта и нажми Ctrl+C.");}
    }
    private static int RunModuleInstaller(string script)
    {
        try
        {
            using(var process=Process.Start(new ProcessStartInfo(script,"18"){
                UseShellExecute=true,Verb="runas",WorkingDirectory=Path.GetDirectoryName(script)
            }))
            {
                if(process==null)throw new IOException("Не удалось получить результат проверки модуля.");
                process.WaitForExit();
                return process.ExitCode;
            }
        }
        catch(Win32Exception error){if(error.NativeErrorCode==1223)return 2;throw;}
    }
    private async Task<object> RepairModule()
    {
        if(profileBusy||savingGameSettings||tuningBusy||pendingOperation!=null||closingFromMenu)
            throw new InvalidOperationException("Дождись завершения текущего действия.");
        pendingOperation="repairing";
        engine.Invalidate();
        try
        {
            UpdateTray();
            var state=await engine.ReadAsync();
            if(state.unconfirmedReturn||state.canStop||(state.phase!="off"&&state.phase!="missing"))
                throw new InvalidOperationException("Сначала заверши игровой сеанс и проверь возврат настроек.");
            var pack=await Task.Run((Func<PackStatus>)InspectPack);
            if(pack.state!="ready")throw new InvalidOperationException(pack.detail);
            var before=await Task.Run(()=>ModuleReadiness.Check(state));
            if(before.level=="unknown")throw new InvalidOperationException(before.advice);
            if(!Confirm(before.value+"\n"+before.advice+"\n\nОткрыть проверку игрового модуля от имени администратора? В отдельном окне Boost покажет план действий и запросит подтверждение перед записью. Общая оптимизация Windows не запустится."))
                return new {cancelled=true};
            pack=await Task.Run((Func<PackStatus>)InspectPack);
            if(pack.state!="ready")throw new InvalidOperationException(pack.detail);
            int code=await Task.Run(()=>RunModuleInstaller(scriptPath));
            if(code==2)return new {cancelled=true};
            var after=await engine.ReadAsync();
            var check=await Task.Run(()=>ModuleReadiness.Check(after));
            bool verified=code==0&&after.phase=="off"&&!after.unconfirmedReturn&&after.supportsAuto&&
                after.options!=null&&after.options.version==Program.Version&&check.level=="ok";
            string detail=verified?check.advice:(code==0?"Проверка из приложения не подтвердила готовность. ":"Исправление не завершено. ")+check.value+". "+check.advice;
            RecordModeEvent(verified?"Игровой модуль проверен":"Проверь игровой модуль",detail,!verified);
            if(!verified)lastFailure="repairMode";
            InvalidateAutoProfiles();
            return new {cancelled=false,verified,detail};
        }
        finally
        {
            pendingOperation=null;
            engine.Invalidate();
            UpdateTray();
        }
    }
}
