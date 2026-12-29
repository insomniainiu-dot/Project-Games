using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading.Tasks;

// Vanguard: cuts the approved five-view picture into rigid pieces and moves them at game size (192x160 frames, 76 px tall).
// The shield is its own piece, always on the character's LEFT arm, never mirrored.
public static partial class Vanguard
{
    public const int W = 192, H = 160; const double K = 7.9, FOOT = 634, GY = 127, CX = 96;
    static int C(int rgb) { return unchecked((int)0xff000000) | rgb; }
    static readonly int LINE = C(0x19171a);
    // dark to light, sampled from the approved picture; the numbers are the brightness where the next tone starts
    static readonly int[] STEEL = new[] { 0x19181b, 0x2a292c, 0x3a393c, 0x4a494c, 0x5b5a5c, 0x6e6b6d, 0x848082, 0x9c9797, 0xb9b2af, 0xd6cdc8 }.Select(C).ToArray();
    static readonly double[] STEELCUT = { 33, 50, 66, 82, 100, 120, 143, 170, 198 };
    static readonly int[] RUST = new[] { 0x5a2d1a, 0x87431f, 0xa65527, 0xc56a31, 0xd98549 }.Select(C).ToArray(); static readonly double[] RUSTCUT = { 70, 95, 118, 156 };
    static readonly int[] BRASS = new[] { 0x4f3d2b, 0x86694a, 0xb08d63, 0xcfab7c, 0xead0a6 }.Select(C).ToArray(); static readonly double[] BRASSCUT = { 80, 125, 160, 190 };
    static readonly int CYAN = C(0x55c4ea), CYAN2 = C(0x2f7fa3);

    class Part { public bool[,] m; public int x0, y0, w, h; public int[,] c; }
    class View { public double cx; public Dictionary<string, Part> p = new Dictionary<string, Part>(); }
    static int SW, SH; static int[,] src; static bool[,] bg; static Dictionary<string, View> V;
    static double Lum(int c) { return .3 * (c >> 16 & 255) + .59 * (c >> 8 & 255) + .11 * (c & 255); }

