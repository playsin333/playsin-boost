using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Management;
using System.Runtime.InteropServices;
using System.Windows.Forms;

internal static class Graphics33
{
    private const string Id="nvBackground";
    private static readonly object NvGate=new object();

    // https://github.com/Orbmu2k/nvidiaProfileInspector/blob/master/nvidiaProfileInspector/CustomSettingNames.xml#L1575
    // "Frame Rate Limiter - Background Application". 0x10835002 is the foreground limiter and
    // 0x10835006 is the Control Panel slider. Neither belongs to this tweak.
    internal const uint BackgroundId=0x10835005;
    internal interface IProfile:IDisposable
    {
        int Read();
        void Commit(int value);
    }

    internal static bool Valid(int fps)
    {
        return fps==-1 || fps==0 || (fps>=20 && fps<=200);
    }

    internal static int Decode(int status,uint key,uint kind,uint location,uint predefined,uint value)
    {
        if(status==-160)return -1; // NVAPI_SETTING_NOT_FOUND, driver support checked first
        Check(status);
        if(key!=BackgroundId || kind!=0 || location>3)
            throw new InvalidOperationException("Неизвестный формат лимита NVIDIA. Изменение недоступно.");
        if(predefined!=0 || location!=0)return -1; // no local user override
        if(value>200 || !Valid((int)value))
            throw new InvalidOperationException("В профиле NVIDIA нестандартное значение. Сначала проверь лимит в панели драйвера.");
        return (int)value;
    }

    internal static IEnumerable<TuneItem> Items()
    {
        try
        {
            lock(NvGate)
            using(var profile=new DriverProfile())
                return new[]{new TuneItem(Id,"",profile.Read(),"","Глобальная настройка NVIDIA. Для отдельных игр может действовать собственный лимит.")};
        }
        catch(Exception ex)
        {
            string message=ex is InvalidOperationException ? ex.Message :
                "Недоступен драйвер NVIDIA с поддержкой фонового лимита FPS.";
            return new[]{new TuneItem(Id,"",null,message)};
        }
    }

    internal static void Set(string id,string scope,int expected,int target)
    {
        lock(NvGate)Update(id,scope,expected,target,()=>new DriverProfile());
    }

    internal static void Update(string id,string scope,int expected,int target,Func<IProfile> open)
    {
        if(id!=Id || scope!="" || !Valid(expected) || !Valid(target))
            throw new InvalidOperationException("Допустимы отключение, возврат и лимит фоновых приложений от 20 до 200 FPS.");
        using(var session=open())
        {
            if(session.Read()!=expected)
                throw new InvalidOperationException("Фоновый лимит NVIDIA изменился. Обнови список настроек.");
            if(target==expected)return;
            session.Commit(target);
        }
        // Fresh DRS session: avoid verifying an in-memory copy that was never saved.
        using(var verify=open())
            if(verify.Read()!=target)
                throw new InvalidOperationException("Не удалось подтвердить фоновый лимит NVIDIA. Проверь профиль драйвера.");
    }

    private static void Check(int status)
    {
        if(status!=0)throw new InvalidOperationException("Драйвер NVIDIA не подтвердил операцию с профилем (код "+status+").");
    }

    // NVIDIA/nvapi: nvapi.h (NVDRS_SETTING_V1, pack 4) and nvapi_interface.h.
    // 2048 UTF-16 name characters, 5 DWORDs, two 4100-byte value unions.
    [StructLayout(LayoutKind.Explicit,Pack=4,Size=12320)]
    internal struct Setting
    {
        [FieldOffset(0)] public uint version;
        [FieldOffset(4100)] public uint id;
        [FieldOffset(4104)] public uint kind;
        [FieldOffset(4108)] public uint location;
        [FieldOffset(4112)] public uint predefined;
        [FieldOffset(8220)] public uint value;
    }

