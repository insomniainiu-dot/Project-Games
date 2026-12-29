using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading.Tasks;

// Onyx sniper: cuts the user's five-view picture into pieces and moves them at game size (192x160 frame, 76 px tall, soles on row 127).
// Head, body, arms and rifle are placed once per direction and only slide by whole pixels, so they never flicker; only the legs bend.
public static partial class Onyx
{
    public const int W = 192, H = 160; const double K = 8; const int TRACK = 2;
    static int C(int rgb) { return unchecked((int)0xff000000) | rgb; }
    static readonly int LINE = C(0x171516);
    static readonly int[][] TONE = {
        new[]{0x19181a,0x242324,0x302f31,0x3d3c3f,0x4b4a4e,0x5e5d62,0x777679,0x97959a,0xb9b6bd}, new[]{0x4c4a55,0x74717f,0x9c99a8,0xbfbcc9,0xdcdae4,0xf1f0f6}, new[]{0xb98472,0xdcae9c,0xf0cfc0,0xf9e3d8},
        new[]{0x1d6272,0x2b98ab,0x3fcbe2,0x6fe6f4,0xc4f8fb}, new[]{0x5b86ab,0x86aed3,0xa9cbec,0xcfe4f8}, new[]{0x2d4350,0x426072,0x58809a,0x7199b0} };
    static readonly double[][] CUT = { new double[]{26,38,50,62,76,94,118,146}, new double[]{95,128,158,188,215}, new double[]{140,185,218}, new double[]{95,135,175,215}, new double[]{140,172,205}, new double[]{70,96,124} };
    static double Lum(int c) { return .3 * (c >> 16 & 255) + .59 * (c >> 8 & 255) + .11 * (c & 255); }
    static int Kind(int c, bool head) { double l = Lum(c); int d = (c & 255) - (c >> 16 & 255); if (d > 105) return 3; if (d > 28) return l > 145 ? 4 : l > 45 ? 5 : 0; if (d < -14 && l > 110) return 2; return head && l > 112 ? 1 : 0; }

    class Part { public bool[,] m; public int[,] c; public int x0, y0, w, h; public double[] a; } // a = the piece's own bone: x0,y0,x1,y1 in the picture
    class View { public int x0, ox; public Part bp, tA, sA, bA, tB, sB, bB; public int[,] head, shut, body; } // A = leg on the viewer's left in S; near leg in SE, E, NE; right leg in N
    static int SW, SH; static int[,] src; static bool[,] bg; static Dictionary<string, View> V; static Dictionary<string, Part> P; static List<Layer>[] BACK, FRONT;
    class Layer { public int[,] px; public bool shoulder, gun; } // the upper arms move with the chest, forearms and rifle a little later

