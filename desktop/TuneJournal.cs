using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Web.Script.Serialization;

internal sealed class TuneStep
{
    public string id {get;set;}
    public string scope {get;set;}
    public int? expected {get;set;}
    public int? target {get;set;}
    public bool restore {get;set;}
    public string revision {get;set;}
}
internal static class TunePlan
{
    // The helper reports one failure bit per hardware step. Bit 8 is reserved
    // for a failed helper, so the limit also applies to multi-scheme restores.
    internal const int MaxHardwareChanges=8;
    internal static bool Power(string id){return id=="boost"||id=="minCpu"||id=="epp";}
    internal static bool NeedsAdmin(TuneStep step){return step.id=="nvBackground"||Power(step.id);}
    internal static void CheckSize(TuneStep[] steps)
    {
        if(steps==null||steps.Length==0||steps.Any(s=>s==null))
            throw new InvalidDataException("План настройки пуст или повреждён.");
        if(steps.Count(NeedsAdmin)>MaxHardwareChanges)
            throw new InvalidDataException("За один раз можно выбрать до "+MaxHardwareChanges+" параметров питания и NVIDIA, включая возврат. Раздели изменения на несколько применений.");
        if(steps.Length>40)throw new InvalidDataException("В плане больше 40 настроек. Уменьши выбор.");
    }
}
internal sealed class TuneBackup
{
    public string id {get;set;}
    public string scope {get;set;}
    public int? original {get;set;}
    public int? last {get;set;}
    public bool pending {get;set;}
    public string revision {get;set;}
    public string at {get;set;}
}
internal sealed class TuneRow
{
    public TuneItem item {get;set;}
    public TuneBackup backup {get;set;}
    public bool inactive {get;set;}
}
internal sealed class TuneResult
{
    public string id {get;set;}
    public string scope {get;set;}
    public bool ok {get;set;}
    public string message {get;set;}
}

