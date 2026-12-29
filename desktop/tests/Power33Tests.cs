using System;
using System.Collections.Generic;
using System.Linq;

// All writes below are made exclusively to an in-memory copy. Optional native
// reads verify P/Invoke signatures without touching the user's current plan.
internal static class Power33Tests
{
    private static readonly Guid First = Guid.NewGuid(), Second = Guid.NewGuid();
    private static int checks;
    private sealed class Fake : Power33.IPower
    {
        internal Guid active = First;
        internal readonly Dictionary<Guid,int> state = new Dictionary<Guid,int>{
            { Power33.Minimum, 5 }, { Power33.Maximum, 80 }, { Power33.Boost, 2 }, { Power33.Epp, 50 }
        };
        internal bool ignore, switchPlan, noRefresh;
        internal int writes, refreshes;
        internal Guid written;
        public Guid Active() { return active; }
        public string SchemeName(Guid scheme)
        {
            if(scheme != First && scheme != Second) throw new InvalidOperationException("unknown plan");
            return "Example";
        }
        public int[] Modes() { return new[]{0,1,2,4,5}; }
        public bool IsPercent(Guid id, int value) { return id == Power33.Minimum || (id == Power33.Epp && value % 5 == 0); }
        public int Read(Guid scheme, Guid id) { return state[id]; }
        public void Write(Guid scheme, Guid id, int value)
        {
            writes++;
            written = scheme;
            if(!ignore) state[id] = value;
            if(switchPlan) active = Second;
        }
        public void Refresh(Guid scheme)
        {
            if(scheme != active || noRefresh) throw new InvalidOperationException("failed to refresh");
            refreshes++;
        }
    }
    private static void Check(bool ok,string label) { if(!ok) throw new Exception(label); checks++; }
    private static void Refused(Action operation,string label)
    {
        try { operation(); }
        catch(Exception) { checks++; return; }
        throw new Exception(label);
    }
    public static void Main(string[] args)
    {
        foreach(var name in new[]{"AMD Ryzen 9 7950X3D 16-Core Processor", "Ryzen 9 7900X3D", "AMD Ryzen 9 9950X3D2 Dual Edition",
            "Ryzen 9 9900X3D", "ryzen 7 9800x3d", "Ryzen 9 7945HX3D", "AMD Ryzen 7 5800X3D"})
            Check(Power33.IsX3d(name), name);
        foreach(var name in new[]{"Ryzen 9 7950X", "AMD Ryzen 7 5700X 8-Core Processor", "Core i7", "X3D", "", null})
            Check(!Power33.IsX3d(name), "false positive " + name);

        var p = new Fake();
        string key = First.ToString("D");
        var t = Power33.Read(p, "boost", key);
        Check(t.value == 2 && t.scope == key && t.id == "boost" && t.detail.Contains("Example") &&
              t.detail.Contains(key.Substring(0,8)), "show scheme name and identifier");
        Check(Power33.Read(p, "boost", Guid.NewGuid().ToString()).value == null, "deleted plan");
        Check(Power33.Read(p, "unknown", key).value == null, "setting missing");
        Check(Power33.Read(p, "epp", "").value == null, "empty plan");
        Refused(()=>Power33.Set(p, "parking", key, 1, 0, false), "unsupported setting");
        Refused(()=>Power33.Set(p, "boost", Guid.NewGuid().ToString(), 2, 4, true), "deleted restore");
        Refused(()=>Power33.Set(p, "boost", "current", 2, 4, false), "alias");
        Refused(()=>Power33.Set(p, "boost", key, 2, 3, false), "unsupported mode");
        Refused(()=>Power33.Set(p, "boost", key, 2, 7, false), "unknown mode");
        Refused(()=>Power33.Set(p, "boost", key, 4, 1, false), "stale value");
        Refused(()=>Power33.Set(p, "minCpu", key, 5, 81, false), "above AC maximum");
        Refused(()=>Power33.Set(p, "minCpu", key, 5, 100, true), "old minimum now above AC maximum on restore");
        Refused(()=>Power33.Set(p, "epp", key, 50, 51, false), "unsupported step");
        Refused(()=>Power33.Set(p, "epp", key, 50, 101, false), "above 100");
        Refused(()=>Power33.Set(p, "epp", key, 50, -1, false), "negative");
        p.active = Second;
        Refused(()=>Power33.Set(p, "boost", key, 2, 1, false), "scheme switched before write");
        Check(p.writes == 0 && p.refreshes == 0, "refused writes");
        p.active = First;
        Power33.Set(p,"boost",key,2,4,false);
        Check(p.writes == 1 && p.written == First && p.refreshes == 1 && p.state[Power33.Boost] == 4, "apply active scheme");
        p.active = Second;
        Power33.Set(p,"boost",key,4,2,true);
        Check(p.written == First && p.refreshes == 1 && p.state[Power33.Boost] == 2 && p.active == Second, "restore original GUID, do not reactivate");
        p.active = First;
        p.ignore = true;
        Refused(()=>Power33.Set(p,"minCpu",key,5,75,false), "verify write");
        p.ignore = false;
        p.noRefresh = true;
        Refused(()=>Power33.Set(p,"epp",key,50,75,false), "refresh failure");
        int persisted = p.writes;
        Refused(()=>Power33.Set(p,"epp",key,75,75,true), "pending restore retries activation");
        p.noRefresh = false;
        Power33.Set(p,"epp",key,75,75,true);
        Check(p.writes==persisted && p.refreshes==2, "reactivate without rewriting persisted index");
        p.active=Second;
        Power33.Set(p,"epp",key,75,75,true);
        Check(p.writes==persisted && p.refreshes==2 && p.active==Second, "no activation of inactive plan on retry");
        p.active=First;
        p.switchPlan = true;
        Power33.Set(p,"epp",key,75,50,true);
        Check(p.state[Power33.Epp] == 50 && p.refreshes == 2 && p.active == Second, "leave newly active scheme alone");
        p.state[Power33.Boost] = 77;
        Check(Power33.Read(p, "boost",key).value == null, "unrestorable existing mode");
        if(args.Contains("--read-only"))
        {
            var rows = Power33.Items().ToArray();
            Check(rows.Length == 3, "native items");
            Check(rows.All(row=>row.value.HasValue || !String.IsNullOrEmpty(row.error)), "report missing setting");
            Check(Power33.Read("boost", Guid.NewGuid().ToString("D")).value == null, "no phantom scheme");
            Console.WriteLine("Read-only native AC settings available: "+rows.Count(row=>row.value.HasValue)+"/3");
        }
        Console.WriteLine("PASS: "+checks+" AC power and processor checks.");
    }
}