    static void Load(string f)
    {
        using (var b = new Bitmap(f)) { SW = b.Width; SH = b.Height; src = new int[SW, SH]; bg = new bool[SW, SH]; var d = b.LockBits(new Rectangle(0, 0, SW, SH), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb); var r = new int[SW * SH]; Marshal.Copy(d.Scan0, r, 0, r.Length); b.UnlockBits(d); for (int x = 0; x < SW; x++) for (int y = 0; y < SH; y++) src[x, y] = r[y * SW + x]; }
        var q = new Stack<Point>(); for (int x = 0; x < SW; x++) for (int y = 0; y < SH; y++) { int c = src[x, y], a = c >> 16 & 255, e = c & 255; if (x == 0 || y == 0 || x == SW - 1 || y == SH - 1 || (y > 290 && Math.Min(a, e) > 236 && Math.Abs(a - e) < 5)) q.Push(new Point(x, y)); }
        while (q.Count > 0) { var p = q.Pop(); if (p.X < 0 || p.Y < 0 || p.X >= SW || p.Y >= SH || bg[p.X, p.Y]) continue; int c = src[p.X, p.Y], R = c >> 16 & 255, G = c >> 8 & 255, B = c & 255, lo = Math.Min(R, Math.Min(G, B)), hi = Math.Max(R, Math.Max(G, B)); if (lo < 200 || hi - lo > 10) continue; bg[p.X, p.Y] = true; q.Push(new Point(p.X + 1, p.Y)); q.Push(new Point(p.X - 1, p.Y)); q.Push(new Point(p.X, p.Y + 1)); q.Push(new Point(p.X, p.Y - 1)); }
    }
    static bool In(double[] p, double x, double y) { bool r = false; for (int i = 0, j = p.Length / 2 - 1; i < p.Length / 2; j = i++) { double xi = p[i * 2], yi = p[i * 2 + 1], xj = p[j * 2], yj = p[j * 2 + 1]; if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) r = !r; } return r; }
    static double[] D(string s) { return s.Split(new[] { ',', ' ' }, StringSplitOptions.RemoveEmptyEntries).Select(q => double.Parse(q, System.Globalization.CultureInfo.InvariantCulture)).ToArray(); }
    static double[] Flip(double[] p, double axis2) { var r = (double[])p.Clone(); for (int i = 0; i < r.Length; i += 2) r[i] = axis2 - r[i]; return r; }

    static Part Cut(double[] k, double[] bone, double[][] minus = null, string[] fills = null)
    {
        double x0 = 9999, x1 = 0, y0 = 9999, y1 = 0; for (int i = 0; i < k.Length; i += 2) { x0 = Math.Min(x0, k[i]); x1 = Math.Max(x1, k[i]); y0 = Math.Min(y0, k[i + 1]); y1 = Math.Max(y1, k[i + 1]); }
        var r = new Part { x0 = (int)x0 - 2, y0 = (int)y0 - 2, w = (int)(x1 - x0) + 5, h = (int)(y1 - y0) + 5, a = bone }; r.m = new bool[r.w, r.h]; r.c = new int[r.w, r.h];
        for (int i = 0; i < r.w; i++) for (int j = 0; j < r.h; j++) { int x = i + r.x0, y = j + r.y0; if (x < 0 || y < 0 || x >= SW || y >= SH || bg[x, y] || !In(k, x, y)) continue; if (minus != null && minus.Any(q => In(q, x, y))) continue; r.m[i, j] = true; r.c[i, j] = src[x, y]; }
        for (int n = 0; n < 9; n++) { var kill = new List<Point>(); for (int i = 1; i < r.w - 1; i++) for (int j = 1; j < r.h - 1; j++) if (r.m[i, j] && (!r.m[i - 1, j] || !r.m[i + 1, j] || !r.m[i, j - 1] || !r.m[i, j + 1])) { double l = Lum(r.c[i, j]); if (n < 1 || l < 28 || (n < 3 && l > 150)) kill.Add(new Point(i, j)); } foreach (var p in kill) r.m[p.X, p.Y] = false; }
        if (fills != null) foreach (var f in fills) { var s = f.Split('|'); int c = C(Convert.ToInt32(s[0], 16)); var q = D(s[1]); for (int i = 0; i < r.w; i++) for (int j = 0; j < r.h; j++) if ((!r.m[i, j] || Lum(r.c[i, j]) < 20) && In(q, i + r.x0, j + r.y0)) { r.m[i, j] = true; r.c[i, j] = c; } }
        return r;
    }

    // (sx,sy) of the picture lands on (gx,gy) of the frame; the picture direction sa turns to the frame direction ga (radians); ka = picture pixels per game pixel along it, kb across; mir swaps the two sides
    static int[,] Put(Part p, double sx, double sy, double gx, double gy, double sa, double ga, double ka, double kb, bool mir, int shade, int face = 0)
    {
        var r = new int[W, H]; const int N = 7; double ec = Math.Cos(sa), es = Math.Sin(sa), tc = Math.Cos(ga), ts = Math.Sin(ga), s = mir ? -1 : 1; double far = 0;
        foreach (double X in new[] { p.x0 - sx, p.x0 + p.w - sx }) foreach (double Y in new[] { p.y0 - sy, p.y0 + p.h - sy }) far = Math.Max(far, Math.Sqrt(X * X + Y * Y)); far = far / Math.Min(ka, kb) + 2;
        var v = new double[6][]; for (int i = 0; i < 6; i++) v[i] = new double[N * N]; var c = new int[6];
        for (int X = (int)Math.Max(1, gx - far); X < Math.Min(W - 1, gx + far); X++) for (int Y = (int)Math.Max(1, gy - far); Y < Math.Min(H - 1, gy + far); Y++)
        {
            int n = 0; Array.Clear(c, 0, 6); for (int i = 0; i < N; i++) for (int j = 0; j < N; j++)
            {
                double ux = X + (i + .5) / N - gx, uy = Y + (j + .5) / N - gy, a = (ux * tc + uy * ts) * ka, b = (-ux * ts + uy * tc) * kb * s; int x = (int)Math.Floor(sx + a * ec - b * es) - p.x0, y = (int)Math.Floor(sy + a * es + b * ec) - p.y0;
                if (x < 0 || y < 0 || x >= p.w || y >= p.h || !p.m[x, y]) continue; n++; int q = p.c[x, y], k = Kind(q, y + p.y0 < face); v[k][c[k]++] = Lum(q);
            }
            if (n * 2 < N * N) continue; int w = 0; for (int i = 1; i < 6; i++) if (c[i] > c[w]) w = i; if (c[3] * 10 >= n * 3) w = 3;
            Array.Sort(v[w], 0, c[w]); double l = v[w][c[w] / 2]; int z = 0; while (z < CUT[w].Length && l >= CUT[w][z]) z++; r[X, Y] = C(TONE[w][Math.Max(0, Math.Min(TONE[w].Length - 1, w == 0 || shade > 0 ? z - shade : z))]);
        }
        return r;
    }
    // soft: below this row the contour is only drawn on empty ground, so the hips run into the thighs without a seam
    static void Lay(int[,] to, int[,] r, int dx = 0, int dy = 0, bool flip = false, int soft = 999)
    {
        Func<int, int, int> g = (x, y) => { x -= dx; y -= dy; if (flip) x = W - 1 - x; return x < 0 || y < 0 || x >= W || y >= H ? 0 : r[x, y]; };
        for (int x = 1; x < W - 1; x++) for (int y = 1; y < H - 1; y++) if (g(x, y) == 0 && (g(x - 1, y) != 0 || g(x + 1, y) != 0 || g(x, y - 1) != 0 || g(x, y + 1) != 0) && (y - dy < soft || to[x, y] == 0)) to[x, y] = LINE;
        for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) { int c = g(x, y); if (c != 0) to[x, y] = c; }
    }
    static double GX(View v, double x) { return (x - v.x0) / K + v.ox; }
    static double GY(double y) { return (y - 36) / K + 52; }
    static int[,] Rest(View v, Part p, int face) { return Put(p, v.x0, 36, v.ox, 52, 0, 0, K, K, false, 0, face); }
    // lays a piece's bone from one point to another
    static int[,] Bone(Part p, double x0, double y0, double x1, double y1, bool mir, int shade, double wide = 1)
    { double sx = p.a[2] - p.a[0], sy = p.a[3] - p.a[1], tx = x1 - x0, ty = y1 - y0; return Put(p, p.a[0], p.a[1], x0, y0, Math.Atan2(sy, sx), Math.Atan2(ty, tx), Math.Sqrt(sx * sx + sy * sy) / Math.Max(2, Math.Sqrt(tx * tx + ty * ty)), K / wide, mir, shade); }

    // ---- small lights, eyes and mouth: same places as in the approved stills (x,y counted from the still's corner)
    static bool Glow(int c) { return TONE[3].Any(t => C(t) == c); }
    static void Touch(int[,] f, View w, string v, bool head)
    {
        int ax = w.ox - 1, ay = 51; const int G = 0x3fcbe2, M = 0xb07a69; Action<int, int[]> dots = (c, q) => { for (int i = 0; i < q.Length; i += 2) f[ax + q[i], ay + q[i + 1]] = C(c); };
        Action<int, int, int, int, int, int> lines = (x0, x1, a0, a1, b0, b1) => { for (int y = 36; y < 43; y++) { for (int x = x0; x <= x1; x++) if (Glow(f[ax + x, ay + y])) f[ax + x, ay + y] = C(0x302f31); f[ax + (y < 38 ? a0 : a1), ay + y] = f[ax + (y < 38 ? b0 : b1), ay + y] = C(G); } };
        Action<int> cells = x => { for (int y = 43; y < 48; y++) for (int i = x - 1; i < x + 4; i++) if (Glow(f[ax + i, ay + y]) || i == x + 1) f[ax + i, ay + y] = C(0x242324); for (int y = 44; y < (v == "SE" ? 46 : 47); y++) f[ax + x, ay + y] = f[ax + x + 2, ay + y] = C(y == 44 ? 0x6fe6f4 : G); };
        if (v == "S" && head) { for (int y = 18; y < 22; y++) for (int x = 11; x < 19; x++) f[ax + 37 - x, ay + y] = f[ax + x, ay + y]; dots(G, new[] { 12, 7, 16, 7, 14, 9, 21, 7, 25, 7, 23, 9 }); dots(M, new[] { 18, 24, 19, 24 }); }
        if (v == "S" && !head) { lines(14, 23, 16, 17, 21, 20); cells(23); }
        if (v == "SE" && head) { dots(G, new[] { 19, 7, 23, 7, 21, 9, 26, 7, 30, 7, 28, 9 }); dots(0xf9e3d8, new[] { 25, 24 }); dots(M, new[] { 23, 24, 24, 24 }); }
        if (v == "SE" && !head) { lines(18, 26, 20, 21, 25, 24); cells(26); }
        if (v == "E" && head) { dots(G, new[] { 29, 7, 32, 7, 31, 10 }); dots(M, new[] { 28, 24 }); }
        if (v == "NE" && head) dots(G, new[] { 32, 7, 32, 10 });
    }

    static bool ready;
    public static void Init(string design)
    {
        if (ready) return; Load(design); V = new Dictionary<string, View>(); P = new Dictionary<string, Part>();
        Func<string, Part[]> three = s => { var q = s.Split('/'); var j = D(q[3]); return new[] { Cut(D(q[0]), new[] { j[0], j[1], j[2], j[3] }), Cut(D(q[1]), new[] { j[2], j[3], j[4], j[5] }), Cut(D(q[2]), new[] { j[4], j[5], j[4] + 40, j[5] }) }; };
        Func<string, double, Part[]> threeF = (s, ax) => { var q = s.Split('/'); var j = Flip(D(q[3]), ax); return new[] { Cut(Flip(D(q[0]), ax), new[] { j[0], j[1], j[2], j[3] }), Cut(Flip(D(q[1]), ax), new[] { j[2], j[3], j[4], j[5] }), Cut(Flip(D(q[2]), ax), new[] { j[4], j[5], j[4] + 40, j[5] }) }; };
        Action<string, int, int, string, string, double[][], string[], Part[], Part[]> add = (n, x0, ox, head, body, minus, fill, A, B) =>
        {
            var v = new View { x0 = x0, ox = ox, tA = A[0], sA = A[1], bA = A[2], tB = B[0], sB = B[1], bB = B[2] }; V[n] = v;
            v.head = Rest(v, Cut(D(head), null), 250); Touch(v.head, v, n, true); v.shut = Shut(v.head, v, n); v.bp = Cut(D(body), null, minus, fill); v.body = Rest(v, v.bp, 0); Touch(v.body, v, n, false);
        };
        // ---- arms and rifle
        const string up = "100,256,150,252,158,258,156,300,153,330,150,352,135,360,90,346,90,318,105,290", lo = "101,350,142,360,128,385,118,400,120,455,62,455,62,405,78,383,90,365";
        P["U"] = Cut(D(up), D("133,285,118,350")); P["F"] = Cut(D(lo), D("116,352,93,424"));
        Func<string, double[]> back = s => { var q = D(s); for (int i = 0; i < q.Length; i += 2) q[i] += 1408; return q; }; P["Ub"] = Cut(back(up), back("133,285,118,350")); P["Fb"] = Cut(back(lo), back("116,352,93,424"));
        var eu = D("870,254,928,254,932,272,924,300,926,322,922,346,915,357,866,357,858,335,865,310,871,290"); var ef = D("868,350,910,350,912,385,912,410,916,430,908,452,862,452,852,420,860,395,870,380"); P["Ue"] = Cut(eu, D("897,284,893,350")); P["Fe"] = Cut(ef, D("893,352,885,424"));
        P["gun"] = Cut(D("1785,20,1965,20,1965,645,1785,645"), null);

        string leg = "122,420,150,404,206,404,206,440,198,480,194,502,135,502,134,490,118,490,118,425/124,502,138,490,185,490,198,510,198,540,190,581,130,581,122,540,122,515/108,576,200,576,200,646,108,646/168,420,160,505,153,592";
        add("S", 60, 78, "60,20,349,20,349,225,305,254,262,256,238,272,234,250,222,240,186,240,174,250,170,272,146,256,104,254,60,225", "152,238,258,238,262,300,257,345,250,350,248,365,268,372,277,405,274,432,220,436,204,446,190,436,135,432,132,405,140,372,163,365,160,350,152,345", null, null, three(leg), threeF(leg, 409));
        add("SE", 421, 77, "421,20,700,20,700,215,672,235,640,258,614,268,608,262,596,245,580,240,562,244,560,262,545,262,520,254,480,254,465,240,421,215", "535,235,640,235,636,262,630,290,624,330,622,360,625,372,644,378,642,405,642,432,600,440,585,438,560,432,510,432,512,385,522,370,540,365,538,348,534,340,534,262", null, null,
            three("494,425,520,404,580,404,586,425,585,455,575,490,560,504,512,504,510,490,494,488/486,512,512,498,520,489,562,489,574,505,572,530,556,545,554,581,490,581,486,545/474,576,565,576,566,646,474,646/545,420,543,508,525,592"),
            three("582,404,642,404,652,425,650,486,638,490,636,504,580,504,578,480,584,455/566,515,578,500,600,489,642,489,642,530,628,552,628,579,572,581,570,545,565,540/567,577,640,573,672,600,672,646,567,646/612,420,610,508,604,592"));
        var E = three("860,440,905,412,962,404,974,440,968,465,946,492,940,502,885,514,874,506,868,470,860,465/858,512,875,503,908,503,925,489,949,489,947,520,932,545,928,581,860,581,858,545/850,577,930,575,950,590,980,602,980,646,850,646/912,420,908,508,892,592");
        E[0] = Cut(D("860,440,905,412,962,404,974,440,968,465,946,492,940,502,885,514,874,506,868,470,860,465"), new double[] { 912, 420, 908, 508 }, new[] { ef }, new[] { "2a292e|866,412,882,410,882,500,866,480", "3b3a40|882,410,922,408,914,425,908,482,882,482", "19181a|868,440,908,440,908,446,868,446", "4b4a50|872,446,906,446,906,458,872,458", "19181a|868,458,908,458,908,464,868,464" });
        add("E", 765, 78, "765,20,1036,20,1036,200,1010,215,985,246,950,247,945,264,925,262,880,254,852,262,820,250,765,215", "850,240,965,240,987,290,987,312,970,330,970,372,980,378,978,408,970,410,968,432,862,432,862,405,866,360,862,345,852,310,848,285", new[] { eu, ef },
            new[] { "3d3c42|876,296,918,290,922,306,876,314", "34333a|872,322,920,318,922,332,870,336", "2b2a30|862,258,934,258,928,341,864,341", "19181a|864,341,928,341,928,346,864,346", "2d2c32|872,346,930,346,926,372,872,372", "19181a|868,372,926,372,926,379,868,379", "333238|870,379,884,379,884,400,870,400", "45444a|886,379,912,379,912,400,886,400", "2a292e|864,402,882,402,882,432,864,432", "3b3a40|882,404,922,404,922,432,882,432" }, E, E);
        add("NE", 1120, 79, "1120,20,1392,20,1392,210,1360,235,1345,245,1338,258,1325,262,1290,252,1200,252,1180,252,1120,220", "1196,238,1300,238,1292,260,1290,300,1296,345,1296,365,1316,375,1320,405,1318,432,1290,436,1255,448,1235,436,1190,432,1190,400,1198,375,1212,365,1210,345,1202,320,1198,262", null, null,
            three("1256,404,1318,404,1320,420,1336,425,1336,488,1318,490,1318,502,1264,504,1260,480,1252,450/1246,516,1262,503,1318,492,1324,500,1322,535,1310,545,1308,576,1256,581,1255,545,1246,540/1245,577,1310,573,1328,592,1354,604,1354,646,1245,646/1290,420,1286,508,1282,592"),
            three("1176,425,1200,404,1258,404,1252,450,1255,480,1245,507,1194,507,1192,490,1176,488/1169,515,1185,501,1240,501,1245,520,1242,545,1232,560,1230,581,1176,581,1174,550,1169,545/1159,600,1166,577,1236,577,1244,600,1244,646,1159,646/1222,420,1208,508,1202,592"));
        leg = "1526,425,1550,404,1614,404,1612,445,1602,480,1598,506,1546,506,1544,492,1526,490/1532,516,1546,503,1596,503,1606,516,1606,540,1598,581,1538,581,1538,550,1532,545/1517,576,1610,576,1610,646,1517,646/1580,420,1570,508,1565,592";
        add("N", 1469, 78, "1469,20,1762,20,1762,225,1700,255,1660,252,1570,252,1530,255,1469,225", "1560,238,1670,238,1670,300,1668,345,1656,350,1655,365,1672,372,1684,400,1684,432,1616,448,1548,432,1547,400,1558,372,1574,365,1572,350,1562,345,1560,300", null, null, threeF(leg, 3231), three(leg));
        foreach (var v in V.Values) foreach (var s in new[] { v.sA, v.sB }.Distinct()) Widen(s); Hold(); ready = true;
    }

    static void Widen(Part p)
    { var c = (int[,])p.c.Clone(); for (int x = 3; x < p.w - 3; x++) for (int y = 0; y < p.h; y++) if (p.m[x, y] && Kind(c[x, y], false) != 3) for (int i = -3; i < 4; i++) if (p.m[x + i, y] && Kind(c[x + i, y], false) == 3) { p.c[x, y] = c[x + i, y]; break; } }

    // ---- the two-handed hold. One row per direction, frame coordinates:
    // grip x,y | rifle angle in degrees (0 = right, 90 = down) | rifle length 0-1 | grip to front hand in game px at full length
    static readonly double[][] RIFLE = {
        new double[]{ 89.5, 93, 24, .92, 17 }, new double[]{ 94, 93.5, 13, 1, 17 }, new double[]{ 98.5, 94, 8, .86, 17 }, new double[]{ 101, 96, -9, .72, 15 },
        new double[]{ 102, 95, 157, .9, 16 }, new double[]{ 98, 95.5, 173, .92, 16 }, new double[]{ 97, 95.5, 172, .86, 15 }, new double[]{ 88.5, 92.5, 35, .84, 17 } };
    static double[] Elbow(double sx, double sy, double hx, double hy, double u, double f, double side)
    { double dx = hx - sx, dy = hy - sy, d = Math.Max(.1, Math.Sqrt(dx * dx + dy * dy)), t = Math.Min(d, (u + f) * .995), a = (u * u - f * f + t * t) / (2 * t), h = Math.Sqrt(Math.Max(0, u * u - a * a)) * side, k = d / t; return new[] { sx + dx / d * a * k - dy / d * h, sy + dy / d * a * k + dx / d * h }; }
    static void Hold()
    {
        BACK = new List<Layer>[8]; FRONT = new List<Layer>[8]; Parallel.For(0, 8, d => Arms(d, RIFLE[d], BACK[d] = new List<Layer>(), FRONT[d] = new List<Layer>()));
    }
    static void Arms(int d, double[] q, List<Layer> b, List<Layer> f)
    {
            double a = q[2] * Math.PI / 180, gx = q[0], gy = q[1], fx = gx + Math.Cos(a) * q[4] * q[3], fy = gy + Math.Sin(a) * q[4] * q[3];
            bool left = Math.Cos(a) < 0; var gun = Put(P["gun"], 1846, 478, gx, gy - 1, -Math.PI / 2, a, 606 / (58 * q[3]), 10.2, !left, 0);
            // vl = arm on the viewer's left, vr = on the viewer's right; hand = where its fist goes
            Action<List<Layer>, string, bool, double, double, double, double, double, double, double, int, int> arm = (to, kit, vr, sx, sy, hx, hy, u, l, side, what, shade) =>
            { var e = Elbow(sx, sy, hx, hy, u, l, side); if ((what & 1) != 0) to.Add(new Layer { px = Bone(P["U" + kit], sx, sy, e[0], e[1], vr, shade), shoulder = true }); if ((what & 2) != 0) to.Add(new Layer { px = Bone(P["F" + kit], e[0], e[1], hx, hy, vr, shade == 0 ? -1 : shade) }); };
            if (d == 0) { arm(f, "", false, 87.2, 83.1, gx, gy, 7.6, 8, 1, 1, 0); arm(f, "", true, 104.8, 83.1, fx, fy, 8, 9, -1, 1, 0); f.Add(new Layer { px = gun, gun = true }); arm(f, "", false, 87.2, 83.1, gx, gy, 7.6, 8, 1, 2, 0); arm(f, "", true, 104.8, 83.1, fx, fy, 8, 9, -1, 2, 0); }
            if (d == 1) { arm(b, "", true, 104.5, 83.1, fx, fy, 8, 9, -1, 1, 1); f.Add(new Layer { px = gun, gun = true }); arm(f, "", true, 104.5, 83.1, fx, fy, 8, 9, -1, 2, 0); arm(f, "", false, 88.6, 83.1, gx, gy, 8, 8.6, 1, 3, 0); }
            if (d == 2) { arm(f, "e", false, 98, 84, fx, fy + 1, 8.3, 9.4, 1, 2, 2); f.Add(new Layer { px = gun, gun = true }); arm(f, "e", false, 94.5, 83, gx, gy, 8.2, 8.6, 1, 3, 0); }
            if (d == 3) { b.Add(new Layer { px = gun, gun = true }); arm(b, "b", false, 92, 88, fx, fy, 8, 9, 1, 2, 1); arm(b, "b", false, 87.8, 83.1, gx - 4, gy - 1, 8, 8.6, 1, 3, 1); arm(f, "b", true, 103.6, 83.1, gx - 1, gy, 8.2, 8.6, -1, 1, 0); arm(b, "b", true, 103.6, 83.1, gx - 1, gy, 8.2, 8.6, -1, 2, 0); }
            if (d == 4) { b.Add(new Layer { px = gun, gun = true }); arm(b, "b", false, 87.2, 83.1, fx, fy, 8.2, 8.6, 1, 2, 0); arm(b, "b", true, 104.8, 83.1, gx - 2, gy, 8.2, 8.6, -1, 2, 0); arm(f, "b", false, 87.2, 83.1, fx, fy, 8.2, 8.6, 1, 1, 0); arm(f, "b", true, 104.8, 83.1, gx - 2, gy, 8.2, 8.6, -1, 1, 0); }
            if (d == 5) { b.Add(new Layer { px = gun, gun = true }); arm(b, "b", true, 104.2, 83.1, gx - 3, gy - .5, 8, 8.6, -1, 3, 1); arm(f, "b", false, 88.4, 83.1, fx, fy, 8.2, 8.8, 1, 3, 0); }
            if (d == 6) { for (int x = 103; x < W; x++) for (int y = 0; y < H; y++) gun[x, y] = 0; b.Add(new Layer { px = gun, gun = true }); arm(f, "e", true, 97.5, 83, fx, fy, 8.3, 9.4, -1, 3, 0); }
            if (d == 7) { arm(b, "", false, 87.5, 83.1, gx, gy, 7.6, 8, 1, 1, 1); f.Add(new Layer { px = gun, gun = true }); arm(f, "", false, 87.5, 83.1, gx, gy, 7.6, 8, 1, 2, 0); arm(f, "", true, 103.4, 83.1, fx, fy, 8.2, 8.8, -1, 3, 0); }
    }

    // chest one row higher: everything above the waist moves up and the waist row is drawn twice
    static int[,] Fill(int[,] b) { const int WAIST = 91; var r = (int[,])b.Clone(); for (int x = 0; x < W; x++) for (int y = 0; y < WAIST; y++) r[x, y] = b[x, y + 1]; return r; }
    // closed eyes: the lash line sinks and curves down in dark brown, the lid is skin with a faint fold
    static int[,] Shut(int[,] h, View w, string v)
    {
        var f = (int[,])h.Clone(); int ax = w.ox - 1, ay = 51; const int SKIN = 0xf9e3d8, SIDE = 0xf0cfc0, FOLD = 0xe6c0b0, LASH = 0x553a38; Action<int, int[]> dots = (c, q) => { for (int i = 0; i < q.Length; i += 2) f[ax + q[i], ay + q[i + 1]] = C(c); };
        Action<int, int, int, int> skin = (x0, x1, y0, y1) => { for (int x = x0; x <= x1; x++) for (int y = y0; y <= y1; y++) f[ax + x, ay + y] = C(SKIN); };
        if (v == "S") { skin(12, 16, 18, 20); dots(0xbfbcc9, new[] { 11, 18 }); dots(SIDE, new[] { 12, 18, 12, 20 }); dots(FOLD, new[] { 13, 18, 14, 18, 15, 18 }); dots(LASH, new[] { 12, 19, 13, 20, 14, 20, 15, 20, 16, 19 }); for (int y = 18; y < 21; y++) for (int x = 11; x < 17; x++) f[ax + 37 - x, ay + y] = f[ax + x, ay + y]; }
        if (v == "SE") { skin(17, 22, 18, 20); skin(26, 27, 18, 20); dots(SIDE, new[] { 17, 18, 27, 20 }); dots(FOLD, new[] { 18, 18, 19, 18, 20, 18, 26, 18 }); dots(LASH, new[] { 17, 19, 18, 20, 19, 20, 20, 20, 21, 19, 26, 20, 27, 19 }); }
        if (v == "E") { skin(23, 28, 18, 20); dots(SIDE, new[] { 23, 18 }); dots(FOLD, new[] { 24, 18, 25, 18, 26, 18 }); dots(LASH, new[] { 24, 19, 25, 20, 26, 20, 27, 20 }); }
        if (v == "NE") dots(LASH, new[] { 28, 20 }); return f;
    }

    // ---- movement. z = foot forward, y = foot lifted, r = foot roll
    public class Pose { public double by, cy, hy, sy, ay, ax, zR, yR, rR, zL, yL, rL, track; public bool shut, empty, front; public double shear; public double[] hold, floor; } // shear = lean of the upper body, hold = rifle place other than RIFLE, floor = dropped rifle x,y,angle, front = rifle before the face; by = hips, cy = chest above the hips, hy = head, sy = shoulders, ay = forearms and rifle
    static double Smooth(double q) { return q * q * (3 - 2 * q); }
    static void Step(double u, double st, double up, double T, out double z, out double y, out double r)
    {
        u -= Math.Floor(u); y = 0; r = 0;
        if (u < T) { z = st - 2 * st * u / T; if (u < .08) r = -.12 * (1 - u / .08); if (u > T - .14) { double e = (u - T + .14) / .14; r = .36 * e * e; y = .8 * e * e; } }
        else { double q = (u - T) / (1 - T); z = -st + 2 * st * Smooth(q); y = .8 * (1 - q) + up * Math.Sin(Math.PI * q); r = .36 * (1 - q) - .12 * q; }
    }
    public static Pose Walk(int i)
    {   // same step length and time on the ground as the other 76 px characters, so the feet do not slide
        double u = i / 12.0, P2 = 2 * Math.PI; var p = new Pose { track = TRACK }; Step(u, 7.5, 3.6, .58, out p.zR, out p.yR, out p.rR); Step(u + .5, 7.5, 3.6, .58, out p.zL, out p.yL, out p.rL);
        Func<double, double> bob = q => Math.Round(.9 + .9 * Math.Cos(2 * P2 * (q - .05))); p.by = bob(u); p.hy = bob(u - .07); p.ay = p.sy = bob(u - .04); p.ax = Math.Round(.7 * Math.Sin(P2 * (u - .05))); return p;
    }
    // breath: the chest fills first, then the head, last the rifle; feet, legs and belt never move. One blink per loop.
    // The board piece holds frames 0 2 4 6 for almost half a second each, so the eyes must be open on those.
    public static Pose Idle(int i) { return new Pose { cy = i > 0 && i < 5 ? -1 : 0, sy = i > 0 && i < 5 ? -1 : 0, hy = i > 1 && i < 6 ? -1 : 0, ay = i > 2 && i < 7 ? -1 : 0, shut = i == 5 }; }
    static int Slide(Pose p) { return (int)Math.Round(p.shear * 17); }
    // upper body leans by sliding whole rows, so no pixel changes colour
    static int[,] Lean(int[,] b, double k, bool mir) { var r = new int[W, H]; for (int y = 0; y < H; y++) { int s = y < 100 ? (int)Math.Round(k * (100 - y)) : 0; for (int x = 0; x < W; x++) { int c = b[mir ? W - 1 - x : x, y]; if (c != 0 && x + s >= 0 && x + s < W) r[x + s, y] = c; } } return r; }
    // d: 0 S, 1 SE, 2 E, 3 NE, 4 N, 5 NW, 6 W, 7 SW
    public static int[,] Draw(Pose p, int d)
    {
        var o = new int[W, H]; bool mir = d > 4; string vn = new[] { "S", "SE", "E", "NE", "N", "NE", "E", "SE" }[d]; var v = V[vn]; bool side = vn == "E", flat = vn == "S" || vn == "N"; double m = mir ? -1 : 1, th = d * Math.PI / 4, sn = Math.Round(Math.Sin(th), 6), cs = Math.Round(Math.Cos(th), 6); int by = (int)p.by, ay = (int)p.ay, ax = (int)p.ax;
        double low = side ? 0 : Math.Max(Math.Round(p.zR * cs * .26) - Math.Round(p.yR), Math.Round(p.zL * cs * .26) - Math.Round(p.yL));
        Action<bool> leg = A =>
        {
            Part t = A ? v.tA : v.tB, s = A ? v.sA : v.sB, b = A ? v.bA : v.bB; bool right = A != mir; double z = right ? p.zR : p.zL, up = right ? p.yR : p.yL, ro = (right ? p.rR : p.rL) * sn; bool far = !A && !flat; int shade = far && (side || p.track > 0) ? side ? 2 : 1 : 0;
            Func<double, double> gx = x => mir ? W - GX(v, x) : GX(v, x); double other = gx(A ? v.sB.a[2] : v.sA.a[2]), off = side && !A ? 2 * m : 0, ank = gx(s.a[2]); double inn = side ? 0 : Math.Sign(other - ank) * (flat ? p.track : p.track > 0 ? far ? 0 : 1 : 0);
            double dy = side ? -up : Math.Round(z * cs * .26) - low - Math.Round(up), dx = side ? z * sn : Math.Round(z * sn), hx = gx(t.a[0]) + off + inn * .3, hy = GY(t.a[1]) + by, ax0 = ank + off + inn + dx, ay0 = GY(s.a[3]) + dy;
            // knee: on the picture's own line from hip to ankle, pushed forward when the leg folds
            double kx0 = gx(t.a[2]) - gx(t.a[0]), kf = (t.a[3] - t.a[1]) / (s.a[3] - t.a[1]), bow = kx0 - (ank - gx(t.a[0])) * kf, L = (s.a[3] - t.a[1]) / K, len = Math.Sqrt((ax0 - hx) * (ax0 - hx) + (ay0 - hy) * (ay0 - hy)), fold = Math.Sqrt(Math.Max(0, L * L - len * len)) * .46; if (fold < 1.2) fold = 0;
            double kx = hx + (ax0 - hx) * kf + bow + fold * sn, ky = hy + (ay0 - hy) * kf;
            var th0 = Bone(t, hx, hy, kx, ky, mir, shade); var sh0 = Bone(s, kx, ky, ax0, ay0, mir, shade); var bo = Put(b, b.a[0], b.a[1], ax0, ay0, 0, mir ? Math.PI + ro : ro, K, K, mir, shade);
            Lay(o, th0); Lay(o, sh0); Lay(o, bo);
        };
        var back = BACK[d]; var fore = FRONT[d]; if (p.hold != null) Arms(d, p.hold, back = new List<Layer>(), fore = new List<Layer>()); int sl = Slide(p); if (p.floor != null) Lay(o, Rifle(p.floor[0], p.floor[1], Rad(p.floor[2])));
        Action<List<Layer>> arms = l => { foreach (var q in l) if (!q.gun || !p.empty) Lay(o, q.px, ax + sl, q.shoulder ? (int)p.sy : ay); }; arms(back);
        if (flat) { bool a = (d == 0) == (p.zR < p.zL); leg(a); leg(!a); } else { leg(false); leg(true); }
        var bd = p.cy < 0 ? Fill(v.body) : v.body; Action head = () => Lay(o, p.shut ? v.shut : v.head, (int)Math.Round(p.shear * 21), (int)p.hy, mir);
        if (p.shear == 0) Lay(o, bd, 0, by, mir, 99); else Lay(o, Lean(bd, p.shear, mir), 0, by, false, 99); if (p.front) { head(); arms(fore); } else { arms(fore); head(); }
        for (int x = 0; x < W; x++) { bool cut = false; for (int y = 128; y < H; y++) if (o[x, y] != 0) { o[x, y] = 0; cut = true; } if (cut) o[x, 127] = LINE; }
        return o;
    }
    public static int[,] Get(string a, int i, int d) { return Draw(a == "idle" ? Idle(i) : Walk(i), d); }

    // rows = directions, columns = idle 0 and 4 + walk 0 2 4 6 8 10
    public static string Board(string design, string file, int z)
    {
        Init(design); var fr = new[] { "idle:0", "walk:0", "walk:2", "walk:4", "walk:6", "walk:8", "walk:10" }; const int cw = 100, ch = 84; int n = fr.Length; var res = new int[n * 8][,]; Parallel.For(0, res.Length, k => { var s = fr[k % n].Split(':'); res[k] = Get(s[0], int.Parse(s[1]), k / n); });
        using (var b = new Bitmap(n * cw * z, 8 * ch * z, PixelFormat.Format32bppArgb))
        {
            var raw = new int[b.Width * b.Height]; int back = C(0x6e7684); for (int k = 0; k < res.Length; k++) for (int x = 0; x < cw * z; x++) for (int y = 0; y < ch * z; y++) { int c = res[k][46 + x / z, 48 + y / z]; raw[(k / n * ch * z + y) * b.Width + k % n * cw * z + x] = c == 0 ? back : c; }
            var d = b.LockBits(new Rectangle(0, 0, b.Width, b.Height), ImageLockMode.WriteOnly, b.PixelFormat); Marshal.Copy(raw, 0, d.Scan0, raw.Length); b.UnlockBits(d); b.Save(file);
        }
        return "board ok";
    }
    // idle: pixels that change below the belt (must be 0) and frames with closed eyes
    public static string Still() { var r = new List<string>(); for (int d = 0; d < 8; d++) { var a = Get("idle", 0, d); int low = 0, eyes = 0; for (int i = 0; i < 8; i++) { var f = Get("idle", i, d); for (int x = 0; x < W; x++) for (int y = 110; y < H; y++) if (f[x, y] != a[x, y]) low++; if (Idle(i).shut) eyes++; } r.Add("dir" + d + " leg pixels moving " + low + ", blink frames " + eyes); } return string.Join("\n", r); }
    // walk frames in which the two boots cover each other, per direction (counted on the ankle distance)
    public static string Legs()
    { var r = new List<string>(); for (int d = 0; d < 8; d++) { int n = 0; double wide = 0; for (int i = 0; i < 12; i++) { var f = Get("walk", i, d); int run = 0, best = 0, lo = 999, hi = 0; for (int x = 0; x < W; x++) { bool on = false; for (int y = 119; y < 128; y++) if (f[x, y] != 0) on = true; if (on) { lo = Math.Min(lo, x); hi = Math.Max(hi, x); run++; best = Math.Max(best, run); } else run = 0; } if (hi - lo + 1 <= 13) n++; wide = Math.Max(wide, hi - lo + 1); } r.Add("dir" + d + " one-boot frames " + n + ", widest " + wide); } return string.Join("\n", r); }
    // every idle and walk frame: soles on the ground row, nothing near the frame edge, height, feet distance
    public static string Check()
    {
        var log = new ConcurrentBag<string>(); Parallel.For(0, 160, k =>
        {
            int d = k / 20, i = k % 20; string a = i < 8 ? "idle" : "walk"; if (i >= 8) i -= 8; var f = Get(a, i, d); int x0 = 999, x1 = 0, y0 = 999, y1 = 0; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (f[x, y] != 0) { x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); y1 = Math.Max(y1, y); }
            if (x0 < 3 || x1 > W - 4 || y1 != 127) log.Add("BAD " + a + i + " dir" + d + " x" + x0 + "-" + x1 + " y" + y0 + "-" + y1); if (a == "idle" && i == 0) log.Add("size dir" + d + ": x" + x0 + "-" + x1 + " y" + y0 + "-" + y1);
        });
        return string.Join("\n", log.OrderBy(q => q));
    }
}
