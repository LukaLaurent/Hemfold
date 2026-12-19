using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Reflection;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("Hemfold")]
[assembly: AssemblyVersion("2.0.0.0")]

namespace Hemfold
{
    public static class Program
    {
        private const string Id = "Local\\Hemfold-3b7d9a41";
        internal static string Script;
        internal static string Root;
        internal static string AppDir;
        internal static Form Splash;
        internal static readonly bool Test = !string.IsNullOrEmpty(Environment.GetEnvironmentVariable("HEMFOLD_HOME"));

        public static string Version
        {
            get { Version v = typeof(Program).Assembly.GetName().Version; return v.Major + "." + v.Minor + "." + v.Build; }
        }

        internal static string AppRoot { get { return Path.GetDirectoryName(AppDir); } }
        internal static string DataDir { get { return Path.Combine(Root, "data"); } }
        internal static string LogsDir { get { return Path.Combine(Root, "logs"); } }
        internal static string AssetsDir { get { return Path.Combine(AppRoot, "assets"); } }
        internal static string LauncherExe { get { return Path.Combine(Environment.SystemDirectory, "conhost.exe"); } }

        internal static string ArgsFor(string script)
        {
            return "--headless \"" + Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe") +
                   "\" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + script + "\"";
        }

        internal static string LaunchCommand { get { return "\"" + LauncherExe + "\" " + ArgsFor(Script); } }

        public static int RunFromScript(string scriptPath, string[] args, object splash)
        {
            Script = scriptPath;
            AppDir = Path.GetDirectoryName(scriptPath);
            Splash = splash as Form;
            string home = Environment.GetEnvironmentVariable("HEMFOLD_HOME");
            Root = string.IsNullOrEmpty(home) ? AppRoot : home;
            try { Native.SetProcessDpiAwarenessContext(new IntPtr(-4)); } catch { }

            List<string> a = new List<string>(args ?? new string[0]);
            if (a.Contains("--exit")) { Signal(Id + "-exit"); return 0; }
            int render = a.IndexOf("--render-ui");
            if (render >= 0 && render + 1 < a.Count) { DevRender.Run(a[render + 1]); return 0; }
            int assets = a.IndexOf("--write-assets");
            if (assets >= 0 && assets + 1 < a.Count) { Install.WriteAssets(a[assets + 1]); return 0; }
            if (a.Contains("--selftest")) return DevRender.InstallTest();
            bool autostart = a.Contains("--autostart");

            try { Application.EnableVisualStyles(); } catch { }
            try { Application.SetCompatibleTextRenderingDefault(false); } catch { }
            try { Application.SetUnhandledExceptionMode(UnhandledExceptionMode.CatchException); } catch { }
            Application.ThreadException += delegate(object s, ThreadExceptionEventArgs e) { Log.Error("Unhandled: " + e.Exception); };
            AppDomain.CurrentDomain.UnhandledException += delegate(object s, UnhandledExceptionEventArgs e)
            {
                Log.Error("Fatal: " + e.ExceptionObject);
                Native.ReleaseClip(IntPtr.Zero);
            };

            if (a.Contains("--uninstall"))
            {
                CloseSplash();
                Settings cfg = Settings.Load();
                L.Lang = cfg.Language;
                Theme.Apply(cfg.Theme);
                if (!Dialogs.Confirm(null, L.T("uninstallTitle"), L.T("uninstallAsk"), L.T("uninstall"), true)) return 0;
                Signal(Id + "-exit");
                WaitGone(8000);
                Install.Uninstall();
                Dialogs.Info(null, L.T("uninstallTitle"), L.T("uninstallDone"));
                return 0;
            }

            if (a.Contains("--wait")) WaitGone(10000);

            if (!autostart && IsRunning())
            {
                CloseSplash();
                Signal(Id + "-show");
                return 0;
            }

            if (!autostart && Install.NeedsWelcome)
            {
                Settings cfg = Settings.Load();
                L.Lang = cfg.Language;
                Theme.Apply(cfg.Theme);
                CloseSplash();
                string installed;
                DialogResult r = WelcomeForm.Ask(cfg, out installed);
                if (r != DialogResult.OK) return 0;
                if (installed != null)
                {
                    Install.Launch(installed);
                    return 0;
                }
            }

            bool created;
            using (Mutex mutex = new Mutex(true, Id, out created))
            {
                if (!created)
                {
                    CloseSplash();
                    if (!autostart) Signal(Id + "-show");
                    return 0;
                }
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
                    CloseSplash();
                    try { Application.Run(app); }
                    finally { app.Shutdown(); }
                }
            }
            return 0;
        }

