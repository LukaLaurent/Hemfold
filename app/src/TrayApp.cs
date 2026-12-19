using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;
using Microsoft.Win32;

namespace Hemfold
{
    internal sealed class TrayApp : ApplicationContext
    {
        public readonly Settings Cfg;
        public readonly Fence Fence;
        private readonly bool preview;
        private readonly Control invoker;
        private HotkeyWindow keys;
        private NotifyIcon tray;
        private ContextMenuStrip menu;
        private ToolStripMenuItem miTitle, miLock, miActive, miOpen, miQuit;
        private Icon trayIcon;
        private MainForm window;
        private Osd osd;
        private bool exiting;

        public bool HotkeyTaken { get; private set; }

        public TrayApp(bool showWindow, bool preview)
        {
            this.preview = preview;
            invoker = new Control();
            invoker.CreateControl();
            Cfg = Settings.Load();
            L.Lang = Cfg.Language;
            Theme.Apply(Cfg.Theme);
            Fence = new Fence();
            Fence.Changed += delegate { Notify(); };
            Fence.WindowGone += delegate
            {
                if (preview || !Cfg.ShowMessage) return;
                if (osd == null) osd = new Osd();
                osd.Flash(L.T("osdFree"), Mark.Free, Monitors.AtCursor());
            };
            if (preview) return;

            keys = new HotkeyWindow();
            keys.Pressed += delegate { if (Cfg.Enabled) ToggleLock(); };
            ApplyHotkey();

            menu = BuildMenu();
            tray = new NotifyIcon();
            tray.ContextMenuStrip = menu;
            tray.MouseClick += delegate(object s, MouseEventArgs e) { if (e.Button == MouseButtons.Left) OpenWindow(); };
            UpdateTray();
            tray.Visible = true;

            if (Cfg.StartWithWindows != Startup.IsSet()) Startup.Set(Cfg.StartWithWindows);
            SystemEvents.UserPreferenceChanged += OnUserPreference;
            SystemEvents.SessionEnding += delegate { Fence.Release(); };

            Log.Info("Started, version " + Program.Version + ", shortcut " + Cfg.Hotkey.Serialize() + (HotkeyTaken ? " (taken)" : ""));
            if (showWindow) Post(OpenWindow);
            if (HotkeyTaken) tray.ShowBalloonTip(6000, "Hemfold", L.F("balloonTaken", Cfg.Hotkey.Display()), ToolTipIcon.Warning);
        }

        public void Post(Action a)
        {
            try { if (!invoker.IsDisposed) invoker.BeginInvoke(a); }
            catch { }
        }

        public Mark CurrentMark
        {
            get { return !Cfg.Enabled ? Mark.Off : Fence.Locked ? Mark.Locked : Mark.Free; }
        }

        public string StatusTitle()
        {
            if (!Cfg.Enabled) return L.T("statusOff");
            if (Fence.Locked) return Fence.OnWindow ? L.F("statusWindow", Fence.WindowName) : L.F("statusLocked", Fence.ScreenNumber);
            return L.T("statusFree");
        }

        public string StatusHint()
        {
            string key = Cfg.Hotkey.IsEmpty || HotkeyTaken ? null : Cfg.Hotkey.Display();
            if (!Cfg.Enabled) return L.T("hintOff");
            if (Fence.Locked) return key == null ? L.T("hintLockedTray") : L.F("hintLocked", key);
            return key == null ? L.T("hintNoKey") : L.F(Cfg.WindowMode ? "hintFreeWindow" : "hintFree", key);
        }

        public void ToggleLock()
        {
            if (!Fence.Locked && !Cfg.Enabled) return;
            Fence.Toggle(Cfg.WindowMode);
            if (preview) return;
            if (osd == null) osd = new Osd();
            if (!Cfg.ShowMessage) return;
            if (Fence.Locked && Fence.OnWindow) osd.Flash(L.F("osdWindow", Fence.WindowName), Mark.Locked, Monitors.AtCursor());
            else if (Fence.Locked) osd.Flash(L.F("osdLocked", Fence.ScreenNumber), Mark.Locked, Monitors.ByDevice(Fence.Device));
            else osd.Flash(L.T("osdFree"), Mark.Free, Monitors.AtCursor());
        }

