using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using Microsoft.Win32;

namespace MouseFence
{
    internal sealed class MonitorInfo
    {
        public IntPtr Handle;
        public RECT Bounds;
        public RECT Work;
        public string Device;
        public int Number;
        public int Dpi = 96;
    }

    internal static class Monitors
    {
        public static List<MonitorInfo> All()
        {
            List<MonitorInfo> list = new List<MonitorInfo>();
            MonitorEnumProc proc = delegate(IntPtr h, IntPtr hdc, IntPtr r, IntPtr d)
            {
                MonitorInfo m = Describe(h);
                if (m != null) list.Add(m);
                return true;
            };
            Native.EnumDisplayMonitors(IntPtr.Zero, IntPtr.Zero, proc, IntPtr.Zero);
            GC.KeepAlive(proc);
            list.Sort(delegate(MonitorInfo a, MonitorInfo b)
            {
                return a.Bounds.Left != b.Bounds.Left ? a.Bounds.Left.CompareTo(b.Bounds.Left) : a.Bounds.Top.CompareTo(b.Bounds.Top);
            });
            for (int i = 0; i < list.Count; i++) list[i].Number = i + 1;
            return list;
        }

        private static MonitorInfo Describe(IntPtr h)
        {
            MONITORINFOEX info = new MONITORINFOEX();
            info.Size = Marshal.SizeOf(typeof(MONITORINFOEX));
            if (!Native.GetMonitorInfo(h, ref info)) return null;
            MonitorInfo m = new MonitorInfo();
            m.Handle = h;
            m.Bounds = info.Monitor;
            m.Work = info.Work;
            m.Device = info.Device;
            try
            {
                uint dx, dy;
                if (Native.GetDpiForMonitor(h, 0, out dx, out dy) == 0 && dx > 0) m.Dpi = (int)dx;
            }
            catch { }
            return m;
        }

        public static MonitorInfo AtCursor()
        {
            POINT p;
            if (!Native.GetCursorPos(out p)) return Primary();
            IntPtr h = Native.MonitorFromPoint(p, 2);
            foreach (MonitorInfo m in All()) if (m.Handle == h) return m;
            return Primary();
        }

        public static MonitorInfo ByDevice(string device)
        {
            foreach (MonitorInfo m in All()) if (string.Equals(m.Device, device, StringComparison.OrdinalIgnoreCase)) return m;
            return null;
        }

        private static MonitorInfo Primary()
        {
            POINT zero = new POINT();
            IntPtr h = Native.MonitorFromPoint(zero, 1);
            foreach (MonitorInfo m in All()) if (m.Handle == h) return m;
            return null;
        }
    }

    internal sealed class Fence : IDisposable
    {
        private readonly Timer guard = new Timer();
        private RECT area;

        public bool Locked { get; private set; }
        public string Device { get; private set; }
        public int ScreenNumber { get; private set; }
        public event EventHandler Changed;

        public Fence()
        {
            guard.Interval = 150;
            guard.Tick += delegate { Guard(); };
            SystemEvents.DisplaySettingsChanged += OnDisplayChanged;
        }

        public void Toggle()
        {
            if (Locked) Release(); else LockHere();
        }

        public bool LockHere()
        {
            MonitorInfo m = Monitors.AtCursor();
            if (m == null)
            {
                Log.Warn("No screen found under the mouse");
                return false;
            }
            Hold(m);
            Log.Info("Locked to screen " + m.Number + " " + m.Device + " " + m.Bounds);
            Raise();
            return true;
        }

        public void Release()
        {
            if (!Locked) return;
            Locked = false;
            guard.Stop();
            Native.ReleaseClip(IntPtr.Zero);
            Log.Info("Released");
            Raise();
        }

        internal void Pretend(MonitorInfo m)
        {
            area = m.Bounds;
            Device = m.Device;
            ScreenNumber = m.Number;
            Locked = true;
        }

        private void Hold(MonitorInfo m)
        {
            area = m.Bounds;
            Device = m.Device;
            ScreenNumber = m.Number;
            Locked = true;
            Native.ClipCursor(ref area);
            guard.Start();
        }

        private void Guard()
        {
            if (!Locked) return;
            RECT current;
            if (!Native.GetClipCursor(out current)) return;
            if (!area.Contains(current)) Native.ClipCursor(ref area);
        }

        private void OnDisplayChanged(object sender, EventArgs e)
        {
            if (!Locked) return;
            MonitorInfo m = Monitors.ByDevice(Device);
            if (m == null)
            {
                Log.Warn("The locked screen is gone, releasing");
                Release();
                return;
            }
            Hold(m);
            Log.Info("Display changed, kept screen " + m.Number + " " + m.Bounds);
            Raise();
        }

        private void Raise()
        {
            EventHandler h = Changed;
            if (h != null) h(this, EventArgs.Empty);
        }

        public void Dispose()
        {
            SystemEvents.DisplaySettingsChanged -= OnDisplayChanged;
            guard.Dispose();
            if (Locked) Native.ReleaseClip(IntPtr.Zero);
            Locked = false;
        }
    }
}
