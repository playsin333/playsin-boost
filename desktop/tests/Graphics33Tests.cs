using System;
using System.Runtime.InteropServices;
using System.Web.Script.Serialization;

internal static class Graphics33Tests
{
    static int checks;
    static void Check(bool value,string label)
    {
        if(!value)throw new Exception("FAIL "+label);
        checks++;
    }
    static void Refused(Action action,string label)
    {
        try{action();}
        catch(InvalidOperationException){checks++;return;}
        throw new Exception("Expected refusal: "+label);
    }
    sealed class Store
    {
        internal int current=-1,opened,closed,writes,foreground=240;
        internal bool ignore,fail;
        internal Graphics33.IProfile Open(){opened++;return new Session(this);}
        sealed class Session:Graphics33.IProfile
        {
            readonly Store owner;
            readonly int snapshot;
            internal Session(Store target){owner=target;snapshot=target.current;}
            public int Read(){return snapshot;}
            public void Commit(int target)
            {
                owner.writes++;
                if(owner.fail)throw new InvalidOperationException("failed save");
                if(!owner.ignore)owner.current=target;
            }
            public void Dispose(){owner.closed++;}
        }
    }

    const string id="nvBackground";
    const uint key=0x10835005;
    const ulong MiB=1024UL*1024;
    static void TestNvidia()
    {
        Check(Marshal.SizeOf(typeof(Graphics33.Setting))==12320 &&
              Marshal.OffsetOf(typeof(Graphics33.Setting),"value").ToInt32()==8220,"NVDRS_SETTING ABI");
        Check(Graphics33.Decode(-160,0,0,0,0,0)==-1,"missing override");
        Check(Graphics33.Decode(0,key,0,0,0,0)==0,"explicit off");
        Check(Graphics33.Decode(0,key,0,0,0,60)==60,"explicit value");
        Check(Graphics33.Decode(0,key,0,0,1,60)==-1,"predefined value");
        Check(Graphics33.Decode(0,key,0,3,0,30)==-1,"inherited value");
        Refused(()=>Graphics33.Decode(0,0x10835002,0,0,0,30),"foreground ID");
        Refused(()=>Graphics33.Decode(0,0x10835006,0,0,0,30),"slider ID");
        Refused(()=>Graphics33.Decode(0,key,0,0,0,14),"nonstandard value preserved");
        Refused(()=>Graphics33.Decode(0,key,0,0,0,UInt32.MaxValue),"sentinel not a real FPS limit");
        Refused(()=>Graphics33.Decode(0,key,0,4,0,60),"unknown source of value");
        Refused(()=>Graphics33.Decode(0,key,1,0,0,24),"unknown kind");
        Refused(()=>Graphics33.Decode(-1,key,0,0,0,30),"driver error");
        var store=new Store();
        Action<int,int> change=(before,after)=>Graphics33.Update(id,"",before,after,store.Open);
        Refused(()=>Graphics33.Update(id,"profile",0,30,store.Open),"no per-profile write");
        Refused(()=>Graphics33.Update("foreground","",0,30,store.Open),"unknown item");
        foreach(int bad in new[]{-2,1,19,201,Int32.MaxValue})Refused(()=>change(-1,bad),"outside allowed range");
        Check(store.opened==0,"reject invalid requests before opening driver");
        change(-1,20);Check(store.current==20 && store.opened==2,"read from new session after save");
        change(20,200);Check(store.current==200,"upper boundary");
        change(200,-1);Check(store.current==-1,"restore absence");
        change(-1,0);change(0,40);change(40,0);
        Check(store.current==0,"restore explicit off");
        Refused(()=>change(40,60),"do not overwrite external edits");
        change(0,0);Check(store.writes==6 && store.foreground==240,"no write during no-op and conflict");
        store.ignore=true;
        Refused(()=>change(0,30),"verify persisted value");
        store.fail=true;
        Refused(()=>change(0,60),"save error");
        Check(store.opened==store.closed,"every session closed");
    }

    static Graphics33.Mode Mode(uint hz)
    {
        return new Graphics33.Mode{width=1920,height=1080,bits=32,hz=hz};
    }

    static void TestDisplays()
    {
        var wrongSize=Mode(240);wrongSize.width=1280;
        var wrongBits=Mode(360);wrongBits.bits=16;
        var interlaced=Mode(180);interlaced.flags=2;
        Check(Graphics33.Highest(Mode(60),new[]{Mode(59),Mode(144),wrongSize,wrongBits,interlaced})==144,"maximum at current resolution, color depth and progressive mode");
        Check(Graphics33.Highest(Mode(59),new[]{Mode(1),wrongSize})==0,"unknown maximum");
        Check(Graphics33.Highest(new Graphics33.Mode(),new[]{Mode(144)})==0,"missing current mode");
        Check(Graphics33.Highest(Mode(240),new[]{Mode(60),Mode(240)})==240,"second monitor independent from first");
    }

    static void TestBars()
    {
        const ulong large=8192*MiB;
        Check(Graphics33.Identify("a",true,true,large,large).state=="unsupported","UMA upload is not ReBAR");
        Check(Graphics33.Identify("a",false,true,large,0).state=="on","discrete upload supported");
        Check(Graphics33.Identify("a",false,false,large,0).state=="unknown","old runtime is not off");
        Check(Graphics33.Identify("a",null,false,large,large).state=="unknown","unknown architecture");
        Check(Graphics33.Identify("a",false,false,large,256*MiB).state=="unknown","legacy window");
        Check(Graphics33.Identify("a",false,false,large,2*MiB).detail.IndexOf("2 МБ",StringComparison.Ordinal)<0,"small control range not mistaken for a VRAM aperture");
        Check(Graphics33.Identify("a",false,false,0,large).state=="unknown","no reliable VRAM size for comparison");
        Check(Graphics33.Identify("a",false,false,large,large/2).state=="unknown","partial mapping");
        Check(Graphics33.Identify("a",false,false,large,large).state=="indirect","full aperture only a clue");
        Check(Graphics33.WindowLength(large,large*2-1)==large,"inclusive 64-bit address range");
        Check(Graphics33.WindowLength(large,large-1)==0,"backwards range");
        Check(Graphics33.WindowLength(large,large*2)==0,"inexact range");
        Check(Graphics33.WindowLength(0,UInt64.MaxValue)==0,"missing start");
        Check(Graphics33.MatchDevice("PCI\\001\\",new[]{"pci\\001\\one","PCI\\002\\two"})=="pci\\001\\one","exact PCI selection");
        Check(Graphics33.MatchDevice("PCI\\001\\",new[]{"pci\\001\\one","PCI\\001\\two"})==null,"ambiguous PCI selection");
    }

    static int Main(string[] args)
    {
        TestNvidia();TestDisplays();TestBars();
        Console.WriteLine("PASS: "+checks+" graphics checks using isolated examples.");
        if(Array.IndexOf(args,"--read-devices")>=0)
        {
            var serializer=new JavaScriptSerializer();
            Console.WriteLine(serializer.Serialize(Graphics33.Items()));
            Console.WriteLine(serializer.Serialize(Graphics33.Displays()));
            Console.WriteLine(serializer.Serialize(Graphics33.Bars()));
        }
        return 0;
    }
}
