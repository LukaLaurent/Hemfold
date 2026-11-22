using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

namespace MouseFence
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
