using System;
using System.Drawing;
using System.IO;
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
    private ModeState lastMode;
    private AutoGameProfile[] autoProfiles;
    private DateTime retryProfilesAfter;
    private string lastMessage, pendingOperation, previousPhase;
    private bool allowExit, shownHint, closingFromMenu, scanning;

    private void StartTray()
    {
        using(var bytes=new MemoryStream(Program.Resource("tray-on.ico")))
        using(var icon=new Icon(bytes))activeIcon=(Icon)icon.Clone();
        trayMenu.Items.Add("Открыть playsin boost",null,(s,e)=>ShowFromTray());
        trayMenu.Items.Add(toggleItem);
        trayMenu.Items.Add(new ToolStripSeparator());
        trayMenu.Items.Add(exitItem);
        trayMenu.Opening+=(s,e)=>UpdateTray();
        toggleItem.Click+=async (s,e)=>{
            try
            {
                if(lastMode.phase=="recovery")await RecoverMode();
                else await ChangeMode(lastMode.phase!="on");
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
        retryProfilesAfter=DateTime.MinValue;
    }

    private async Task PollGames()
    {
        if(scanning||closingFromMenu||allowExit||IsDisposed)return;
        if(pendingOperation!=null||profileBusy){UpdateTray();return;}
        scanning=true;
        ModeState snapshot=null;
        try
        {
            if(autoProfiles==null)
            {
                if(DateTime.UtcNow<retryProfilesAfter)return;
                retryProfilesAfter=DateTime.UtcNow.AddMinutes(1);
                autoProfiles=AutoGameProfiles();
            }
            var profiles=autoProfiles;
            var paths=profiles.Length==0?new string[0]:await Task.Run(()=>AutomaticMode.RunningPaths(profiles));
            if(IsDisposed||allowExit||closingFromMenu||pendingOperation!=null||profileBusy)return;
            // Respect a changed checkbox or a removed game while scanning.
            if(profiles!=autoProfiles)return;
            snapshot=engine.Read();
            var candidate=automatic.Observe(snapshot,profiles,paths);
            if(candidate==null)return;
            pendingOperation="starting";
            try
            {
                UpdateTray(snapshot);
                snapshot=null;
                await engine.StartAutomaticAsync(candidate);
            }
            catch(Exception ex)
            {
                var message=ex.GetBaseException().Message;
                automatic.Failed(message);
                RecordModeEvent("Не удалось включить автопрофиль",candidate.Path+" · "+message,true);
                if(!IsDisposed&&!Visible)tray.ShowBalloonTip(5000,Text,message,ToolTipIcon.Warning);
            }
            finally {pendingOperation=null;}
        }
        catch(Exception ex){automatic.ScanFailed(ex.GetBaseException().Message);}
        finally {scanning=false;UpdateTray(snapshot);}
    }

    private void ObserveSession(ModeState state)
    {
        if(state.phase=="transition"||state.phase=="error"||state.phase==previousPhase)return;
        string before=previousPhase;
        previousPhase=state.phase;
        if(before==null)return;
        if(state.phase=="on")
            RecordModeEvent("Игровой режим включён",state.automatic?"Автопрофиль · "+state.autoPath:"Ручное включение");
        else if(state.phase=="recovery")
            RecordModeEvent("Игровой сеанс прерван",state.detail,true);
        else if(before=="on"||before=="recovery")
            RecordModeEvent(before=="recovery"?"Игровой режим восстановлен":"Игровой режим выключен","Модуль завершил сеанс.");
    }

    private void UpdateTray(ModeState snapshot=null)
    {
        if(IsDisposed || allowExit)return;
        var state=snapshot??engine.Read();
        ObserveSession(state);
        automatic.Describe(state);
        if(pendingOperation!=null)state.phase=pendingOperation;
        lastMode=state;
        string payload=json.Serialize(new {type="gameMode",state});
        if(payload==lastMessage)return;
        lastMessage=payload;
        bool active=state.phase=="on";
        string title;
        switch(state.phase)
        {
            case "on": title=state.automatic?"Игровой режим · авто":"Игровой режим включён"; break;
            case "off": title="Игровой режим выключен"; break;
            case "starting": title="Игровой режим включается…";break;
            case "stopping": title="Игровой режим выключается…";break;
            case "transition": title="Игровой модуль меняет состояние…";break;
            case "recovery": title="Требуется восстановление режима";break;
            case "recovering": title="Восстанавливаем настройки…";break;
            default: title="Игровой модуль недоступен";break;
        }
        tray.Text="playsin boost · "+title;
        tray.Icon=active?activeIcon:Icon;
        toggleItem.Enabled=!closingFromMenu&&(active||state.phase=="off"||state.phase=="recovery");
        toggleItem.Text=active?"Выключить игровой режим":state.phase=="off"?"Включить игровой режим":state.phase=="recovery"?"Восстановить настройки и оставить режим выключенным":title;
        exitItem.Enabled=pendingOperation==null&&!closingFromMenu;
        exitItem.Text=active?"Выключить режим и выйти":"Выйти";
        if(Visible && web.CoreWebView2!=null)web.CoreWebView2.PostWebMessageAsJson(payload);
    }
    private async Task RecoverMode()
    {
        if(pendingOperation!=null||closingFromMenu)throw new InvalidOperationException("Дождись завершения переключения.");
        automatic.PauseUntilExit();
        pendingOperation="recovering";
        try {UpdateTray();await engine.RecoverAsync();}
        catch(Exception ex){RecordModeEvent("Ошибка восстановления режима",ex.GetBaseException().Message,true);throw;}
        finally {pendingOperation=null;UpdateTray();}
    }
    private async Task ChangeMode(bool enable)
    {
        if(pendingOperation!=null)throw new InvalidOperationException("Дождись завершения переключения.");
        pendingOperation=enable?"starting":"stopping";
        try
        {
            var state=engine.Read();
            if(enable && state.phase=="off" && state.options!=null && state.options.programs.Length>0 && state.options.force)
            {
                ShowFromTray();
                string list=String.Join(", ",state.options.programs);
                if(MessageBox.Show(this,"Настроено принудительное закрытие приложений: "+list+".\n\nСохрани работу. Включить режим?",Text,MessageBoxButtons.OKCancel,MessageBoxIcon.Question,MessageBoxDefaultButton.Button2)!=DialogResult.OK)return;
            }
            if(!enable)automatic.PauseUntilExit();
            UpdateTray();
            await engine.SetAsync(enable);
        }
        catch(Exception ex){RecordModeEvent("Ошибка переключения режима",ex.GetBaseException().Message,true);throw;}
        finally {pendingOperation=null;if(!IsDisposed)UpdateTray();}
    }
    private async Task ExitFromMenu()
    {
        if(closingFromMenu || pendingOperation!=null)return;
        if(profileBusy){NotifyError("Дождись завершения операции с профилем.");return;}
        closingFromMenu=true;
        try
        {
            var state=engine.Read();
            for(int i=0;i<20&&state.phase=="transition";i++){await Task.Delay(250);state=engine.Read();}
            if(state.phase=="on")await ChangeMode(false);
            else if(state.phase=="transition")throw new InvalidOperationException("Модуль всё ещё меняет состояние.");
            else if(state.phase=="recovery"||state.phase=="error")throw new InvalidOperationException(state.detail);
        }
        catch(Exception ex)
        {
            ShowFromTray();
            if(MessageBox.Show(this,ex.Message+"\n\nЗакрыть приложение без подтверждения возврата настроек?",Text,MessageBoxButtons.YesNo,MessageBoxIcon.Warning,MessageBoxDefaultButton.Button2)!=DialogResult.Yes){closingFromMenu=false;lastMessage=null;UpdateTray();return;}
        }
        allowExit=true;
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
        trayPoll.Stop();
        tray.Visible=false;
        trayPoll.Dispose();
        tray.Dispose();
        trayMenu.Dispose();
        if(activeIcon!=null)activeIcon.Dispose();
        base.OnFormClosed(e);
    }
}