    private sealed class DriverProfile:IProfile
    {
        [DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
        [DllImport("nvapi64.dll",EntryPoint="nvapi_QueryInterface",CallingConvention=CallingConvention.Cdecl,ExactSpelling=true)]
        private static extern IntPtr Query(uint index);
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int VoidCall();
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int Create(out IntPtr session);
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int SessionCall(IntPtr session);
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int GetBase(IntPtr session,out IntPtr profile);
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int GetIds([Out] uint[] ids,ref uint count);
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int GetName(uint id,[Out] ushort[] buffer);
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int GetValue(IntPtr session,IntPtr profile,uint key,ref Setting data);
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int SetValue(IntPtr session,IntPtr profile,ref Setting data);
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int DeleteValue(IntPtr session,IntPtr profile,uint key);

        private static T Api<T>(uint index) where T:class
        {
            IntPtr ptr=Query(index);
            if(ptr==IntPtr.Zero)throw new InvalidOperationException("В драйвере NVIDIA недоступна нужная функция профилей.");
            return Marshal.GetDelegateForFunctionPointer(ptr,typeof(T)) as T;
        }
        private IntPtr session,profile;
        private bool created,initialized;
        private readonly VoidCall unload=Api<VoidCall>(0xd22bdd7e);
        private SessionCall destroy;
        internal DriverProfile()
        {
            try
            {
                Check(Api<VoidCall>(0x0150e828)());
                initialized=true;
                destroy=Api<SessionCall>(0xdad9cff8);
                Check(Api<Create>(0x0694d52e)(out session));
                created=true;
                Check(Api<SessionCall>(0x375dbd6b)(session));
                Check(Api<GetBase>(0xda8466a0)(session,out profile));
                if(!SupportsBackground())
                    throw new InvalidOperationException("Этот драйвер NVIDIA не сообщает о поддержке фонового лимита FPS.");
            }
            catch{Dispose();throw;}
        }
        private static bool SupportsBackground()
        {
            // A missing profile override is legitimate only when the driver
            // independently recognises this setting, not just a writable ID.
            var name=new ushort[2048];
            if(Api<GetName>(0xd61cbe6e)(BackgroundId,name)==0 && name[0]!=0)return true;
            uint[] ids=new uint[16384];
            uint count=(uint)ids.Length;
            Check(Api<GetIds>(0xf020614a)(ids,ref count));
            return count<=ids.Length && Array.IndexOf(ids,BackgroundId,0,(int)count)>=0;
        }
        private static Setting NewSetting()
        {
            return new Setting{version=0x10000u|(uint)Marshal.SizeOf(typeof(Setting)),id=BackgroundId};
        }
        public int Read()
        {
            var data=NewSetting();
            int status=Api<GetValue>(0x73bf8338)(session,profile,BackgroundId,ref data);
            return Decode(status,data.id,data.kind,data.location,data.predefined,data.value);
        }
        public void Commit(int value)
        {
            if(value==-1)
                Check(Api<DeleteValue>(0xe4a26362)(session,profile,BackgroundId));
            else
            {
                var data=NewSetting();
                data.value=checked((uint)value);
                Check(Api<SetValue>(0x577dd202)(session,profile,ref data));
            }
            Check(Api<SessionCall>(0xfcbc7e14)(session));
        }
        public void Dispose()
        {
            if(created){created=false;destroy(session);}
            if(initialized){initialized=false;unload();}
        }
    }

    // QueryDisplayConfig returns an active path per target including cloned screens.
    // EnumDisplaySettingsW lists the modes of the GDI source driving that target.
    [StructLayout(LayoutKind.Explicit,Pack=4,Size=72)]
    private struct DisplayPath
    {
        [FieldOffset(0)] internal long sourceAdapter;
        [FieldOffset(8)] internal uint sourceId;
        [FieldOffset(20)] internal long targetAdapter;
        [FieldOffset(28)] internal uint targetId;
        [FieldOffset(48)] internal uint numerator;
        [FieldOffset(52)] internal uint denominator;
    }
    [StructLayout(LayoutKind.Explicit,Size=64)]
    private struct ModeInfo {}
    [StructLayout(LayoutKind.Sequential,Pack=4,CharSet=CharSet.Unicode)]
    private struct SourceName
    {
        internal uint kind,size;
        internal long adapter;
        internal uint id;
        [MarshalAs(UnmanagedType.ByValTStr,SizeConst=32)] internal string name;
    }
    [StructLayout(LayoutKind.Sequential,Pack=4,CharSet=CharSet.Unicode)]
    private struct TargetName
    {
        internal uint kind,size;
        internal long adapter;
        internal uint id,flags,output,edid,connector;
        [MarshalAs(UnmanagedType.ByValTStr,SizeConst=64)] internal string name;
        [MarshalAs(UnmanagedType.ByValTStr,SizeConst=128)] internal string path;
    }
    [StructLayout(LayoutKind.Explicit,Size=220)]
    internal struct Mode
    {
        [FieldOffset(68)] internal ushort size;
        [FieldOffset(168)] internal uint bits;
        [FieldOffset(172)] internal uint width;
        [FieldOffset(176)] internal uint height;
        [FieldOffset(180)] internal uint flags;
        [FieldOffset(184)] internal uint hz;
    }
    [DllImport("user32.dll")]
    private static extern int GetDisplayConfigBufferSizes(uint flags,out uint paths,out uint modes);
    [DllImport("user32.dll")]
    private static extern int QueryDisplayConfig(uint flags,ref uint pathCount,[Out] DisplayPath[] paths,ref uint modeCount,[Out] ModeInfo[] modes,IntPtr topology);
    [DllImport("user32.dll",ExactSpelling=true)]
    private static extern int DisplayConfigGetDeviceInfo(ref SourceName source);
    [DllImport("user32.dll",ExactSpelling=true)]
    private static extern int DisplayConfigGetDeviceInfo(ref TargetName target);
    [DllImport("user32.dll",CharSet=CharSet.Unicode,ExactSpelling=true)]
    private static extern bool EnumDisplaySettingsW(string name,int index,ref Mode mode);