        internal static void CloseSplash()
        {
            Form s = Splash;
            Splash = null;
            if (s == null) return;
            try { s.Close(); s.Dispose(); } catch { }
        }

        internal static bool IsRunning()
        {
            try { using (Mutex.OpenExisting(Id)) return true; }
            catch { return false; }
        }

        private static void WaitGone(int ms)
        {
            Stopwatch sw = Stopwatch.StartNew();
            while (IsRunning() && sw.ElapsedMilliseconds < ms) Thread.Sleep(150);
        }

        internal static void Signal(string name)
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
        private static string Name { get { return Program.Test ? "Hemfold-Test" : "Hemfold"; } }

        public static void Set(bool on)
        {
            try
            {
                using (RegistryKey k = Registry.CurrentUser.CreateSubKey(RunKey))
                {
                    if (on) k.SetValue(Name, Program.LaunchCommand + " --autostart");
                    else if (k.GetValue(Name) != null) k.DeleteValue(Name, false);
                    if (!Program.Test && k.GetValue("MouseFence") != null) k.DeleteValue("MouseFence", false);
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

        public static void Remove()
        {
            try
            {
                using (RegistryKey k = Registry.CurrentUser.CreateSubKey(RunKey))
                    if (k.GetValue(Name) != null) k.DeleteValue(Name, false);
            }
            catch { }
        }
    }

    internal static class DevRender
    {
        public static int InstallTest()
        {
            if (!Program.Test || string.IsNullOrEmpty(Environment.GetEnvironmentVariable("HEMFOLD_INSTALL"))) { Console.WriteLine("Needs HEMFOLD_HOME and HEMFOLD_INSTALL"); return 1; }
            string target = Install.DefaultTarget;
            string script = Install.CopyTo(target);
            Install.Register(target, script);
            Install.Shortcuts(true, true, script, target);
            Startup.Set(true);
            Console.WriteLine("Script: " + script + " exists " + File.Exists(script));
            Console.WriteLine("Cmd: " + File.Exists(Path.Combine(target, "Hemfold.cmd")) + " assets: " + Directory.Exists(Path.Combine(target, "assets")) + " settings: " + File.Exists(Path.Combine(Path.Combine(target, "data"), "settings.ini")));
            Console.WriteLine("Registered: " + Install.InstalledFolder);
            Console.WriteLine("Desktop: " + File.Exists(Install.DesktopPath) + " Menu: " + File.Exists(Install.StartMenuPath) + " Startup: " + Startup.IsSet());
            Install.Uninstall();
            Console.WriteLine("After uninstall registered: " + (Install.InstalledFolder ?? "none") + " Desktop: " + File.Exists(Install.DesktopPath) + " Menu: " + File.Exists(Install.StartMenuPath) + " Startup: " + Startup.IsSet());
            return 0;
        }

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
                    using (WelcomeForm w = new WelcomeForm(app.Cfg)) Snap(w, Path.Combine(dir, theme + "-" + lang + "-welcome.png"));
                    using (Form d = Dialogs.Build(null, L.T("uninstallTitle"), L.T("uninstallAsk"), L.T("uninstall"), L.T("cancel"), true)) Snap(d, Path.Combine(dir, theme + "-" + lang + "-uninstall.png"));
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
            using (MainForm f = new MainForm(app, tab)) Snap(f, path);
        }

        private static void Snap(Form f, string path)
        {
            f.StartPosition = FormStartPosition.Manual;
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
