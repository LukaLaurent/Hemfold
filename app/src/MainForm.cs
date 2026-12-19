using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Runtime.InteropServices;
using System.Windows.Forms;

namespace Hemfold
{
    internal sealed class MainForm : Form
    {
        private const int W = 560, HeaderH = 64;
        private readonly TrayApp app;
        private float sc;
        private int tab;
        private Pane header;
        private Pane content;
        private Bitmap logo;
        private Label statusTitle, statusHint, keyHint;
        private StatusGlyph glyph;
        private Toggle activeToggle;
        private KeyBox keyBox;

        public MainForm(TrayApp app, int tab)
        {
            this.app = app;
            this.tab = tab;
            MonitorInfo m = Monitors.AtCursor();
            sc = m == null ? 1f : m.Dpi / 96f;
            FormBorderStyle = FormBorderStyle.None;
            StartPosition = FormStartPosition.Manual;
            AutoScaleMode = AutoScaleMode.None;
            DoubleBuffered = true;
            KeyPreview = true;
            ShowInTaskbar = true;
            Text = "Hemfold";
            Icon = Icons.MakeIcon(Math.Max(32, D(32)), Mark.Free);
            Size = new Size(D(W), D(H));
            if (m != null) Location = new Point(m.Work.Left + (m.Work.Width - Width) / 2, m.Work.Top + (m.Work.Height - Height) / 2);
            Build();
        }

        private int H { get { return app.Cfg.WindowMode ? 600 : 516; } }

        private int D(float v) { return (int)Math.Round(v * sc); }

        protected override CreateParams CreateParams
        {
            get
            {
                CreateParams cp = base.CreateParams;
                cp.ClassStyle |= 0x20000;
                cp.Style |= 0x20000 | 0x80000;
                return cp;
            }
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            ApplyFrame();
        }

        private void ApplyFrame()
        {
            try
            {
                int round = 2;
                Native.DwmSetWindowAttribute(Handle, 33, ref round, 4);
                Color c = Theme.P.Border;
                int colorRef = c.R | (c.G << 8) | (c.B << 16);
                Native.DwmSetWindowAttribute(Handle, 34, ref colorRef, 4);
            }
            catch { }
        }

        protected override void WndProc(ref Message m)
        {
            if (m.Msg == Native.WM_DPICHANGED)
            {
                sc = (m.WParam.ToInt32() & 0xFFFF) / 96f;
                RECT r = (RECT)Marshal.PtrToStructure(m.LParam, typeof(RECT));
                Bounds = new Rectangle(r.Left, r.Top, D(W), D(H));
                Build();
                m.Result = IntPtr.Zero;
                return;
            }
            base.WndProc(ref m);
        }

        protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
        {
            if (keyData == Keys.Escape) { Close(); return true; }
            return base.ProcessCmdKey(ref msg, keyData);
        }

        public void Rebuild()
        {
            if (IsDisposed) return;
            if (IsHandleCreated) BeginInvoke((Action)Build); else Build();
        }

        private void SelectTab(int i)
        {
            if (i == tab) return;
            tab = i;
            Rebuild();
        }

