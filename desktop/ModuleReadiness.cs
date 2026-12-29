using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Threading.Tasks;

// On demand only. The tray poll must never connect to Task Scheduler.
internal static class ModuleReadiness
{
    internal enum Status { Available, Missing, Disabled, Denied, Unknown }
    private static readonly object gate=new object();
    private static Task<Finding> running;

    internal static Finding Check(ModeState state)
    {
        if(state.unconfirmedReturn||state.phase=="recovery"||state.phase=="error")
            return Diagnostics.Result("warn",state.phase=="error"?"Проверь модуль":"Проверь прошлый сеанс",state.detail);
        if(state.options==null&&state.phase!="missing")return Unavailable();
        Task<Finding> job;
        lock(gate)
        {
            // A stalled local service must neither block a scan nor accumulate retries.
            if(running!=null&&!running.IsCompleted)return Unavailable();
            running=job=Task.Run(()=>ReadWindows(state));
        }
        return job.Wait(2500)?job.Result:Unavailable();
    }

    private static Finding Unavailable()
    {
        return Diagnostics.Result("unknown","Нет ответа","Не удалось проверить игровой модуль. Повтори проверку позже.");
    }

    private static Finding ReadWindows(ModeState state)
    {
        object service=null,folder=null;
        try
        {
            Status problem=Status.Unknown;
            try
            {
                var type=Type.GetTypeFromProgID("Schedule.Service");
                if(type!=null)
                {
                    service=Activator.CreateInstance(type);
                    ((dynamic)service).Connect();
                    folder=((dynamic)service).GetFolder(@"\");
                }
            }
            catch(Exception e){if(Failure(e)==Status.Denied)problem=Status.Denied;}
            return Inspect(state,key=>folder==null?problem:ReadTask(folder,key),Power33.SchemeAvailable);
        }
        catch(Exception){return Unavailable();}
        finally
        {
            if(folder!=null)Marshal.ReleaseComObject(folder);
            if(service!=null)Marshal.ReleaseComObject(service);
        }
    }
    internal static Status TaskState(int code)
    {
        // Disabled, queued, ready, running. An unreadable state is not success.
        if(code==1)return Status.Disabled;
        return code>=2&&code<=4?Status.Available:Status.Unknown;
    }
    private static Status ReadTask(object folder,string key)
    {
        object task=null;
        try
        {
            task=((dynamic)folder).GetTask("PLAYSIN333_BOOST_"+key);
            return task==null?Status.Missing:TaskState((int)((dynamic)task).State);
        }
        finally{if(task!=null)Marshal.ReleaseComObject(task);}
    }
    private static Status Failure(Exception error)
    {
        var native=error as Win32Exception;
        int code=native!=null?native.NativeErrorCode:error.HResult;
        if(error is UnauthorizedAccessException||code==5||code==unchecked((int)0x80070005))return Status.Denied;
        if(code==2||code==3||code==unchecked((int)0x80070002)||code==unchecked((int)0x80070003))return Status.Missing;
        return Status.Unknown;
    }
    internal static Finding Inspect(ModeState state,Func<string,Status> readTask,Func<string,bool> readScheme)
    {
        var notes=new List<string>();
        var leftovers=new List<string>();
        bool missing=state.options==null;
        bool warning=false;
        Action<string,Func<Status>> verify=(label,read)=>{
            Status result;
            try{result=read();}catch(Exception e){result=Failure(e);}
            if(missing)
            {
                if(result==Status.Missing)return;
                if(result==Status.Available||result==Status.Disabled)
                {
                    leftovers.Add(label+(result==Status.Disabled?" (отключено)":""));
                    return;
                }
            }
            if(result==Status.Available)return;
            if(result==Status.Missing||result==Status.Disabled)warning=true;
            notes.Add(label+" — "+(result==Status.Missing?"отсутствует":result==Status.Disabled?"отключено":
                result==Status.Denied?"нет доступа":"нет данных"));
        };
        verify("Ручной запуск",()=>readTask("game"));
        if(missing||state.supportsAuto)
        {
            verify("Автозапуск",()=>readTask("auto"));
            verify("Восстановление",()=>readTask("gamereset"));
        }
        if(missing)
        {
            if(leftovers.Count>0)
                return Diagnostics.Result("warn","Остались задания Boost",
                    "Активная установка модуля не найдена. В Планировщике остались задания Boost ("+
                    String.Join(", ",leftovers)+"). Проверь комплект в разделе «Игровой режим». Задания не запускались.");
            if(notes.Count==0)
                return Diagnostics.Result("info","Не установлен","Модуль нужен для временных действий во время игры. Остальные настройки доступны отдельно.");
            return Diagnostics.Result("unknown","Модуль не найден","Проверить задания Boost удалось не полностью. "+String.Join(". ",notes)+".");
        }
        if(state.options.power)
            verify("Схема питания",()=>readScheme(state.options.PowerScheme)?Status.Available:Status.Missing);
        if(notes.Count>0)
            return Diagnostics.Result(warning?"warn":"unknown",warning?"Проверь модуль":"Проверка неполная",
                String.Join(". ",notes)+(warning?". Открой «Игровой режим» и проверь установку модуля.":". Повтори проверку позже."));
        if(!state.supportsAuto)
            return Diagnostics.Result("info","Только ручной запуск","Для автопрофилей обнови служебные скрипты модуля.");
        return Diagnostics.Result("ok","Компоненты найдены",state.options.power?
            "Три задания включены, игровая схема читается. Запуск не проверялся.":
            "Три задания включены. Смена питания не настроена. Запуск не проверялся.");
    }
}