    private sealed class Panel
    {
        internal string name,device;
        internal uint hz;
    }

    private static List<Panel> Panels()
    {
        var panels=new List<Panel>();
        const uint activePaths=2;
        for(int attempt=0;attempt<3;attempt++)
        {
            uint count,modes;
            if(GetDisplayConfigBufferSizes(activePaths,out count,out modes)!=0 || count==0 || count>1024 || modes>4096)break;
            var paths=new DisplayPath[count];
            int result=QueryDisplayConfig(activePaths,ref count,paths,ref modes,new ModeInfo[modes],IntPtr.Zero);
            if(result==122)continue; // display topology changed
            if(result!=0)break;
            for(int i=0;i<count;i++)
            {
                var p=paths[i];
                var source=new SourceName{kind=1,size=(uint)Marshal.SizeOf(typeof(SourceName)),adapter=p.sourceAdapter,id=p.sourceId};
                if(DisplayConfigGetDeviceInfo(ref source)!=0 || String.IsNullOrEmpty(source.name))continue;
                var target=new TargetName{kind=2,size=(uint)Marshal.SizeOf(typeof(TargetName)),adapter=p.targetAdapter,id=p.targetId};
                string friendly=DisplayConfigGetDeviceInfo(ref target)==0?target.name:null;
                uint rate=p.denominator==0?0:(uint)Math.Round((double)p.numerator/p.denominator);
                panels.Add(new Panel{name=friendly,device=source.name,hz=rate});
            }
            break;
        }
        return panels;
    }

    private static IEnumerable<Mode> Modes(string device)
    {
        for(int i=0;i<4096;i++)
        {
            var mode=new Mode{size=220};
            if(!EnumDisplaySettingsW(device,i,ref mode))yield break;
            yield return mode;
        }
    }

    internal static uint Highest(Mode current,IEnumerable<Mode> modes)
    {
        return Rates(current,modes).DefaultIfEmpty(0u).Max();
    }
    internal static uint[] Rates(Mode current,IEnumerable<Mode> modes)
    {
        if(current.width==0||current.height==0)return new uint[0];
        return modes.Where(m=>m.width==current.width&&m.height==current.height&&m.bits==current.bits&&
            (m.flags&2)==0&&m.hz>1).Select(m=>m.hz).Distinct().OrderBy(x=>x).ToArray();
    }

    internal sealed class DisplayInfo
    {
        public string name {get;set;}
        public string device {get;set;}
        public uint width {get;set;}
        public uint height {get;set;}
        public uint hz {get;set;}
        public uint maxHz {get;set;}
        public uint[] rates {get;set;}
        public bool primary {get;set;}
    }
    internal static DisplayInfo[] Displays()
    {
        var panels=Panels();
        var screens=Screen.AllScreens;
        foreach(var s in screens)
            if(!panels.Any(p=>String.Equals(p.device,s.DeviceName,StringComparison.OrdinalIgnoreCase)))
                panels.Add(new Panel{device=s.DeviceName});
        var list=new List<DisplayInfo>();
        foreach(var p in panels)
        {
            var current=new Mode{size=220};
            if(!EnumDisplaySettingsW(p.device,-1,ref current))current=new Mode();
            bool primary=screens.Any(s=>s.Primary&&String.Equals(p.device,s.DeviceName,StringComparison.OrdinalIgnoreCase));
            uint hz=p.hz>1?p.hz:current.hz>1?current.hz:0;
            var rates=Rates(current,Modes(p.device));
            uint max=rates.DefaultIfEmpty(0u).Max();
            // Clones can have different scan-out timings. The mode list of their
            // shared source cannot establish the maximum for each physical panel.
            if(max>1 && max+1==hz)max=hz;
            if(max<hz || panels.Count(other=>other.device==p.device)>1)max=0;
            list.Add(new DisplayInfo{name=String.IsNullOrWhiteSpace(p.name)?"Монитор "+(list.Count+1):p.name,
                device=p.device,width=current.width,height=current.height,hz=hz,maxHz=max,primary=primary,rates=max>1?rates:new uint[0]});
        }
        return list.ToArray();
    }