        private void ApplyHotkey()
        {
            if (keys == null) return;
            HotkeyTaken = false;
            if (Cfg.Enabled && !Cfg.Hotkey.IsEmpty)
            {
                HotkeyTaken = !keys.Register(Cfg.Hotkey);
                if (HotkeyTaken) Log.Warn("Shortcut " + Cfg.Hotkey.Serialize() + " is used by another program");
            }
            else keys.Unregister();
        }

        public void SuspendHotkey(bool recording)
        {
            if (keys == null) return;
            if (recording) keys.Unregister();
            else
            {
                ApplyHotkey();
                Notify();
            }
        }

        public void SetEnabled(bool on)
        {
            Cfg.Enabled = on;
            Cfg.Save();
            if (!on) Fence.Release();
            ApplyHotkey();
            Log.Info(on ? "Turned on" : "Turned off");
            Notify();
        }

        public void SetHotkey(HotkeySpec h)
        {
            Cfg.Hotkey = h;
            Cfg.Save();
            Log.Info("Shortcut set to " + (h.IsEmpty ? "none" : h.Serialize()));
        }

        public void SetLanguage(string lang)
        {
            Cfg.Language = lang;
            L.Lang = lang;
            Cfg.Save();
            Notify();
            if (window != null) window.Rebuild();
        }

        public void SetTheme(string mode)
        {
            Cfg.Theme = mode;
            Theme.Apply(mode);
            Cfg.Save();
            if (window != null) window.Rebuild();
        }

        public void SetStartup(bool on)
        {
            Cfg.StartWithWindows = on;
            Cfg.Save();
            Startup.Set(on);
        }

        public void SetWindowMode(bool on)
        {
            Cfg.WindowMode = on;
            Cfg.Save();
            Log.Info(on ? "Lock to window" : "Lock to screen");
            Notify();
            if (window != null) window.Rebuild();
        }


        public void SetShowMessage(bool on)
        {
            Cfg.ShowMessage = on;
            Cfg.Save();
        }

        private void OnUserPreference(object sender, UserPreferenceChangedEventArgs e)
        {
            Post(delegate
            {
                if (Cfg.Theme != "system") return;
                bool was = Theme.P.Dark;
                Theme.Apply("system");
                if (was != Theme.P.Dark && window != null) window.Rebuild();
            });
        }

        private void Notify()
        {
            UpdateTray();
            if (window != null && !window.IsDisposed) window.RefreshState();
        }

        private void UpdateTray()
        {
            if (tray == null) return;
            Icon old = trayIcon;
            trayIcon = Icons.MakeIcon(Math.Max(16, SystemInformation.SmallIconSize.Width), CurrentMark);
            tray.Icon = trayIcon;
            if (old != null) old.Dispose();
            string tip = "Hemfold\n" + StatusTitle();
            tray.Text = tip.Length > 63 ? tip.Substring(0, 63) : tip;
        }

        private ContextMenuStrip BuildMenu()
        {
            ContextMenuStrip m = new ContextMenuStrip();
            m.ShowImageMargin = false;
            m.ShowCheckMargin = true;
            m.Padding = new Padding(2, 4, 2, 4);
            miTitle = new ToolStripMenuItem("Hemfold");
            miTitle.Enabled = false;
            miLock = new ToolStripMenuItem("", null, delegate { ToggleLock(); });
            miActive = new ToolStripMenuItem("", null, delegate { SetEnabled(!Cfg.Enabled); });
            miOpen = new ToolStripMenuItem("", null, delegate { OpenWindow(); });
            miQuit = new ToolStripMenuItem("", null, delegate { ExitApp(); });
            m.Items.AddRange(new ToolStripItem[] { miTitle, new ToolStripSeparator(), miLock, miActive, new ToolStripSeparator(), miOpen, miQuit });
            m.Opening += delegate { RefreshMenu(); };
            menu = m;
            RefreshMenu();
            return m;
        }

