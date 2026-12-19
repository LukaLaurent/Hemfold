using System;
using System.Diagnostics;
using System.Text;
using System.Windows.Automation;

namespace Hemfold
{
    internal sealed class Target
    {
        public IntPtr Hwnd;
        public string Name;
        public bool NoTop;
        private int insetL, insetT, insetR, insetB;
        private int measuredW = -1, measuredH = -1, tries, nextTry;

        private static readonly string[] Shell = { "Progman", "WorkerW", "Shell_TrayWnd", "Shell_SecondaryTrayWnd", "Windows.UI.Core.CoreWindow", "XamlExplorerHostIslandWindow", "NotifyIconOverflowWindow" };

        public static Target Pick(bool noTop)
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
            t.NoTop = noTop;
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
            if (NoTop)
            {
                if ((r.Width != measuredW || r.Height != measuredH) && (nextTry == 0 || unchecked(Environment.TickCount - nextTry) >= 0)) Measure(r);
                r.Left += insetL; r.Top += insetT; r.Right -= insetR; r.Bottom -= insetB;
            }
            return r.Width > 20 && r.Height > 20;
        }

        private void Measure(RECT win)
        {
            measuredW = win.Width;
            measuredH = win.Height;
            insetL = insetT = insetR = insetB = 0;
            RECT c;
            string how;
            if (!Content(win, out c, out how))
            {
                if (++tries < 10) { measuredW = -1; nextTry = unchecked(Environment.TickCount + 400); if (nextTry == 0) nextTry = 1; return; }
                Log.Info("No content area found for " + Name + ", using the whole window");
                return;
            }
            tries = 0;
            nextTry = 0;
            insetL = Math.Max(0, c.Left - win.Left);
            insetT = Math.Max(0, c.Top - win.Top);
            insetR = Math.Max(0, win.Right - c.Right);
            insetB = Math.Max(0, win.Bottom - c.Bottom);
            Log.Info("Content area of " + Name + " from " + how + ": top " + insetT + ", left " + insetL + ", right " + insetR + ", bottom " + insetB);
        }

        private bool Content(RECT win, out RECT c, out string how)
        {
            long area = (long)win.Width * win.Height;
            how = "page";
            if (Page(Hwnd, out c) && (long)c.Width * c.Height * 10 >= area * 3) return true;
            how = "client area";
            RECT cr;
            if (Native.GetClientRect(Hwnd, out cr))
            {
                POINT o = new POINT();
                Native.ClientToScreen(Hwnd, ref o);
                c = new RECT();
                c.Left = o.X; c.Top = o.Y; c.Right = o.X + cr.Width; c.Bottom = o.Y + cr.Height;
                if (c.Top - win.Top > 4 && (long)c.Width * c.Height * 10 >= area * 3) return true;
            }
            how = "document";
            if (Document(Hwnd, out c) && (long)c.Width * c.Height * 10 >= area * 3) return true;
            c = new RECT();
            return false;
        }

        private static bool Page(IntPtr h, out RECT best)
        {
            RECT found = new RECT();
            long most = 0;
            WindowEnumProc proc = delegate(IntPtr child, IntPtr data)
            {
                if (!Native.IsWindowVisible(child) || ClassOf(child) != "Chrome_RenderWidgetHostHWND") return true;
                RECT r;
                if (Native.GetWindowRect(child, out r) && (long)r.Width * r.Height > most)
                {
                    most = (long)r.Width * r.Height;
                    found = r;
                }
                return true;
            };
            Native.EnumChildWindows(h, proc, IntPtr.Zero);
            GC.KeepAlive(proc);
            best = found;
            return most > 0;
        }

        private static bool Document(IntPtr h, out RECT r)
        {
            r = new RECT();
            try
            {
                AutomationElement root = AutomationElement.FromHandle(h);
                AutomationElement doc = root.FindFirst(TreeScope.Descendants, new PropertyCondition(AutomationElement.ControlTypeProperty, ControlType.Document));
                if (doc == null) return false;
                System.Windows.Rect b = doc.Current.BoundingRectangle;
                if (b.IsEmpty || b.Width < 50 || b.Height < 50) return false;
                r.Left = (int)Math.Round(b.Left); r.Top = (int)Math.Round(b.Top);
                r.Right = (int)Math.Round(b.Right); r.Bottom = (int)Math.Round(b.Bottom);
                return true;
            }
            catch (Exception ex)
            {
                Log.Warn("Content search: " + ex.Message);
                return false;
            }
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
