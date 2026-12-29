using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using Microsoft.Win32;

// Only the AC indices of these three settings are writable. Never create a power
// scheme based on a GUID supplied by the UI, or switch to an old scheme on undo.
internal static class Power33
{
    private static readonly Guid Group = new Guid("54533251-82be-4824-96c1-47b60b740d00");
    internal static readonly Guid Boost = new Guid("be337238-0d82-4146-a960-4f3749d470c7");
    internal static readonly Guid Minimum = new Guid("893dee8e-2bef-41e0-89c6-b55d0929964c");
    internal static readonly Guid Maximum = new Guid("bc5038f7-23e0-4960-96da-33abaf5935ec");
    internal static readonly Guid Epp = new Guid("36687f9e-e3a5-4dbf-b1dc-15eb381c6863");
    private static readonly string[] Ids = { "boost", "minCpu", "epp" };

    internal interface IPower
    {
        Guid Active();
        string SchemeName(Guid scheme);
        int[] Modes();
        bool IsPercent(Guid setting, int value);
        int Read(Guid scheme, Guid setting);
        void Write(Guid scheme, Guid setting, int value);
        void Refresh(Guid scheme);
    }

    internal static bool IsX3d(string name)
    {
        return Regex.IsMatch(name ?? "", @"\bRyzen\b.*\b[0-9]{4}H?X3D2?\b", RegexOptions.CultureInvariant | RegexOptions.IgnoreCase);
    }
    internal static bool IsX3d() { return IsX3d(CpuName()); }
    private static string CpuName()
    {
        string name = "";
        try
        {
            name = Convert.ToString(Registry.GetValue(@"HKEY_LOCAL_MACHINE\HARDWARE\DESCRIPTION\System\CentralProcessor\0", "ProcessorNameString", "")).Trim();
        }
        catch(UnauthorizedAccessException) {}
        catch(System.Security.SecurityException) {}
        catch(IOException) {}
        return name;
    }
    internal static object CpuInfo()
    {
        string name = CpuName();
        bool x3d = IsX3d(name);
        int[] modes;
        try { modes = new Native().Modes(); }
        catch(EntryPointNotFoundException) { modes = new int[0]; }
        catch(DllNotFoundException) { modes = new int[0]; }
        var detail = name.Length == 0 ? "Модель процессора определить не удалось." :
            x3d ? "Ryzen X3D. В схемах Boost 3.3 парковкой ядер управляют Windows и драйвер AMD. Ранее применённые схемы не меняются автоматически." :
            "Настройки процессора относятся к питанию от сети. Результат зависит от процессора и прошивки.";
        return new {name, x3d, modes, detail};
    }

    private static Guid Setting(string id)
    {
        if(id == "boost") return Boost;
        if(id == "minCpu") return Minimum;
        if(id == "epp") return Epp;
        throw new InvalidDataException("Неизвестная настройка процессора.");
    }
    private static Guid Scheme(string scope)
    {
        Guid id;
        if(!Guid.TryParseExact(scope, "D", out id) || id == Guid.Empty)
            throw new InvalidDataException("Не определена схема питания.");
        return id;
    }
    internal static string SchemeLabel(string scope)
    {
        var scheme = Scheme(scope);
        try { return SchemeLabel(new Native(), scheme); }
        catch(Exception) { return scheme.ToString("D"); }
    }
    internal static bool SchemeAvailable(string scope)
    {
        Guid scheme;
        if(!Guid.TryParseExact(scope,"D",out scheme)||scheme==Guid.Empty)return false;
        // Unlike a label, a diagnostic must not turn a failed read into a GUID.
        return !String.IsNullOrEmpty(new Native().SchemeName(scheme));
    }
    private static string SchemeLabel(IPower api, Guid scheme)
    {
        string id = scheme.ToString("D");
        string name = api.SchemeName(scheme);
        return name == id ? id : name + " [" + id.Substring(0,8) + "]";
    }
    private static void Validate(IPower api, Guid setting, int value)
    {
        bool valid = setting == Boost ? value >= 0 && value <= 6 && api.Modes().Contains(value)
                                      : value >= 0 && value <= 100 && api.IsPercent(setting, value);
        if(!valid) throw new InvalidDataException("Windows не поддерживает выбранное значение.");
    }

    internal static IEnumerable<TuneItem> Items()
    {
        var api = new Native();
        string scope;
        try { scope = api.Active().ToString("D"); }
        catch(Exception e) { return Ids.Select(id => new TuneItem(id, "", null, e.Message)).ToArray(); }
        return Ids.Select(id => Read(api, id, scope)).ToArray();
    }
    internal static TuneItem Read(string id, string scope)
    {
        return Read(new Native(), id, scope);
    }
    internal static TuneItem Read(IPower api, string id, string scope)
    {
        string detail = "";
        try
        {
            var setting = Setting(id);
            var scheme = Scheme(scope);
            detail = SchemeLabel(api,scheme) + " · от сети";
            int value = api.Read(scheme, setting);
            // A setting we cannot restore is not available for edits.
            Validate(api, setting, value);
            return new TuneItem(id, scope, value, "", detail);
        }
        catch(Exception e) { return new TuneItem(id, scope, null, e.Message, detail); }
    }

