using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

// Only literals, bounded version numbers and counts may leave this formatter.
// Never interpolate a command, exception, name, path, diagnostic value or log.
internal static class SupportReport
{
    private static readonly string[] checks={
        "Оперативная память","Процессор","Системный диск","Частота монитора","Питание","Обновления Windows",
        "Общий откат BAT","Возврат настроек Windows","Игровой модуль Boost","RTSS","Библиотека игр","Совпадение имён EXE"
    };
    private static string Number(string version)
    {
        return version!=null&&Regex.IsMatch(version,@"\A[0-9]{1,3}\.[0-9]{1,3}(?:\.[0-9]{1,6})?\z")?version:"неизвестна";
    }
    private static string Problem(string action)
    {
        switch(action)
        {
            case "apply": case "profile":case "restore":return "профиль игры";
            case "skipNext":case "saveModeSettings":case "modeSettings":return "параметры игрового режима";
            case "modeOn":case "modeOff":case "recover":case "repairMode":case "syncModule":return "игровой модуль";
            case "checkUpdate":case "chooseUpdate":case "installUpdate":return "обновление Boost";
            case "diagnostics":return "диагностика";
            case "tuneChange":case "tuneList":return "параметры Windows";
            case "findGames":case "addFound":case "pickFolder":case "library":return "библиотека игр";
            case "history":return "история";
            default:return null;
        }
    }
    private static string Phase(ModeState state)
    {
        if(state==null)return "нет данных";
        if(state.unconfirmedReturn)return "возврат не подтверждён";
        switch(state.phase)
        {
            case "missing":return "не установлен";
            case "off":return "выключен";
            case "on":return state.partial?"включён частично":"включён";
            case "recovery":return "нужен возврат";
            case "error":return "ошибка";
            case "starting":case "transition":case "stopping":case "repairing":case "recovering":return "переключается";
            case "updating-module":case "updating-app":return "обновляется";
            default:return "нет данных";
        }
    }
    internal static string Create(string version,string pack,ModeState mode,IList<Finding> scan,string failure)
    {
        var sb=new StringBuilder("Playsin Boost ").AppendLine(Number(version));
        sb.Append("Windows ").Append(Environment.OSVersion.Version.ToString(3)).AppendLine(Environment.Is64BitOperatingSystem?" x64":" x86");
        sb.Append("Комплект BAT — ").AppendLine(pack=="ready"?"совпадает":pack=="missing"?"отсутствует":pack=="mismatch"?"другая версия":"нет данных");
        sb.Append("Игровой модуль — ").Append(Phase(mode));
        if(mode!=null&&mode.options!=null)sb.Append(" · версия ").Append(Number(mode.options.version));
        sb.AppendLine();
        var area=Problem(failure);
        if(area!=null)sb.Append("Последняя ошибка в этом окне — ").AppendLine(area);
        if(scan==null)return sb.Append("Диагностика в этом окне ещё не завершалась.").ToString();
        int passed=0,info=0,missing=0;
        var issues=new List<string>();
        foreach(string name in checks)
        {
            var f=scan.FirstOrDefault(x=>x!=null&&x.title==name);
            if(f==null)continue;
            if(f.level=="ok")passed++;
            else if(f.level=="info")info++;
            else if(f.level=="warn")issues.Add(name+" — требуется проверка");
            else {missing++;issues.Add(name+" — нет данных");}
        }
        sb.Append("Последняя проверка ПК · в норме ").Append(passed).Append(", справочно ").Append(info)
          .Append(", замечаний ").Append(issues.Count-missing).Append(", без данных ").Append(missing);
        foreach(var issue in issues)sb.AppendLine().Append(issue);
        return sb.ToString();
    }
}
