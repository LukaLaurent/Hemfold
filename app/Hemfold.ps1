$ErrorActionPreference = 'Stop'
$scriptPath = $MyInvocation.MyCommand.Path
$splash = $null
$argList = @($args)
$quiet = @('--selftest', '--render-ui', '--exit', '--write-assets', '--uninstall', '--autostart') | Where-Object { $argList -contains $_ }

function Show-Splash {
    $existing = $null
    if ([System.Threading.Mutex]::TryOpenExisting('Local\Hemfold-3b7d9a41', [ref]$existing)) { $existing.Dispose(); return $null }
    $ab = [AppDomain]::CurrentDomain.DefineDynamicAssembly((New-Object Reflection.AssemblyName 'HemfoldSplash'), 'Run')
    $tb = $ab.DefineDynamicModule('HemfoldSplash').DefineType('HemfoldSplash.Native', 'Public,Class')
    [void]$tb.DefinePInvokeMethod('SetProcessDpiAwarenessContext', 'user32.dll', 'Public,Static,PinvokeImpl', 'Standard', [bool], [Type[]]@([IntPtr]), 'Winapi', 'Auto')
    [void]$tb.DefinePInvokeMethod('DwmSetWindowAttribute', 'dwmapi.dll', 'Public,Static,PinvokeImpl', 'Standard', [int], [Type[]]@([IntPtr], [int], [int].MakeByRefType(), [int]), 'Winapi', 'Auto')
    $native = $tb.CreateType()
    try { [void]$native::SetProcessDpiAwarenessContext([IntPtr](-4)) } catch { }
    $root = Split-Path -Parent (Split-Path -Parent $scriptPath)
    $assets = Join-Path $root 'assets'
    $g = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
    $sc = $g.DpiX / 96.0
    $g.Dispose()
    $fonts = New-Object System.Drawing.Text.PrivateFontCollection
    foreach ($f in 'Poppins-SemiBold.ttf', 'Inter-Regular.ttf') {
        $p = Join-Path $assets ('fonts\' + $f)
        if (Test-Path $p) { $fonts.AddFontFile($p) }
    }
    $head = 'Segoe UI Semibold'; $body = 'Segoe UI'
    foreach ($fam in $fonts.Families) {
        if ($fam.Name -like '*Poppins*') { $head = $fam }
        if ($fam.Name -like '*Inter*') { $body = $fam }
    }
    $charcoal = [System.Drawing.Color]::FromArgb(32, 37, 43)
    $form = New-Object System.Windows.Forms.Form
    $form.FormBorderStyle = 'None'
    $form.StartPosition = 'CenterScreen'
    $form.ShowInTaskbar = $true
    $form.Text = 'Hemfold'
    $form.BackColor = $charcoal
    $form.ClientSize = New-Object System.Drawing.Size ([int](360 * $sc)), ([int](250 * $sc))
    $ico = Join-Path $assets 'icon.ico'
    if (Test-Path $ico) { $form.Icon = New-Object System.Drawing.Icon $ico }
    $logoPath = Join-Path $assets 'logo.png'
    if (Test-Path $logoPath) {
        $logo = New-Object System.Windows.Forms.PictureBox
        $logo.SizeMode = 'Zoom'
        $logo.Image = [System.Drawing.Image]::FromFile($logoPath)
        $logo.Size = New-Object System.Drawing.Size ([int](72 * $sc)), ([int](72 * $sc))
        $logo.Location = New-Object System.Drawing.Point ([int](($form.ClientSize.Width - $logo.Width) / 2)), ([int](40 * $sc))
        $form.Controls.Add($logo)
    }
    $title = New-Object System.Windows.Forms.Label
    $title.UseCompatibleTextRendering = $true
    $title.Text = 'Hemfold'
    $title.ForeColor = [System.Drawing.Color]::FromArgb(245, 243, 239)
    $title.Font = New-Object System.Drawing.Font($head, [single](20 * $sc), [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
    $title.TextAlign = 'MiddleCenter'
    $title.SetBounds(0, [int](122 * $sc), $form.ClientSize.Width, [int](34 * $sc))
    $form.Controls.Add($title)
    $sub = New-Object System.Windows.Forms.Label
    $sub.UseCompatibleTextRendering = $true
    $sub.Text = if ([Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName -eq 'fr') { 'Chargement...' } else { 'Loading...' }
    $sub.ForeColor = [System.Drawing.Color]::FromArgb(163, 170, 177)
    $sub.Font = New-Object System.Drawing.Font($body, [single](13 * $sc), [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
    $sub.TextAlign = 'MiddleCenter'
    $sub.SetBounds(0, [int](158 * $sc), $form.ClientSize.Width, [int](22 * $sc))
    $form.Controls.Add($sub)
    $novaPath = Join-Path $assets 'nova.png'
    $powered = New-Object System.Windows.Forms.Label
    $powered.UseCompatibleTextRendering = $true
    $powered.Text = 'Powered by Nova'
    $powered.ForeColor = [System.Drawing.Color]::FromArgb(111, 118, 126)
    $powered.Font = New-Object System.Drawing.Font($body, [single](11.5 * $sc), [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
    $powered.AutoSize = $true
    $form.Controls.Add($powered)
    $pw = $powered.PreferredWidth
    $nw = [int](18 * $sc)
    $x = [int](($form.ClientSize.Width - $pw - $nw - 6 * $sc) / 2)
    $y = [int](212 * $sc)
    if (Test-Path $novaPath) {
        $nova = New-Object System.Windows.Forms.PictureBox
        $nova.SizeMode = 'Zoom'
        $nova.Image = [System.Drawing.Image]::FromFile($novaPath)
        $nova.SetBounds($x, $y, $nw, $nw)
        $form.Controls.Add($nova)
        $x += $nw + [int](6 * $sc)
    }
    $powered.Location = New-Object System.Drawing.Point $x, ([int]($y + ($nw - $powered.PreferredHeight) / 2))
    $form.Show()
    try {
        $round = 2
        [void]$native::DwmSetWindowAttribute($form.Handle, 33, [ref]$round, 4)
        $dark = 1
        [void]$native::DwmSetWindowAttribute($form.Handle, 20, [ref]$dark, 4)
    } catch { }
    $form.Refresh()
    [System.Windows.Forms.Application]::DoEvents()
    return $form
}

$sources = @(
@'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

namespace Hemfold
{
    internal static class Ui
    {
        public static Label Text(string text, Font font, Color fore, Color back)
        {
            Label l = new Label();
            l.AutoSize = true;
            l.UseMnemonic = false;
            l.Margin = Padding.Empty;
            l.Padding = Padding.Empty;
            l.Font = font;
            l.ForeColor = fore;
            l.BackColor = back;
            l.Text = text;
            return l;
        }

        public static Label Centered(string text, Font font, Color fore, Color back, int width, int y)
        {
            Label l = Text(text, font, fore, back);
            l.AutoSize = false;
            l.TextAlign = ContentAlignment.TopCenter;
            Size s = TextRenderer.MeasureText(text, font, new Size(Math.Max(1, width - 12), 0), TextFormatFlags.WordBreak | TextFormatFlags.TextBoxControl);
            l.Bounds = new Rectangle(0, y, width, s.Height + 2);
            return l;
        }
    }

    internal class Pane : Panel
    {
        public Pane()
        {
            DoubleBuffered = true;
            SetStyle(ControlStyles.ResizeRedraw, true);
        }
    }

    internal sealed class Card : Pane
    {
        private readonly float sc;
        public readonly List<int> Dividers = new List<int>();

        public Card(float sc)
        {
            this.sc = sc;
            BackColor = Theme.P.Surface;
        }

        protected override void OnPaintBackground(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            Palette p = Theme.P;
            g.Clear(Parent != null ? Parent.BackColor : p.Bg);
            Icons.Smooth(g);
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            using (GraphicsPath path = Icons.Rounded(r, 14 * sc))
            using (SolidBrush br = new SolidBrush(p.Surface))
            using (Pen pen = new Pen(p.Border, Math.Max(1f, sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            g.SmoothingMode = SmoothingMode.None;
            using (Pen pen = new Pen(p.Border, Math.Max(1f, (float)Math.Floor(sc))))
                foreach (int y in Dividers) g.DrawLine(pen, (int)(20 * sc), y, Width - (int)(20 * sc), y);
        }
    }

    internal abstract class Painted : Control
    {
        protected readonly float Sc;
        protected bool Hover;

        protected Painted(float sc)
        {
            Sc = sc;
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
            Cursor = Cursors.Hand;
        }

        protected int D(float v) { return (int)Math.Round(v * Sc); }

        protected Color Under { get { return Parent != null ? Parent.BackColor : Theme.P.Bg; } }

        protected Graphics Prepare(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.Clear(Under);
            Icons.Smooth(g);
            return g;
        }

        protected bool ShowRing { get { return Focused && ShowFocusCues; } }

        protected void Ring(Graphics g, RectangleF r, float radius)
        {
            using (GraphicsPath path = Icons.Rounded(r, radius))
            using (Pen pen = new Pen(Color.FromArgb(110, Theme.P.Orange), 2f * Sc))
                g.DrawPath(pen, path);
        }

        protected override void OnMouseEnter(EventArgs e) { Hover = true; Invalidate(); base.OnMouseEnter(e); }
        protected override void OnMouseLeave(EventArgs e) { Hover = false; Invalidate(); base.OnMouseLeave(e); }
        protected override void OnGotFocus(EventArgs e) { Invalidate(); base.OnGotFocus(e); }
        protected override void OnLostFocus(EventArgs e) { Invalidate(); base.OnLostFocus(e); }
    }

    internal sealed class Toggle : Painted
    {
        private bool on;
        public event EventHandler Changed;

        public Toggle(float sc, bool value) : base(sc)
        {
            on = value;
            Size = new Size(D(50), D(30));
        }

        public bool Checked
        {
            get { return on; }
            set { if (on != value) { on = value; Invalidate(); } }
        }

        protected override void OnClick(EventArgs e)
        {
            base.OnClick(e);
            Focus();
            Flip();
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter) { Flip(); e.Handled = true; }
            base.OnKeyDown(e);
        }

        private void Flip()
        {
            on = !on;
            Invalidate();
            EventHandler h = Changed;
            if (h != null) h(this, EventArgs.Empty);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            float m = 3 * Sc;
            RectangleF track = new RectangleF(m, m, Width - 2 * m - 1, Height - 2 * m - 1);
            Color fill = on ? (Hover ? p.OrangeHover : p.Orange) : (Hover ? p.Faint : p.Track);
            using (GraphicsPath path = Icons.Rounded(track, track.Height / 2f))
            using (SolidBrush br = new SolidBrush(fill))
                g.FillPath(br, path);
            float k = track.Height - 6 * Sc;
            float kx = on ? track.Right - 3 * Sc - k : track.X + 3 * Sc;
            using (SolidBrush br = new SolidBrush(on ? Theme.Charcoal : Color.White))
                g.FillEllipse(br, kx, track.Y + 3 * Sc, k, k);
            if (ShowRing) Ring(g, RectangleF.Inflate(track, 2 * Sc, 2 * Sc), track.Height / 2f + 2 * Sc);
        }
    }

    internal sealed class Segmented : Painted
    {
        private readonly string[] items;
        private readonly int[] widths;
        private int selected, hover = -1;
        public event EventHandler Changed;

        public Segmented(float sc, string[] items, int selected) : base(sc)
        {
            this.items = items;
            this.selected = selected;
            widths = new int[items.Length];
            int total = D(8);
            for (int i = 0; i < items.Length; i++)
            {
                widths[i] = TextRenderer.MeasureText(items[i], Fonts.Strong(13.5f * sc), Size.Empty, TextFormatFlags.NoPadding).Width + D(28);
                total += widths[i];
            }
            Size = new Size(total, D(38));
        }

        public int SelectedIndex { get { return selected; } }

        private RectangleF Segment(int i)
        {
            float x = 4 * Sc;
            for (int j = 0; j < i; j++) x += widths[j];
            return new RectangleF(x, 4 * Sc, widths[i], Height - 8 * Sc - 1);
        }

        private int HitTest(Point pt)
        {
            for (int i = 0; i < items.Length; i++) if (Segment(i).Contains(pt)) return i;
            return -1;
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            int h = HitTest(e.Location);
            if (h != hover) { hover = h; Invalidate(); }
            base.OnMouseMove(e);
        }

        protected override void OnMouseLeave(EventArgs e) { hover = -1; base.OnMouseLeave(e); }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            int h = HitTest(e.Location);
            if (h >= 0) Select(h);
        }

        protected override bool IsInputKey(Keys keyData)
        {
            return keyData == Keys.Left || keyData == Keys.Right || base.IsInputKey(keyData);
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Left && selected > 0) { Select(selected - 1); e.Handled = true; }
            else if (e.KeyCode == Keys.Right && selected < items.Length - 1) { Select(selected + 1); e.Handled = true; }
            base.OnKeyDown(e);
        }

        private void Select(int i)
        {
            if (i == selected) return;
            selected = i;
            Invalidate();
            EventHandler h = Changed;
            if (h != null) h(this, EventArgs.Empty);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF box = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            using (GraphicsPath path = Icons.Rounded(box, 10 * Sc))
            using (SolidBrush br = new SolidBrush(p.Surface2))
            using (Pen pen = new Pen(p.Border, Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            Font f = Fonts.Strong(13.5f * Sc);
            for (int i = 0; i < items.Length; i++)
            {
                RectangleF r = Segment(i);
                Color text = p.Muted;
                if (i == selected)
                {
                    using (GraphicsPath path = Icons.Rounded(r, 7 * Sc))
                    using (SolidBrush br = new SolidBrush(p.Orange))
                        g.FillPath(br, path);
                    text = p.OnOrange;
                }
                else if (i == hover)
                {
                    using (GraphicsPath path = Icons.Rounded(r, 7 * Sc))
                    using (SolidBrush br = new SolidBrush(p.HoverFill))
                        g.FillPath(br, path);
                    text = p.Text;
                }
                TextRenderer.DrawText(g, items[i], f, Rectangle.Round(r), text,
                    TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
            }
            if (ShowRing) Ring(g, RectangleF.Inflate(box, -1, -1), 10 * Sc);
        }
    }

    internal sealed class PillButton : Painted
    {
        private readonly bool primary;
        public bool Danger;

        public PillButton(float sc, string text, bool primary, EventHandler click) : this(sc, text, primary, click, 40) { }

        public PillButton(float sc, string text, bool primary, EventHandler click, int height) : base(sc)
        {
            this.primary = primary;
            Text = text;
            Font = Fonts.Strong((height < 38 ? 13f : 13.5f) * sc);
            Size s = TextRenderer.MeasureText(text, Font, Size.Empty, TextFormatFlags.NoPadding);
            Size = new Size(s.Width + D(height < 38 ? 28 : 36), D(height));
            if (click != null) Click += click;
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter) { OnClick(EventArgs.Empty); e.Handled = true; }
            base.OnKeyDown(e);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            Color fill = !Enabled ? p.HoverFill : Danger ? (Hover ? ControlPaint.Dark(p.Danger, 0.05f) : p.Danger) : primary ? (Hover ? p.OrangeHover : p.Orange) : (Hover ? p.HoverFill : p.Surface);
            using (GraphicsPath path = Icons.Rounded(r, 10 * Sc))
            using (SolidBrush br = new SolidBrush(fill))
            {
                g.FillPath(br, path);
                if (!primary && Enabled) using (Pen pen = new Pen(p.Border, Math.Max(1f, Sc))) g.DrawPath(pen, path);
            }
            TextRenderer.DrawText(g, Text, Font, ClientRectangle, !Enabled ? p.Faint : Danger ? Color.White : primary ? p.OnOrange : p.Text,
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
            if (ShowRing) Ring(g, RectangleF.Inflate(r, -1, -1), 10 * Sc);
        }
    }

    internal sealed class KeyBox : Painted
    {
        private HotkeySpec value;
        private string temp;
        public event EventHandler Changed;
        public event Action<bool> Recording;

        public KeyBox(float sc, HotkeySpec value) : base(sc)
        {
            this.value = value == null ? new HotkeySpec() : value.Clone();
            Size = new Size(D(176), D(40));
            TabStop = true;
        }

        public HotkeySpec Value
        {
            get { return value.Clone(); }
            set { this.value = value == null ? new HotkeySpec() : value.Clone(); Invalidate(); }
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (!Focused) Focus();
        }

        protected override void OnGotFocus(EventArgs e)
        {
            temp = L.T("recording");
            RaiseRecording(true);
            base.OnGotFocus(e);
        }

        protected override void OnLostFocus(EventArgs e)
        {
            temp = null;
            RaiseRecording(false);
            base.OnLostFocus(e);
        }

        private void RaiseRecording(bool on)
        {
            Action<bool> h = Recording;
            if (h != null) h(on);
        }

        protected override bool IsInputKey(Keys keyData) { return true; }

        protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
        {
            if (!Focused) return base.ProcessCmdKey(ref msg, keyData);
            Keys key = keyData & Keys.KeyCode;
            Keys mods = keyData & Keys.Modifiers;
            if (key == Keys.Tab && mods == Keys.None) return base.ProcessCmdKey(ref msg, keyData);
            Record(key, mods);
            return true;
        }

        private void Record(Keys key, Keys mods)
        {
            bool win = (Native.GetKeyState(0x5B) & 0x8000) != 0 || (Native.GetKeyState(0x5C) & 0x8000) != 0;
            bool modifierOnly = key == Keys.ControlKey || key == Keys.ShiftKey || key == Keys.Menu || key == Keys.LWin || key == Keys.RWin || key == Keys.None;
            if (modifierOnly)
            {
                string t = "";
                if ((mods & Keys.Control) != 0) t += "Ctrl + ";
                if ((mods & Keys.Alt) != 0) t += "Alt + ";
                if ((mods & Keys.Shift) != 0) t += L.T("keyShift") + " + ";
                if (win) t += "Win + ";
                temp = t.Length > 0 ? t + "..." : L.T("recording");
                Invalidate();
                return;
            }
            if (mods == Keys.None && !win)
            {
                if (key == Keys.Escape) { Done(); return; }
                if (key == Keys.Back || key == Keys.Delete) { Commit(new HotkeySpec()); return; }
                bool fkey = key >= Keys.F1 && key <= Keys.F24;
                if (!fkey && key != Keys.Pause && key != Keys.Scroll)
                {
                    temp = L.T("addModifier");
                    Invalidate();
                    return;
                }
            }
            HotkeySpec h = new HotkeySpec();
            h.Key = key;
            h.Ctrl = (mods & Keys.Control) != 0;
            h.Alt = (mods & Keys.Alt) != 0;
            h.Shift = (mods & Keys.Shift) != 0;
            h.Win = win;
            Commit(h);
        }

        private void Commit(HotkeySpec h)
        {
            value = h;
            temp = null;
            Invalidate();
            EventHandler ev = Changed;
            if (ev != null) ev(this, EventArgs.Empty);
            Done();
        }

        private void Done()
        {
            Form f = FindForm();
            if (f != null && f.ActiveControl == this) f.ActiveControl = null;
            temp = null;
            Invalidate();
        }

        protected override void OnKeyUp(KeyEventArgs e)
        {
            base.OnKeyUp(e);
            if (Focused && temp != null && (temp.EndsWith("...") || temp == L.T("addModifier")) && Control.ModifierKeys == Keys.None)
            {
                temp = L.T("recording");
                Invalidate();
            }
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(Sc, Sc, Width - 2 * Sc - 1, Height - 2 * Sc - 1);
            bool rec = Focused;
            using (GraphicsPath path = Icons.Rounded(r, 10 * Sc))
            using (SolidBrush br = new SolidBrush(rec ? p.OrangeSoft : (Hover ? p.HoverFill : p.Surface2)))
            using (Pen pen = new Pen(rec ? p.Orange : p.Border, rec ? 1.6f * Sc : Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            string text = rec && temp != null ? temp : value.Display();
            Color c = rec ? p.Text : (value.IsEmpty ? p.Faint : p.Text);
            TextRenderer.DrawText(g, text, Fonts.Strong(13.5f * Sc), ClientRectangle, c,
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis);
        }
    }

    internal sealed class TabPill : Painted
    {
        private readonly bool selected;

        public TabPill(float sc, string text, bool selected) : base(sc)
        {
            this.selected = selected;
            SetStyle(ControlStyles.Selectable, false);
            TabStop = false;
            Text = text;
            Font = Fonts.Strong(14f * sc);
            Size s = TextRenderer.MeasureText(text, Font, Size.Empty, TextFormatFlags.NoPadding);
            Size = new Size(s.Width + D(26), D(34));
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0, 0, Width - 1, Height - 1);
            if (selected || Hover)
            {
                using (GraphicsPath path = Icons.Rounded(r, 9 * Sc))
                using (SolidBrush br = new SolidBrush(selected ? p.OrangeSoft : p.HoverFill))
                    g.FillPath(br, path);
            }
            TextRenderer.DrawText(g, Text, Font, ClientRectangle, selected || Hover ? p.Text : p.Muted,
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
            if (selected)
            {
                float w = Width * 0.36f;
                using (GraphicsPath bar = Icons.Rounded(new RectangleF((Width - w) / 2f, Height - 4 * Sc, w, 3 * Sc), 1.5f * Sc))
                using (SolidBrush br = new SolidBrush(p.Orange))
                    g.FillPath(br, bar);
            }
        }
    }

    internal sealed class CloseButton : Painted
    {
        public CloseButton(float sc) : base(sc)
        {
            SetStyle(ControlStyles.Selectable, false);
            TabStop = false;
            Size = new Size(D(34), D(34));
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0, 0, Width - 1, Height - 1);
            if (Hover)
            {
                using (GraphicsPath path = Icons.Rounded(r, 9 * Sc))
                using (SolidBrush br = new SolidBrush(p.HoverFill))
                    g.FillPath(br, path);
            }
            Icons.DrawClose(g, r, Hover ? p.Text : p.Muted, 1.7f * Sc);
        }
    }

    internal sealed class StatusGlyph : Painted
    {
        private Mark mark = Mark.Free;

        public StatusGlyph(float sc) : base(sc)
        {
            SetStyle(ControlStyles.Selectable, false);
            TabStop = false;
            Cursor = Cursors.Default;
            Size = new Size(D(56), D(56));
        }

        public Mark Mark
        {
            get { return mark; }
            set { if (mark != value) { mark = value; Invalidate(); } }
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            Color circle = mark == Mark.Locked ? p.Orange : mark == Mark.Free ? p.OrangeSoft : p.HoverFill;
            Color glyph = mark == Mark.Locked ? p.OnOrange : mark == Mark.Free ? p.Orange : p.Faint;
            using (SolidBrush br = new SolidBrush(circle)) g.FillEllipse(br, 0, 0, Width - 1, Height - 1);
            float s = Width * 0.46f;
            Icons.DrawLock(g, new RectangleF((Width - s) / 2f, (Height - s) / 2f - Sc, s, s), glyph, mark != Mark.Locked, circle);
        }
    }

    internal sealed class ImageBox : Painted
    {
        private readonly Image image;

        public ImageBox(float sc, Image image) : base(sc)
        {
            this.image = image;
            SetStyle(ControlStyles.Selectable, false);
            TabStop = false;
            Cursor = Cursors.Default;
            Size = image.Size;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            g.DrawImage(image, 0, 0, image.Width, image.Height);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing) image.Dispose();
            base.Dispose(disposing);
        }
    }

    internal sealed class NovaLink : Painted
    {
        private readonly Image nova;
        private readonly string title, sub;

        public NovaLink(float sc, string title, string sub) : base(sc)
        {
            this.title = title;
            this.sub = sub;
            try
            {
                string f = System.IO.Path.Combine(Program.AssetsDir, "nova.png");
                if (System.IO.File.Exists(f)) nova = Image.FromStream(new System.IO.MemoryStream(System.IO.File.ReadAllBytes(f)));
            }
            catch { nova = null; }
            AccessibleName = "novafox.fr";
            int tw = Math.Max(TextRenderer.MeasureText(title, Fonts.Strong(14.5f * sc), Size.Empty, TextFormatFlags.NoPadding).Width,
                TextRenderer.MeasureText(sub, Fonts.Body(12.5f * sc), Size.Empty, TextFormatFlags.NoPadding).Width);
            Size = new Size(D(14) + D(36) + D(12) + tw + D(22), D(62));
            Click += delegate { Program.OpenPath("https://novafox.fr"); };
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter) { OnClick(EventArgs.Empty); e.Handled = true; }
            base.OnKeyDown(e);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            using (GraphicsPath path = Icons.Rounded(r, 14 * Sc))
            using (SolidBrush br = new SolidBrush(Hover ? p.Surface2 : p.Surface))
            using (Pen pen = new Pen(Hover ? p.Orange : p.Border, Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            RectangleF ib = new RectangleF(D(14), (Height - D(36)) / 2f, D(36), D(36));
            if (nova != null)
            {
                g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                g.DrawImage(nova, ib);
            }
            int tx = (int)ib.Right + D(12);
            TextRenderer.DrawText(g, title, Fonts.Strong(14.5f * Sc), new Rectangle(tx, D(11), Width - tx - D(10), D(22)), p.Text,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.VerticalCenter);
            TextRenderer.DrawText(g, sub, Fonts.Body(12.5f * Sc), new Rectangle(tx, D(32), Width - tx - D(10), D(20)), p.Muted,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.VerticalCenter);
            if (ShowRing) Ring(g, RectangleF.Inflate(r, -1, -1), 14 * Sc);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing && nova != null) nova.Dispose();
            base.Dispose(disposing);
        }
    }
}
'@,
@'
using System;
using System.Drawing;
using System.Windows.Forms;

namespace Hemfold
{
    internal static class Dialogs
    {
        public static bool Confirm(IWin32Window owner, string title, string text, string action, bool danger)
        {
            using (Form f = Build(owner, title, text, action, L.T("cancel"), danger))
            {
                if (owner == null) { f.StartPosition = FormStartPosition.CenterScreen; f.ShowInTaskbar = true; }
                return f.ShowDialog(owner) == DialogResult.OK;
            }
        }

        public static void Info(IWin32Window owner, string title, string text)
        {
            using (Form f = Build(owner, title, text, "OK", null, false))
            {
                if (owner == null) { f.StartPosition = FormStartPosition.CenterScreen; f.ShowInTaskbar = true; }
                f.ShowDialog(owner);
            }
        }

        public static Form Build(IWin32Window owner, string title, string text, string action, string cancel, bool danger)
        {
            MonitorInfo m = Monitors.AtCursor();
            float sc = m == null ? 1f : m.Dpi / 96f;
            Func<float, int> D = delegate(float v) { return (int)Math.Round(v * sc); };
            Palette p = Theme.P;
            Form f = new DialogShell();
            f.Text = "Hemfold";
            f.BackColor = p.Bg;
            f.Icon = Icons.MakeIcon(Math.Max(32, D(32)), Mark.Free);
            int w = D(440), pad = D(26);
            Label t = Ui.Text(title, Fonts.Head(19f * sc), p.Text, p.Bg);
            t.Location = new Point(pad, D(24));
            t.MaximumSize = new Size(w - 2 * pad, 0);
            f.Controls.Add(t);
            Label b = Ui.Text(text, Fonts.Body(14f * sc), p.Muted, p.Bg);
            b.Location = new Point(pad, t.Top + t.PreferredHeight + D(10));
            b.MaximumSize = new Size(w - 2 * pad, 0);
            f.Controls.Add(b);
            int y = b.Top + b.PreferredHeight + D(26);
            PillButton ok = new PillButton(sc, action, true, delegate { f.DialogResult = DialogResult.OK; f.Close(); });
            if (danger) ok.Danger = true;
            ok.Location = new Point(w - pad - ok.Width, y);
            f.Controls.Add(ok);
            if (cancel != null)
            {
                PillButton no = new PillButton(sc, cancel, false, delegate { f.DialogResult = DialogResult.Cancel; f.Close(); });
                no.Location = new Point(ok.Left - D(10) - no.Width, y);
                f.Controls.Add(no);
            }
            f.ClientSize = new Size(w, ok.Bottom + D(24));
            f.StartPosition = owner == null ? FormStartPosition.CenterScreen : FormStartPosition.CenterParent;
            f.ActiveControl = ok;
            return f;
        }
    }

    internal class DialogShell : Form
    {
        public DialogShell()
        {
            FormBorderStyle = FormBorderStyle.None;
            AutoScaleMode = AutoScaleMode.None;
            ShowInTaskbar = false;
            KeyPreview = true;
            DoubleBuffered = true;
        }

        protected override CreateParams CreateParams
        {
            get
            {
                CreateParams cp = base.CreateParams;
                cp.ClassStyle |= 0x20000;
                return cp;
            }
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            Frame.Apply(Handle);
        }

        protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
        {
            if (keyData == Keys.Escape) { DialogResult = DialogResult.Cancel; Close(); return true; }
            return base.ProcessCmdKey(ref msg, keyData);
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (e.Button != MouseButtons.Left) return;
            Native.ReleaseCapture();
            Native.SendMessage(Handle, Native.WM_NCLBUTTONDOWN, new IntPtr(Native.HTCAPTION), IntPtr.Zero);
        }
    }

    internal static class Frame
    {
        public static void Apply(IntPtr hwnd)
        {
            try
            {
                int round = 2;
                Native.DwmSetWindowAttribute(hwnd, 33, ref round, 4);
                Color c = Theme.P.Border;
                int colorRef = c.R | (c.G << 8) | (c.B << 16);
                Native.DwmSetWindowAttribute(hwnd, 34, ref colorRef, 4);
            }
            catch { }
        }
    }
}
'@,
@'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using Microsoft.Win32;

namespace Hemfold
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

        private Target target;

        public bool Locked { get; private set; }
        public string Device { get; private set; }
        public int ScreenNumber { get; private set; }
        public string WindowName { get { return target == null ? null : target.Name; } }
        public bool OnWindow { get { return target != null; } }
        public string Failure { get; private set; }
        public event EventHandler Changed;

        public Fence()
        {
            guard.Interval = 150;
            guard.Tick += delegate { Guard(); };
            SystemEvents.DisplaySettingsChanged += OnDisplayChanged;
        }

        public void Toggle(bool window, bool noTop)
        {
            if (Locked) Release(); else if (window) LockWindow(noTop); else LockHere();
        }

        public bool LockWindow(bool noTop)
        {
            Failure = null;
            Target t = Target.Pick(noTop);
            RECT r;
            if (t == null || !t.Area(out r))
            {
                Failure = "noWindow";
                Log.Warn("No window to lock to");
                return false;
            }
            target = t;
            area = r;
            Device = null;
            ScreenNumber = 0;
            Locked = true;
            Native.ClipCursor(ref area);
            guard.Start();
            Log.Info("Locked to window " + t.Name + " " + r + (noTop ? " without its top bar" : ""));
            Raise();
            return true;
        }

        public bool LockHere()
        {
            Failure = null;
            target = null;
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
            target = null;
            guard.Stop();
            Native.ReleaseClip(IntPtr.Zero);
            Log.Info("Released");
            Raise();
        }

        internal void PretendWindow(string name)
        {
            target = new Target();
            target.Name = name;
            Locked = true;
        }

        internal void Pretend(MonitorInfo m)
        {
            target = null;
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

        internal void Guard()
        {
            if (!Locked) return;
            if (target != null)
            {
                RECT now;
                if (!target.Area(out now))
                {
                    Log.Info("The window " + target.Name + " was closed or minimized, releasing");
                    Release();
                    return;
                }
                if (now.Left != area.Left || now.Top != area.Top || now.Right != area.Right || now.Bottom != area.Bottom)
                {
                    area = now;
                    Native.ClipCursor(ref area);
                    return;
                }
            }
            RECT current;
            if (!Native.GetClipCursor(out current)) return;
            if (!area.Contains(current)) Native.ClipCursor(ref area);
        }

        private void OnDisplayChanged(object sender, EventArgs e)
        {
            if (!Locked || target != null) return;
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
'@,
@'
using System;
using System.Collections.Generic;
using System.Windows.Forms;

namespace Hemfold
{
    internal sealed class HotkeySpec
    {
        public Keys Key;
        public bool Ctrl, Alt, Shift, Win;

        public bool IsEmpty { get { return Key == Keys.None; } }

        public HotkeySpec Clone() { return (HotkeySpec)MemberwiseClone(); }

        public uint Modifiers
        {
            get
            {
                uint m = 0;
                if (Ctrl) m |= Native.MOD_CONTROL;
                if (Alt) m |= Native.MOD_ALT;
                if (Shift) m |= Native.MOD_SHIFT;
                if (Win) m |= Native.MOD_WIN;
                return m;
            }
        }

        public string Serialize()
        {
            if (IsEmpty) return "";
            List<string> parts = new List<string>();
            if (Ctrl) parts.Add("Ctrl");
            if (Alt) parts.Add("Alt");
            if (Shift) parts.Add("Shift");
            if (Win) parts.Add("Win");
            parts.Add(Key.ToString());
            return string.Join("+", parts.ToArray());
        }

        public static HotkeySpec Parse(string text)
        {
            HotkeySpec h = new HotkeySpec();
            if (string.IsNullOrEmpty(text)) return h;
            foreach (string raw in text.Split('+'))
            {
                string part = raw.Trim();
                switch (part.ToLowerInvariant())
                {
                    case "ctrl": h.Ctrl = true; break;
                    case "alt": h.Alt = true; break;
                    case "shift": h.Shift = true; break;
                    case "win": h.Win = true; break;
                    default:
                        Keys k;
                        if (Enum.TryParse(part, true, out k)) h.Key = k;
                        break;
                }
            }
            return h;
        }

        public string Display()
        {
            if (IsEmpty) return L.T("none");
            List<string> parts = new List<string>();
            if (Ctrl) parts.Add("Ctrl");
            if (Alt) parts.Add("Alt");
            if (Shift) parts.Add(L.T("keyShift"));
            if (Win) parts.Add("Win");
            parts.Add(KeyName(Key));
            return string.Join(" + ", parts.ToArray());
        }

        public static string KeyName(Keys k)
        {
            if (k >= Keys.D0 && k <= Keys.D9) return ((int)(k - Keys.D0)).ToString();
            if (k >= Keys.NumPad0 && k <= Keys.NumPad9) return "Num " + (int)(k - Keys.NumPad0);
            switch (k)
            {
                case Keys.Space: return L.T("keySpace");
                case Keys.Return: return "Enter";
                case Keys.PageUp: return "Page Up";
                case Keys.PageDown: return "Page Down";
                case Keys.Escape: return "Esc";
                case Keys.Back: return "Backspace";
                case Keys.Delete: return "Del";
                case Keys.Insert: return "Ins";
                case Keys.Oemcomma: return ",";
                case Keys.OemPeriod: return ".";
                case Keys.OemMinus: return "-";
                case Keys.Oemplus: return "=";
                case Keys.Multiply: return "Num *";
                case Keys.Add: return "Num +";
                case Keys.Subtract: return "Num -";
                case Keys.Divide: return "Num /";
                case Keys.Scroll: return "Scroll Lock";
                case Keys.Pause: return "Pause";
                default: return k.ToString();
            }
        }
    }

    internal sealed class HotkeyWindow : NativeWindow, IDisposable
    {
        private bool registered;
        public event Action Pressed;

        public HotkeyWindow()
        {
            CreateHandle(new CreateParams());
        }

        public bool Register(HotkeySpec h)
        {
            Unregister();
            if (h == null || h.IsEmpty) return true;
            registered = Native.RegisterHotKey(Handle, 1, h.Modifiers | Native.MOD_NOREPEAT, (uint)h.Key);
            return registered;
        }

        public void Unregister()
        {
            if (registered) Native.UnregisterHotKey(Handle, 1);
            registered = false;
        }

        protected override void WndProc(ref Message m)
        {
            if (m.Msg == Native.WM_HOTKEY)
            {
                Action a = Pressed;
                if (a != null)
                {
                    try { a(); }
                    catch (Exception ex) { Log.Error("Shortcut: " + ex); }
                }
                return;
            }
            base.WndProc(ref m);
        }

        public void Dispose()
        {
            Unregister();
            DestroyHandle();
        }
    }
}
'@,
@'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

namespace Hemfold
{
    internal enum Mark { Locked, Free, Off }

    internal static class Icons
    {
        private static readonly PointF[] Arrow =
        {
            new PointF(0f, 0f), new PointF(0f, 0.80f), new PointF(0.22f, 0.62f), new PointF(0.37f, 0.95f),
            new PointF(0.50f, 0.89f), new PointF(0.35f, 0.57f), new PointF(0.62f, 0.57f)
        };

        public static GraphicsPath Rounded(RectangleF r, float radius)
        {
            GraphicsPath p = new GraphicsPath();
            float d = Math.Min(radius * 2, Math.Min(r.Width, r.Height));
            if (d <= 0.5f) { p.AddRectangle(r); return p; }
            p.AddArc(r.X, r.Y, d, d, 180, 90);
            p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
            p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
            p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
            p.CloseFigure();
            return p;
        }

        public static void Smooth(Graphics g)
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
        }

        public static Bitmap App(int size, Mark mark)
        {
            Bitmap b = new Bitmap(size, size, PixelFormat.Format32bppArgb);
            using (Graphics g = Graphics.FromImage(b))
            {
                Smooth(g);
                g.Clear(Color.Transparent);
                float s = size;
                using (GraphicsPath bg = Rounded(new RectangleF(0, 0, s, s), s * 0.22f))
                using (SolidBrush br = new SolidBrush(Theme.Charcoal))
                    g.FillPath(br, bg);

                RectangleF screen = new RectangleF(s * 0.16f, s * 0.2f, s * 0.68f, s * 0.52f);
                float stroke = Math.Max(1.3f, s * 0.08f);
                Color frame = mark == Mark.Off ? Theme.Grey : Theme.Orange;

                if (mark == Mark.Locked)
                {
                    using (GraphicsPath p = Rounded(screen, s * 0.1f))
                    using (SolidBrush br = new SolidBrush(frame))
                        g.FillPath(br, p);
                    float h = s * 0.36f;
                    DrawArrow(g, s * 0.5f - h * 0.28f, screen.Y + (screen.Height - h * 0.95f) / 2f, h, Theme.Charcoal, Color.Empty, 0);
                }
                else
                {
                    RectangleF inner = RectangleF.Inflate(screen, -stroke / 2f, -stroke / 2f);
                    using (GraphicsPath p = Rounded(inner, s * 0.08f))
                    using (Pen pen = new Pen(frame, stroke))
                        g.DrawPath(pen, p);
                    float h = s * 0.4f;
                    Color fill = mark == Mark.Off ? Theme.Grey : Theme.OffWhite;
                    DrawArrow(g, s * 0.58f, s * 0.5f, h, fill, Theme.Charcoal, Math.Max(1f, s * 0.05f));
                }
            }
            return b;
        }

        private static void DrawArrow(Graphics g, float x, float y, float h, Color fill, Color edge, float edgeWidth)
        {
            PointF[] pts = new PointF[Arrow.Length];
            for (int i = 0; i < Arrow.Length; i++) pts[i] = new PointF(x + Arrow[i].X * h, y + Arrow[i].Y * h);
            if (edgeWidth > 0)
            {
                using (Pen pen = new Pen(edge, edgeWidth * 2))
                {
                    pen.LineJoin = LineJoin.Round;
                    g.DrawPolygon(pen, pts);
                }
            }
            using (SolidBrush br = new SolidBrush(fill)) g.FillPolygon(br, pts);
        }

        public static Icon MakeIcon(int size, Mark mark)
        {
            using (Bitmap bmp = App(size, mark))
            {
                IntPtr h = bmp.GetHicon();
                try
                {
                    using (Icon tmp = Icon.FromHandle(h)) return (Icon)tmp.Clone();
                }
                finally { Native.DestroyIcon(h); }
            }
        }

        public static void DrawLock(Graphics g, RectangleF r, Color c, bool open, Color hole)
        {
            float w = r.Width, h = r.Height;
            float stroke = Math.Max(1.2f, w * 0.12f);
            RectangleF body = new RectangleF(r.X + w * 0.17f, r.Y + h * 0.46f, w * 0.66f, h * 0.46f);
            float sw = w * 0.4f;
            float sx = r.X + (w - sw) / 2f;
            float lift = open ? h * 0.12f : 0f;
            float top = r.Y + h * 0.1f - lift;
            RectangleF arc = new RectangleF(sx, top, sw, sw);
            float mid = top + sw / 2f;
            using (Pen pen = new Pen(c, stroke))
            using (GraphicsPath path = new GraphicsPath())
            {
                pen.StartCap = LineCap.Round;
                pen.EndCap = LineCap.Round;
                if (open) path.AddLine(sx, mid + h * 0.06f, sx, mid);
                else path.AddLine(sx, body.Y + stroke * 0.5f, sx, mid);
                path.AddArc(arc, 180, 180);
                path.AddLine(sx + sw, mid, sx + sw, body.Y + stroke * 0.5f);
                g.DrawPath(pen, path);
            }
            using (GraphicsPath p = Rounded(body, w * 0.12f))
            using (SolidBrush br = new SolidBrush(c))
                g.FillPath(br, p);
            if (hole.A > 0)
            {
                float d = w * 0.13f;
                using (SolidBrush br = new SolidBrush(hole))
                    g.FillEllipse(br, body.X + (body.Width - d) / 2f, body.Y + (body.Height - d) / 2f, d, d);
            }
        }

        public static void DrawClose(Graphics g, RectangleF r, Color c, float width)
        {
            float d = r.Width * 0.22f;
            float cx = r.X + r.Width / 2f, cy = r.Y + r.Height / 2f;
            using (Pen pen = new Pen(c, width))
            {
                pen.StartCap = LineCap.Round;
                pen.EndCap = LineCap.Round;
                g.DrawLine(pen, cx - d, cy - d, cx + d, cy + d);
                g.DrawLine(pen, cx + d, cy - d, cx - d, cy + d);
            }
        }
    }
}
'@,
@'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Management;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;
using Microsoft.Win32;

namespace Hemfold
{
    internal static class Install
    {
        private static string KeyName { get { return Program.Test ? "Hemfold-Test" : "Hemfold"; } }
        private static string UninstallKey { get { return @"Software\Microsoft\Windows\CurrentVersion\Uninstall\" + KeyName; } }

        public static string LocalDir
        {
            get { return Program.Test ? Path.Combine(Program.DataDir, "local") : Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Hemfold"); }
        }

        public static string DefaultTarget
        {
            get
            {
                string env = Environment.GetEnvironmentVariable("HEMFOLD_INSTALL");
                if (!string.IsNullOrEmpty(env)) return env;
                return Path.Combine(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs"), "Hemfold");
            }
        }

        private static string FlagPath { get { return Path.Combine(LocalDir, "install.ini"); } }
        public static string IconPath { get { return Path.Combine(LocalDir, "Hemfold.ico"); } }

        private static string Folder(Environment.SpecialFolder f, string test)
        {
            if (!Program.Test) return Environment.GetFolderPath(f);
            string dir = Path.Combine(Program.DataDir, test);
            Directory.CreateDirectory(dir);
            return dir;
        }

        public static string DesktopPath { get { return Path.Combine(Folder(Environment.SpecialFolder.DesktopDirectory, "test-desktop"), "Hemfold.lnk"); } }
        public static string StartMenuPath { get { return Path.Combine(Folder(Environment.SpecialFolder.Programs, "test-menu"), "Hemfold.lnk"); } }

        public static string InstalledFolder
        {
            get
            {
                try
                {
                    using (RegistryKey k = Registry.CurrentUser.OpenSubKey(UninstallKey))
                    {
                        string loc = k == null ? null : k.GetValue("InstallLocation") as string;
                        if (!string.IsNullOrEmpty(loc) && Directory.Exists(loc)) return loc;
                    }
                }
                catch { }
                return null;
            }
        }

        private static bool Same(string a, string b)
        {
            if (a == null || b == null) return false;
            try { return string.Equals(Path.GetFullPath(a).TrimEnd('\\'), Path.GetFullPath(b).TrimEnd('\\'), StringComparison.OrdinalIgnoreCase); }
            catch { return false; }
        }

        public static bool IsInstalledCopy { get { return Same(Program.AppRoot, InstalledFolder); } }

        public static bool NeedsWelcome { get { return !IsInstalledCopy && !File.Exists(FlagPath); } }

        public static void MarkAsked()
        {
            try
            {
                Directory.CreateDirectory(LocalDir);
                File.WriteAllText(FlagPath, "asked=" + DateTime.Now.ToString("o") + Environment.NewLine + "script=" + (Program.Script ?? "") + Environment.NewLine);
            }
            catch (Exception ex) { Log.Warn("Install flag: " + ex.Message); }
        }

        public static string CopyTo(string target)
        {
            if (Same(target, Program.AppRoot)) return Program.Script;
            string src = Program.AppRoot;
            Directory.CreateDirectory(Path.Combine(target, "app"));
            File.Copy(Path.Combine(src, "Hemfold.cmd"), Path.Combine(target, "Hemfold.cmd"), true);
            File.Copy(Program.Script, Path.Combine(Path.Combine(target, "app"), "Hemfold.ps1"), true);
            CopyDir(Path.Combine(src, "assets"), Path.Combine(target, "assets"), true);
            string settings = Path.Combine(Program.DataDir, "settings.ini");
            Directory.CreateDirectory(Path.Combine(target, "data"));
            string dst = Path.Combine(Path.Combine(target, "data"), "settings.ini");
            if (File.Exists(settings) && !File.Exists(dst)) File.Copy(settings, dst);
            ClearWebMark(target);
            Log.Info("Installed to " + target);
            return Path.Combine(Path.Combine(target, "app"), "Hemfold.ps1");
        }

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] private static extern bool DeleteFileW(string path);

        public static void ClearWebMark(string dir)
        {
            try
            {
                foreach (string f in Directory.GetFiles(dir, "*", SearchOption.AllDirectories)) DeleteFileW(f + ":Zone.Identifier");
            }
            catch (Exception ex) { Log.Warn("Web mark: " + ex.Message); }
        }

        private static void CopyDir(string from, string to, bool overwrite)
        {
            if (!Directory.Exists(from)) return;
            Directory.CreateDirectory(to);
            foreach (string f in Directory.GetFiles(from))
            {
                string name = Path.GetFileName(f);
                if (name.EndsWith(".tmp")) continue;
                string d = Path.Combine(to, name);
                if (overwrite || !File.Exists(d)) File.Copy(f, d, true);
            }
            foreach (string d in Directory.GetDirectories(from)) CopyDir(d, Path.Combine(to, Path.GetFileName(d)), overwrite);
        }

        public static void Register(string target, string script)
        {
            try
            {
                WriteIcon(IconPath);
                string ico = Path.Combine(Path.Combine(target, "assets"), "icon.ico");
                using (RegistryKey k = Registry.CurrentUser.CreateSubKey(UninstallKey))
                {
                    k.SetValue("DisplayName", Program.Test ? "Hemfold (test)" : "Hemfold");
                    k.SetValue("DisplayVersion", Program.Version);
                    k.SetValue("Publisher", "NovaFox");
                    k.SetValue("DisplayIcon", File.Exists(ico) ? ico : IconPath);
                    k.SetValue("InstallLocation", target);
                    k.SetValue("UninstallString", "\"" + Program.LauncherExe + "\" " + Program.ArgsFor(script) + " --uninstall");
                    k.SetValue("NoModify", 1, RegistryValueKind.DWord);
                    k.SetValue("NoRepair", 1, RegistryValueKind.DWord);
                    k.SetValue("EstimatedSize", 1024, RegistryValueKind.DWord);
                }
                Log.Info("Registered in Apps");
            }
            catch (Exception ex) { Log.Warn("Register: " + ex.Message); }
        }

        public static void Shortcuts(bool desktop, bool startMenu, string script, string root)
        {
            if (desktop) Create(DesktopPath, script, root); else Remove(DesktopPath);
            if (startMenu) Create(StartMenuPath, script, root); else Remove(StartMenuPath);
        }

        public static void RefreshShortcuts()
        {
            if (!IsInstalledCopy) return;
            try
            {
                if (File.Exists(DesktopPath)) Create(DesktopPath, Program.Script, Program.AppRoot);
                if (File.Exists(StartMenuPath)) Create(StartMenuPath, Program.Script, Program.AppRoot);
            }
            catch (Exception ex) { Log.Warn("Shortcut refresh: " + ex.Message); }
        }

        public static void Launch(string script)
        {
            Spawn("\"" + Program.LauncherExe + "\" " + Program.ArgsFor(script) + " --wait", Path.GetDirectoryName(Path.GetDirectoryName(script)));
            Log.Info("Started installed copy: " + script);
        }

        private static void Spawn(string commandLine, string dir)
        {
            try
            {
                using (ManagementClass mc = new ManagementClass("Win32_Process"))
                {
                    object[] a = { commandLine, dir, null, null };
                    mc.InvokeMethod("Create", a);
                    return;
                }
            }
            catch (Exception ex) { Log.Warn("WMI start: " + ex.Message); }
            ProcessStartInfo psi = new ProcessStartInfo("cmd.exe", "/c start \"\" " + commandLine);
            psi.UseShellExecute = false;
            psi.CreateNoWindow = true;
            psi.WorkingDirectory = dir;
            Process.Start(psi);
        }

        public static void Uninstall()
        {
            string folder = InstalledFolder;
            try { Remove(DesktopPath); } catch (Exception ex) { Log.Warn(ex.Message); }
            try { Remove(StartMenuPath); } catch (Exception ex) { Log.Warn(ex.Message); }
            Startup.Remove();
            try { Registry.CurrentUser.DeleteSubKeyTree(UninstallKey, false); } catch (Exception ex) { Log.Warn(ex.Message); }
            Log.Info("Uninstalled" + (folder != null ? " from " + folder : ""));
            List<string> targets = new List<string>();
            if (folder != null) targets.Add(folder);
            targets.Add(LocalDir);
            StringBuilder list = new StringBuilder();
            foreach (string t in targets) list.Append(list.Length > 0 ? "," : "").Append("'").Append(t.Replace("'", "''")).Append("'");
            string cmd = "$p = " + Process.GetCurrentProcess().Id + "; try { Wait-Process -Id $p -Timeout 60 -ErrorAction SilentlyContinue } catch { }; Start-Sleep -Milliseconds 800; " +
                         "foreach ($f in @(" + list + ")) { for ($i = 0; $i -lt 20 -and (Test-Path -LiteralPath $f); $i++) { Remove-Item -LiteralPath $f -Recurse -Force -ErrorAction SilentlyContinue; Start-Sleep -Milliseconds 500 } }";
            string encoded = Convert.ToBase64String(Encoding.Unicode.GetBytes(cmd));
            Spawn("\"" + Program.LauncherExe + "\" --headless \"" + Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe") +
                  "\" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -EncodedCommand " + encoded, Path.GetTempPath());
        }

        private static void Remove(string lnk)
        {
            if (!File.Exists(lnk)) return;
            File.Delete(lnk);
            Log.Info("Shortcut removed: " + lnk);
        }

        private static void Create(string lnk, string script, string root)
        {
            Directory.CreateDirectory(LocalDir);
            WriteIcon(IconPath);
            Type t = Type.GetTypeFromProgID("WScript.Shell");
            object shell = Activator.CreateInstance(t);
            try
            {
                object sc = t.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, shell, new object[] { lnk });
                Type st = sc.GetType();
                st.InvokeMember("TargetPath", BindingFlags.SetProperty, null, sc, new object[] { Program.LauncherExe });
                st.InvokeMember("Arguments", BindingFlags.SetProperty, null, sc, new object[] { Program.ArgsFor(script) });
                st.InvokeMember("WorkingDirectory", BindingFlags.SetProperty, null, sc, new object[] { root });
                st.InvokeMember("Description", BindingFlags.SetProperty, null, sc, new object[] { "Hemfold" });
                st.InvokeMember("WindowStyle", BindingFlags.SetProperty, null, sc, new object[] { 7 });
                st.InvokeMember("IconLocation", BindingFlags.SetProperty, null, sc, new object[] { IconPath + ",0" });
                st.InvokeMember("Save", BindingFlags.InvokeMethod, null, sc, null);
                Marshal.FinalReleaseComObject(sc);
            }
            finally { Marshal.FinalReleaseComObject(shell); }
            Log.Info("Shortcut created: " + lnk);
        }

        public static void WriteIcon(string path)
        {
            int[] sizes = { 16, 20, 24, 32, 48, 64, 256 };
            List<byte[]> images = new List<byte[]>();
            foreach (int s in sizes)
                using (Bitmap b = Icons.App(s, Mark.Free))
                using (MemoryStream ms = new MemoryStream())
                {
                    b.Save(ms, ImageFormat.Png);
                    images.Add(ms.ToArray());
                }
            Directory.CreateDirectory(Path.GetDirectoryName(path));
            using (BinaryWriter w = new BinaryWriter(File.Create(path)))
            {
                w.Write((short)0);
                w.Write((short)1);
                w.Write((short)sizes.Length);
                int offset = 6 + 16 * sizes.Length;
                for (int i = 0; i < sizes.Length; i++)
                {
                    byte dim = (byte)(sizes[i] >= 256 ? 0 : sizes[i]);
                    w.Write(dim);
                    w.Write(dim);
                    w.Write((short)0);
                    w.Write((short)1);
                    w.Write((short)32);
                    w.Write(images[i].Length);
                    w.Write(offset);
                    offset += images[i].Length;
                }
                foreach (byte[] img in images) w.Write(img);
            }
        }

        public static void WriteStoreImages(string dir)
        {
            Directory.CreateDirectory(dir);
            Tile(dir, "StoreLogo.png", 50, 50, 1f);
            Tile(dir, "Square44x44Logo.png", 44, 44, 1f);
            foreach (int s in new[] { 16, 20, 24, 30, 32, 36, 40, 48, 60, 64, 72, 80, 96, 256 })
            {
                Tile(dir, "Square44x44Logo.targetsize-" + s + ".png", s, s, 1f);
                Tile(dir, "Square44x44Logo.targetsize-" + s + "_altform-unplated.png", s, s, 1f);
                Tile(dir, "Square44x44Logo.targetsize-" + s + "_altform-lightunplated.png", s, s, 1f);
            }
            Tile(dir, "SmallTile.png", 71, 71, 0.8f);
            Tile(dir, "Square150x150Logo.png", 150, 150, 0.66f);
            Tile(dir, "Wide310x150Logo.png", 310, 150, 0.66f);
            Tile(dir, "LargeTile.png", 310, 310, 0.66f);
            Tile(dir, "SplashScreen.png", 620, 300, 0.5f);
        }

        private static void Tile(string dir, string name, int w, int h, float part)
        {
            int s = (int)Math.Round(Math.Min(w, h) * part);
            using (Bitmap b = new Bitmap(w, h, System.Drawing.Imaging.PixelFormat.Format32bppArgb))
            using (Graphics g = Graphics.FromImage(b))
            using (Bitmap icon = Icons.App(s, Mark.Free))
            {
                g.Clear(Color.Transparent);
                Icons.Smooth(g);
                g.DrawImage(icon, (w - s) / 2, (h - s) / 2, s, s);
                b.Save(Path.Combine(dir, name), System.Drawing.Imaging.ImageFormat.Png);
            }
        }

        public static void WriteAssets(string dir)
        {
            Directory.CreateDirectory(dir);
            using (Bitmap b = Icons.App(256, Mark.Free)) b.Save(Path.Combine(dir, "logo.png"), ImageFormat.Png);
            WriteIcon(Path.Combine(dir, "icon.ico"));
        }
    }

    internal sealed class WelcomeForm : DialogShell
    {
        private readonly Settings cfg;
        private readonly float sc;
        private OptionRow installRow, hereRow;
        private Label pathLabel;
        private PillButton change, go;
        private Toggle desktop, startMenu, startup;
        private string target = Install.DefaultTarget;
        private bool install = true;
        public string InstalledScript;

        public static DialogResult Ask(Settings cfg, out string installed)
        {
            using (WelcomeForm f = new WelcomeForm(cfg))
            {
                f.StartPosition = FormStartPosition.CenterScreen;
                f.ShowInTaskbar = true;
                DialogResult r = f.ShowDialog();
                installed = f.InstalledScript;
                return r;
            }
        }

        public WelcomeForm(Settings cfg)
        {
            this.cfg = cfg;
            MonitorInfo m = Monitors.AtCursor();
            sc = m == null ? 1f : m.Dpi / 96f;
            Text = "Hemfold";
            Icon = Icons.MakeIcon(Math.Max(32, D(32)), Mark.Free);
            BackColor = Theme.P.Bg;
            Build();
        }

        private int D(float v) { return (int)Math.Round(v * sc); }

        private void Build()
        {
            Palette p = Theme.P;
            int w = D(560), pad = D(28), cw = w - 2 * pad;
            ImageBox logo = new ImageBox(sc, Icons.App(D(60), Mark.Free));
            logo.Location = new Point(pad, D(28));
            Controls.Add(logo);
            CloseButton close = new CloseButton(sc);
            close.Location = new Point(w - D(15) - close.Width, D(15));
            close.Click += delegate { DialogResult = DialogResult.Cancel; Close(); };
            Controls.Add(close);
            Label title = Ui.Text(L.T("wTitle"), Fonts.Head(22f * sc), p.Text, p.Bg);
            Label sub = Ui.Text(L.T("wSub"), Fonts.Body(14f * sc), p.Muted, p.Bg);
            int tx = logo.Right + D(18);
            int block = title.PreferredHeight + D(2) + sub.PreferredHeight;
            title.Location = new Point(tx, logo.Top + (logo.Height - block) / 2);
            sub.Location = new Point(tx + D(1), title.Top + title.PreferredHeight + D(2));
            Controls.Add(title);
            Controls.Add(sub);

            installRow = new OptionRow(sc, L.T("wInstall"), L.T("wInstallText"), true);
            installRow.Bounds = new Rectangle(pad, logo.Bottom + D(26), cw, D(122));
            installRow.Click += delegate { Pick(true); };
            Controls.Add(installRow);
            pathLabel = Ui.Text(target, Fonts.Body(12.5f * sc), p.Text, p.Surface);
            pathLabel.AutoSize = false;
            pathLabel.AutoEllipsis = true;
            change = new PillButton(sc, L.T("change"), false, delegate { ChangeTarget(); }, 34);
            change.Location = new Point(cw - D(16) - change.Width, D(74));
            pathLabel.Bounds = new Rectangle(D(50), change.Top + (change.Height - D(20)) / 2, change.Left - D(62), D(20));
            pathLabel.Click += delegate { Pick(true); };
            installRow.Controls.Add(pathLabel);
            installRow.Controls.Add(change);

            hereRow = new OptionRow(sc, L.T("wHere"), L.T("wHereText"), false);
            hereRow.Bounds = new Rectangle(pad, installRow.Bottom + D(10), cw, D(74));
            hereRow.Click += delegate { Pick(false); };
            Controls.Add(hereRow);

            Card card = new Card(sc);
            int row = D(54);
            card.Bounds = new Rectangle(pad, hereRow.Bottom + D(18), cw, row * 3);
            desktop = new Toggle(sc, true);
            startMenu = new Toggle(sc, true);
            startup = new Toggle(sc, cfg.StartWithWindows);
            string[] keys = { "wDesktop", "wStartMenu", "startup" };
            Toggle[] toggles = { desktop, startMenu, startup };
            for (int i = 0; i < 3; i++)
            {
                if (i > 0) card.Dividers.Add(row * i);
                Label t = Ui.Text(L.T(keys[i]), Fonts.Strong(14f * sc), p.Text, p.Surface);
                t.Location = new Point(D(20), row * i + (row - t.PreferredHeight) / 2);
                toggles[i].Location = new Point(cw - D(20) - toggles[i].Width, row * i + (row - toggles[i].Height) / 2);
                card.Controls.Add(t);
                card.Controls.Add(toggles[i]);
            }
            Controls.Add(card);

            go = new PillButton(sc, L.T("wContinue"), true, delegate { Confirm(); }, 44);
            go.Location = new Point(pad + cw - go.Width, card.Bottom + D(24));
            Controls.Add(go);
            Label version = Ui.Text(L.F("versionLabel", Program.Version), Fonts.Body(13f * sc), p.Muted, p.Bg);
            version.Location = new Point(pad + D(2), go.Top + (go.Height - version.PreferredHeight) / 2);
            Controls.Add(version);
            ClientSize = new Size(w, go.Bottom + D(26));
            ActiveControl = go;
        }

        private void Pick(bool inst)
        {
            install = inst;
            installRow.Selected = inst;
            hereRow.Selected = !inst;
            installRow.Sync();
            hereRow.Sync();
            change.Enabled = inst;
            change.Invalidate();
            pathLabel.ForeColor = inst ? Theme.P.Text : Theme.P.Faint;
            string text = L.T(inst ? "wContinue" : "wStart");
            if (go.Text != text)
            {
                int right = go.Right;
                Control parent = go.Parent;
                PillButton n = new PillButton(sc, text, true, delegate { Confirm(); }, 44);
                n.Location = new Point(right - n.Width, go.Top);
                parent.Controls.Remove(go);
                go.Dispose();
                go = n;
                parent.Controls.Add(go);
                ActiveControl = go;
            }
        }

        protected override void OnShown(EventArgs e)
        {
            base.OnShown(e);
            Pick(true);
            Activate();
        }

        private void ChangeTarget()
        {
            using (FolderBrowserDialog d = new FolderBrowserDialog())
            {
                d.Description = L.T("pickInstall");
                d.SelectedPath = Directory.Exists(Path.GetDirectoryName(target)) ? Path.GetDirectoryName(target) : "";
                if (d.ShowDialog(this) != DialogResult.OK) return;
                target = Path.GetFileName(d.SelectedPath).Equals("Hemfold", StringComparison.OrdinalIgnoreCase) ? d.SelectedPath : Path.Combine(d.SelectedPath, "Hemfold");
                pathLabel.Text = target;
                Pick(true);
            }
        }

        private void Confirm()
        {
            try
            {
                cfg.StartWithWindows = startup.Checked;
                cfg.Save();
                if (install)
                {
                    string script = Install.CopyTo(target);
                    Install.Register(target, script);
                    Install.Shortcuts(desktop.Checked, startMenu.Checked, script, target);
                    InstalledScript = Same(script, Program.Script) ? null : script;
                }
                else Install.Shortcuts(desktop.Checked, startMenu.Checked, Program.Script, Program.AppRoot);
                Install.MarkAsked();
                DialogResult = DialogResult.OK;
                Close();
            }
            catch (Exception ex)
            {
                Log.Error("Install: " + ex);
                Dialogs.Info(this, L.T("installTitle"), L.F("wError", ex.Message));
            }
        }

        private static bool Same(string a, string b)
        {
            try { return string.Equals(Path.GetFullPath(a), Path.GetFullPath(b), StringComparison.OrdinalIgnoreCase); }
            catch { return false; }
        }

    }

    internal sealed class OptionRow : Painted
    {
        private readonly string title, text;
        public bool Selected;

        public OptionRow(float sc, string title, string text, bool selected) : base(sc)
        {
            this.title = title;
            this.text = text;
            Selected = selected;
            SetStyle(ControlStyles.Selectable, false);
            Sync();
        }

        public Color Fill { get { Palette p = Theme.P; return Selected ? p.OrangeSoft : (Hover ? p.HoverFill : p.Surface); } }

        public void Sync()
        {
            Color f = Fill;
            BackColor = f;
            foreach (Control c in Controls) if (c is Label) c.BackColor = f;
            Invalidate(true);
        }

        protected override void OnControlAdded(ControlEventArgs e)
        {
            base.OnControlAdded(e);
            e.Control.MouseEnter += delegate { Sync(); };
            e.Control.MouseLeave += delegate { Sync(); };
            if (e.Control is Label) e.Control.BackColor = Fill;
        }

        protected override void OnMouseEnter(EventArgs e) { base.OnMouseEnter(e); Sync(); }
        protected override void OnMouseLeave(EventArgs e) { base.OnMouseLeave(e); Hover = IsHandleCreated && ClientRectangle.Contains(PointToClient(Cursor.Position)); Sync(); }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            using (System.Drawing.Drawing2D.GraphicsPath path = Icons.Rounded(r, 14 * Sc))
            using (SolidBrush br = new SolidBrush(Fill))
            using (Pen pen = new Pen(Selected ? p.Orange : p.Border, Selected ? 1.6f * Sc : Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            RectangleF dot = new RectangleF(D(18), D(17), D(20), D(20));
            using (Pen pen = new Pen(Selected ? p.Orange : p.Faint, 1.8f * Sc)) g.DrawEllipse(pen, dot);
            if (Selected) using (SolidBrush br = new SolidBrush(p.Orange)) g.FillEllipse(br, RectangleF.Inflate(dot, -D(5), -D(5)));
            TextRenderer.DrawText(g, title, Fonts.Strong(15f * Sc), new Rectangle(D(50), D(14), Width - D(64), D(24)), p.Text,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.VerticalCenter);
            TextRenderer.DrawText(g, text, Fonts.Body(13f * Sc), new Rectangle(D(50), D(40), Width - D(64), D(22)), p.Muted,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.VerticalCenter | TextFormatFlags.EndEllipsis);
        }
    }
}
'@,
@'
using System.Collections.Generic;

namespace Hemfold
{
    internal static class L
    {
        public static string Lang = "en";

        private static readonly Dictionary<string, string[]> texts = new Dictionary<string, string[]>
        {
            { "tabHome", new[] { "Home", "Accueil" } },
            { "tabSettings", new[] { "Settings", "Paramètres" } },
            { "tabAbout", new[] { "About", "À propos" } },
            { "statusFree", new[] { "The mouse is free", "La souris est libre" } },
            { "statusLocked", new[] { "Locked to screen {0}", "Verrouillée sur l'écran {0}" } },
            { "statusOff", new[] { "Hemfold is off", "Hemfold est désactivé" } },
            { "hintFree", new[] { "Press {0} to keep it on this screen.", "Appuyez sur {0} pour la garder sur cet écran." } },
            { "hintLocked", new[] { "Press {0} again to free it.", "Appuyez de nouveau sur {0} pour la libérer." } },
            { "hintLockedTray", new[] { "Use the tray icon to free it.", "Libérez-la depuis l'icône de la barre des tâches." } },
            { "hintNoKey", new[] { "Choose a shortcut below to start.", "Choisissez un raccourci ci-dessous pour commencer." } },
            { "hintOff", new[] { "Turn it on below to use the shortcut.", "Activez-le ci-dessous pour utiliser le raccourci." } },
            { "active", new[] { "Active", "Actif" } },
            { "activeHint", new[] { "The shortcut only works when this is on.", "Le raccourci ne fonctionne que si c'est activé." } },
            { "shortcut", new[] { "Shortcut", "Raccourci" } },
            { "shortcutHint", new[] { "Click the box, then press keys.", "Cliquez puis tapez les touches." } },
            { "shortcutTaken", new[] { "Already used by another program.", "Déjà pris par un autre programme." } },
            { "recording", new[] { "Press keys", "Tapez les touches" } },
            { "addModifier", new[] { "Add Ctrl, Alt or Shift", "Ajoutez Ctrl, Alt ou Maj" } },
            { "none", new[] { "None", "Aucun" } },
            { "keyShift", new[] { "Shift", "Maj" } },
            { "keySpace", new[] { "Space", "Espace" } },
            { "language", new[] { "Language", "Langue" } },
            { "theme", new[] { "Theme", "Thème" } },
            { "light", new[] { "Light", "Clair" } },
            { "system", new[] { "System", "Système" } },
            { "dark", new[] { "Dark", "Sombre" } },
            { "startup", new[] { "Start with Windows", "Démarrer avec Windows" } },
            { "message", new[] { "Show a message on screen", "Afficher un message à l'écran" } },
            { "logs", new[] { "Logs folder", "Dossier des logs" } },
            { "version", new[] { "Version {0}", "Version {0}" } },
            { "about", new[] { "Keeps your mouse on one screen or in one window.", "Garde la souris sur un écran ou dans une fenêtre." } },
            { "novaSub", new[] { "More apps and games on novafox.fr", "Plus d'applis et de jeux sur novafox.fr" } },
            { "osdLocked", new[] { "Locked to screen {0}", "Verrouillée sur l'écran {0}" } },
            { "osdFree", new[] { "Mouse free", "Souris libre" } },
            { "menuLock", new[] { "Lock to this screen", "Verrouiller sur cet écran" } },
            { "menuUnlock", new[] { "Free the mouse", "Libérer la souris" } },
            { "menuActive", new[] { "Active", "Actif" } },
            { "menuOpen", new[] { "Open Hemfold", "Ouvrir Hemfold" } },
            { "menuQuit", new[] { "Quit", "Quitter" } },
            { "balloonTaken", new[] { "{0} is already used by another program. Choose another shortcut.", "{0} est déjà pris par un autre programme. Choisissez un autre raccourci." } },
            { "cancel", new[] { "Cancel", "Annuler" } },
            { "lockTo", new[] { "Lock to", "Verrouiller sur" } },
            { "lockToHint", new[] { "Where the shortcut keeps the mouse", "Où le raccourci garde la souris" } },
            { "lockScreen", new[] { "Screen", "Écran" } },
            { "lockWindow", new[] { "Window", "Fenêtre" } },
            { "noTop", new[] { "Keep out of the top bar", "Hors de la barre du haut" } },
            { "noTopHint", new[] { "Title bar, and tabs and address bar in browsers", "Barre de titre, onglets et adresse dans les navigateurs" } },
            { "statusWindow", new[] { "Locked to {0}", "Verrouillée sur {0}" } },
            { "hintFreeWindow", new[] { "Press {0} to keep it in the window you are using.", "Appuyez sur {0} pour la garder dans la fenêtre utilisée." } },
            { "osdWindow", new[] { "Locked to {0}", "Verrouillée sur {0}" } },
            { "osdNoWindow", new[] { "No window to lock to", "Aucune fenêtre à verrouiller" } },
            { "menuLockWindow", new[] { "Lock to this window", "Verrouiller sur cette fenêtre" } },
            { "change", new[] { "Change", "Changer" } },
            { "open", new[] { "Open", "Ouvrir" } },
            { "installTitle", new[] { "Install on this PC", "Installer sur ce PC" } },
            { "installHint", new[] { "Runs from this folder for now", "Lancé depuis ce dossier pour l'instant" } },
            { "install", new[] { "Install", "Installer" } },
            { "uninstallTitle", new[] { "Uninstall Hemfold", "Désinstaller Hemfold" } },
            { "uninstallHint", new[] { "Removes the app and its shortcuts", "Retire l'appli et ses raccourcis" } },
            { "uninstall", new[] { "Uninstall", "Désinstaller" } },
            { "uninstallAsk", new[] { "Remove Hemfold and its settings from this PC?", "Retirer Hemfold et ses réglages de ce PC ?" } },
            { "uninstallDone", new[] { "Hemfold was removed from this PC.", "Hemfold a été retiré de ce PC." } },
            { "versionLabel", new[] { "Version {0}", "Version {0}" } },
            { "wTitle", new[] { "Welcome to Hemfold", "Bienvenue dans Hemfold" } },
            { "wSub", new[] { "Keep your mouse on one screen or in one window.", "Gardez la souris sur un écran ou dans une fenêtre." } },
            { "wInstall", new[] { "Install on this PC", "Installer sur ce PC" } },
            { "wInstallText", new[] { "Recommended. Adds Hemfold to the Start menu and to Apps.", "Recommandé. Ajoute Hemfold au menu Démarrer et aux Applications." } },
            { "wHere", new[] { "Run from this folder", "Lancer depuis ce dossier" } },
            { "wHereText", new[] { "Nothing is copied. You can install later in Settings.", "Rien n'est copié. Vous pourrez installer plus tard dans les paramètres." } },
            { "wDesktop", new[] { "Shortcut on the desktop", "Raccourci sur le bureau" } },
            { "wStartMenu", new[] { "Shortcut in the Start menu", "Raccourci dans le menu Démarrer" } },
            { "wContinue", new[] { "Install and start", "Installer et démarrer" } },
            { "wStart", new[] { "Start Hemfold", "Démarrer Hemfold" } },
            { "wError", new[] { "Hemfold could not be installed: {0}", "Hemfold n'a pas pu être installé : {0}" } },
            { "pickInstall", new[] { "Where should Hemfold be installed?", "Où installer Hemfold ?" } },
        };
        public static string T(string key)
        {
            string[] v;
            if (!texts.TryGetValue(key, out v)) return key;
            return Lang == "fr" ? v[1] : v[0];
        }

        public static string F(string key, params object[] args)
        {
            return string.Format(T(key), args);
        }
    }
}
'@,
@'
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
'@,
@'
using System;
using System.Runtime.InteropServices;

namespace Hemfold
{
    [StructLayout(LayoutKind.Sequential)]
    internal struct RECT
    {
        public int Left, Top, Right, Bottom;
        public int Width { get { return Right - Left; } }
        public int Height { get { return Bottom - Top; } }
        public bool Contains(RECT r) { return r.Left >= Left && r.Top >= Top && r.Right <= Right && r.Bottom <= Bottom; }
        public override string ToString() { return Left + "," + Top + " " + Width + "x" + Height; }
    }

    [StructLayout(LayoutKind.Sequential)]
    internal struct POINT { public int X, Y; }

    [StructLayout(LayoutKind.Sequential)]
    internal struct SIZE { public int Cx, Cy; }

    [StructLayout(LayoutKind.Sequential, Pack = 1)]
    internal struct BLENDFUNCTION { public byte BlendOp, BlendFlags, SourceConstantAlpha, AlphaFormat; }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    internal struct MONITORINFOEX
    {
        public int Size;
        public RECT Monitor;
        public RECT Work;
        public uint Flags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string Device;
    }

    internal delegate bool MonitorEnumProc(IntPtr monitor, IntPtr hdc, IntPtr rect, IntPtr data);
    internal delegate bool WindowEnumProc(IntPtr hwnd, IntPtr data);

    internal static class Native
    {
        public const uint MOD_ALT = 1, MOD_CONTROL = 2, MOD_SHIFT = 4, MOD_WIN = 8, MOD_NOREPEAT = 0x4000;
        public const int WM_HOTKEY = 0x312, WM_NCLBUTTONDOWN = 0xA1, HTCAPTION = 2, WM_DPICHANGED = 0x2E0;

        [DllImport("user32.dll")] public static extern bool ClipCursor(ref RECT rect);
        [DllImport("user32.dll", EntryPoint = "ClipCursor")] public static extern bool ReleaseClip(IntPtr rect);
        [DllImport("user32.dll")] public static extern bool GetClipCursor(out RECT rect);
        [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
        [DllImport("user32.dll")] public static extern IntPtr MonitorFromPoint(POINT p, uint flags);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern bool GetMonitorInfo(IntPtr monitor, ref MONITORINFOEX info);
        [DllImport("user32.dll")] public static extern bool EnumDisplayMonitors(IntPtr hdc, IntPtr clip, MonitorEnumProc proc, IntPtr data);
        [DllImport("shcore.dll")] public static extern int GetDpiForMonitor(IntPtr monitor, int type, out uint dpiX, out uint dpiY);
        [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr value);
        [DllImport("user32.dll")] public static extern bool AllowSetForegroundWindow(int processId);
        [DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr hwnd, int id, uint mods, uint key);
        [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr hwnd, int id);
        [DllImport("user32.dll")] public static extern bool DestroyIcon(IntPtr icon);
        [DllImport("user32.dll")] public static extern bool ReleaseCapture();
        [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr hwnd, int msg, IntPtr w, IntPtr l);
        [DllImport("user32.dll")] public static extern short GetKeyState(int key);
        [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hwnd, int cmd);
        [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hwnd, IntPtr after, int x, int y, int cx, int cy, uint flags);
        [DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int value, int size);
        [DllImport("user32.dll")] public static extern bool UpdateLayeredWindow(IntPtr hwnd, IntPtr dst, ref POINT pos, ref SIZE size, IntPtr src, ref POINT srcPos, int key, ref BLENDFUNCTION blend, int flags);
        [DllImport("user32.dll")] public static extern IntPtr GetDC(IntPtr hwnd);
        [DllImport("user32.dll")] public static extern int ReleaseDC(IntPtr hwnd, IntPtr hdc);
        [DllImport("gdi32.dll")] public static extern IntPtr CreateCompatibleDC(IntPtr hdc);
        [DllImport("gdi32.dll")] public static extern bool DeleteDC(IntPtr hdc);
        [DllImport("gdi32.dll")] public static extern IntPtr SelectObject(IntPtr hdc, IntPtr obj);
        [DllImport("gdi32.dll")] public static extern bool DeleteObject(IntPtr obj);
        [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
        [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(POINT p);
        [DllImport("user32.dll")] public static extern IntPtr GetAncestor(IntPtr hwnd, uint flags);
        [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr hwnd);
        [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
        [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hwnd);
        [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hwnd, out RECT rect);
        [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr hwnd, out RECT rect);
        [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr hwnd, ref POINT p);
        [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
        [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr parent, WindowEnumProc proc, IntPtr data);
        [DllImport("user32.dll")] public static extern bool EnumWindows(WindowEnumProc proc, IntPtr data);
        [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr hwnd, uint cmd);
        [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr hwnd, int index);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr hwnd, System.Text.StringBuilder name, int max);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr hwnd, System.Text.StringBuilder text, int max);
        [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr hwnd, int attr, out RECT value, int size);
        [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr hwnd, int attr, out int value, int size);
    }
}
'@,
@'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.Windows.Forms;

namespace Hemfold
{
    internal sealed class Osd : Form
    {
        private readonly Timer timer = new Timer();
        private Bitmap frame;
        private POINT at;
        private int alpha, hold;
        private bool fadingIn;

        public Osd()
        {
            FormBorderStyle = FormBorderStyle.None;
            ShowInTaskbar = false;
            StartPosition = FormStartPosition.Manual;
            timer.Interval = 15;
            timer.Tick += Step;
        }

        protected override CreateParams CreateParams
        {
            get
            {
                CreateParams cp = base.CreateParams;
                cp.ExStyle |= 0x80000 | 0x80 | 0x8000000 | 0x20 | 0x8;
                return cp;
            }
        }

        protected override bool ShowWithoutActivation { get { return true; } }

        public void Flash(string text, Mark mark, MonitorInfo m)
        {
            if (m == null) return;
            float sc = m.Dpi / 96f;
            if (frame != null) frame.Dispose();
            frame = Render(text, mark, sc);
            at.X = m.Work.Left + (m.Work.Width - frame.Width) / 2;
            at.Y = m.Work.Bottom - frame.Height - (int)(48 * sc);
            if (!IsHandleCreated) CreateHandle();
            alpha = fadingIn ? alpha : 0;
            fadingIn = true;
            hold = 1100;
            Push();
            Native.SetWindowPos(Handle, new IntPtr(-1), at.X, at.Y, frame.Width, frame.Height, 0x0010 | 0x0040);
            timer.Start();
        }

        private void Step(object sender, EventArgs e)
        {
            if (fadingIn)
            {
                alpha = Math.Min(255, alpha + 45);
                if (alpha >= 255) fadingIn = false;
                Push();
                return;
            }
            if (hold > 0) { hold -= timer.Interval; return; }
            alpha -= 18;
            if (alpha <= 0)
            {
                alpha = 0;
                timer.Stop();
                Native.ShowWindow(Handle, 0);
                return;
            }
            Push();
        }

        private void Push()
        {
            if (frame == null) return;
            IntPtr screen = Native.GetDC(IntPtr.Zero);
            IntPtr mem = Native.CreateCompatibleDC(screen);
            IntPtr bmp = frame.GetHbitmap(Color.FromArgb(0));
            IntPtr old = Native.SelectObject(mem, bmp);
            try
            {
                SIZE size = new SIZE();
                size.Cx = frame.Width;
                size.Cy = frame.Height;
                POINT src = new POINT();
                POINT pos = at;
                BLENDFUNCTION blend = new BLENDFUNCTION();
                blend.SourceConstantAlpha = (byte)Math.Max(0, Math.Min(255, alpha));
                blend.AlphaFormat = 1;
                Native.UpdateLayeredWindow(Handle, screen, ref pos, ref size, mem, ref src, 0, ref blend, 2);
            }
            finally
            {
                Native.SelectObject(mem, old);
                Native.DeleteObject(bmp);
                Native.DeleteDC(mem);
                Native.ReleaseDC(IntPtr.Zero, screen);
            }
        }

        public static Bitmap Render(string text, Mark mark, float sc)
        {
            Palette p = Theme.P;
            Font f = Fonts.Strong(16f * sc);
            SizeF ts;
            using (Bitmap probe = new Bitmap(1, 1))
            using (Graphics pg = Graphics.FromImage(probe))
            {
                pg.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
                ts = pg.MeasureString(text, f, PointF.Empty, StringFormat.GenericTypographic);
            }
            int shadow = (int)(20 * sc);
            int h = (int)(56 * sc);
            int icon = (int)(34 * sc);
            int padL = (int)(11 * sc), gap = (int)(12 * sc), padR = (int)(24 * sc);
            int w = padL + icon + gap + (int)Math.Ceiling(ts.Width) + padR;
            Bitmap b = new Bitmap(w + 2 * shadow, h + 2 * shadow, PixelFormat.Format32bppArgb);
            using (Graphics g = Graphics.FromImage(b))
            {
                g.Clear(Color.Transparent);
                Icons.Smooth(g);
                RectangleF pill = new RectangleF(shadow, shadow, w, h);
                int layers = 10;
                for (int i = layers; i >= 1; i--)
                {
                    float grow = shadow * i / (float)layers;
                    RectangleF r = RectangleF.Inflate(pill, grow * 0.8f, grow * 0.8f);
                    r.Offset(0, 4 * sc);
                    int a = (int)((p.Dark ? 26 : 13) * (1f - (i - 1) / (float)layers));
                    using (GraphicsPath path = Icons.Rounded(r, r.Height / 2f))
                    using (SolidBrush br = new SolidBrush(Color.FromArgb(a, 0, 0, 0)))
                        g.FillPath(br, path);
                }
                using (GraphicsPath path = Icons.Rounded(pill, h / 2f))
                using (SolidBrush br = new SolidBrush(p.Surface))
                using (Pen pen = new Pen(p.Border, Math.Max(1f, sc)))
                {
                    g.FillPath(br, path);
                    g.DrawPath(pen, path);
                }
                RectangleF dot = new RectangleF(pill.X + padL, pill.Y + (h - icon) / 2f, icon, icon);
                bool locked = mark == Mark.Locked;
                Color circle = locked ? p.Orange : p.OrangeSoft;
                using (SolidBrush br = new SolidBrush(circle)) g.FillEllipse(br, dot);
                float ls = icon * 0.5f;
                Icons.DrawLock(g, new RectangleF(dot.X + (icon - ls) / 2f, dot.Y + (icon - ls) / 2f - sc * 0.5f, ls, ls), locked ? p.OnOrange : p.Orange, !locked, circle);
                g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
                using (SolidBrush br = new SolidBrush(p.Text))
                    g.DrawString(text, f, br, dot.Right + gap, pill.Y + (h - ts.Height) / 2f, StringFormat.GenericTypographic);
            }
            return b;
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing)
            {
                timer.Dispose();
                if (frame != null) frame.Dispose();
            }
            base.Dispose(disposing);
        }
    }
}
'@,
@'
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
[assembly: AssemblyVersion("2.1.0.0")]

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
            foreach (bool noTop in new[] { false, true })
            {
                Fence f = new Fence();
                bool ok = f.LockWindow(noTop);
                for (int i = 0; i < 12; i++) { Thread.Sleep(300); f.Guard(); }
                RECT clip;
                Native.GetClipCursor(out clip);
                RECT win;
                Native.GetWindowRect(found, out win);
                Console.WriteLine((noTop ? "No top bar: " : "Window: ") + ok + " " + f.WindowName + " clip " + clip + " window " + win);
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
'@,
@'
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Text;

namespace Hemfold
{
    internal sealed class Settings
    {
        public HotkeySpec Hotkey = HotkeySpec.Parse("Ctrl+Alt+L");
        public bool Enabled = true;
        public bool StartWithWindows;
        public bool ShowMessage = true;
        public bool WindowMode;
        public bool NoTop = true;
        public string Language = "en";
        public string Theme = "system";

        private static string FilePath { get { return Path.Combine(Program.DataDir, "settings.ini"); } }

        public static Settings Load()
        {
            Settings s = new Settings();
            if (CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "fr") s.Language = "fr";
            try
            {
                if (File.Exists(FilePath))
                {
                    foreach (string line in File.ReadAllLines(FilePath, Encoding.UTF8))
                    {
                        int i = line.IndexOf('=');
                        if (i <= 0) continue;
                        string key = line.Substring(0, i).Trim().ToLowerInvariant();
                        string v = line.Substring(i + 1).Trim();
                        switch (key)
                        {
                            case "hotkey": s.Hotkey = HotkeySpec.Parse(v); break;
                            case "enabled": s.Enabled = Bool(v, s.Enabled); break;
                            case "startup": s.StartWithWindows = Bool(v, s.StartWithWindows); break;
                            case "message": s.ShowMessage = Bool(v, s.ShowMessage); break;
                            case "lock": s.WindowMode = v == "window"; break;
                            case "notop": s.NoTop = Bool(v, s.NoTop); break;
                            case "language": s.Language = v == "fr" ? "fr" : "en"; break;
                            case "theme": s.Theme = v == "light" || v == "dark" ? v : "system"; break;
                        }
                    }
                }
            }
            catch (Exception ex) { Log.Error("Could not read settings: " + ex.Message); }
            return s;
        }

        public void Save()
        {
            try
            {
                Directory.CreateDirectory(Program.DataDir);
                List<string> lines = new List<string>();
                lines.Add("hotkey=" + Hotkey.Serialize());
                lines.Add("enabled=" + (Enabled ? "true" : "false"));
                lines.Add("startup=" + (StartWithWindows ? "true" : "false"));
                lines.Add("message=" + (ShowMessage ? "true" : "false"));
                lines.Add("lock=" + (WindowMode ? "window" : "screen"));
                lines.Add("notop=" + (NoTop ? "true" : "false"));
                lines.Add("language=" + Language);
                lines.Add("theme=" + Theme);
                File.WriteAllLines(FilePath, lines.ToArray(), new UTF8Encoding(false));
            }
            catch (Exception ex) { Log.Error("Could not save settings: " + ex.Message); }
        }

        private static bool Bool(string v, bool fallback)
        {
            if (v == "1" || v.Equals("true", StringComparison.OrdinalIgnoreCase)) return true;
            if (v == "0" || v.Equals("false", StringComparison.OrdinalIgnoreCase)) return false;
            return fallback;
        }
    }

    internal static class Log
    {
        private static readonly object gate = new object();

        public static void Info(string message) { Write("INFO", message); }
        public static void Warn(string message) { Write("WARN", message); }
        public static void Error(string message) { Write("ERROR", message); }

        private static void Write(string level, string message)
        {
            try
            {
                lock (gate)
                {
                    Directory.CreateDirectory(Program.LogsDir);
                    string path = Path.Combine(Program.LogsDir, "Hemfold.log");
                    FileInfo fi = new FileInfo(path);
                    if (fi.Exists && fi.Length > 1024 * 1024)
                    {
                        File.Copy(path, Path.Combine(Program.LogsDir, "Hemfold.old.log"), true);
                        File.Delete(path);
                    }
                    File.AppendAllText(path, DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss.fff") + " " + level + " " + message + Environment.NewLine, Encoding.UTF8);
                }
            }
            catch { }
        }
    }
}
'@,
@'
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
'@,
@'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Text;
using Microsoft.Win32;

namespace Hemfold
{
    internal sealed class Palette
    {
        public bool Dark;
        public Color Bg, Surface, Surface2, Border, Track, HoverFill, Text, Muted, Faint;
        public Color Orange, OrangeHover, OrangeSoft, OnOrange, Danger;
    }

    internal static class Theme
    {
        public static Palette P = Make(false);

        private static Color C(int rgb) { return Color.FromArgb(255, (rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255); }

        public static readonly Color Charcoal = C(0x20252B);
        public static readonly Color Orange = C(0xF28C28);
        public static readonly Color OffWhite = C(0xF5F3EF);
        public static readonly Color Grey = C(0x9AA0A6);

        public static Palette Make(bool dark)
        {
            Palette p = new Palette();
            p.Dark = dark;
            p.Orange = Orange;
            p.OnOrange = Charcoal;
            if (!dark)
            {
                p.Bg = C(0xF5F3EF); p.Surface = C(0xFFFFFF); p.Surface2 = C(0xFAF9F7); p.Border = C(0xE5E7EB);
                p.Track = C(0xD3D6DB); p.HoverFill = C(0xEAE7E1);
                p.Text = C(0x20252B); p.Muted = C(0x5E656D); p.Faint = C(0x9AA0A6);
                p.OrangeHover = C(0xE07B18); p.OrangeSoft = C(0xFDEEDD); p.Danger = C(0xD64545);
            }
            else
            {
                p.Bg = C(0x16191D); p.Surface = C(0x20252B); p.Surface2 = C(0x2A3038); p.Border = C(0x343B44);
                p.Track = C(0x434B55); p.HoverFill = C(0x2A3038);
                p.Text = C(0xF5F3EF); p.Muted = C(0xA3AAB1); p.Faint = C(0x6F767E);
                p.OrangeHover = C(0xF59D47); p.OrangeSoft = C(0x3A2F26); p.Danger = C(0xE36A6A);
            }
            return p;
        }

        public static void Apply(string mode)
        {
            bool dark = mode == "dark" || (mode == "system" && SystemIsDark());
            P = Make(dark);
        }

        public static bool SystemIsDark()
        {
            try
            {
                using (RegistryKey k = Registry.CurrentUser.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"))
                {
                    object v = k == null ? null : k.GetValue("AppsUseLightTheme");
                    return v is int && (int)v == 0;
                }
            }
            catch { return false; }
        }
    }

    internal static class Fonts
    {
        private static readonly Dictionary<string, Font> cache = new Dictionary<string, Font>();
        private static readonly PrivateFontCollection pfc = new PrivateFontCollection();
        private static readonly Dictionary<string, FontFamily> families = new Dictionary<string, FontFamily>(StringComparer.OrdinalIgnoreCase);
        private static string head = "Segoe UI Semibold", body = "Segoe UI", strong = "Segoe UI Semibold";
        private static bool loaded;

        [System.Runtime.InteropServices.DllImport("gdi32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
        private static extern int AddFontResourceEx(string file, uint flags, IntPtr reserved);

        public static void Load(string dir)
        {
            if (loaded) return;
            loaded = true;
            foreach (string f in new[] { "Poppins-SemiBold.ttf", "Inter-Regular.ttf", "Inter-SemiBold.ttf" })
            {
                string path = System.IO.Path.Combine(dir, f);
                if (!System.IO.File.Exists(path)) continue;
                try
                {
                    AddFontResourceEx(path, 0x10, IntPtr.Zero);
                    pfc.AddFontFile(path);
                }
                catch { }
            }
            foreach (FontFamily fam in pfc.Families) families[fam.Name] = fam;
            if (families.ContainsKey("SD Poppins SemiBold")) head = "SD Poppins SemiBold";
            if (families.ContainsKey("SD Inter")) body = "SD Inter";
            if (families.ContainsKey("SD Inter SemiBold")) strong = "SD Inter SemiBold";
        }

        public static Font Head(float px) { return Get(head, px); }
        public static Font Body(float px) { return Get(body, px); }
        public static Font Strong(float px) { return Get(strong, px); }

        private static Font Get(string family, float px)
        {
            if (!loaded && Program.AppDir != null) Load(System.IO.Path.Combine(Program.AssetsDir, "fonts"));
            px = (float)Math.Round(px, 1);
            string key = family + "|" + px;
            Font f;
            lock (cache)
            {
                if (!cache.TryGetValue(key, out f))
                {
                    FontFamily fam;
                    f = families.TryGetValue(family, out fam) ? new Font(fam, px, FontStyle.Regular, GraphicsUnit.Pixel) : new Font(family, px, FontStyle.Regular, GraphicsUnit.Pixel);
                    cache[key] = f;
                }
            }
            return f;
        }
    }
}
'@,
@'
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
            Fence.Toggle(Cfg.WindowMode, Cfg.NoTop);
            if (preview) return;
            if (osd == null) osd = new Osd();
            if (!Fence.Locked && Fence.Failure != null) { osd.Flash(L.T("osdNoWindow"), Mark.Off, Monitors.AtCursor()); return; }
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

        public void SetNoTop(bool on)
        {
            Cfg.NoTop = on;
            Cfg.Save();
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
'@
)

try {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    if (-not $quiet) { try { $splash = Show-Splash } catch { $splash = $null } }
    $joined = [string]::Join("`n", [string[]]$sources)
    $sha = [Security.Cryptography.SHA256]::Create()
    $hash = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($joined))).Replace('-', '').Substring(0, 24)
    $cacheDir = Join-Path $env:LOCALAPPDATA 'Hemfold\cache'
    $cacheFile = Join-Path $cacheDir ($hash + '.bin')
    $assembly = $null
    if (Test-Path $cacheFile) {
        try { $assembly = [Reflection.Assembly]::Load([IO.File]::ReadAllBytes($cacheFile)) } catch { $assembly = $null }
    }
    if ($null -eq $assembly) {
        $provider = New-Object Microsoft.CSharp.CSharpCodeProvider
        $cp = New-Object System.CodeDom.Compiler.CompilerParameters
        $out = Join-Path ([IO.Path]::GetTempPath()) ('Hemfold-' + [Guid]::NewGuid().ToString('N') + '.dll')
        $cp.GenerateInMemory = $false
        $cp.GenerateExecutable = $false
        $cp.OutputAssembly = $out
        $cp.CompilerOptions = '/optimize+'
        $wpf = Join-Path ([Runtime.InteropServices.RuntimeEnvironment]::GetRuntimeDirectory()) 'WPF'
        foreach ($r in 'System.dll','System.Core.dll','System.Drawing.dll','System.Windows.Forms.dll','System.Management.dll',(Join-Path $wpf 'UIAutomationClient.dll'),(Join-Path $wpf 'UIAutomationTypes.dll'),(Join-Path $wpf 'WindowsBase.dll')) {
            [void]$cp.ReferencedAssemblies.Add($r)
        }
        if ($splash) { [System.Windows.Forms.Application]::DoEvents() }
        $result = $provider.CompileAssemblyFromSource($cp, [string[]]$sources)
        if ($result.Errors.HasErrors) {
            $msg = ($result.Errors | Where-Object { -not $_.IsWarning } | Select-Object -First 5 | ForEach-Object { $_.ToString() }) -join "`n"
            throw "Hemfold could not start:`n$msg"
        }
        $bytes = [IO.File]::ReadAllBytes($out)
        Remove-Item $out -ErrorAction SilentlyContinue
        Remove-Item ([IO.Path]::ChangeExtension($out, '.pdb')) -ErrorAction SilentlyContinue
        try {
            New-Item -ItemType Directory -Force $cacheDir | Out-Null
            Get-ChildItem $cacheDir -Filter *.bin -ErrorAction SilentlyContinue | Remove-Item -ErrorAction SilentlyContinue
            [IO.File]::WriteAllBytes($cacheFile, $bytes)
        } catch { }
        $assembly = [Reflection.Assembly]::Load($bytes)
    }
    if ($splash) { [System.Windows.Forms.Application]::DoEvents() }
    $program = $assembly.GetType('Hemfold.Program')
    $method = $program.GetMethod('RunFromScript', [Type[]]@([string], [string[]], [object]))
    $splashObj = $null
    if ($splash) { $splashObj = $splash.psobject.BaseObject }
    $code = $method.Invoke($null, [object[]]@($scriptPath, [string[]]$args, $splashObj))
    exit $code
}
catch {
    $err = $_.Exception
    while ($err.InnerException) { $err = $err.InnerException }
    if ($splash) { try { $splash.Close() } catch { } }
    try {
        $logDir = Join-Path (Split-Path -Parent (Split-Path -Parent $scriptPath)) 'logs'
        New-Item -ItemType Directory -Force $logDir | Out-Null
        Add-Content -Path (Join-Path $logDir 'Hemfold.log') -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') + ' ERROR launcher: ' + $err.ToString())
    } catch { }
    if (-not $quiet) { [System.Windows.Forms.MessageBox]::Show($err.Message, 'Hemfold', 'OK', 'Error') | Out-Null }
    else { Write-Host $err.ToString() }
    exit 1
}
