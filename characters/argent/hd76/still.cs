using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Globalization;
using System.IO;
using System.Linq;

// Still sprites at 76 px from a turnaround picture: every game pixel is picked from the picture (majority material, median tone).
public static partial class Still
{
    const int W = 192, H = 160, GY = 127, CX = 96; const double K = 604 / 76.0, FOOT = 644;
    static int Hex(string s) { return unchecked((int)0xff000000) | int.Parse(s.TrimStart('#'), NumberStyles.HexNumber); }
    static int[] Pal(string s) { return s.Split(' ').Select(Hex).ToArray(); }
    static int LINE = Hex("#171516");
    static int[] HAIR = Pal("#231f22 #353035 #48424a #5c5560 #706974 #86808b #a29ca6 #bfbac2"); static double[] HCUT = { 34, 56, 78, 98, 116, 136, 160 };
    static int[] SUIT = Pal("#1b1a1c #28272a #38373b #4a494e #605f66"); static double[] SCUT = { 24, 42, 58, 76 };
    static int[] ARM = Pal("#5d5c6b #82819a #a5a4b8 #c6c6d2 #e0e0e7 #f5f5f7"); static double[] ACUT = { 112, 142, 176, 206, 232 };
    static int[] GLOW = Pal("#1f6f7e #2fb4c6 #56e0ea #c9fbfb"); static double[] GCUT = { 110, 165, 222 };
    static int[] SKIN = Pal("#b67a68 #dba58d #f3cdb6 #fbe2d3"); static double[] KCUT = { 150, 195, 222 };
    static Point[] GAPS = { new Point(596, 358), new Point(898, 352), new Point(1307, 358), new Point(1327, 258), new Point(593, 262) };
    static int SW, SH; static int[,] src; static bool[,] ink;
    static double Lum(int c) { return .3 * (c >> 16 & 255) + .59 * (c >> 8 & 255) + .11 * (c & 255); }
    static bool Bg(int c) { int r = c >> 16 & 255, g = c >> 8 & 255, b = c & 255, lo = Math.Min(r, Math.Min(g, b)), hi = Math.Max(r, Math.Max(g, b)); return lo > 226 && hi - lo < 12; }
    static int Tone(int[] t, double[] c, double l) { int i = 0; while (i < c.Length && l >= c[i]) i++; return t[i]; }