    // D3D12_FEATURE_D3D12_OPTIONS16 is a positive test for a discrete GPU.
    // UMA can expose upload heaps without Resizable BAR. A negative result on
    // older drivers or Windows builds proves nothing about the BIOS setting.
    // https://microsoft.github.io/DirectX-Specs/d3d/D3D12GPUUploadHeaps.html
    [StructLayout(LayoutKind.Sequential,CharSet=CharSet.Unicode)]
    private struct AdapterDesc
    {
        [MarshalAs(UnmanagedType.ByValTStr,SizeConst=128)] internal string name;
        internal uint vendor,device,subsystem,revision;
        internal UIntPtr vram,system,shared;
        internal long luid;
        internal uint flags;
        internal string PciId
        {
            get{return String.Format(CultureInfo.InvariantCulture,@"PCI\VEN_{0:X4}&DEV_{1:X4}&SUBSYS_{2:X8}&REV_{3:X2}\",vendor,device,subsystem,revision);}
        }
    }
    [DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
    [DllImport("dxgi.dll",ExactSpelling=true)]
    private static extern int CreateDXGIFactory1(ref Guid id,out IntPtr factory);
    [DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
    [DllImport("d3d12.dll",ExactSpelling=true)]
    private static extern int D3D12CreateDevice(IntPtr adapter,uint minimum,ref Guid id,out IntPtr device);

    // Public COM method offsets in dxgi.h and d3d12.h, including IUnknown.
    [UnmanagedFunctionPointer(CallingConvention.StdCall)] private delegate int EnumAdapters1(IntPtr factory,uint index,out IntPtr adapter);
    [UnmanagedFunctionPointer(CallingConvention.StdCall)] private delegate int GetDesc1(IntPtr adapter,out AdapterDesc desc);
    [UnmanagedFunctionPointer(CallingConvention.StdCall)] private delegate int CheckFeature(IntPtr device,uint feature,[In,Out] uint[] data,uint bytes);
    private static T Method<T>(IntPtr instance,int slot) where T:class
    {
        var ptr=Marshal.ReadIntPtr(Marshal.ReadIntPtr(instance),slot*IntPtr.Size);
        return Marshal.GetDelegateForFunctionPointer(ptr,typeof(T)) as T;
    }

    private sealed class Card
    {
        internal AdapterDesc desc;
        internal bool? uma;
        internal bool upload;
    }

    private static void CheckUpload(IntPtr adapter,Card card)
    {
        Guid id=new Guid("189819F1-1DB6-4B57-BE54-1821339B85F7"); // ID3D12Device
        IntPtr device;
        if(D3D12CreateDevice(adapter,0xb000,ref id,out device)<0)return;
        try
        {
            var check=Method<CheckFeature>(device,13);
            var architecture=new uint[4]; // NodeIndex=0, TileBasedRenderer, UMA, CacheCoherentUMA
            if(check(device,1,architecture,16)<0)return;
            card.uma=architecture[2]!=0;
            if(card.uma.Value)return;
            var options=new uint[2]; // DynamicDepthBiasSupported, GPUUploadHeapSupported
            card.upload=check(device,45,options,8)>=0 && options[1]!=0;
        }
        finally{Marshal.Release(device);}
    }

    private static List<Card> Cards()
    {
        var list=new List<Card>();
        var id=new Guid("770AAE78-F26F-4DBA-A829-253C83D1B387"); // IDXGIFactory1
        IntPtr factory;
        if(CreateDXGIFactory1(ref id,out factory)<0)return list;
        try
        {
            var next=Method<EnumAdapters1>(factory,12);
            for(uint i=0;i<64;i++)
            {
                IntPtr adapter;
                if(next(factory,i,out adapter)<0)break;
                try
                {
                    var card=new Card();
                    if(Method<GetDesc1>(adapter,10)(adapter,out card.desc)<0 || (card.desc.flags&3)!=0)continue;
                    list.Add(card);
                    try{CheckUpload(adapter,card);}
                    catch(DllNotFoundException){}
                    catch(EntryPointNotFoundException){}
                    catch(COMException){}
                }
                finally{Marshal.Release(adapter);}
            }
        }
        finally{Marshal.Release(factory);}
        return list;
    }

    private const ulong MiB=1024UL*1024;
    internal static ulong WindowLength(ulong first,ulong last)
    {
        if(first==0 || last<=first)return 0;
        ulong length=last-first+1;
        // PCI ranges representing a BAR are naturally aligned powers of two.
        return length>=MiB && (length&(length-1))==0 && (first%length)==0 ? length : 0;
    }

    internal static string MatchDevice(string prefix,IEnumerable<string> values)
    {
        var matches=values.Where(x=>x!=null && x.StartsWith(prefix,StringComparison.OrdinalIgnoreCase)).ToArray();
        return matches.Length==1?matches[0]:null;
    }

    // Windows exposes mapped PCI address ranges, not a direct ReBAR switch.
    // Only consider resources assigned to a single unambiguous PnP device.
    private static ulong LargestWindow(string prefix)
    {
        var ids=new List<string>();
        using(var search=new ManagementObjectSearcher("SELECT PNPDeviceID FROM Win32_VideoController"))
        {
            search.Options.Timeout=TimeSpan.FromSeconds(3);
            using(var rows=search.Get())
                foreach(ManagementObject row in rows)
                    using(row)ids.Add(row["PNPDeviceID"] as string);
        }
        string id=MatchDevice(prefix,ids);
        if(id==null)return 0;
        var query="ASSOCIATORS OF {Win32_PnPEntity.DeviceID=\""+id.Replace("\\","\\\\").Replace("\"","\\\"")+
            "\"} WHERE AssocClass=Win32_PnPAllocatedResource ResultClass=Win32_DeviceMemoryAddress";
        ulong max=0;
        using(var search=new ManagementObjectSearcher(query))
        {
            search.Options.Timeout=TimeSpan.FromSeconds(3);
            using(var rows=search.Get())
                foreach(ManagementObject row in rows)
                    using(row)
                    {
                        ulong first,last;
                        if(UInt64.TryParse(Convert.ToString(row["StartingAddress"]),out first) &&
                            UInt64.TryParse(Convert.ToString(row["EndingAddress"]),out last))
                            max=Math.Max(max,WindowLength(first,last));
                    }
        }
        return max;
    }

    internal sealed class Bar
    {
        public string name {get;set;}
        public string state {get;set;}
        public string detail {get;set;}
    }

    internal static Bar Identify(string name,bool? uma,bool upload,ulong vram,ulong window)
    {
        var bar=new Bar{name=name,state="unknown",detail="Драйвер не подтвердил состояние. Проверь сведения об адаптере в панели видеокарты."};
        if(uma==true)
        {
            bar.state="unsupported";
            bar.detail="Общая память CPU и GPU. Проверка ReBAR для дискретной видеокарты здесь неприменима.";
        }
        else if(uma==false && upload)
        {
            bar.state="on";
            bar.detail="DirectX 12 подтвердил доступ к GPU Upload Heap на дискретной видеокарте.";
        }
        else if(uma==false && window>=256*MiB)
        {
            if(window>256*MiB && vram>256*MiB && window>=vram)
            {
                bar.state="indirect";
                bar.detail="Окно PCI "+window/MiB+" МБ покрывает выделенную видеопамять. Это косвенный признак ReBAR. Проверь панель драйвера.";
            }
            else
                bar.detail="Крупнейшее видимое в WMI окно PCI · "+window/MiB+" МБ. Для вывода о ReBAR недостаточно данных.";
        }
        return bar;
    }

    internal static object[] Bars()
    {
        var bars=new List<object>();
        var cards=Cards();
        foreach(var card in cards)
        {
            ulong window=0;
            string pci=card.desc.PciId;
            if(card.uma==false && !card.upload && cards.Count(x=>x.desc.PciId==pci)==1)
            {
                try{window=LargestWindow(pci);}
                catch(ManagementException){}catch(COMException){}catch(UnauthorizedAccessException){}
                catch(InvalidOperationException){}catch(ArgumentException){}
            }
            bars.Add(Identify(card.desc.name,card.uma,card.upload,card.desc.vram.ToUInt64(),window));
        }
        if(bars.Count==0)bars.Add(Identify("Видеоадаптер",null,false,0,0));
        return bars.ToArray();
    }
}
