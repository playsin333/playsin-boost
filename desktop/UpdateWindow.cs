using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;
using System.Windows.Forms;

internal sealed partial class BoostWindow
{
    private UpdatePlan updatePreview;
    private Task<UpdatePlan> startupCheck;
    private bool manualPreview;
    private bool checkingUpdate,clientReady;
    private string autoAttempt,moduleStatus,moduleMessage;
    private string ModuleReminder {get{return Path.Combine(Program.Data,"module-update-later.txt");}}

    private bool UpdateBusy()
    {
        return pendingOperation!=null||profileBusy||savingGameSettings||tuningBusy||closingFromMenu||allowExit||IsDisposed;
    }
    private static void RequireIdle(ModeState state)
    {
        if(!BoostUpdates.Idle(state))throw new InvalidOperationException("Сначала заверши игровой сеанс и проверь возврат настроек.");
    }
    // The automatic check only reads release metadata. It must not hold the
    // module update lock, open a dialog or supersede a manual selection.
    private async Task<object> StartupUpdate()
    {
        if(startupCheck!=null||manualPreview||closingFromMenu||allowExit)return null;
        startupCheck=Task.Run(()=>BoostUpdates.Check(AppDomain.CurrentDomain.BaseDirectory,systemFolder,Program.Version,null));
        UpdatePlan plan;
        try {plan=await startupCheck;}
        catch(Exception) {return null;} // An explicit check still reports transport errors.
        if(plan==null||manualPreview||IsDisposed||closingFromMenu||allowExit)return null;
        updatePreview=plan;
        return plan.Preview();
    }

    private async Task<object> PreviewUpdate(bool local)
    {
        if(checkingUpdate||UpdateBusy())throw new InvalidOperationException("Дождись завершения текущего действия.");
        manualPreview=true;
        var inFlight=!local&&startupCheck!=null&&!startupCheck.IsCompleted?startupCheck:null;
        checkingUpdate=true;
        updatePreview=null;
        try
        {
            RequireIdle(await engine.ReadAsync());
            string file=null;
            if(local)
            {
                using(var dialog=new OpenFileDialog{Title="Выбери ZIP с новой версией Boost",Filter="ZIP Boost (*.zip)|*.zip",CheckFileExists=true,RestoreDirectory=true})
                {
                    if(dialog.ShowDialog(this)!=DialogResult.OK)return new{cancelled=true};
                    file=dialog.FileName;
                }
            }
            updatePreview=await (inFlight??Task.Run(()=>BoostUpdates.Check(AppDomain.CurrentDomain.BaseDirectory,systemFolder,Program.Version,file)));
            if(updatePreview==null)return new{current=true};
            return updatePreview.Preview();
        }
        finally {checkingUpdate=false;}
    }

    private async Task InstallUpdate(string token)
    {
        var plan=updatePreview;
        if(plan==null||plan.Token!=token)throw new InvalidOperationException("Сначала проверь обновление.");
        if(checkingUpdate||UpdateBusy()||diagnosticsBusy||searchToken!=null)
            throw new InvalidOperationException("Дождись завершения текущего действия.");
        pendingOperation="updating-app";
        engine.Invalidate();
        try
        {
            UpdateTray();
            RequireIdle(await engine.ReadAsync());
            string exe=await Task.Run(()=>BoostUpdates.Install(AppDomain.CurrentDomain.BaseDirectory,systemFolder,Program.Version,plan));
            if(IsDisposed||allowExit)return;
            await historyQueue;
            RequireIdle(await engine.ReadAsync());
            await Task.Run(()=>BoostUpdates.Restart(exe,()=>BoostUpdates.Idle(engine.Read())));
            allowExit=true;
            BoostUpdates.RefreshExistingShortcut(exe);
            Close();
        }
        finally
        {
            pendingOperation=null;
            if(!allowExit&&!IsDisposed)UpdateTray();
        }
    }

    private void DescribeModuleUpdate(ModeState state)
    {
        state.appUpdated=Program.JustUpdated;
        if(state.options==null||!state.options.knownVersion)return;
        if(state.options.version==Program.Version&&moduleStatus=="updated")
        {
            state.moduleUpdate=moduleStatus;
            state.moduleMessage=moduleMessage;
        }
        else if(BoostUpdates.Older(state.options.version,Program.Version))
        {
            if(pendingOperation=="updating-module")
            {
                state.moduleUpdate="working";
                state.moduleMessage="Обновляем игровой модуль. Если Windows запросит разрешение, подтверди его.";
            }
            else if(!BoostUpdates.Idle(state))
            {
                state.moduleUpdate="waiting";
                state.moduleMessage="Игровой модуль обновится после завершения сеанса и возврата настроек.";
            }
            else if(autoAttempt==state.options.version&&!String.IsNullOrEmpty(moduleStatus)&&moduleStatus!="updated")
            {
                state.moduleUpdate=moduleStatus;
                state.moduleMessage=moduleMessage;
            }
            else
            {
                state.moduleUpdate="pending";
                state.moduleMessage="Игровой модуль обновится автоматически, когда игра будет закрыта. Windows может запросить разрешение.";
            }
        }
        else if(BoostUpdates.Older(Program.Version,state.options.version))
        {
            state.moduleUpdate="newer";
            state.moduleMessage="На ПК уже установлен более новый игровой модуль. Boost сохранит его версию.";
        }
    }