        private void Build()
        {
            if (IsDisposed) return;
            SuspendLayout();
            if (Height != D(H)) Height = D(H);
            Control[] old = new Control[Controls.Count];
            Controls.CopyTo(old, 0);
            Controls.Clear();
            foreach (Control c in old) c.Dispose();
            statusTitle = statusHint = keyHint = null;
            glyph = null;
            activeToggle = null;
            keyBox = null;

            Palette p = Theme.P;
            BackColor = p.Bg;
            if (logo != null) logo.Dispose();
            logo = Icons.App(D(30), Mark.Free);

            header = new Pane();
            header.Bounds = new Rectangle(0, 0, ClientSize.Width, D(HeaderH));
            header.BackColor = p.Bg;
            header.Paint += PaintHeader;
            header.MouseDown += Drag;

            Font hf = Fonts.Head(18f * sc);
            int x = D(60) + TextRenderer.MeasureText("Hemfold", hf, Size.Empty, TextFormatFlags.NoPadding).Width + D(12);
            string[] names = { L.T("tabHome"), L.T("tabSettings"), L.T("tabAbout") };
            for (int i = 0; i < names.Length; i++)
            {
                int index = i;
                TabPill t = new TabPill(sc, names[i], i == tab);
                t.Location = new Point(x, (header.Height - t.Height) / 2);
                t.Click += delegate { SelectTab(index); };
                header.Controls.Add(t);
                x = t.Right + D(2);
            }
            CloseButton close = new CloseButton(sc);
            close.Location = new Point(header.Width - D(15) - close.Width, (header.Height - close.Height) / 2);
            close.Click += delegate { Close(); };
            header.Controls.Add(close);

            content = new Pane();
            content.Bounds = new Rectangle(0, header.Bottom, ClientSize.Width, ClientSize.Height - header.Bottom);
            content.BackColor = p.Bg;
            content.MouseDown += Drag;

            if (tab == 0) BuildHome();
            else if (tab == 1) BuildSettings();
            else BuildAbout();

            Controls.Add(content);
            Controls.Add(header);
            ResumeLayout();
            if (IsHandleCreated) ApplyFrame();
            RefreshState();
            ActiveControl = null;
        }

