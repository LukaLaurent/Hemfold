using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.Windows.Forms;

namespace MouseFence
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
