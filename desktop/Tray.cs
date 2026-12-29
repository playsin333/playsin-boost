using System;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading.Tasks;
using System.Windows.Forms;

// The menu and WebView both use the installed game worker's status and commands.
internal sealed partial class BoostWindow
{
    private readonly InstalledGameMode engine;
    private readonly AutomaticMode automatic=new AutomaticMode();
    private readonly NotifyIcon tray=new NotifyIcon();
    private readonly ContextMenuStrip trayMenu=new ContextMenuStrip();
    private readonly ToolStripMenuItem toggleItem=new ToolStripMenuItem();
    private readonly ToolStripMenuItem exitItem=new ToolStripMenuItem();
    private readonly Timer trayPoll=new Timer{Interval=2000};
    private Icon activeIcon;
    private ModeState lastMode, snapshot=new ModeState{phase="loading",detail=""};
    private AutoGameProfile[] autoProfiles;
    private AutomaticMode.ProcessFilter processFilter;
    private DateTime retryProfilesAfter;
    private string lastMessage, pendingOperation, previousPhase;
    private string previousSession, previousGame, finishedSession;
    private bool allowExit, shownHint, closingFromMenu, scanning;

    private void StartTray()
    {
        using(var bytes=new MemoryStream(Program.Resource("tray-on.ico")))
        using(var icon=new Icon(bytes))activeIcon=(Icon)icon.Clone();
        trayMenu.Items.Add("Открыть playsin boost",null,(s,e)=>ShowFromTray());
        trayMenu.Items.Add(toggleItem);
        trayMenu.Items.Add(new ToolStripSeparator());
        trayMenu.Items.Add(exitItem);
        trayMenu.Opening+=async (s,e)=>await RefreshTrayAsync();
        toggleItem.Click+=async (s,e)=>{
            try
            {
                if(lastMode.phase=="recovery")await RecoverMode();
                else await ChangeMode(!lastMode.canStop);
            }
            catch(Exception ex){NotifyError(ex.Message);}
        };
        exitItem.Click+=async (s,e)=>await ExitFromMenu();
        tray.Icon=Icon;
        tray.ContextMenuStrip=trayMenu;
        tray.MouseDoubleClick+=(s,e)=>{if(e.Button==MouseButtons.Left)ShowFromTray();};
        trayPoll.Tick+=async (s,e)=>await PollGames();
        UpdateTray();
        tray.Visible=true;
        trayPoll.Start();
    }

    internal void ShowFromTray()
    {
        if(IsDisposed)return;
        Show();
        if(WindowState==FormWindowState.Minimized)WindowState=FormWindowState.Normal;
        Activate();
        lastMessage=null;
        UpdateTray();
    }
    private async void HideToTray()
    {
        if(!Visible)return;
        Hide();
        if(!shownHint)
        {
            shownHint=true;
            tray.ShowBalloonTip(2500,"playsin boost","Управление игровым режимом — в меню значка рядом с часами.",ToolTipIcon.Info);
        }
        var core=web.CoreWebView2;
        if(core!=null)
        {
            // The shell keeps the tray alive. WebView2 resumes automatically when shown.
            try {await core.TrySuspendAsync();}
            catch(COMException){} catch(InvalidOperationException){}
        }
    }
    private void NotifyError(string message)
    {
        if(Visible)MessageBox.Show(this,message,Text,MessageBoxButtons.OK,MessageBoxIcon.Information);
        else tray.ShowBalloonTip(5000,"playsin boost",message,ToolTipIcon.Warning);
    }

    // Both library edits and preference writes invalidate this snapshot. The
    // polling timer should not deserialize profile files every two seconds.
    private void InvalidateAutoProfiles()
    {
        autoProfiles=null;
        processFilter=null;
        retryProfilesAfter=DateTime.MinValue;
    }