        private void PaintHeader(object sender, PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            Palette p = Theme.P;
            Icons.Smooth(g);
            g.DrawImage(logo, D(20), (header.Height - logo.Height) / 2);
            Font hf = Fonts.Head(18f * sc);
            TextRenderer.DrawText(g, "Hemfold", hf, new Rectangle(D(60), 0, D(200), header.Height), p.Text,
                TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
            using (Pen pen = new Pen(p.Border, Math.Max(1f, (float)Math.Floor(sc))))
                g.DrawLine(pen, 0, header.Height - 1, header.Width, header.Height - 1);
        }

        private void Drag(object sender, MouseEventArgs e)
        {
            if (e.Button != MouseButtons.Left) return;
            Native.ReleaseCapture();
            Native.SendMessage(Handle, Native.WM_NCLBUTTONDOWN, new IntPtr(Native.HTCAPTION), IntPtr.Zero);
        }

        private Label AddRow(Card card, int top, int height, string title, string hint, Control control)
        {
            Palette p = Theme.P;
            control.Location = new Point(card.Width - D(20) - control.Width, top + (height - control.Height) / 2);
            Label t = Ui.Text(title, Fonts.Strong(14.5f * sc), p.Text, p.Surface);
            card.Controls.Add(t);
            card.Controls.Add(control);
            if (hint == null)
            {
                t.Location = new Point(D(20), top + (height - t.PreferredHeight) / 2);
                return null;
            }
            Label h = Ui.Text(hint, Fonts.Body(13f * sc), p.Muted, p.Surface);
            h.MaximumSize = new Size(control.Left - D(36), 0);
            int block = t.PreferredHeight + D(5) + h.PreferredHeight;
            t.Location = new Point(D(20), top + (height - block) / 2);
            h.Location = new Point(D(20), t.Top + t.PreferredHeight + D(5));
            card.Controls.Add(h);
            return h;
        }

        private void BuildHome()
        {
            Palette p = Theme.P;
            int pad = D(24), cw = content.Width - 2 * pad;

            Card status = new Card(sc);
            status.Bounds = new Rectangle(pad, pad, cw, D(136));
            glyph = new StatusGlyph(sc);
            glyph.Location = new Point(D(22), (status.Height - glyph.Height) / 2);
            statusTitle = Ui.Text("", Fonts.Head(18.5f * sc), p.Text, p.Surface);
            statusTitle.Location = new Point(D(96), D(27));
            statusHint = Ui.Text("", Fonts.Body(13.5f * sc), p.Muted, p.Surface);
            statusHint.Location = new Point(D(96), D(60));
            statusHint.MaximumSize = new Size(cw - D(116), 0);
            status.Controls.Add(glyph);
            status.Controls.Add(statusTitle);
            status.Controls.Add(statusHint);
            content.Controls.Add(status);

            Card opts = new Card(sc);
            int rows = app.Cfg.WindowMode ? 4 : 3;
            opts.Bounds = new Rectangle(pad, status.Bottom + D(16), cw, D(84) * rows);
            for (int i = 1; i < rows; i++) opts.Dividers.Add(D(84) * i);
            activeToggle = new Toggle(sc, app.Cfg.Enabled);
            activeToggle.Changed += delegate { app.SetEnabled(activeToggle.Checked); };
            AddRow(opts, 0, D(84), L.T("active"), L.T("activeHint"), activeToggle);
            keyBox = new KeyBox(sc, app.Cfg.Hotkey);
            keyBox.Recording += app.SuspendHotkey;
            keyBox.Changed += delegate { app.SetHotkey(keyBox.Value); };
            keyHint = AddRow(opts, D(84), D(84), L.T("shortcut"), L.T("shortcutHint"), keyBox);
            Segmented mode = new Segmented(sc, new[] { L.T("lockScreen"), L.T("lockWindow") }, app.Cfg.WindowMode ? 1 : 0);
            mode.Changed += delegate { bool w = mode.SelectedIndex == 1; BeginInvoke((Action)delegate { app.SetWindowMode(w); }); };
            AddRow(opts, D(84) * 2, D(84), L.T("lockTo"), L.T("lockToHint"), mode);
            if (app.Cfg.WindowMode)
            {
                Toggle noTop = new Toggle(sc, app.Cfg.NoTop);
                noTop.Changed += delegate { app.SetNoTop(noTop.Checked); };
                AddRow(opts, D(84) * 3, D(84), L.T("noTop"), L.T("noTopHint"), noTop);
            }
            content.Controls.Add(opts);
        }

        private void BuildSettings()
        {
            int pad = D(24), cw = content.Width - 2 * pad, row = D(54), tall = D(68);
            Card card = new Card(sc);
            card.Bounds = new Rectangle(pad, pad, cw, row * 4);
            for (int i = 1; i < 4; i++) card.Dividers.Add(row * i);

            Segmented lang = new Segmented(sc, new[] { "English", "Français" }, app.Cfg.Language == "fr" ? 1 : 0);
            lang.Changed += delegate { string v = lang.SelectedIndex == 1 ? "fr" : "en"; BeginInvoke((Action)delegate { app.SetLanguage(v); }); };
            AddRow(card, 0, row, L.T("language"), null, lang);

            string[] modes = { "light", "system", "dark" };
            Segmented theme = new Segmented(sc, new[] { L.T("light"), L.T("system"), L.T("dark") }, Array.IndexOf(modes, app.Cfg.Theme));
            theme.Changed += delegate { string v = modes[theme.SelectedIndex]; BeginInvoke((Action)delegate { app.SetTheme(v); }); };
            AddRow(card, row, row, L.T("theme"), null, theme);

            Toggle startup = new Toggle(sc, app.Cfg.StartWithWindows);
            startup.Changed += delegate { app.SetStartup(startup.Checked); };
            AddRow(card, row * 2, row, L.T("startup"), null, startup);

            Toggle message = new Toggle(sc, app.Cfg.ShowMessage);
            message.Changed += delegate { app.SetShowMessage(message.Checked); };
            AddRow(card, row * 3, row, L.T("message"), null, message);
            content.Controls.Add(card);

            Card more = new Card(sc);
            more.Bounds = new Rectangle(pad, card.Bottom + D(14), cw, Program.Packaged ? tall : tall * 2);
            if (!Program.Packaged) more.Dividers.Add(tall);
            AddRow(more, 0, tall, L.T("logs"), null, new PillButton(sc, L.T("open"), false, delegate { OpenLogs(); }, 34));
            if (Program.Packaged) { }
            else if (Install.IsInstalledCopy)
            {
                PillButton un = new PillButton(sc, L.T("uninstall"), false, delegate { Uninstall(); }, 34);
                AddRow(more, tall, tall, L.T("uninstallTitle"), L.T("uninstallHint"), un);
            }
            else
            {
                PillButton inst = new PillButton(sc, L.T("install"), true, delegate { InstallNow(); }, 34);
                AddRow(more, tall, tall, L.T("installTitle"), L.T("installHint"), inst);
            }
            content.Controls.Add(more);
        }

        private void Uninstall()
        {
            if (!Dialogs.Confirm(this, L.T("uninstallTitle"), L.T("uninstallAsk"), L.T("uninstall"), true)) return;
            Install.Uninstall();
            Dialogs.Info(this, L.T("uninstallTitle"), L.T("uninstallDone"));
            app.ExitApp();
        }

        private void InstallNow()
        {
            string installed;
            DialogResult r;
            using (WelcomeForm w = new WelcomeForm(app.Cfg))
            {
                w.StartPosition = FormStartPosition.CenterParent;
                r = w.ShowDialog(this);
                installed = w.InstalledScript;
            }
            if (r != DialogResult.OK) return;
            if (installed != null)
            {
                Install.Launch(installed);
                app.ExitApp();
            }
            else Rebuild();
        }

        private void BuildAbout()
        {
            Palette p = Theme.P;
            int width = content.Width;
            ImageBox icon = new ImageBox(sc, Icons.App(D(80), Mark.Free));
            icon.Location = new Point((width - icon.Width) / 2, D(28));
            content.Controls.Add(icon);
            Label name = Ui.Centered("Hemfold", Fonts.Head(24f * sc), p.Text, p.Bg, width, icon.Bottom + D(14));
            content.Controls.Add(name);
            Label version = Ui.Centered(L.F("versionLabel", Program.Version), Fonts.Body(13.5f * sc), p.Muted, p.Bg, width, name.Bottom + D(2));
            content.Controls.Add(version);
            int inner = width - D(40);
            Label about = Ui.Centered(L.T("about"), Fonts.Body(15f * sc), p.Text, p.Bg, inner, version.Bottom + D(18));
            about.Left = (width - inner) / 2;
            content.Controls.Add(about);
            NovaLink nova = new NovaLink(sc, "NovaFox", L.T("novaSub"));
            nova.Location = new Point((width - nova.Width) / 2, content.Height - D(28) - nova.Height);
            content.Controls.Add(nova);
        }

        private static void OpenLogs()
        {
            try
            {
                Directory.CreateDirectory(Program.LogsDir);
                Process.Start("explorer.exe", "\"" + Program.LogsDir + "\"");
            }
            catch (Exception ex) { Log.Error("Could not open logs folder: " + ex.Message); }
        }

        public void RefreshState()
        {
            if (IsDisposed) return;
            Palette p = Theme.P;
            if (statusTitle != null)
            {
                statusTitle.Text = app.StatusTitle();
                statusHint.Text = app.StatusHint();
                glyph.Mark = app.CurrentMark;
                int block = statusTitle.PreferredHeight + D(6) + statusHint.PreferredHeight;
                int top = (statusTitle.Parent.Height - block) / 2;
                statusTitle.Top = top;
                statusHint.Top = top + statusTitle.PreferredHeight + D(6);
            }
            if (activeToggle != null) activeToggle.Checked = app.Cfg.Enabled;
            if (keyBox != null && !keyBox.Focused) keyBox.Value = app.Cfg.Hotkey;
            if (keyHint != null)
            {
                bool taken = app.HotkeyTaken;
                keyHint.Text = taken ? L.T("shortcutTaken") : L.T("shortcutHint");
                keyHint.ForeColor = taken ? p.Danger : p.Muted;
            }
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing && logo != null) logo.Dispose();
            base.Dispose(disposing);
        }
    }
}