    static List<int[]> Load(string f)
    {
        using (var b = new Bitmap(f)) { SW = b.Width; SH = b.Height; src = new int[SW, SH]; ink = new bool[SW, SH]; for (int x = 0; x < SW; x++) for (int y = 0; y < SH; y++) { src[x, y] = b.GetPixel(x, y).ToArgb(); ink[x, y] = true; } }
        var q = new Stack<Point>(); for (int x = 0; x < SW; x++) { q.Push(new Point(x, 0)); q.Push(new Point(x, SH - 1)); }
        foreach (var g in GAPS) q.Push(g); // background closed in between arm and body
        while (q.Count > 0) { var p = q.Pop(); if (p.X < 0 || p.Y < 0 || p.X >= SW || p.Y >= SH || !ink[p.X, p.Y] || !Bg(src[p.X, p.Y])) continue; ink[p.X, p.Y] = false; q.Push(new Point(p.X + 1, p.Y)); q.Push(new Point(p.X - 1, p.Y)); q.Push(new Point(p.X, p.Y + 1)); q.Push(new Point(p.X, p.Y - 1)); }
        // column runs = figures (small specks ignored)
        var runs = new List<int[]>(); int st = -1; for (int x = 0; x <= SW; x++) { int n = 0; if (x < SW) for (int y = 0; y < SH; y++) if (ink[x, y] && Lum(src[x, y]) < 150) n++; if (n > 1 && st < 0) st = x; if (n <= 1 && st >= 0) { if (x - st > 60) runs.Add(new[] { st, x }); st = -1; } }
        for (int n = 0; n < 9; n++)
        {
            var kill = new List<Point>(); for (int x = 1; x < SW - 1; x++) for (int y = 1; y < SH - 1; y++) if (ink[x, y] && (n < 2 || Lum(src[x, y]) < 30) && (!ink[x - 1, y] || !ink[x + 1, y] || !ink[x, y - 1] || !ink[x, y + 1])) kill.Add(new Point(x, y));
            foreach (var p in kill) ink[p.X, p.Y] = false;
        }
        return runs;
    }
    // 0 line, 1 glow, 2 skin, 3 hair, 4 suit, 5 armour
    static int Kind(int c, int y, bool sword)
    {
        int r = c >> 16 & 255, g = c >> 8 & 255, b = c & 255; double l = Lum(c); if (b - r > 42) return 1; if (l < 30) return 0; if (sword) return l < 112 ? 4 : 5;
        if (r - b > 20 && r > 95 && y < 268) return 2; bool hairish = r - g >= 4 && b - r < 16;
        if (y < 245) return l > 176 ? 5 : 3; if (y < 300 && hairish && l > 62 && l < 176) return 3; return l < 100 ? 4 : 5;
    }
    static int[,] Shrink(int x0, int x1, double cx, bool sword)
    {
        var r = new int[W, H]; const int N = 8;
        for (int X = 1; X < W - 1; X++) for (int Y = 1; Y < H - 1; Y++)
        {
            int n = 0; var by = new List<double>[6]; for (int i = 0; i < 6; i++) by[i] = new List<double>();
            for (int i = 0; i < N; i++) for (int j = 0; j < N; j++)
            {
                int x = (int)Math.Floor(cx + (X + (i + .5) / N - CX) * K), y = (int)Math.Floor(FOOT + (Y + (j + .5) / N - GY - 1) * K); if (x < x0 || x >= x1 || y < 0 || y >= SH || !ink[x, y]) continue;
                n++; int c = src[x, y]; by[Kind(c, y, sword)].Add(Lum(c));
            }
            if (n * 2 < N * N) continue; int best = 0; for (int i = 1; i < 6; i++) if (by[i].Count > by[best].Count) best = i;
            if (by[1].Count * 3 > n) best = 1; else if (by[0].Count * 100 > n * 45) best = 0;
            var q = by[best]; q.Sort(); double m = q[q.Count / 2];
            r[X, Y] = best == 0 ? LINE : best == 1 ? Tone(GLOW, GCUT, m) : best == 2 ? Tone(SKIN, KCUT, m) : best == 3 ? Tone(HAIR, HCUT, m) : best == 4 ? Tone(SUIT, SCUT, m) : Tone(ARM, ACUT, m);
        }
        var o = (int[,])r.Clone(); for (int x = 1; x < W - 1; x++) for (int y = 1; y < H - 1; y++) if (r[x, y] == 0 && (r[x - 1, y] != 0 || r[x + 1, y] != 0 || r[x, y - 1] != 0 || r[x, y + 1] != 0)) o[x, y] = LINE;
        return o;
    }
    static void Save(int[,] a, string f) { int w = a.GetLength(0), h = a.GetLength(1); using (var b = new Bitmap(w, h, PixelFormat.Format32bppArgb)) { for (int x = 0; x < w; x++) for (int y = 0; y < h; y++) if (a[x, y] != 0) b.SetPixel(x, y, Color.FromArgb(a[x, y])); b.Save(f, ImageFormat.Png); } }
    // patch file: "view x y #rgb #rgb ..." paints a row of pixels from x (frame coordinates); '.' skips, '-' erases
    public static string Run(string png, string patch, string dir, double[] axes)
    {
        var runs = Load(png); var log = string.Join(" ", runs.Select(q => q[0] + "-" + q[1])); if (runs.Count != 6) return "figures " + log;
        string[] vn = { "S", "SE", "E", "NE", "N", "sword" }; var all = new int[6][,]; for (int i = 0; i < 6; i++) all[i] = Shrink(runs[i][0] - 4, runs[i][1] + 4, axes[i], i == 5);
        if (File.Exists(patch)) foreach (var raw in File.ReadAllLines(patch)) { var w = raw.Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries); if (w.Length < 4 || w[0][0] == '#') continue; var a = all[Array.IndexOf(vn, w[0])]; int x = int.Parse(w[1]), y = int.Parse(w[2]); for (int k = 3; k < w.Length; k++, x++) if (w[k] == "-") a[x, y] = 0; else if (w[k] != ".") a[x, y] = Hex(w[k]); }
        var sheet = new int[W * 6, H]; for (int i = 0; i < 6; i++) { int t = H, l = W, rr = 0, bo = 0; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (all[i][x, y] != 0) { sheet[i * W + x, y] = all[i][x, y]; t = Math.Min(t, y); bo = Math.Max(bo, y); l = Math.Min(l, x); rr = Math.Max(rr, x); } log += "\n" + vn[i] + " x " + l + "-" + rr + " y " + t + "-" + bo + " height " + (bo - t + 1); }
        Save(sheet, Path.Combine(dir, "still_sheet.png")); return log;
    }
    // zoomed check with pixel rulers
    public static void Zoom(string sheet, string f, int x0, int y0, int w, int h, int z, bool ruler)
    {
        using (var b = new Bitmap(sheet)) using (var o = new Bitmap(w * z, h * z)) using (var g = Graphics.FromImage(o)) using (var ft = new Font("Arial", 8))
        {
            g.Clear(Color.FromArgb(110, 120, 135)); for (int x = 0; x < w; x++) for (int y = 0; y < h; y++) { var c = b.GetPixel(x0 + x, y0 + y); if (c.A > 0) using (var br = new SolidBrush(c)) g.FillRectangle(br, x * z, y * z, z, z); }
            if (ruler) { for (int x = 0; x < w; x += 5) { g.DrawLine(Pens.Red, x * z, 0, x * z, h * z); g.DrawString(((x0 + x) % W).ToString(), ft, Brushes.Yellow, x * z, 0); } for (int y = 0; y < h; y += 5) { g.DrawLine(Pens.Red, 0, y * z, w * z, y * z); g.DrawString((y0 + y).ToString(), ft, Brushes.Yellow, 0, y * z); } }
            o.Save(f, ImageFormat.Png);
        }
    }
}