    private async Task<object> SetSkipNext(string path,bool enabled)
    {
        if(profileBusy||savingGameSettings||tuningBusy||pendingOperation!=null||closingFromMenu||allowExit)
            throw new InvalidOperationException("Дождись завершения текущего действия.");
        long requestedAt=DateTime.UtcNow.ToFileTimeUtc();
        profileBusy=true;
        InvalidateAutoProfiles();
        try
        {
            await Task.Run(()=>games.SetSkipNext(path,enabled,requestedAt));
            autoProfiles=await Task.Run((Func<AutoGameProfile[]>)AutoGameProfiles);
            UpdateTray();
            return await Task.Run((Func<object>)LibraryData);
        }
        finally {profileBusy=false;}
    }

    private async Task PollGames()
    {
        if(scanning||closingFromMenu||allowExit||IsDisposed)return;
        if(pendingOperation!=null||profileBusy||savingGameSettings||tuningBusy)return;
        scanning=true;
        try
        {
            if(autoProfiles==null)
            {
                if(DateTime.UtcNow<retryProfilesAfter){await RefreshTrayAsync();return;}
                retryProfilesAfter=DateTime.UtcNow.AddMinutes(1);
                DateTime requested=retryProfilesAfter;
                var loaded=await Task.Run((Func<AutoGameProfile[]>)AutoGameProfiles);
                if(requested!=retryProfilesAfter||IsDisposed||allowExit||closingFromMenu)return;
                autoProfiles=loaded;
            }
            var profiles=autoProfiles;
            if(processFilter==null)processFilter=new AutomaticMode.ProcessFilter(profiles);
            var scan=profiles.Length==0?new GameProcessScan():await Task.Run((Func<GameProcessScan>)processFilter.Read);
            if(profiles!=autoProfiles||IsDisposed||allowExit||closingFromMenu||profileBusy)return;
            if(scan.paths.Count>0&&profiles.Any(p=>p.Skip!=null))
            {
                AutoGameProfile[] updated;
                try {updated=await Task.Run(()=>games.ObserveSkips(profiles,scan));}
                catch {if(profiles==autoProfiles)InvalidateAutoProfiles();throw;}
                if(profiles!=autoProfiles||IsDisposed||allowExit||closingFromMenu)return;
                if(updated!=profiles)processFilter=null;
                autoProfiles=profiles=updated;
            }
            var current=await engine.LatestAsync();
            if(IsDisposed||allowExit||closingFromMenu||pendingOperation!=null||profileBusy||savingGameSettings||tuningBusy)return;
            // Respect a changed checkbox or a removed game while scanning.
            if(profiles!=autoProfiles||!engine.IsCurrent(current))return;
            if(scan.paths.Count==0&&scan.uncertain.Count==0&&await SyncModule(current,false))return;
            var candidate=automatic.ObserveScan(current,profiles,scan);
            UpdateTray(current);
            if(candidate==null)return;
            engine.Invalidate();
            pendingOperation="starting";
            try
            {
                UpdateTray();
                await Task.Run(()=>engine.StartAutomaticAsync(candidate));
                automatic.SessionStarted(candidate.Path);
            }
            catch(Exception ex)
            {
                var message=ex.GetBaseException().Message;
                automatic.Failed(message);
                RecordModeEvent("Не удалось включить автопрофиль",candidate.Path+" · "+message,true);
                if(!IsDisposed&&!Visible)tray.ShowBalloonTip(5000,Text,message,ToolTipIcon.Warning);
            }
            finally {pendingOperation=null;}
            await RefreshTrayAsync();
        }
        catch(Exception ex){automatic.ScanFailed(ex.GetBaseException().Message);UpdateTray();}
        finally {scanning=false;}
    }