// The unprivileged owner writes the first baseline before dispatch. Interrupted
// writes stay visible, including inactive AC schemes. The worker never accepts
// a file name, registry location or arbitrary command.
internal sealed class TuneJournal
{
    private readonly string file;
    private readonly Func<IEnumerable<TuneItem>> active;
    private readonly Func<string,string,TuneItem> read;
    private readonly Func<string,int,bool> valid;
    private readonly JavaScriptSerializer json=new JavaScriptSerializer();
    internal TuneJournal(string root,Func<IEnumerable<TuneItem>> active,Func<string,string,TuneItem> read,Func<string,int,bool> valid)
    {
        file=Path.Combine(root,"windows-v1.json");
        this.active=active;this.read=read;this.valid=valid;
    }
    internal static string Key(string id,string scope){return id+"\n"+scope;}
    private Dictionary<string,TuneBackup> Load()
    {
        var result=new Dictionary<string,TuneBackup>();
        try
        {
            var text=GameLibrary.ReadSnapshotText(file);
            var list=json.Deserialize<TuneBackup[]>(text);
            if(list==null||list.Length>200)throw new InvalidDataException();
            foreach(var b in list)
            {
                Guid revision;DateTime stamp;
                if(b==null||String.IsNullOrEmpty(b.id)||b.scope==null||b.scope.Length>256||
                    !b.original.HasValue||!b.last.HasValue||!valid(b.id,b.original.Value)||!valid(b.id,b.last.Value)||
                    !Guid.TryParseExact(b.revision,"N",out revision)||!DateTime.TryParse(b.at,System.Globalization.CultureInfo.InvariantCulture,System.Globalization.DateTimeStyles.RoundtripKind,out stamp))
                    throw new InvalidDataException();
                result.Add(Key(b.id,b.scope),b);
            }
        }
        catch(FileNotFoundException){if(File.Exists(file+".bak"))throw new InvalidDataException("Основной файл windows-v1.json утрачен. Сохрани копию .bak.");}
        catch(DirectoryNotFoundException){}
        catch(Exception e){throw new InvalidDataException("Не могу проверить windows-v1.json. Исходные значения сохранены на диске без изменений. "+e.Message);}
        return result;
    }
    // Validate the journal without opening a device, changing a setting or acquiring a write lock.
    internal TuneBackup[] Backups(){return Load().Values.ToArray();}
    private void Save(Dictionary<string,TuneBackup> entries)
    {
        if(entries.Count>200)throw new InvalidOperationException("Слишком много сохранённых схем. Верни ненужные настройки.");
        GameLibrary.WriteAtomic(file,json.Serialize(entries.Values.ToArray()));
    }
    internal List<TuneRow> Rows()
    {
        var left=Load();
        var rows=new List<TuneRow>();
        foreach(var item in active())
        {
            TuneBackup b;
            string key=Key(item.id,item.scope);
            left.TryGetValue(key,out b);
            left.Remove(key);
            rows.Add(new TuneRow{item=item,backup=b});
        }
        foreach(var b in left.Values)
        {
            TuneItem item;
            try{item=read(b.id,b.scope);}
            catch(Exception e){item=new TuneItem(b.id,b.scope,null,e.Message);}
            rows.Add(new TuneRow{item=item,backup=b,inactive=true});
        }
        return rows;
    }
    internal TuneResult[] Apply(TuneStep[] steps,Func<TuneStep[],Dictionary<string,string>> dispatch)
    {
        TunePlan.CheckSize(steps);
        Directory.CreateDirectory(Path.GetDirectoryName(file));
        using(var gate=File.Open(file+".lock",FileMode.OpenOrCreate,FileAccess.Write,FileShare.None))
        {
            var saved=Load();
            var next=new Dictionary<string,TuneBackup>(saved);
            var live=active().ToDictionary(i=>Key(i.id,i.scope));
            var used=new HashSet<string>();
            foreach(var step in steps)
            {
                if(step==null||String.IsNullOrEmpty(step.id)||step.scope==null||!step.expected.HasValue||!step.target.HasValue||
                    !valid(step.id,step.expected.Value)||!valid(step.id,step.target.Value))throw new InvalidDataException("Неизвестная настройка или значение.");
                string key=Key(step.id,step.scope);
                TuneBackup old;TuneItem now;
                saved.TryGetValue(key,out old);
                if(!used.Add(key)||!String.Equals(step.revision??"",old==null?"":old.revision))throw new InvalidOperationException("Список изменился. Обнови настройки.");
                if(step.restore&&(old==null||old.original!=step.target))throw new InvalidDataException("Копия не соответствует выбранному параметру.");
                if(!live.TryGetValue(key,out now))
                {
                    if(!step.restore)throw new InvalidOperationException("Схема или устройство изменились. Обнови настройки.");
                    now=read(step.id,step.scope);
                }
                if(now.value!=step.expected||now.id!=step.id||now.scope!=step.scope)throw new InvalidOperationException("Текущее значение изменилось. Обнови данные и проверь выбор.");
                if(!step.restore&&step.expected==step.target)throw new InvalidOperationException("Параметр уже применён.");
                next[key]=new TuneBackup{id=step.id,scope=step.scope,original=old==null?step.expected:old.original,
                    last=step.target,pending=true,at=old==null?DateTime.UtcNow.ToString("o"):old.at,revision=Guid.NewGuid().ToString("N")};
            }
            Save(next);
            // PowerWriteACValueIndex can persist an index before activation
            // fails. Recheck a pending restore even when its index already matches.
            var work=steps.Where(s=>s.expected!=s.target||
                (s.restore&&TunePlan.Power(s.id)&&saved[Key(s.id,s.scope)].pending)).ToArray();
            var errors=new Dictionary<string,string>();
            if(work.Length>0)
            {
                try{errors=dispatch(work);}
                catch(Exception e){foreach(var s in work)errors[Key(s.id,s.scope)]=e.Message;}
            }
            var results=new List<TuneResult>();
            foreach(var s in steps)
            {
                var key=Key(s.id,s.scope);
                var backup=next[key];
                var r=new TuneResult{id=s.id,scope=s.scope};
                string error;
                errors.TryGetValue(key,out error);
                try
                {
                    var after=read(s.id,s.scope);
                    if(after.id!=s.id||after.scope!=s.scope)throw new InvalidDataException("Изменилась схема или видеокарта.");
                    if(after.value==s.target&&String.IsNullOrEmpty(error))
                    {
                        r.ok=true;r.message=s.restore?"Исходное значение возвращено.":"Применено и проверено.";
                        if(s.target==backup.original)next.Remove(key);
                        else backup.pending=false;
                    }
                    else
                    {
                        if(after.value==s.expected)
                        {
                            if(saved.ContainsKey(key))next[key]=saved[key];else next.Remove(key);
                        }
                        r.message=error??(!String.IsNullOrEmpty(after.error)?after.error:"Проверь значение. Система не подтвердила запись.");
                    }
                }
                catch(Exception e){r.message="Не удалось перечитать значение. "+e.Message;}
                results.Add(r);
            }
            try{Save(next);}
            catch(Exception e){throw new IOException("Настройки могли измениться. Первичные копии сохранены до записи. Обнови данные и проверь незавершённые операции. "+e.Message);}
            return results.ToArray();
        }
    }
}
