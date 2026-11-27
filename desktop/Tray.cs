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
    private readonly NotifyIcon tray=new NotifyIcon();
    private readonly ContextMenuStrip trayMenu=new ContextMenuStrip();
    private readonly ToolStripMenuItem toggleItem=new ToolStripMenuItem();
    private readonly ToolStripMenuItem exitItem=new ToolStripMenuItem();
    private readonly Timer trayPoll=new Timer{Interval=2000};
    private Icon activeIcon;
    private ModeState lastMode;
    private string lastMessage, pendingOperation;
    private bool allowExit, shownHint, closingFromMenu;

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
            try {await ChangeMode(lastMode.phase!="on");}
            catch(Exception ex){NotifyError(ex.Message);}
        };
        exitItem.Click+=async (s,e)=>await ExitFromMenu();
        tray.Icon=Icon;
        tray.ContextMenuStrip=trayMenu;
        tray.MouseDoubleClick+=(s,e)=>{if(e.Button==MouseButtons.Left)ShowFromTray();};
        trayPoll.Tick+=(s,e)=>UpdateTray();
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
    private void UpdateTray()
    {
        if(IsDisposed || allowExit)return;
        var state=engine.Read();
        if(pendingOperation!=null)state.phase=pendingOperation;
        lastMode=state;
        string payload=json.Serialize(new {type="gameMode",state});
        if(payload==lastMessage)return;
        lastMessage=payload;
        bool active=state.phase=="on";
        string title;
        switch(state.phase)
        {
            case "on": title="Игровой режим включён"; break;
            case "off": title="Игровой режим выключен"; break;
            case "starting": title="Игровой режим включается…";break;
            case "stopping": title="Игровой режим выключается…";break;
            case "transition": title="Игровой модуль меняет состояние…";break;
            case "recovery": title="Требуется восстановление режима";break;
            default: title="Игровой модуль недоступен";break;
        }
        tray.Text="playsin boost · "+title;
        tray.Icon=active?activeIcon:Icon;
        toggleItem.Enabled=state.phase=="on"||state.phase=="off";
        toggleItem.Text=active?"Выключить игровой режим":state.phase=="off"?"Включить игровой режим":title;
        exitItem.Enabled=pendingOperation==null;
        exitItem.Text=active?"Выключить режим и выйти":"Выйти";
        if(Visible && web.CoreWebView2!=null)web.CoreWebView2.PostWebMessageAsJson(payload);
    }
    private async Task ChangeMode(bool enable)
    {
        if(pendingOperation!=null)throw new InvalidOperationException("Дождись завершения переключения.");
        var state=engine.Read();
        if(enable && state.phase=="off" && state.options!=null && state.options.programs.Length>0 && state.options.force)
        {
            ShowFromTray();
            string list=String.Join(", ",state.options.programs);
            if(MessageBox.Show(this,"Настроено принудительное закрытие приложений: "+list+".\n\nСохрани работу. Включить режим?",Text,MessageBoxButtons.OKCancel,MessageBoxIcon.Question,MessageBoxDefaultButton.Button2)!=DialogResult.OK)return;
        }
        pendingOperation=enable?"starting":"stopping";
        UpdateTray();
        try {await engine.SetAsync(enable);}
        finally {pendingOperation=null;if(!IsDisposed)UpdateTray();}
    }
    private async Task ExitFromMenu()
    {
        if(closingFromMenu || pendingOperation!=null)return;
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
            if(MessageBox.Show(this,ex.Message+"\n\nЗакрыть приложение без подтверждения возврата настроек?",Text,MessageBoxButtons.YesNo,MessageBoxIcon.Warning,MessageBoxDefaultButton.Button2)!=DialogResult.Yes){closingFromMenu=false;return;}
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