    private void ObserveSession(ModeState state)
    {
        if(state.phase=="transition"||state.phase=="error"||state.phase=="loading"||state.phase=="starting")return;
        if(state.phase=="on")automatic.SessionStarted(state.autoPath);
        string id=state.sessionId;
        bool different=id!=null&&id!=previousSession;
        if(state.phase==previousPhase&&!different)return;
        string before=previousPhase;
        previousPhase=state.phase;
        if(state.phase=="on"||state.phase=="recovery")
        {
            finishedSession=null;
            previousSession=id;
            previousGame=state.gamePath??state.autoPath??"";
        }
        if(before==null)return;
        if(state.phase=="on")
            RecordModeEvent(state.partial?"Игровой режим включён частично":"Игровой режим включён",
                ((state.automatic?"Автопрофиль · "+state.autoPath:"Ручное включение")+"\n"+state.detail).Trim(),false,id,"start",previousGame);
        else if(state.phase=="recovery")
            RecordModeEvent("Игровой сеанс прерван",state.detail,true,id,"interrupted",previousGame);
        else if(before=="on"||before=="recovery")
        {
            if(state.unconfirmedReturn)RecordModeEvent("Возврат настроек не подтверждён",state.detail,true,previousSession,"end",previousGame);
            else RecordModeEvent(before=="recovery"?"Игровой режим восстановлен":"Игровой режим выключен","Модуль завершил сеанс.",
                false,previousSession,"end",previousGame);
            finishedSession=previousSession;
            previousSession=null;previousGame=null;
        }
    }

    private async Task RefreshTrayAsync()
    {
        if(IsDisposed||allowExit)return;
        var current=await engine.LatestAsync();
        if(engine.IsCurrent(current))UpdateTray(current);
    }

