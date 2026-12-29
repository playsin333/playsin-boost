using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Web.Script.Serialization;

internal static class TuneJournalTests
{
    static int count;
    static void Check(bool value,string label){if(!value)throw new Exception(label);count++;}
    static void Reject(Action action,string label)
    {
        try{action();}catch(Exception){count++;return;}
        throw new Exception(label);
    }
    static TuneStep Change(TuneRow row,int value,bool restore=false)
    {
        return new TuneStep{id=row.item.id,scope=row.item.scope,target=value,expected=row.item.value,restore=restore,
            revision=row.backup==null?"":row.backup.revision};
    }
    static void CheckHardwareLimit(string root)
    {
        var plan=Enumerable.Range(0,3).SelectMany(n=>new[]{"boost","minCpu","epp"}.Select(id=>
            new TuneStep{id=id,scope=n.ToString(),expected=0,target=1,restore=true})).ToArray();
        var user=new TuneStep{id="animations",scope="",expected=1,target=0};
        TunePlan.CheckSize(plan.Take(8).Concat(new[]{user}).ToArray());
        var mixed=plan.Take(8).Concat(new[]{new TuneStep{id="nvBackground",scope="",expected=0,target=30}}).ToArray();
        Reject(()=>TunePlan.CheckSize(mixed),"driver counts towards the same limit");
        bool read=false,called=false;
        var journal=new TuneJournal(root,()=>{read=true;return new TuneItem[0];},null,(id,v)=>true);
        try
        {
            journal.Apply(plan.Concat(new[]{user}).ToArray(),steps=>{called=true;return null;});
            throw new Exception("Oversized hardware plan accepted");
        }
        catch(InvalidDataException e){Check(e.Message.Contains("8"),"explain hardware limit");}
        Check(!read&&!called&&Directory.GetFiles(root).Length==0,"reject entire plan before lock, backup, elevation or user changes");
    }
    public static int Main(string[] args)
    {
        string root=Path.Combine(Path.GetTempPath(),"BoostTuning-"+Guid.NewGuid().ToString("N"));
        string file=Path.Combine(root,"windows-v1.json");
        Directory.CreateDirectory(root);
        try
        {
            CheckHardwareLimit(root);
            Check(UserSettings.CaptureWarning(()=>null)==""&&UserSettings.CaptureWarning(()=>1)=="","no policy restriction");
            Check(UserSettings.CaptureWarning(()=>0).Length>0,"disabled recording policy warning");
            Check(UserSettings.CaptureWarning(()=>{throw new UnauthorizedAccessException();}).Length>0,"unreadable policy warning");
            var map=new Dictionary<string,int>{{"animations",1},{"transparency",-1},{"boostA",2},{"boostB",0}};
            string plan="A";
            Func<string,string,TuneItem> read=(id,scope)=>new TuneItem(id,scope,map[id+scope]);
            Func<IEnumerable<TuneItem>> list=()=>new[]{read("animations",""),read("transparency",""),read("boost",plan)};
            Func<string,int,bool> valid=(id,v)=>id=="boost"?v>=0&&v<=6:UserSettings.Allows(id,v);
            var journal=new TuneJournal(root,list,read,valid);
            Func<TuneStep[],Dictionary<string,string>> apply=steps=>{
                var backups=new JavaScriptSerializer().Deserialize<TuneBackup[]>(File.ReadAllText(file));
                foreach(var s in steps)
                {
                    Check(backups.Any(b=>b.id==s.id&&b.scope==s.scope&&b.pending&&b.last==s.target),"write ahead baseline");
                    map[s.id+s.scope]=s.target.Value;
                }
                return new Dictionary<string,string>();
            };
            var first=journal.Rows();
            Check(first.All(r=>r.backup==null)&&!File.Exists(file),"scan doesn't write baselines");
            Reject(()=>journal.Apply(new[]{Change(first[0],-1)},apply),"no absent marker for SPI");
            Reject(()=>journal.Apply(new[]{Change(first[0],0),Change(first[0],0)},apply),"no duplicates");
            Check(journal.Apply(new[]{Change(first[1],1),Change(first[2],0)},apply).All(r=>r.ok),"batch applied");
            var second=journal.Rows();
            Check(second[1].backup.original==-1&&second[2].backup.original==2,"preserve missing and numeric values");
            Reject(()=>journal.Apply(new[]{Change(first[1],0)},apply),"stale plan");
            Check(journal.Apply(new[]{Change(second[1],0)},apply).Single().ok,"second update");
            var third=journal.Rows();
            Check(third[1].backup.original==-1&&third[1].backup.last==0,"first baseline retained");
            Reject(()=>journal.Apply(new[]{Change(third[1],1,true)},apply),"restore target mismatch");
            Check(journal.Apply(new[]{Change(third[1],-1,true)},apply)[0].ok&&map["transparency"]==-1,"restore absence");
            Check(journal.Rows()[1].backup==null&&journal.Rows()[2].backup!=null,"independent snapshots");
            plan="B";
            var old=journal.Rows().Single(x=>x.inactive);
            Reject(()=>journal.Apply(new[]{Change(old,1)},apply),"cannot change a different scheme");
            Check(journal.Apply(new[]{Change(old,2,true)},apply).Single().ok&&map["boostA"]==2&&map["boostB"]==0,"restore only original scheme");
            Check(journal.Apply(new[]{Change(journal.Rows()[2],2)},apply)[0].ok,"change setting of active scheme B");
            var undoPower=Change(journal.Rows()[2],0,true);
            var failed=journal.Apply(new[]{undoPower},steps=>{apply(steps);throw new IOException("activation failed");});
            var pending=journal.Rows()[2];
            Check(!failed[0].ok&&pending.backup.pending&&pending.item.value==pending.backup.original,"index restored before activation failed");
            int retries=0;
            failed=journal.Apply(new[]{Change(pending,0,true)},steps=>{retries++;throw new IOException("still failed");});
            Check(retries==1&&!failed[0].ok&&journal.Rows()[2].backup.pending,"retry activation and keep baseline on another failure");
            var success=journal.Apply(new[]{Change(journal.Rows()[2],0,true)},steps=>{
                retries++;Check(steps.Single().restore&&steps[0].expected==steps[0].target,"retry uses matching index");
                return new Dictionary<string,string>();
            });
            Check(retries==2&&success[0].ok&&journal.Rows()[2].backup==null,"remove baseline only after successful activation");
            var changes=new[]{Change(first[0],0),Change(first[1],1)};
            var result=journal.Apply(changes,steps=>{apply(steps.Take(1).ToArray());return new Dictionary<string,string>();});
            Check(result[0].ok&&!result[1].ok,"partial readback");
            Check(journal.Rows()[1].backup==null,"unchanged memory has no phantom undo");
            var stale=journal.Rows()[0];
            map["animations"]=1;
            Reject(()=>journal.Apply(new[]{Change(stale,1,true)},apply),"external edit must be reviewed");
            Check(journal.Apply(new[]{Change(journal.Rows()[0],1,true)},null).Single().ok,"remove already-restored backup");
            result=journal.Apply(new[]{Change(first[0],0)},steps=>{throw new OperationCanceledException();});
            Check(!result[0].ok&&journal.Rows()[0].backup==null,"cancel doesn't fabricate a change");
            result=journal.Apply(new[]{Change(first[0],0)},steps=>{apply(steps);throw new IOException("interrupted");});
            Check(!result[0].ok&&journal.Rows()[0].backup.pending,"preserve uncertain outcomes");
            Check(journal.Apply(new[]{Change(journal.Rows()[0],1,true)},apply).Single().ok,"recovery after interruption");
            File.WriteAllText(file,"{broken");
            Reject(()=>journal.Apply(new[]{Change(first[1],1)},apply),"damaged backup");
            Check(File.ReadAllText(file)=="{broken","preserve damaged backup");
            File.Delete(file);
            Reject(()=>journal.Rows(),"missing original with side copy");
            Check(!UserSettings.Allows("custom",0)&&!UserSettings.Allows("animations",2)&&
                UserSettings.Allows("transparency",-1)&&!UserSettings.Allows("repeatSpeed",32),"bounded inputs");
            Console.WriteLine("PASS: "+count+" tuning checks, all writes simulated");
            if(args.Contains("--read"))
            {
                var items=UserSettings.Items().ToArray();
                if(items.Length!=15||!items.Any(x=>x.value.HasValue))throw new Exception("No live readings");
                Console.WriteLine("Read only: "+items.Count(x=>x.value.HasValue)+" of "+items.Length+" user preferences available");
            }
            return 0;
        }
        finally
        {
            foreach(var f in Directory.GetFiles(root))File.Delete(f);
            Directory.Delete(root);
        }
    }
}