        private void RefreshMenu()
        {
            Palette p = Theme.P;
            MonitorInfo mon = Monitors.AtCursor();
            float px = 14f * (mon == null ? 1f : mon.Dpi / 96f);
            menu.Font = Fonts.Body(px);
            miTitle.Font = Fonts.Strong(px);
            menu.Renderer = new MenuRenderer();
            menu.BackColor = p.Surface;
            miLock.Text = Fence.Locked ? L.T("menuUnlock") : L.T(Cfg.WindowMode ? "menuLockWindow" : "menuLock");
            miLock.Enabled = Fence.Locked || Cfg.Enabled;
            miLock.ShortcutKeyDisplayString = Cfg.Hotkey.IsEmpty || !Cfg.Enabled ? "" : Cfg.Hotkey.Display();
            miActive.Text = L.T("menuActive");
            miActive.Checked = Cfg.Enabled;
            miOpen.Text = L.T("menuOpen");
            miQuit.Text = L.T("menuQuit");
        }

        public void OpenWindow()
        {
            if (exiting) return;
            if (window != null && !window.IsDisposed)
            {
                if (window.WindowState == FormWindowState.Minimized) window.WindowState = FormWindowState.Normal;
                window.Activate();
                return;
            }
            window = new MainForm(this, 0);
            window.FormClosed += delegate { window = null; };
            window.Show();
            window.Activate();
        }

        public void ExitApp()
        {
            if (exiting) return;
            exiting = true;
            Fence.Dispose();
            if (keys != null) keys.Dispose();
            if (window != null && !window.IsDisposed) window.Close();
            if (osd != null) osd.Dispose();
            if (tray != null)
            {
                tray.Visible = false;
                tray.Dispose();
            }
            SystemEvents.UserPreferenceChanged -= OnUserPreference;
            Log.Info("Stopped");
            ExitThread();
        }

        public void Shutdown()
        {
            if (Fence.Locked) Fence.Dispose();
        }
    }

    internal sealed class MenuRenderer : ToolStripProfessionalRenderer
    {
        public MenuRenderer() : base(new MenuColors()) { RoundedEdges = false; }

        protected override void OnRenderItemText(ToolStripItemTextRenderEventArgs e)
        {
            Palette p = Theme.P;
            e.TextColor = e.Item.Enabled ? p.Text : p.Muted;
            if (e.Item.Enabled && e.TextFormat.HasFlag(TextFormatFlags.Right)) e.TextColor = p.Muted;
            base.OnRenderItemText(e);
        }

        protected override void OnRenderItemCheck(ToolStripItemImageRenderEventArgs e)
        {
            Palette p = Theme.P;
            Graphics g = e.Graphics;
            Icons.Smooth(g);
            Rectangle r = e.ImageRectangle;
            float s = Math.Min(r.Width, r.Height);
            RectangleF box = new RectangleF(r.X + (r.Width - s) / 2f, r.Y + (r.Height - s) / 2f, s, s);
            using (Pen pen = new Pen(p.Orange, Math.Max(1.6f, s * 0.13f)))
            {
                pen.StartCap = LineCap.Round;
                pen.EndCap = LineCap.Round;
                pen.LineJoin = LineJoin.Round;
                g.DrawLines(pen, new PointF[]
                {
                    new PointF(box.X + s * 0.2f, box.Y + s * 0.52f),
                    new PointF(box.X + s * 0.42f, box.Y + s * 0.72f),
                    new PointF(box.X + s * 0.8f, box.Y + s * 0.3f)
                });
            }
        }
    }

    internal sealed class MenuColors : ProfessionalColorTable
    {
        private static Palette P { get { return Theme.P; } }
        public override Color MenuItemSelected { get { return P.HoverFill; } }
        public override Color MenuItemBorder { get { return P.HoverFill; } }
        public override Color MenuBorder { get { return P.Border; } }
        public override Color ToolStripDropDownBackground { get { return P.Surface; } }
        public override Color ImageMarginGradientBegin { get { return P.Surface; } }
        public override Color ImageMarginGradientMiddle { get { return P.Surface; } }
        public override Color ImageMarginGradientEnd { get { return P.Surface; } }
        public override Color SeparatorDark { get { return P.Border; } }
        public override Color SeparatorLight { get { return P.Surface; } }
        public override Color CheckBackground { get { return P.Surface; } }
        public override Color CheckSelectedBackground { get { return P.HoverFill; } }
        public override Color CheckPressedBackground { get { return P.HoverFill; } }
        public override Color ButtonSelectedBorder { get { return P.HoverFill; } }
    }
}