    private void UpdateTray(ModeState current=null)
    {
        if(IsDisposed || allowExit)return;
        if(current!=null){snapshot=current;ObserveSession(current);}
        var state=snapshot.Copy();
        state.finishedSessionId=finishedSession;
        DescribeModuleUpdate(state);
        automatic.Describe(state);
        if(autoProfiles!=null)state.skipNext=autoProfiles.Where(p=>p.Skip!=null&&p.Skip.after>0).Select(p=>p.Path).ToArray();
        if(pendingOperation!=null){state.phase=pendingOperation;state.canStop=false;}
        lastMode=state;
        string payload=json.Serialize(new {type="gameMode",state});
        if(payload==lastMessage)return;
        lastMessage=payload;
        bool active=state.phase=="on";
        string title;
        switch(state.phase)
        {
            case "loading": title="Проверяем игровой режим…";break;
            case "on": title=state.partial?"Игровой режим включён частично":state.automatic?"Игровой режим · авто":"Игровой режим включён"; break;
            case "off": title=state.unconfirmedReturn?"Возврат не подтверждён":"Игровой режим выключен"; break;
            case "starting": title="Игровой режим включается…";break;
            case "stopping": title="Игровой режим выключается…";break;
            case "transition": title="Игровой модуль меняет состояние…";break;
            case "recovery": title="Требуется восстановление режима";break;
            case "recovering": title="Восстанавливаем настройки…";break;
            case "repairing": title="Проверяем игровой модуль…";break;
            case "updating-module": title="Обновляем игровой модуль…";break;
            case "updating-app": title="Обновляем приложение…";break;
            default: title="Игровой модуль недоступен";break;
        }
        tray.Text="playsin boost · "+title;
        tray.Icon=active?activeIcon:Icon;
        toggleItem.Enabled=!closingFromMenu&&!state.unconfirmedReturn&&(state.canStop||state.phase=="off"||state.phase=="recovery");
        toggleItem.Text=state.canStop?"Выключить игровой режим":state.phase=="off"?"Включить игровой режим":state.phase=="recovery"?"Восстановить настройки и оставить режим выключенным":title;
        exitItem.Enabled=pendingOperation==null&&!closingFromMenu&&state.phase!="starting";
        exitItem.Text=state.canStop?"Выключить режим и выйти":"Выйти";
        if(Visible && web.CoreWebView2!=null)
            try {web.CoreWebView2.PostWebMessageAsJson(payload);}
            catch(COMException){lastMessage=null;}
            catch(InvalidOperationException){lastMessage=null;}
    }
    private async Task RecoverMode()
    {
        if(pendingOperation!=null||closingFromMenu||savingGameSettings||tuningBusy)throw new InvalidOperationException("Дождись завершения переключения.");
        automatic.PauseUntilExit();
        engine.Invalidate();
        pendingOperation="recovering";
        string error=null;
        try {UpdateTray();await Task.Run(()=>engine.RecoverAsync());}
        catch(Exception ex){error=ex.GetBaseException().Message;RecordModeEvent("Ошибка восстановления режима",error,true,previousSession,"recovery",previousGame);}
        finally {pendingOperation=null;}
        await RefreshTrayAsync();
        if(error!=null)throw new InvalidOperationException(error);
    }
    private async Task ChangeMode(bool enable)
    {
        if(pendingOperation!=null||savingGameSettings||tuningBusy)throw new InvalidOperationException("Дождись завершения переключения.");
        engine.Invalidate();
        pendingOperation=enable?"starting":"stopping";
        string error=null;
        try
        {
            var state=await engine.ReadAsync();
            bool confirmed=true;
            if(state.unconfirmedReturn)throw new InvalidOperationException(state.detail);
            if(confirmed && enable && state.phase=="off" && state.options!=null && state.options.programs.Length>0 && state.options.force)
            {
                ShowFromTray();
                string list=String.Join(", ",state.options.programs);
                confirmed=MessageBox.Show(this,"Настроено принудительное закрытие приложений: "+list+".\n\nСохрани работу. Включить режим?",Text,MessageBoxButtons.OKCancel,MessageBoxIcon.Question,MessageBoxDefaultButton.Button2)==DialogResult.OK;
            }
            if(confirmed)
            {
                if(!enable)automatic.PauseUntilExit();
                UpdateTray();
                await Task.Run(()=>engine.SetAsync(enable));
            }
        }
        catch(Exception ex){error=ex.GetBaseException().Message;RecordModeEvent("Ошибка переключения режима",error,true);}
        finally {pendingOperation=null;}
        await RefreshTrayAsync();
        if(error!=null)throw new InvalidOperationException(error);
    }
    private async Task ExitFromMenu()
    {
        if(closingFromMenu || pendingOperation!=null)return;
        if(profileBusy||savingGameSettings||tuningBusy){NotifyError("Дождись завершения настройки.");return;}
        closingFromMenu=true;
        engine.Invalidate();
        try
        {
            var state=await engine.ReadAsync();
            for(int i=0;i<20&&(state.phase=="transition"||state.phase=="starting");i++){await Task.Delay(250);state=await engine.ReadAsync();}
            if(state.canStop)await ChangeMode(false);
            else if(state.phase=="transition"||state.phase=="starting")throw new InvalidOperationException("Модуль всё ещё меняет состояние.");
            else if(state.unconfirmedReturn||state.phase=="recovery"||state.phase=="error")throw new InvalidOperationException(state.detail);
        }
        catch(Exception ex)
        {
            ShowFromTray();
            if(MessageBox.Show(this,ex.Message+"\n\nЗакрыть приложение без подтверждения возврата настроек?",Text,MessageBoxButtons.YesNo,MessageBoxIcon.Warning,MessageBoxDefaultButton.Button2)!=DialogResult.Yes){closingFromMenu=false;lastMessage=null;UpdateTray();return;}
        }
        allowExit=true;
        await historyQueue;
        Close();
    }
    protected override void OnFormClosing(FormClosingEventArgs e)
    {
        if(!allowExit && e.CloseReason==CloseReason.UserClosing && tray.Visible)
        {
            e.Cancel=true;
            HideToTray();
        }
        base.OnFormClosing(e);
    }
    protected override void OnFormClosed(FormClosedEventArgs e)
    {
        allowExit=true;
        stopBackground.Cancel();
        CancelDiscovery();
        trayPoll.Stop();
        tray.Visible=false;
        trayPoll.Dispose();
        tray.Dispose();
        trayMenu.Dispose();
        if(activeIcon!=null)activeIcon.Dispose();
        base.OnFormClosed(e);
    }
}
