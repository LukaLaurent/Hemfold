using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Reflection;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("MouseFence")]
[assembly: AssemblyVersion("1.0.0.0")]

namespace MouseFence
{
    public static class Program
    {
        private const string Id = "Local\\MouseFence-3b7d9a41";
        internal static string Script;
        internal static string Root;

        public static string Version
        {
            get { Version v = typeof(Program).Assembly.GetName().Version; return v.Major + "." + v.Minor + "." + v.Build; }
        }

        internal static string DataDir { get { return Path.Combine(Root, "data"); } }
        internal static string LogsDir { get { return Path.Combine(Root, "logs"); } }

        internal static string LaunchCommand
        {
            get
            {
                string sys = Environment.SystemDirectory;
                return "\"" + Path.Combine(sys, "conhost.exe") + "\" --headless \"" + Path.Combine(sys, @"WindowsPowerShell\v1.0\powershell.exe") +
                       "\" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + Script + "\"";
            }
        }

        public static int RunFromScript(string scriptPath, string[] args)
        {
            Script = scriptPath;
            string home = Environment.GetEnvironmentVariable("MOUSEFENCE_HOME");
            Root = string.IsNullOrEmpty(home) ? Path.GetDirectoryName(Path.GetDirectoryName(scriptPath)) : home;
            try { Native.SetProcessDpiAwarenessContext(new IntPtr(-4)); } catch { }

            List<string> a = new List<string>(args ?? new string[0]);
            if (a.Contains("--exit")) { Signal(Id + "-exit"); return 0; }
            int render = a.IndexOf("--render-ui");
            if (render >= 0 && render + 1 < a.Count) { DevRender.Run(a[render + 1]); return 0; }
            bool autostart = a.Contains("--autostart");

            bool created;
            using (Mutex mutex = new Mutex(true, Id, out created))
            {
                if (!created)
                {
                    if (!autostart) Signal(Id + "-show");
                    return 0;
                }
                try { Application.EnableVisualStyles(); } catch { }
                try { Application.SetCompatibleTextRenderingDefault(false); } catch { }
                Application.SetUnhandledExceptionMode(UnhandledExceptionMode.CatchException);
                Application.ThreadException += delegate(object s, ThreadExceptionEventArgs e) { Log.Error("Unhandled: " + e.Exception); };
                AppDomain.CurrentDomain.UnhandledException += delegate(object s, UnhandledExceptionEventArgs e)
                {
                    Log.Error("Fatal: " + e.ExceptionObject);
                    Native.ReleaseClip(IntPtr.Zero);
                };

                using (EventWaitHandle show = new EventWaitHandle(false, EventResetMode.AutoReset, Id + "-show"))
                using (EventWaitHandle exit = new EventWaitHandle(false, EventResetMode.AutoReset, Id + "-exit"))
                {
                    TrayApp app = new TrayApp(!autostart, false);
                    Thread watcher = new Thread(delegate()
                    {
                        try
                        {
                            WaitHandle[] handles = { show, exit };
                            while (true)
                            {
                                int i = WaitHandle.WaitAny(handles);
                                if (i == 0) app.Post(app.OpenWindow);
                                else { app.Post(app.ExitApp); return; }
                            }
                        }
                        catch { }
                    });
                    watcher.IsBackground = true;
                    watcher.Start();
                    try { Application.Run(app); }
                    finally { app.Shutdown(); }
                }
            }
            return 0;
        }

        private static void Signal(string name)
        {
            try { Native.AllowSetForegroundWindow(-1); } catch { }
            try
            {
                using (EventWaitHandle ev = EventWaitHandle.OpenExisting(name)) ev.Set();
            }
            catch { }
        }
    }

    internal static class Startup
    {
        private const string RunKey = @"Software\Microsoft\Windows\CurrentVersion\Run";
        private const string Name = "MouseFence";

        public static void Set(bool on)
        {
            try
            {
                using (RegistryKey k = Registry.CurrentUser.CreateSubKey(RunKey))
                {
                    if (on) k.SetValue(Name, Program.LaunchCommand + " --autostart");
                    else if (k.GetValue(Name) != null) k.DeleteValue(Name, false);
                }
                Log.Info(on ? "Start with Windows on" : "Start with Windows off");
            }
            catch (Exception ex) { Log.Error("Could not update start with Windows: " + ex.Message); }
        }

        public static bool IsSet()
        {
            try
            {
                using (RegistryKey k = Registry.CurrentUser.OpenSubKey(RunKey))
                {
                    string v = k == null ? null : k.GetValue(Name) as string;
                    return v != null && v.IndexOf(Program.Script, StringComparison.OrdinalIgnoreCase) >= 0;
                }
            }
            catch { return false; }
        }
    }

    internal static class DevRender
    {
        public static void Run(string dir)
        {
            Directory.CreateDirectory(dir);
            try { Application.EnableVisualStyles(); } catch { }
            TrayApp app = new TrayApp(false, true);
            string[] themes = { "light", "dark" };
            string[] langs = { "en", "fr" };
            string[] tabs = { "home", "settings", "about" };
            foreach (string theme in themes)
            {
                Theme.Apply(theme);
                foreach (string lang in langs)
                {
                    L.Lang = lang;
                    for (int t = 0; t < tabs.Length; t++) Shot(app, t, Path.Combine(dir, theme + "-" + lang + "-" + tabs[t] + ".png"));
                }
                L.Lang = "en";
                app.Fence.Pretend(Monitors.AtCursor());
                Shot(app, 0, Path.Combine(dir, theme + "-en-home-locked.png"));
                L.Lang = "fr";
                Shot(app, 0, Path.Combine(dir, theme + "-fr-home-locked.png"));
                app.Fence.Dispose();
                using (Bitmap b = Osd.Render(L.F("osdLocked", 2), Mark.Locked, 1.5f)) b.Save(Path.Combine(dir, theme + "-osd-locked.png"), ImageFormat.Png);
                L.Lang = "en";
                using (Bitmap b = Osd.Render(L.T("osdFree"), Mark.Free, 1.5f)) b.Save(Path.Combine(dir, theme + "-osd-free.png"), ImageFormat.Png);
            }
            int[] sizes = { 16, 20, 24, 32, 48, 64, 128 };
            Mark[] marks = { Mark.Free, Mark.Locked, Mark.Off };
            using (Bitmap sheet = new Bitmap(360, 3 * 140))
            using (Graphics g = Graphics.FromImage(sheet))
            {
                g.Clear(Color.FromArgb(200, 200, 200));
                for (int m = 0; m < marks.Length; m++)
                {
                    int x = 4;
                    foreach (int s in sizes)
                    {
                        using (Bitmap b = Icons.App(s, marks[m])) g.DrawImage(b, x, m * 140 + 4, s, s);
                        x += s + 4;
                    }
                }
                sheet.Save(Path.Combine(dir, "icons.png"), ImageFormat.Png);
            }
        }

        private static void Shot(TrayApp app, int tab, string path)
        {
            using (MainForm f = new MainForm(app, tab))
            {
                f.Location = new Point(-30000, -30000);
                f.Show();
                Application.DoEvents();
                using (Bitmap b = new Bitmap(f.Width, f.Height))
                {
                    f.DrawToBitmap(b, new Rectangle(0, 0, f.Width, f.Height));
                    b.Save(path, ImageFormat.Png);
                }
                f.Close();
            }
        }
    }
}
