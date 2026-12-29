using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;
using Microsoft.Win32;

// Only named, reversible per-user preferences. Never accept registry names
// or SPI action numbers from the WebView.
internal static class UserSettings
{
    private const string Windows=@"Software\Microsoft\Windows\CurrentVersion\";
    private const string Explorer=Windows+@"Explorer\Advanced";
    private sealed class Option
    {
        internal string key,name;
        internal uint get,set;
        internal int max;
        internal bool viaPointer;
        internal Option(string path,string field){key=path;name=field;max=1;}
        internal Option(uint read,uint write,int limit=1,bool pointer=false){get=read;set=write;max=limit;viaPointer=pointer;}
    }
    private static readonly Dictionary<string,Option> options=new Dictionary<string,Option>{
        {"animations",new Option(0x1042,0x1043,1,true)},
        {"minimize",new Option(0x48,0x49)},
        {"fadeMenus",new Option(0x1002,0x1003,1,true)},
        {"drag",new Option(0x26,0x25)},
        {"menuDelay",new Option(0x6a,0x6b,10000)},
        {"repeatDelay",new Option(0x16,0x17,3)},
        {"repeatSpeed",new Option(0x0a,0x0b,31)},
        {"transparency",new Option(Windows+@"Themes\Personalize","EnableTransparency")},
        {"taskbar",new Option(Explorer,"TaskbarAnimations")},
        {"thumbnails",new Option(Explorer,"IconsOnly")},
        {"extensions",new Option(Explorer,"HideFileExt")},
        {"suggestions",new Option(Explorer,"ShowSyncProviderNotifications")},
        {"gameMode",new Option(@"Software\Microsoft\GameBar","AutoGameModeEnabled")},
        {"capture",new Option(Windows+"GameDVR","HistoricalCaptureEnabled")},
        {"welcome",new Option(Windows+"ContentDeliveryManager","SubscribedContent-310093Enabled")}
    };
    [StructLayout(LayoutKind.Sequential)]
    private struct Animation {public uint size;public int enabled;}
    [DllImport("user32.dll",EntryPoint="SystemParametersInfoW",SetLastError=true)]
    private static extern bool ReadParam(uint action,uint count,out int data,uint flags);
    [DllImport("user32.dll",EntryPoint="SystemParametersInfoW",SetLastError=true)]
    private static extern bool WriteParam(uint action,uint count,IntPtr data,uint flags);
    [DllImport("user32.dll",EntryPoint="SystemParametersInfoW",SetLastError=true)]
    private static extern bool AnimationParam(uint action,uint count,ref Animation data,uint flags);
    internal static bool Allows(string id,int value)
    {
        Option option;
        return options.TryGetValue(id,out option)&&value>=(option.key==null?0:-1)&&value<=option.max;
    }
    internal static IEnumerable<TuneItem> Items()
    {
        foreach(string id in options.Keys)yield return Read(id);
    }
    // HistoricalCaptureEnabled is a user preference. A separate machine policy
    // can block recording. Inspect it only, never modify it to enable capture.
    internal static string CaptureWarning()
    {
        return CaptureWarning(()=>Registry.GetValue(
            @"HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\GameDVR","AllowGameDVR",null));
    }
    internal static string CaptureWarning(Func<object> readPolicy)
    {
        try
        {
            object value=readPolicy();
            if(value==null||value is int&&(int)value==1)return "";
            if(value is int&&(int)value==0)
                return "Политика Windows может блокировать запись игр. Boost меняет только настройку пользователя. Политика останется без изменений.";
        }
        catch(UnauthorizedAccessException){}
        catch(System.Security.SecurityException){}
        catch(IOException){}
        return "Не удалось проверить политику записи игр. Boost проверит только настройку пользователя.";
    }
    internal static TuneItem Read(string id)
    {
        try {
            var opt=options[id];
            int current;
            if(opt.key!=null)
            {
                using(var key=Registry.CurrentUser.OpenSubKey(opt.key,false))
                {
                    var raw=key==null?null:key.GetValue(opt.name,null,RegistryValueOptions.DoNotExpandEnvironmentNames);
                    if(raw==null)current=-1;
                    else if(raw is int&&key.GetValueKind(opt.name)==RegistryValueKind.DWord&&(int)raw>=0)current=(int)raw;
                    else throw new InvalidDataException("Нестандартный тип параметра. Оставлен без изменений.");
                }
            }
            else if(id=="minimize")
            {
                var info=new Animation{size=(uint)Marshal.SizeOf(typeof(Animation))};
                if(!AnimationParam(opt.get,info.size,ref info,0))throw new Win32Exception();
                current=info.enabled;
            }
            else if(!ReadParam(opt.get,0,out current,0))throw new Win32Exception();
            if(!Allows(id,current))throw new InvalidDataException("Нестандартное значение. Настрой вручную в Windows.");
            string detail=id=="capture"?CaptureWarning():
                opt.key==null?"":"Для обновления интерфейса может понадобиться повторный вход в Windows.";
            return new TuneItem(id,"",current,"",detail);
        } catch(Exception e){return new TuneItem(id,"",null,e.Message);}
    }
    internal static void Set(string id,int expected,int target)
    {
        if(!Allows(id,target)||Read(id).value!=expected)throw new InvalidOperationException("Значение в Windows изменилось. Перечитай настройки.");
        var opt=options[id];
        if(opt.key!=null)
        {
            if(target==-1)
            {
                using(var key=Registry.CurrentUser.OpenSubKey(opt.key,true))
                    if(key!=null)key.DeleteValue(opt.name,false);
            }
            else using(var key=Registry.CurrentUser.CreateSubKey(opt.key))
                key.SetValue(opt.name,target,RegistryValueKind.DWord);
        }
        else if(id=="minimize")
        {
            var info=new Animation{size=(uint)Marshal.SizeOf(typeof(Animation)),enabled=target};
            if(!AnimationParam(opt.set,info.size,ref info,3))throw new Win32Exception();
        }
        else if(!WriteParam(opt.set,opt.viaPointer?0u:(uint)target,opt.viaPointer?new IntPtr(target):IntPtr.Zero,3))
            throw new Win32Exception();
        if(Read(id).value!=target)throw new IOException("Windows не подтвердила новое значение.");
    }
}