    internal static void Set(string id, string scope, int expected, int target, bool restore = false)
    {
        Set(new Native(), id, scope, expected, target, restore);
    }
    internal static void Set(IPower api, string id, string scope, int expected, int target, bool restore)
    {
        var setting = Setting(id);
        var scheme = Scheme(scope);
        api.SchemeName(scheme);
        Validate(api, setting, target);
        Validate(api, setting, expected);
        if(setting == Minimum && target > api.Read(scheme, Maximum))
            throw new InvalidDataException("Минимум выше максимума CPU для этой схемы.");
        if(!restore && scheme != api.Active())
            throw new InvalidOperationException("Активная схема сменилась. Обнови список настроек.");
        if(api.Read(scheme, setting) != expected)
            throw new InvalidOperationException("Значение уже изменилось. Обнови список настроек.");
        if(expected != target)
        {
            api.Write(scheme, setting, target);
            if(api.Read(scheme, setting) != target)
                throw new IOException("Windows не подтвердила запись в схему питания.");
        }
        else if(!restore) return;
        // A pending restore may already have persisted the original index.
        // Retry activation in that case without rewriting the index.
        // PowerWriteACValueIndex persists the index. Reapply the plan only if
        // Windows is still using that exact plan. Inactive plans take effect later.
        if(api.Active() == scheme)
        {
            api.Refresh(scheme);
            if(api.Read(scheme, setting) != target)
                throw new IOException("После применения схемы значение не совпало. Проверь политику питания.");
        }
    }

    private sealed class Native : IPower
    {
        private const string Lib = "powrprof.dll";
        [DllImport(Lib)] private static extern uint PowerGetActiveScheme(IntPtr key, out IntPtr guid);
        [DllImport("kernel32.dll")] private static extern IntPtr LocalFree(IntPtr mem);
        [DllImport(Lib)] private static extern uint PowerSetActiveScheme(IntPtr key, ref Guid scheme);
        [DllImport(Lib)] private static extern uint PowerReadACValueIndex(IntPtr key, ref Guid scheme, ref Guid group, ref Guid id, out uint value);
        [DllImport(Lib)] private static extern uint PowerWriteACValueIndex(IntPtr key, ref Guid scheme, ref Guid group, ref Guid id, uint value);
        [DllImport(Lib)] private static extern uint PowerReadFriendlyName(IntPtr key, ref Guid scheme, IntPtr group, IntPtr setting, [Out] byte[] buffer, ref uint size);
        [DllImport(Lib)] private static extern uint PowerReadPossibleValue(IntPtr key, ref Guid group, ref Guid id, out uint type, uint index, out uint value, ref uint size);
        [DllImport(Lib)] private static extern uint PowerReadValueMin(IntPtr key, ref Guid group, ref Guid id, out uint value);
        [DllImport(Lib)] private static extern uint PowerReadValueMax(IntPtr key, ref Guid group, ref Guid id, out uint value);
        [DllImport(Lib)] private static extern uint PowerReadValueIncrement(IntPtr key, ref Guid group, ref Guid id, out uint value);

        private static void Check(uint code)
        {
            if(code != 0) throw new Win32Exception((int)code);
        }
        public Guid Active()
        {
            IntPtr mem;
            Check(PowerGetActiveScheme(IntPtr.Zero, out mem));
            if(mem == IntPtr.Zero) throw new IOException("Нет данных об активной схеме.");
            try { return (Guid)Marshal.PtrToStructure(mem, typeof(Guid)); }
            finally { LocalFree(mem); }
        }
        public string SchemeName(Guid scheme)
        {
            uint size = 0;
            uint err = PowerReadFriendlyName(IntPtr.Zero, ref scheme, IntPtr.Zero, IntPtr.Zero, null, ref size);
            if(err != 0 && err != 234) Check(err);
            if(size == 0 || size > 65536 || size % 2 != 0) throw new IOException("Схема питания не найдена.");
            var text = new byte[size];
            Check(PowerReadFriendlyName(IntPtr.Zero, ref scheme, IntPtr.Zero, IntPtr.Zero, text, ref size));
            string name = Encoding.Unicode.GetString(text, 0, checked((int)size)).TrimEnd('\0').Trim();
            return name.Length == 0 ? scheme.ToString("D") : name;
        }
        public int[] Modes()
        {
            var result = new List<int>();
            var group = Group;
            var id = Boost;
            for(uint index = 0; index <= 6; index++)
            {
                uint type, value, size = sizeof(uint);
                uint code = PowerReadPossibleValue(IntPtr.Zero, ref group, ref id, out type, index, out value, ref size);
                if(code == 0 && size == sizeof(uint) && type == 4 && value == index) result.Add((int)index);
            }
            return result.ToArray();
        }
        public bool IsPercent(Guid id, int value)
        {
            var group = Group;
            uint min, max, step;
            Check(PowerReadValueMin(IntPtr.Zero, ref group, ref id, out min));
            Check(PowerReadValueMax(IntPtr.Zero, ref group, ref id, out max));
            Check(PowerReadValueIncrement(IntPtr.Zero, ref group, ref id, out step));
            return value >= min && value <= max && step > 0 && (value - min) % step == 0;
        }
        public int Read(Guid scheme, Guid id)
        {
            var group = Group;
            uint value;
            Check(PowerReadACValueIndex(IntPtr.Zero, ref scheme, ref group, ref id, out value));
            return checked((int)value);
        }
        public void Write(Guid scheme, Guid id, int value)
        {
            var group = Group;
            Check(PowerWriteACValueIndex(IntPtr.Zero, ref scheme, ref group, ref id, checked((uint)value)));
        }
        public void Refresh(Guid scheme)
        {
            Check(PowerSetActiveScheme(IntPtr.Zero, ref scheme));
        }
    }
}