    private void RememberModuleDecision(string text)
    {
        try
        {
            if(text==null)File.Delete(ModuleReminder);
            else GameLibrary.WriteAtomic(ModuleReminder,text);
        }
        catch(IOException){}catch(UnauthorizedAccessException){}
    }
    private string LastModuleDecision()
    {
        try
        {
            var file=new FileInfo(ModuleReminder);
            return file.Exists&&file.Length<256?File.ReadAllText(file.FullName):"";
        }
        catch(IOException){return "";}catch(UnauthorizedAccessException){return "";}
    }

    // Called after the existing game scan, before an automatic profile launch.
    // No worker and no UAC on a clean PC, on the same release, or during play.
    private async Task<bool> SyncModule(ModeState state,bool retry)
    {
        if(!BoostUpdates.CanSync(state))return false;
        string from=state.options.version;
        if(!retry&&(!clientReady||!Visible||WindowState==FormWindowState.Minimized||autoAttempt==from))return false;
        if(UpdateBusy()||checkingUpdate||diagnosticsBusy||searchToken!=null)
        {
            if(retry)throw new InvalidOperationException("Дождись завершения текущего действия.");
            return false;
        }
        string key=from+"-"+Program.Version;
        autoAttempt=from;
        string previous=retry?"":LastModuleDecision();
        if(previous==key||previous=="failed-"+key)
        {
            moduleStatus=previous==key?"cancelled":"failed";
            moduleMessage=previous==key?"Обновление игрового модуля отложено. Продолжи, когда будет удобно.":
                "В прошлый раз обновить игровой модуль не удалось. Повтори попытку или открой диагностику.";
            UpdateTray(state);
            return false;
        }
        pendingOperation="updating-module";
        engine.Invalidate();
        try
        {
            UpdateTray(state);
            await UpdateInstalledModule(from,key);
        }
        catch(Exception ex)
        {
            moduleStatus="failed";
            moduleMessage=ex.GetBaseException().Message;
            RememberModuleDecision("failed-"+key);
            lastFailure="syncModule";
            RecordModeEvent("Обновление игрового модуля не подтверждено",moduleMessage,true);
        }
        finally
        {
            pendingOperation=null;
            engine.Invalidate();
        }
        await RefreshTrayAsync();
        return true;
    }

    private async Task UpdateInstalledModule(string from,string key)
    {
        string revision=await Task.Run(()=>GameSettings.Revision(systemFolder));
        var fresh=await engine.ReadAsync();
        if(!BoostUpdates.CanSync(fresh)||fresh.options.version!=from)
        {
            autoAttempt=null;
            return;
        }
        int result=await Task.Run(()=>refreshModule(from,revision));
        if(result==4)throw new IOException("Подтверди запрос Windows с правами администратора той же учётной записи, в которой установлен Boost.");
        if(result==2)
        {
            moduleStatus="cancelled";
            moduleMessage="Windows не получила разрешение. Boost работает, обновление игрового модуля можно продолжить здесь.";
            RememberModuleDecision(key);
            return;
        }
        var after=await engine.ReadAsync();
        if(!BoostUpdates.Idle(after))
        {
            autoAttempt=null;
            return;
        }
        if(result!=0||after.options==null||!after.options.knownVersion||after.options.version!=Program.Version||
            !after.supportsAuto||!after.supportsLists||!after.supportsBrowserExclusion)
            throw new IOException("Не удалось подтвердить обновление игрового модуля. Повтори попытку или проверь состояние модуля в разделе «Диагностика».");
        RememberModuleDecision(null);
        InvalidateAutoProfiles();
        moduleStatus="updated";
        moduleMessage="Игровой модуль обновлён с "+from+" до "+Program.Version+". Настройки сохранены.";
        RecordModeEvent("Игровой модуль обновлён",moduleMessage);
    }

    private async Task<object> RetryModule()
    {
        var state=await engine.ReadAsync();
        RequireIdle(state);
        if(BoostUpdates.CanSync(state))await SyncModule(state,true);
        else await RefreshTrayAsync();
        return lastMode;
    }
}
