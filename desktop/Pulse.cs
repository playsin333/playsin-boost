using System;
using System.Diagnostics;
using System.Runtime.InteropServices;

// Sample existing Win32 counters on demand. No resident monitoring thread,
// log file, WMI query or blocking interval on the UI thread.
internal static partial class Diagnostics
{
    internal sealed class PulseSampler
    {
        private ulong idle, kernel, user;
        private long stamp;
        private bool haveSample;
        internal int? Sample(long now, ulong i, ulong k, ulong u)
        {
            int? value = null;
            if(haveSample && now > stamp && now - stamp <= Stopwatch.Frequency * 8 &&
               i >= idle && k >= kernel && u >= user)
            {
                ulong dk = k-kernel, du = u-user;
                if(dk <= UInt64.MaxValue-du && dk+du > 0 && i-idle <= dk+du)
                    value = (int)Math.Round(100d * ((dk+du)-(i-idle))/(dk+du));
            }
            idle=i; kernel=k; user=u; stamp=now; haveSample=true;
            return value;
        }
        internal object Read()
        {
            int? cpu=null;
            ulong i,k,u;
            if(GetSystemTimes(out i,out k,out u)) cpu=Sample(Stopwatch.GetTimestamp(),i,k,u);
            else haveSample=false;
            var mem=new MemoryStatus{Size=(uint)Marshal.SizeOf(typeof(MemoryStatus))};
            bool ready=GlobalMemoryStatusEx(ref mem) && mem.Total!=0 && mem.Available<=mem.Total && mem.Load<=100;
            return new {cpu,ram=ready?(int?)mem.Load:null,
                free=ready?(double?)Math.Round(mem.Available/1073741824d,1):null};
        }
    }
}

internal sealed partial class BoostWindow
{
    private readonly Diagnostics.PulseSampler sampler=new Diagnostics.PulseSampler();
    private object ReadPulse()
    {
        return Visible && WindowState != System.Windows.Forms.FormWindowState.Minimized ? sampler.Read() : null;
    }
}
