using System;
using System.Diagnostics;
using System.Text;

namespace Hemfold
{
    internal sealed class Target
    {
        public IntPtr Hwnd;
        public string Name;

        private static readonly string[] Shell = { "Progman", "WorkerW", "Shell_TrayWnd", "Shell_SecondaryTrayWnd", "Windows.UI.Core.CoreWindow", "XamlExplorerHostIslandWindow", "NotifyIconOverflowWindow" };

        public static Target Pick()
        {
            IntPtr h = Root(Native.GetForegroundWindow());
            if (!Usable(h))
            {
                POINT p;
                if (Native.GetCursorPos(out p)) h = Root(Native.WindowFromPoint(p));
            }
            if (!Usable(h)) h = TopWindow();
            if (!Usable(h)) return null;
            Target t = new Target();
            t.Hwnd = h;
            t.Name = NameOf(h);
            RECT r;
            if (!t.Area(out r)) return null;
            return t;
        }

        private static IntPtr TopWindow()
        {
            IntPtr found = IntPtr.Zero;
            WindowEnumProc proc = delegate(IntPtr h, IntPtr data)
            {
                if (Native.GetWindow(h, 4) != IntPtr.Zero) return true;
                int ex = Native.GetWindowLong(h, -20);
                if ((ex & 0x80) != 0 || (ex & 0x8) != 0) return true;
                int cloaked;
                if (Native.DwmGetWindowAttribute(h, 14, out cloaked, 4) == 0 && cloaked != 0) return true;
                if (!Usable(h)) return true;
                found = h;
                return false;
            };
            Native.EnumWindows(proc, IntPtr.Zero);
            GC.KeepAlive(proc);
            return found;
        }

        private static IntPtr Root(IntPtr h)
        {
            if (h == IntPtr.Zero) return h;
            IntPtr r = Native.GetAncestor(h, 2);
            return r == IntPtr.Zero ? h : r;
        }

        private static bool Usable(IntPtr h)
        {
            if (h == IntPtr.Zero || !Native.IsWindow(h) || !Native.IsWindowVisible(h) || Native.IsIconic(h)) return false;
            uint pid;
            Native.GetWindowThreadProcessId(h, out pid);
            if (pid == (uint)Process.GetCurrentProcess().Id) return false;
            string cls = ClassOf(h);
            foreach (string s in Shell) if (cls == s) return false;
            RECT r;
            return Frame(h, out r) && r.Width >= 120 && r.Height >= 80;
        }

        public bool Alive { get { return Native.IsWindow(Hwnd) && Native.IsWindowVisible(Hwnd) && !Native.IsIconic(Hwnd); } }

        public bool Area(out RECT r)
        {
            if (!Alive || !Frame(Hwnd, out r)) { r = new RECT(); return false; }
            return r.Width > 20 && r.Height > 20;
        }

        private static bool Frame(IntPtr h, out RECT r)
        {
            if (Native.DwmGetWindowAttribute(h, 9, out r, 16) == 0 && r.Width > 0) return true;
            return Native.GetWindowRect(h, out r);
        }

        private static string ClassOf(IntPtr h)
        {
            StringBuilder sb = new StringBuilder(256);
            Native.GetClassName(h, sb, sb.Capacity);
            return sb.ToString();
        }

        private static string NameOf(IntPtr h)
        {
            try
            {
                uint pid;
                Native.GetWindowThreadProcessId(h, out pid);
                using (Process p = Process.GetProcessById((int)pid))
                {
                    try
                    {
                        string d = p.MainModule.FileVersionInfo.FileDescription;
                        if (!string.IsNullOrEmpty(d) && d.EndsWith(".exe", StringComparison.OrdinalIgnoreCase)) d = d.Substring(0, d.Length - 4);
                        if (!string.IsNullOrEmpty(d) && d.Length <= 32) return d.Trim();
                    }
                    catch { }
                    StringBuilder sb = new StringBuilder(256);
                    Native.GetWindowText(h, sb, sb.Capacity);
                    string title = sb.ToString().Trim();
                    if (title.Length > 0 && title.Length <= 32) return title;
                    string n = p.ProcessName;
                    return n.Length > 0 ? char.ToUpperInvariant(n[0]) + n.Substring(1) : n;
                }
            }
            catch { return "?"; }
        }
    }
}
