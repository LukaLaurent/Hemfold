using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("Hemfold")]
[assembly: AssemblyVersion("2.1.1.0")]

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
        internal static bool IsExe;
        internal static string PackageFamily;
        internal static bool Packaged { get { return PackageFamily != null; } }

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] private static extern int GetCurrentPackageFamilyName(ref uint length, StringBuilder name);

        private static string FindPackage()
        {
            try
            {
                uint len = 256;
                StringBuilder sb = new StringBuilder((int)len);
                return GetCurrentPackageFamilyName(ref len, sb) == 0 && sb.Length > 0 ? sb.ToString() : null;
            }
            catch { return null; }
        }

        internal static void OpenPath(string path)
        {
            try { Process.Start(new ProcessStartInfo(path) { UseShellExecute = true }); }
            catch (Exception ex) { Log.Warn("Could not open " + path + ": " + ex.Message); }
        }

        public static string Version
        {
            get { Version v = typeof(Program).Assembly.GetName().Version; return v.Major + "." + v.Minor + "." + v.Build; }
        }

        internal static string AppRoot { get { return IsExe ? AppDir : Path.GetDirectoryName(AppDir); } }
        internal static string DataDir { get { return Path.Combine(Root, "data"); } }
        internal static string LogsDir { get { return Path.Combine(Root, "logs"); } }
        internal static string AssetsDir { get { return Path.Combine(AppRoot, "assets"); } }
        internal static string LauncherExe { get { return Path.Combine(Environment.SystemDirectory, "conhost.exe"); } }

        internal static string ArgsFor(string script)
        {
            return "--headless \"" + Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe") +
                   "\" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + script + "\"";
        }

        internal static string LaunchCommand { get { return IsExe ? "\"" + Script + "\"" : "\"" + LauncherExe + "\" " + ArgsFor(Script); } }

        public static int RunFromExe(string exe, string[] args)
        {
            IsExe = true;
            PackageFamily = FindPackage();
            string home = null;
            if (PackageFamily != null) home = Path.Combine(Path.Combine(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Packages"), PackageFamily), "LocalState");
            if (PackageFamily != null && Startup.LaunchedByTask()) { string[] b = new string[(args ?? new string[0]).Length + 1]; if (args != null) args.CopyTo(b, 0); b[b.Length - 1] = "--autostart"; args = b; }
            return Run(exe, args, null, home);
        }

        public static int RunFromScript(string scriptPath, string[] args, object splash)
        {
            return Run(scriptPath, args, splash, null);
        }

        private static int Run(string scriptPath, string[] args, object splash, string fixedRoot)
        {
            Script = scriptPath;
            AppDir = Path.GetDirectoryName(scriptPath);
            Splash = splash as Form;
            string home = Environment.GetEnvironmentVariable("HEMFOLD_HOME");
            Root = fixedRoot ?? (string.IsNullOrEmpty(home) ? AppRoot : home);
            try { Native.SetProcessDpiAwarenessContext(new IntPtr(-4)); } catch { }

            List<string> a = new List<string>(args ?? new string[0]);
            if (a.Contains("--exit")) { Signal(Id + "-exit"); return 0; }
            int render = a.IndexOf("--render-ui");
            if (render >= 0 && render + 1 < a.Count) { DevRender.Run(a[render + 1]); return 0; }
            int assets = a.IndexOf("--write-assets");
            if (assets >= 0 && assets + 1 < a.Count) { Install.WriteAssets(a[assets + 1]); return 0; }
            int tiles = a.IndexOf("--store-images");
            if (tiles >= 0 && tiles + 1 < a.Count) { Install.WriteStoreImages(a[tiles + 1]); return 0; }
            int st = a.IndexOf("--selftest");
            if (st >= 0 && st + 1 < a.Count && a[st + 1] == "window") return DevRender.WindowTest();
            if (st >= 0) return DevRender.InstallTest();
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

            if (!autostart && !Packaged && Install.NeedsWelcome)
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
            if (Program.Packaged) { StoreCall("Set", on); return; }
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
            if (Program.Packaged) { object r = StoreCall("IsSet", null); return r is bool && (bool)r; }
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

        public static bool LaunchedByTask() { object r = StoreCall("AtStartup", null); return r is bool && (bool)r; }

        private static object StoreCall(string name, object arg)
        {
            try
            {
                Type t = typeof(Program).Assembly.GetType("Hemfold.StoreTask");
                if (t == null) return null;
                MethodInfo m = t.GetMethod(name);
                return m.Invoke(null, m.GetParameters().Length == 0 ? null : new[] { arg });
            }
            catch (Exception ex) { Log.Warn("Startup task: " + (ex.InnerException ?? ex).Message); return null; }
        }

        public static void Remove()
        {
            if (Program.Packaged) return;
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
        public static int WindowTest()
        {
            string exe = Environment.GetEnvironmentVariable("HEMFOLD_WINDOW");
            IntPtr found = IntPtr.Zero;
            foreach (Process p in Process.GetProcesses())
            {
                try { if (p.MainWindowHandle != IntPtr.Zero && string.Equals(p.ProcessName, exe, StringComparison.OrdinalIgnoreCase)) { found = p.MainWindowHandle; break; } }
                catch { }
            }
            if (found == IntPtr.Zero) { Console.WriteLine("No window for " + exe); return 1; }
            Native.ShowWindow(found, 9);
            SetFg(found);
            Thread.Sleep(600);
            {
                Fence f = new Fence();
                bool ok = f.LockWindow();
                for (int i = 0; i < 12; i++) { Thread.Sleep(300); f.Guard(); }
                RECT clip;
                Native.GetClipCursor(out clip);
                RECT win;
                Native.GetWindowRect(found, out win);
                Console.WriteLine("Window: " + ok + " " + f.WindowName + " clip " + clip + " window " + win);
                bool gone = false;
                f.WindowGone += delegate { gone = true; };
                if (Environment.GetEnvironmentVariable("HEMFOLD_CLOSE") == "1")
                {
                    uint pid; Native.GetWindowThreadProcessId(found, out pid);
                    try { Process.GetProcessById((int)pid).Kill(); } catch { }
                    Thread.Sleep(800);
                    f.Guard();
                    Console.WriteLine("After close: locked " + f.Locked + ", message " + gone);
                }
                f.Release();
                f.Dispose();
            }
            return 0;
        }

        [DllImport("user32.dll")] private static extern bool SetForegroundWindow(IntPtr h);
        private static void SetFg(IntPtr h) { try { SetForegroundWindow(h); } catch { } }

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
                app.Cfg.WindowMode = true;
                app.Fence.PretendWindow("Hexline");
                Shot(app, 0, Path.Combine(dir, theme + "-fr-home-window.png"));
                L.Lang = "en";
                Shot(app, 0, Path.Combine(dir, theme + "-en-home-window.png"));
                app.Fence.Release();
                Shot(app, 0, Path.Combine(dir, theme + "-en-home-windowmode.png"));
                app.Cfg.WindowMode = false;
                using (Bitmap b = Osd.Render(L.F("osdWindow", "Hexline"), Mark.Locked, 1.5f)) b.Save(Path.Combine(dir, theme + "-osd-window.png"), ImageFormat.Png);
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