    static void Load(string f)
    {
        using (var b = new Bitmap(f))
        {
            SW = b.Width; SH = b.Height; src = new int[SW, SH]; bg = new bool[SW, SH]; var d = b.LockBits(new Rectangle(0, 0, SW, SH), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb); var r = new int[SW * SH]; Marshal.Copy(d.Scan0, r, 0, r.Length); b.UnlockBits(d);
            for (int x = 0; x < SW; x++) for (int y = 0; y < SH; y++) src[x, y] = r[y * SW + x];
        }
        var q = new Stack<Point>(); for (int x = 0; x < SW; x++) for (int y = 0; y < SH; y++) { int c = src[x, y], a = c >> 16 & 255, e = c & 255; if (y == 0 || y == SH - 1 || (Math.Min(a, e) > 235 && Math.Abs(a - e) < 7)) q.Push(new Point(x, y)); }
        while (q.Count > 0)
        {
            var p = q.Pop(); if (p.X < 0 || p.Y < 0 || p.X >= SW || p.Y >= SH || bg[p.X, p.Y]) continue; int c = src[p.X, p.Y], R = c >> 16 & 255, G = c >> 8 & 255, B = c & 255, lo = Math.Min(R, Math.Min(G, B)), hi = Math.Max(R, Math.Max(G, B));
            if (lo < 196 || hi - lo > 10) continue; bg[p.X, p.Y] = true; q.Push(new Point(p.X + 1, p.Y)); q.Push(new Point(p.X - 1, p.Y)); q.Push(new Point(p.X, p.Y + 1)); q.Push(new Point(p.X, p.Y - 1));
        }
    }
    static bool In(double[] p, double x, double y)
    { bool r = false; for (int i = 0, j = p.Length / 2 - 1; i < p.Length / 2; j = i++) { double xi = p[i * 2], yi = p[i * 2 + 1], xj = p[j * 2], yj = p[j * 2 + 1]; if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) r = !r; } return r; }
    static double[] D(string s) { return s.Split(new[] { ',', ' ' }, StringSplitOptions.RemoveEmptyEntries).Select(q => double.Parse(q, System.Globalization.CultureInfo.InvariantCulture)).ToArray(); }

    // keep = outline, minus = outlines taken away, fills = "rgb|outline" painted where another piece hid this one
    static Part Cut(string keep, string[] minus, string[] fills)
    {
        var k = D(keep); var mi = minus.Select(D).ToArray(); var fi = fills.Select(f => { var s = f.Split('|'); return new { c = C(Convert.ToInt32(s[0], 16)), p = D(s[1]) }; }).ToArray();
        double x0 = k[0], x1 = k[0], y0 = k[1], y1 = k[1]; foreach (var a in new[] { k }.Concat(fi.Select(f => f.p))) for (int i = 0; i < a.Length; i += 2) { x0 = Math.Min(x0, a[i]); x1 = Math.Max(x1, a[i]); y0 = Math.Min(y0, a[i + 1]); y1 = Math.Max(y1, a[i + 1]); }
        var r = new Part { x0 = (int)x0 - 2, y0 = (int)y0 - 2, w = (int)(x1 - x0) + 5, h = (int)(y1 - y0) + 5 }; r.m = new bool[r.w, r.h]; r.c = new int[r.w, r.h]; var own = new bool[r.w, r.h];
        for (int i = 0; i < r.w; i++) for (int j = 0; j < r.h; j++)
        {
            int x = i + r.x0, y = j + r.y0; if (x < 0 || y < 0 || x >= SW || y >= SH) continue; if (y < 634 && In(k, x, y) && !bg[x, y] && !mi.Any(q => In(q, x, y))) { r.m[i, j] = true; r.c[i, j] = src[x, y]; }
        }
        // peel the thick black contour; a one-pixel contour is drawn again at game size
        for (int n = 0; n < 10; n++)
        {
            var kill = new List<Point>(); for (int i = 1; i < r.w - 1; i++) for (int j = 1; j < r.h - 1; j++) if (r.m[i, j] && (n < 1 || Lum(r.c[i, j]) < 36 || (n < 3 && Lum(r.c[i, j]) > 150)) && (!r.m[i - 1, j] || !r.m[i + 1, j] || !r.m[i, j - 1] || !r.m[i, j + 1])) kill.Add(new Point(i, j));
            foreach (var p in kill) r.m[p.X, p.Y] = false;
        }
        foreach (var f in fi) for (int i = 0; i < r.w; i++) for (int j = 0; j < r.h; j++) if (!r.m[i, j] && In(f.p, i + r.x0, j + r.y0)) { r.m[i, j] = true; r.c[i, j] = f.c; }
        return r;
    }
    static readonly string[] NONE = new string[0];

    static void Views()
    {
        V = new Dictionary<string, View>(); Action<string, double> v = (n, cx) => V[n] = new View { cx = cx };
        v("S", 256); v("SE", 706); v("E", 1072); v("NE", 1442); v("N", 1875);
        Action<string, string, string, string[], string[]> add = (n, k, poly, minus, fill) => V[n].p[k] = Cut(poly, minus, fill);

        // ---- front
        string sh = "325,326,378,275,408,275,461,320,461,448,410,498,378,498,352,474,325,442", hd = "140,30,372,30,372,196,340,208,318,212,300,220,286,232,276,246,236,246,226,232,212,220,194,212,172,208,140,196";
        add("S", "head", hd, NONE, NONE);
        add("S", "shield", sh, NONE, NONE);
        add("S", "arm", "112,271,118,271,150,276,172,283,174,330,176,345,166,372,158,392,156,430,148,450,130,462,112,560,50,560,50,490,84,390,78,360,96,320,112,310", NONE, new[] { "3a393c|122,262,164,262,164,290,122,290" });
        add("S", "torso", "88,204,424,204,424,266,394,271,362,276,345,283,345,466,304,466,286,480,268,490,244,490,226,480,208,466,150,466,150,395,176,345,172,283,150,276,118,271,88,266", new[] { hd, sh }, new[] { "2a292c|338,268,392,268,380,304,338,304", "3a393c|316,285,346,285,346,372,316,372", "2a292c|318,372,344,372,344,412,318,412", "4a494c|322,414,346,414,342,456,322,456", "2a292c|200,214,312,214,300,250,212,250" });
        add("S", "shinA", "150,466,208,466,226,478,250,492,254,492,254,606,222,606,202,586,125,586,125,560,140,490", NONE, NONE);
        add("S", "shinB", "262,492,268,492,286,478,304,466,350,466,378,490,392,586,311,586,291,606,259,606,259,492", new[] { sh }, NONE);
        add("S", "bootA", "125,586,202,586,222,606,254,606,254,650,125,650", NONE, NONE);
        add("S", "bootB", "392,586,311,586,291,606,259,606,259,650,392,650", NONE, NONE);

        // ---- three-quarter front (A = near = her... the character's right leg, B = far)
        sh = "777,326,812,274,842,274,880,316,880,450,836,505,812,505,800,490,777,448"; hd = "590,30,815,30,815,190,796,206,782,212,770,232,762,246,738,246,716,232,694,222,664,214,640,208,610,208,590,180";
        add("SE", "head", hd, NONE, NONE);
        add("SE", "shield", sh, NONE, NONE);
        string arm = "575,271,585,271,625,279,650,283,648,300,642,325,638,345,632,385,626,420,622,440,606,450,590,480,584,556,528,556,528,500,556,420,546,370,560,320,580,310", baton = "574,424,602,424,606,450,590,480,584,556,528,556,528,500,560,440";
        add("SE", "arm", arm, NONE, new[] { "3a393c|588,262,640,262,640,290,588,290" }); add("SE", "bare", arm, new[] { baton }, new[] { "3a393c|588,262,640,262,640,290,588,290" });
        add("SE", "torso", "554,204,836,204,836,266,812,274,797,283,797,462,772,464,758,486,722,488,704,474,690,462,628,462,626,420,632,385,638,345,642,325,648,300,650,283,625,279,585,271,554,266", new[] { hd, sh }, new[] { "2a292c|768,285,792,285,792,350,768,350", "19171a|768,350,790,350,790,360,768,360", "2a292c|768,360,790,360,790,408,768,408", "3a393c|770,416,794,416,790,456,772,456", "2a292c|650,214,775,214,765,250,670,250" });
        add("SE", "shinA", "606,462,690,462,706,478,716,498,706,530,704,586,650,586,636,604,590,602,606,520", NONE, NONE);
        add("SE", "shinB", "712,500,722,486,758,486,772,466,796,466,808,500,806,584,768,586,750,607,719,606,706,590,706,530", new[] { sh }, NONE);
        add("SE", "bootA", "590,602,636,604,650,586,704,586,718,606,718,650,590,650", NONE, NONE);
        add("SE", "bootB", "719,606,750,607,768,586,806,584,848,606,848,650,719,650", NONE, NONE);

        // ---- side
        sh = "1142,266,1152,270,1186,304,1186,464,1142,516,1124,514,1124,480,1140,480,1142,400,1144,350,1149,320,1149,290"; hd = "976,30,1186,30,1186,162,1164,170,1164,252,1136,252,1118,236,1098,220,1076,212,1040,207,1004,206,986,190,976,160";
        arm = "1012,272,1040,264,1085,274,1084,300,1080,328,1092,350,1094,372,1094,420,1090,436,1104,462,1137,520,1135,560,1084,560,1060,500,1040,452,1025,445,1018,392,1002,386,1002,345,1018,330"; baton = "1050,432,1084,424,1092,440,1137,520,1135,560,1084,560,1046,452";
        string pa = "980,286,980,250,1024,211,1074,211,1104,252,1104,276,1085,274,1040,264,1010,272,994,286";
        add("E", "head", hd, NONE, NONE);
        add("E", "shield", sh, NONE, new[] { "3a393c|1100,300,1142,300,1140,480,1112,480" });
        add("E", "pauldron", pa, NONE, NONE);
        add("E", "arm", arm, NONE, new[] { "3a393c|1018,250,1076,250,1076,290,1018,290" }); add("E", "bare", arm, new[] { baton }, new[] { "3a393c|1018,250,1076,250,1076,290,1018,290" });
        add("E", "torso", "994,206,1140,240,1149,262,1149,320,1144,350,1142,398,1140,482,1120,482,1112,462,1010,462,1006,430,1016,425,1016,385,1000,340,994,284", new[] { hd, pa, arm }, new[] { "4a494c|1006,270,1100,262,1096,352,1016,352,1006,320", "3a393c|1022,360,1100,360,1100,382,1022,382", "2a292c|1020,382,1100,382,1100,412,1020,412", "cfab7c|1052,388,1072,388,1072,408,1052,408", "4a494c|1020,416,1108,416,1108,454,1020,454", "2a292c|1012,190,1108,190,1120,262,1010,262", "19171a|1016,350,1100,350,1100,361,1016,361" });
        string gap = "1008,476,1090,476,1096,505,1090,560,1107,564,1107,580,1086,588,1074,606,1062,598,1008,600";
        add("E", "shin", gap, new[] { arm }, new[] { "9c9797|1050,486,1072,486,1080,504,1050,504", "6e6b6d|1050,504,1080,504,1076,526,1050,526", "19171a|1040,526,1084,526,1084,537,1040,537", "5b5a5c|1050,537,1086,537,1088,563,1050,563" });
        add("E", "boot", "1000,600,1062,598,1074,606,1088,586,1112,584,1152,606,1152,650,1000,650", NONE, NONE);

        // ---- three-quarter back (A = near = right leg, on the viewer's right)
        sh = "1274,318,1326,273,1345,277,1362,282,1366,310,1380,335,1384,390,1376,400,1374,460,1360,470,1345,505,1325,508,1274,455"; hd = "1342,30,1566,30,1566,150,1552,190,1535,214,1505,214,1480,208,1380,208,1366,200,1342,170";
        arm = "1480,284,1490,282,1520,273,1552,273,1556,310,1566,325,1586,360,1586,440,1600,500,1624,520,1624,560,1570,560,1556,500,1530,455,1515,440,1512,410,1496,385,1490,340,1484,300"; baton = "1544,440,1576,430,1586,440,1600,500,1624,520,1624,560,1570,560,1556,500,1530,455";
        add("NE", "head", hd, NONE, NONE);
        add("NE", "shield", sh, NONE, NONE);
        add("NE", "arm", arm, NONE, new[] { "3a393c|1490,262,1546,262,1546,290,1490,290" }); add("NE", "bare", arm, new[] { baton }, new[] { "3a393c|1490,262,1546,262,1546,290,1490,290" });
        add("NE", "torso", "1316,204,1576,204,1576,268,1520,274,1490,282,1486,300,1490,340,1498,385,1514,410,1514,462,1455,466,1436,488,1396,488,1372,468,1374,400,1384,390,1380,335,1366,310,1362,282,1345,277,1316,270", new[] { hd }, new[] { "2a292c|1364,285,1384,285,1390,350,1366,350", "19171a|1366,350,1390,350,1390,360,1366,360", "2a292c|1366,360,1390,360,1390,408,1366,408", "3a393c|1366,416,1386,416,1386,456,1368,456", "2a292c|1384,206,1500,206,1480,250,1384,250" });
        add("NE", "shinA", "1424,490,1436,488,1456,466,1514,466,1530,500,1520,560,1524,585,1508,586,1494,606,1480,597,1424,597,1432,560", NONE, NONE);
        add("NE", "shinB", "1350,470,1376,470,1398,488,1422,490,1424,560,1428,592,1424,602,1412,606,1394,594,1330,594,1346,560,1346,490", new[] { sh }, NONE);
        add("NE", "bootA", "1425,597,1480,597,1494,606,1508,586,1562,602,1562,650,1425,650", NONE, NONE);
        add("NE", "bootB", "1300,594,1394,594,1412,606,1424,602,1424,650,1300,650", NONE, NONE);

        // ---- back (A = right leg, on the viewer's right)
        sh = "1688,322,1740,270,1765,272,1800,283,1800,380,1796,462,1782,475,1764,502,1738,502,1688,455"; hd = "1762,30,1986,30,1986,160,1972,200,1948,208,1800,208,1778,200,1762,160";
        add("N", "head", hd, NONE, NONE);
        add("N", "shield", sh, NONE, NONE);
        add("N", "arm", "1950,282,1985,274,2010,270,2010,310,2040,335,2046,400,2046,440,2050,500,2070,520,2070,560,2010,560,1995,490,1985,450,1974,435,1970,395,1958,365,1956,345,1950,330", NONE, new[] { "3a393c|1962,262,2004,262,2004,290,1962,290" });
        add("N", "torso", "1728,204,2028,204,2028,266,2008,270,1985,274,1950,282,1950,345,1945,370,1960,400,1972,440,1972,462,1935,466,1922,480,1900,488,1846,488,1830,475,1815,466,1790,466,1795,460,1800,380,1800,283,1765,272,1728,266", new[] { hd }, new[] { "2a292c|1794,285,1812,285,1812,350,1794,350", "2a292c|1794,360,1812,360,1812,408,1794,408", "2a292c|1816,206,1934,206,1926,250,1826,250" });
        add("N", "shinA", "1876,490,1900,488,1920,470,1965,468,1985,500,1975,560,1982,597,1876,597", NONE, NONE);
        add("N", "shinB", "1768,470,1830,470,1846,488,1872,490,1872,597,1768,597,1780,560,1768,500", new[] { sh }, NONE);
        add("N", "bootA", "1874,597,2002,597,2002,650,1874,650", NONE, NONE);
        add("N", "bootB", "1744,597,1874,597,1874,650,1744,650", NONE, NONE);
    }

    static int Tone(int[] t, double[] cut, double v, int shade) { int i = 0; while (i < cut.Length && v >= cut[i]) i++; return t[Math.Max(0, i - shade)]; }
    // source point (sx,sy) lands on game point (gx,gy); turn in radians, clockwise on screen; mir flips left-right
    static void Put(int[,] to, Part p, double sx, double sy, double gx, double gy, double turn, bool mir, int shade, double wide = 1, double tall = 1)
    {
        Rolled(ref gx, ref gy); turn += ROLL; const int N = 5; var r = new int[W, H]; double co = Math.Cos(turn), si = Math.Sin(turn), m = mir ? -1 : 1; double rad = Math.Sqrt(Math.Pow(Math.Max(Math.Abs(p.x0 - sx), Math.Abs(p.x0 + p.w - sx)), 2) + Math.Pow(Math.Max(Math.Abs(p.y0 - sy), Math.Abs(p.y0 + p.h - sy)), 2)) / K + 2;
        var st = new double[N * N]; var ru = new double[N * N]; var br = new double[N * N];
        for (int X = Math.Max(1, (int)(gx - rad)); X < Math.Min(W - 1, gx + rad); X++) for (int Y = Math.Max(1, (int)(gy - rad)); Y < Math.Min(H - 1, gy + rad); Y++)
        {
            int n = 0, a = 0, b = 0, c = 0, g = 0;
            for (int i = 0; i < N; i++) for (int j = 0; j < N; j++)
            {
                double ux = X + (i + .5) / N - gx, uy = Y + (j + .5) / N - gy, qx = ux * co + uy * si, qy = -ux * si + uy * co; int x = (int)Math.Floor(sx + qx * K * m / wide) - p.x0, y = (int)Math.Floor(sy + qy * K / tall) - p.y0; if (x < 0 || y < 0 || x >= p.w || y >= p.h || !p.m[x, y]) continue;
                n++; int k = p.c[x, y], R = k >> 16 & 255, G = k >> 8 & 255, B = k & 255; double l = Lum(k);
                if (B - R > 60) g++; else if (R - B > 34 && R - G > .28 * R) ru[b++] = l; else if (R - B > 34) br[c++] = l; else st[a++] = l;
            }
            if (n * 2 < N * N) continue; int o;
            if (g * 5 >= n * 2) o = g * 3 > n * 2 ? CYAN : CYAN2;
            else if (b >= a && b >= c) { Array.Sort(ru, 0, b); o = Tone(RUST, RUSTCUT, ru[b / 2], shade); }
            else if (c >= a) { Array.Sort(br, 0, c); o = Tone(BRASS, BRASSCUT, br[c / 2], shade); }
            else { Array.Sort(st, 0, a); o = Tone(STEEL, STEELCUT, st[a / 2], shade); }
            r[X, Y] = o;
        }
        Lay(to, r);
    }
    static void Lay(int[,] to, int[,] r)
    {
        for (int x = 1; x < W - 1; x++) for (int y = 1; y < H - 1; y++) if (r[x, y] == 0 && (r[x - 1, y] != 0 || r[x + 1, y] != 0 || r[x, y - 1] != 0 || r[x, y + 1] != 0)) to[x, y] = LINE;
        for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (r[x, y] != 0) to[x, y] = r[x, y];
    }
    static void Tube(int[,] to, double x0, double y0, double x1, double y1, double rad, int shade)
    {
        Rolled(ref x0, ref y0); Rolled(ref x1, ref y1); var r = new int[W, H]; double vx = x1 - x0, vy = y1 - y0, q = vx * vx + vy * vy + .001;
        for (int X = 1; X < W - 1; X++) for (int Y = (int)Math.Max(1, Math.Min(y0, y1) - rad - 1); Y < Math.Min(H - 1, Math.Max(y0, y1) + rad + 1); Y++) { double ux = X + .5 - x0, uy = Y + .5 - y0, t = Math.Max(0, Math.Min(1, (ux * vx + uy * vy) / q)), ex = ux - t * vx, ey = uy - t * vy; if (ex * ex + ey * ey < rad * rad) r[X, Y] = STEEL[Math.Max(0, (ex < -rad * .2 ? 3 : 2) - shade)]; }
        Lay(to, r);
    }

    // z = foot forward, y = foot lifted, r = foot roll; swing = right arm forward (the shield arm goes the other way)
    public class Pose { public double by, hy, ay, sy, zR, yR, rR, zL, yL, rL, swing, sway, hip, lean, tilt, shz, shy; public double[] arm; public int glow; }
    static double Smooth(double q) { return q * q * (3 - 2 * q); }
    static void Step(double u, double st, double up, double T, out double z, out double y, out double r)
    {
        u -= Math.Floor(u); y = 0; r = 0;
        if (u < T) { z = st - 2 * st * u / T; if (u < .08) r = -.1 * (1 - u / .08); if (u > T - .14) { double e = (u - T + .14) / .14; r = .32 * e * e; y = .8 * e * e; } }
        else { double q = (u - T) / (1 - T); z = -st + 2 * st * Smooth(q); y = .8 * (1 - q) + up * Math.Sin(Math.PI * q); r = .32 * (1 - q) - .1 * q; }
    }
    public static Pose Walk(int i)
    {
        double u = i / 12.0, P2 = 2 * Math.PI; var p = new Pose(); Step(u, 7.5, 3.4, .58, out p.zR, out p.yR, out p.rR); Step(u + .5, 7.5, 3.4, .58, out p.zL, out p.yL, out p.rL);
        Func<double, double> bob = q => Math.Round(1 + Math.Cos(2 * P2 * (q - .05))); p.by = bob(u); p.hy = bob(u - .08); p.ay = bob(u - .04); p.sy = bob(u - .1);
        p.swing = -Math.Cos(P2 * (u - .07)); p.sway = Math.Sin(P2 * (u + .02)); return p;
    }
    static readonly double[] BR = { 0, -.4, -1, -1, -1, -1, -.4, 0 };
    public static Pose Idle(int i)
    {   // slow, heavy breath: chest first, then helmet, arms and shield
        Func<int, double> b = k => Math.Round(BR[((i - k) % 8 + 8) % 8]); return new Pose { by = b(0), hy = b(1), ay = b(1), sy = b(1), swing = 0 };
    }

    // d: 0 S, 1 SE, 2 E, 3 NE, 4 N, 5 NW, 6 W, 7 SW
    public static int[,] Draw(Pose p, int d)
    {
        var o = new int[W, H]; bool mir = d > 4; string vn = new[] { "S", "SE", "E", "NE", "N", "NE", "E", "SE" }[d]; var v = V[vn]; bool side = vn == "E"; double m = mir ? -1 : 1, th = d * Math.PI / 4, sn = Math.Round(Math.Sin(th), 6), cs = Math.Round(Math.Cos(th), 6);
        double sw = Side(p, d), hf = Fore(p, d), by = p.by + hf, rot = p.lean * sn * .7 * Math.PI / 180; Func<double, double> gx = x => CX + (x - v.cx) / K * m, gy = y => GY + (y - FOOT) / K;
        // ---- legs. A is the leg nearest the viewer (or the character's right in S and N)
        bool aRight = !mir; double lx = side ? 1052 : 0;
        // picture x of the ankles, picture x of the hips
        double ankA = vn == "S" ? 190 : vn == "SE" ? 660 : vn == "NE" ? 1478 : vn == "N" ? 1930 : 1052, ankB = vn == "S" ? 322 : vn == "SE" ? 768 : vn == "NE" ? 1376 : vn == "N" ? 1820 : 1052;
        double low = side ? 0 : Math.Max(Math.Round(p.zR * cs * .26) - Math.Round(p.yR), Math.Round(p.zL * cs * .26) - Math.Round(p.yL)); // the lowest foot stays on the ground row
        Action<bool> leg = near =>
        {
            bool right = near == aRight; double z = right ? p.zR : p.zL, up = right ? p.yR : p.yL, ro = (right ? p.rR : p.rL) * sn; double sx = near ? ankA : ankB; int shade = side && !near ? 2 : 0; double off = side && !near ? 2 * m : 0;
            double dx = z * sn, dy = z * cs * .26 - up; if (!side) { dx = Math.Round(dx); dy = Math.Round(z * cs * .26) - low - Math.Round(up); } else dy = -up;
            double fx = gx(sx) + dx + off, ay0 = gy(592), fy = ay0 + dy, hx = gx(sx) + off + sw, hy = gy(445) + by, L = ay0 - gy(503);
            // knee: above the ankle, pulled toward the hip line and pushed forward when the leg folds
            double len = Math.Sqrt((fx - hx) * (fx - hx) + (fy - hy) * (fy - hy)), full = ay0 - gy(445), fold = Math.Sqrt(Math.Max(0, full * full - len * len)) * .42; if (fold < 1.4) fold = 0; double t = L / full, kx = fx + (hx - fx) * t + fold * sn, ky = fy + (hy - fy) * t; double turn = Math.Atan2(kx - fx, Math.Max(3, fy - ky));
            if (!side) { turn *= .6; if (Math.Abs(sn) < .01) turn = 0; }
            Tube(o, hx, hy, kx, ky, side ? 4.2 : 3.6, shade);
            string sfx = side ? "" : near ? "A" : "B"; double lift = 0; if (!side) lift = Math.Round((by - dy) * .35); // the greave settles between hip and boot
            Put(o, v.p["shin" + sfx], sx, 592, fx, fy + (side ? 0 : Math.Max(0, Math.Min(1, lift))), turn, mir, shade);
            Put(o, v.p["boot" + sfx], sx, 592, fx, fy, ro, mir, shade);
        };
        // ---- arms
        double fw = p.swing, ab = p.ay; double ang = side ? .24 : Math.Abs(sn) > .1 ? .13 : 0; double fr = Math.Round(fw * cs * -1.0); // front and back: the arm comes nearer or goes away, one pixel
        Action baton = () =>
        {   // character's right arm
            if (!mir) { var q = v.p["arm"]; double sx = vn == "S" ? 142 : vn == "SE" ? 614 : side ? 1047 : vn == "NE" ? 1520 : 1984; Put(o, q, sx, 275, gx(sx) + sw, gy(275) + ab + (side ? 0 : Math.Min(0, -fr) + 0), -fw * ang, false, 0); }
            else if (side) Put(o, v.p["arm"], 1047, 275, gx(1047) - 1 + sw, gy(275) + ab, fw * .24, true, 2);
            else { bool f = d == 7; var u = V[f ? "S" : "N"]; double sx = f ? 142 : 1984; Put(o, u.p["arm"], sx, 275, CX + (f ? -11.5 : 12) + sw, gy(275) + ab, fw * ang * 1, false, 1); }
        };
        Action shield = () =>
        {   // character's left arm; it swings against the right one
            var lean = Hinge(p, d, CX + sw, gy(387) + by); double shx = Math.Round(lean[0] - CX - sw + p.shz * sn), s = -fw, y = p.sy + hf + Math.Round(lean[1] - gy(387) - by + p.shz * cs * .26 + p.shy); if (!mir && !side) { double sx = vn == "S" ? 392 : vn == "SE" ? 828 : vn == "NE" ? 1330 : 1744; Put(o, v.p["shield"], sx, 387, gx(sx) + sw + shx + Math.Round(s * sn * 1.2), gy(387) + y + Math.Round(s * cs * .7), 0, false, 0); }
            else if (!mir) Put(o, v.p["shield"], 1160, 387, gx(1160) + Math.Round(s * 1.6), gy(387) + y, 0, false, 0);
            else
            {
                double sx = side ? 1047 : vn == "SE" ? 614 : 1520; Put(o, v.p["bare"], sx, 275, gx(sx) + sw, gy(275) + ab + hf, s * ang * .7 + rot + p.shz * .05 * Math.Abs(sn), true, 0);
                double c = side ? gx(1062) : vn == "SE" ? gx(600) : gx(1546); var a = d == 5 ? V["SE"].p["shield"] : V["S"].p["shield"]; Put(o, a, d == 5 ? 828 : 392, 387, Math.Round(c) + sw + shx + Math.Round(s * sn * (side ? 1.8 : 1.3)), gy(387) + y + Math.Round(s * cs * .5), 0, false, 0, d == 5 ? .8 : 1);
            }
        };
        Action torso = () => { if (rot == 0) Put(o, v.p["torso"], v.cx, 400, CX + sw, gy(400) + by, 0, mir, 0); else { var q = Hinge(p, d, CX + sw, gy(400) + by); Put(o, v.p["torso"], v.cx, 400, CX + sw + Math.Round(q[0] - CX - sw), gy(400) + by + Math.Round(q[1] - gy(400) - by), rot, mir, 0); } };
        Action head = () => { if (rot == 0) Put(o, v.p["head"], v.cx, 140, CX + sw, gy(140) + p.hy + hf, 0, mir, 0); else { var q = Hinge(p, d, CX + sw, gy(215) + by); Put(o, v.p["head"], v.cx, 215, CX + sw + Math.Round(q[0] - CX - sw), gy(215) + p.hy + hf + Math.Round(q[1] - gy(215) - by), 6 * Math.Round((p.lean * .35 + p.tilt) * sn / 6) * Math.PI / 180, mir, 0); } };

        if (p.arm != null)
        {   // jointed right arm: in front of the body when it reaches toward the viewer, behind it when it reaches away
            double reach = Math.Sin(p.arm[0] * Math.PI / 180) * L1 + Math.Sin(p.arm[1] * Math.PI / 180) * L2; Action arm = () => DrawArm(o, p, d, d > 4 ? 1 : 0); string top = vn == "SE" ? "554,204,660,204,660,284,554,268" : "1456,204,1580,204,1580,268,1456,290";
            if (d == 0) { bool a = p.zR < p.zL; leg(a); leg(!a); if (reach <= 2) arm(); torso(); head(); if (reach > 2) arm(); shield(); }
            else if (d == 4) { shield(); bool a = p.zR > p.zL; leg(a); leg(!a); if (reach >= -4) arm(); torso(); head(); if (reach < -4) arm(); }
            else if (d == 1) { leg(false); leg(true); torso(); shield(); arm(); Top(o, v, "torso", sw, by, mir, top, p, d); head(); }
            else if (d == 3) { shield(); leg(false); leg(true); torso(); arm(); Top(o, v, "torso", sw, by, mir, top, p, d); head(); }
            else { bool over = d == 7 && reach > 6; if (!over) arm(); leg(false); leg(true); torso(); if (over) arm(); shield(); Top(o, v, "torso", sw, by, mir, top, p, d); head(); }
        }
        else if (d == 0) { bool aFirst = p.zR < p.zL; leg(aFirst); leg(!aFirst); baton(); torso(); head(); shield(); }
        else if (d == 1) { leg(false); leg(true); torso(); shield(); baton(); Top(o, v, "torso", sw, by, mir, "554,204,660,204,660,284,554,268"); head(); }
        else if (d == 2) { shield(); leg(false); leg(true); torso(); baton(); Put(o, v.p["pauldron"], 1047, 260, gx(1047) + sw, gy(260) + by, 0, mir, 0); head(); }
        else if (d == 3) { shield(); leg(false); leg(true); torso(); baton(); Top(o, v, "torso", sw, by, mir, "1456,204,1580,204,1580,268,1456,290"); head(); }
        else if (d == 4) { shield(); bool aFirst = p.zR > p.zL; leg(aFirst); leg(!aFirst); baton(); torso(); head(); }
        else if (d == 5) { baton(); leg(false); leg(true); torso(); shield(); Top(o, v, "torso", sw, by, mir, "1456,204,1580,204,1580,268,1456,290"); head(); }
        else if (d == 6) { baton(); leg(false); leg(true); torso(); shield(); Put(o, v.p["pauldron"], 1047, 260, gx(1047) + sw, gy(260) + by, 0, mir, 0); head(); }
        else { baton(); leg(false); leg(true); torso(); shield(); Top(o, v, "torso", sw, by, mir, "554,204,660,204,660,284,554,268"); head(); }
        for (int x = 0; x < W; x++) { bool cut = false; for (int y = 128; y < H; y++) if (o[x, y] != 0) { o[x, y] = 0; cut = true; } if (cut) o[x, 127] = LINE; }
        return o;
    }
    // draws one corner of a piece again (the near shoulder plate) over the arm
    static readonly Dictionary<string, Part> TOPS = new Dictionary<string, Part>();
    static void Top(int[,] o, View v, string part, double sw, double by, bool mir, string poly, Pose p = null, int d = 0)
    {
        Part t; lock (TOPS) if (!TOPS.TryGetValue(poly, out t)) { var s = v.p[part]; var q = D(poly); t = new Part { x0 = s.x0, y0 = s.y0, w = s.w, h = s.h, c = s.c, m = new bool[s.w, s.h] }; for (int i = 0; i < s.w; i++) for (int j = 0; j < s.h; j++) t.m[i, j] = s.m[i, j] && In(q, i + s.x0, j + s.y0); TOPS[poly] = t; }
        double Y = GY + (400 - FOOT) / K + by; if (p == null || p.lean * Sin8(d) == 0) { Put(o, t, v.cx, 400, CX + sw, Y, 0, mir, 0); return; }
        var h = Hinge(p, d, CX + sw, Y); Put(o, t, v.cx, 400, CX + sw + Math.Round(h[0] - CX - sw), Y + Math.Round(h[1] - Y), p.lean * Sin8(d) * .7 * Math.PI / 180, mir, 0);
    }

    static bool ready; public static void Init(string design) { if (ready) return; Load(design); Views(); BattleParts(); ready = true; }
    static int[,] Frame(string a, int i, int d) { if (a != "idle" && a != "walk") return Field(a, i, d); return Draw(a == "idle" ? Idle(i) : Walk(i), d); }
    // rows = directions, columns = idle 0,3 + walk frames
    public static string Board(string design, string file, int z)
    {
        Init(design); var fr = new[] { "idle:0", "idle:3", "walk:0", "walk:2", "walk:4", "walk:6", "walk:8", "walk:10" }; const int cw = 100, ch = 94; var res = new int[fr.Length * 8][,]; var log = new List<string>();
        Parallel.For(0, res.Length, k => { var s = fr[k % fr.Length].Split(':'); res[k] = Frame(s[0], int.Parse(s[1]), k / fr.Length); });
        using (var b = new Bitmap(fr.Length * cw * z, 8 * ch * z, PixelFormat.Format32bppArgb))
        {
            var raw = new int[b.Width * b.Height]; int back = C(0x6e7684); for (int k = 0; k < res.Length; k++) for (int x = 0; x < cw * z; x++) for (int y = 0; y < ch * z; y++) { int c = res[k][46 + x / z, 40 + y / z]; raw[(k / fr.Length * ch * z + y) * b.Width + k % fr.Length * cw * z + x] = c == 0 ? back : c; }
            var d = b.LockBits(new Rectangle(0, 0, b.Width, b.Height), ImageLockMode.WriteOnly, b.PixelFormat); Marshal.Copy(raw, 0, d.Scan0, raw.Length); b.UnlockBits(d); b.Save(file);
        }
        return "board ok";
    }
    // every idle and walk frame: checks that the soles touch the ground and nothing hits the frame edge
    public static string Check(string design)
    {
        Init(design); var log = new System.Collections.Concurrent.ConcurrentBag<string>();
        Parallel.For(0, 160, k => { int d = k / 20, i = k % 20; string a = i < 8 ? "idle" : "walk"; var f = Frame(a, i < 8 ? i : i - 8, d); int x0 = 999, x1 = 0, y0 = 999, y1 = 0; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (f[x, y] != 0) { x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); y1 = Math.Max(y1, y); } if (x0 < 3 || x1 > W - 4 || y1 < 126 || y1 > 130) log.Add(a + i + " dir" + d + " x" + x0 + "-" + x1 + " y" + y0 + "-" + y1); if (a == "idle" && i == 0) log.Add("size dir" + d + ": x" + x0 + "-" + x1 + " y" + y0 + "-" + y1); });
        return string.Join("\n", log.OrderBy(q => q));
    }
    public static int[,] Get(string a, int i, int d) { return Frame(a, i, d); }
}
