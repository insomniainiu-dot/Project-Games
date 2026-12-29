using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Threading.Tasks;

// Moves the parts of the approved 76 px still. All coordinates of parts and joints are picture pixels of design_original.png.
// Views are the five in the picture (S SE E NE N); NW W SW are mirrored, with the sword staying in her right hand.
public static partial class Still
{
    class Seg { public bool[,] m; public int x0, x1, y0, y1; }
    class Limb { public double[] a, b, c; public Seg s1, s2, s3; } // joints a-b-c; parts: upper, lower, foot
    class Vw { public double cx; public Limb armA, armB, legA, legB; public Seg body, head; public int[][] face; }
    static Vw[] VS; static Seg SWORD;
    static readonly double[] AXIS = { 191.5, 576, 922, 1259, 1627 };
    static double[] D(string s) { return s.Split(',').Select(q => double.Parse(q)).ToArray(); }
    static double[] Flip(double[] p, double sum) { var r = (double[])p.Clone(); for (int i = 0; i < r.Length; i += 2) r[i] = sum - r[i]; return r; }
    static bool In(double[] p, double x, double y)
    { bool r = false; for (int i = 0, j = p.Length / 2 - 1; i < p.Length / 2; j = i++) { double xi = p[i * 2], yi = p[i * 2 + 1], xj = p[j * 2], yj = p[j * 2 + 1]; if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) r = !r; } return r; }
    static Seg Cut(int a, int b, Func<int, int, bool> f)
    { var s = new Seg { m = new bool[SW, SH], x0 = SW, x1 = 0, y0 = SH, y1 = 0 }; for (int x = Math.Max(0, a); x < Math.Min(SW, b); x++) for (int y = 0; y < SH; y++) if (ink[x, y] && f(x, y)) { s.m[x, y] = true; s.x0 = Math.Min(s.x0, x); s.x1 = Math.Max(s.x1, x); s.y0 = Math.Min(s.y0, y); s.y1 = Math.Max(s.y1, y); } return s; }

    static void Rig(List<int[]> runs, string patch)
    {
        string[] armA = { "113,300,115,272,130,264,151,264,151,285,143,300,142,330,150,345,125,400,116,475,0,475,0,340,100,335",
            "476,290,478,268,490,262,525,262,528,290,516,305,512,325,520,345,497,400,487,475,380,475,400,370,440,345,468,310",
            "862,280,868,264,925,262,922,290,912,308,903,325,905,345,890,365,884,400,883,475,825,475,830,380,845,345,858,310",
            "1182,300,1184,272,1200,264,1218,266,1222,290,1213,310,1212,325,1220,340,1205,385,1194,475,1130,475,1140,380,1160,345,1178,310",
            "1536,300,1540,272,1557,264,1578,266,1576,290,1570,310,1570,328,1580,345,1560,385,1549,475,1480,475,1490,400,1510,345,1532,310" };
        string[] armB = { null, "604,326,622,322,640,340,700,400,700,475,628,475,628,400,612,388,602,350", null,
            "1293,290,1293,268,1318,264,1338,272,1342,300,1350,330,1375,350,1410,475,1343,475,1338,400,1322,382,1303,345,1300,325,1303,310", null };
        string[] legA = { "105,410,160,412,178,425,191,440,192,650,90,650", "485,412,545,414,560,440,560,650,470,650", "870,406,905,413,945,413,985,404,985,585,968,606,968,650,870,650",
            "1180,412,1238,412,1250,425,1264,445,1269,500,1269,650,1170,650", "1540,412,1598,412,1612,428,1621,440,1626,500,1626,650,1525,650" };
        string[] legB = { "277,410,222,412,204,425,191,440,192,650,300,650", "560,440,575,424,585,414,640,412,690,650,560,650", null,
            "1264,445,1275,425,1290,412,1345,412,1390,650,1269,650,1269,500", "1621,440,1630,428,1644,412,1702,412,1735,650,1626,650,1626,500" };
        string[] jA = { "127,287,110,360,88,437", "499,288,480,360,462,437", "891,288,870,360,857,437", "1200,287,1183,362,1173,438", "1557,287,1535,362,1519,438" };
        string[] jB = { "255,287,272,360,295,437", "608,300,630,360,650,437", null, "1318,287,1338,362,1362,438", "1684,287,1711,362,1726,438" };
        string[] kA = { "150,395,152,493,147,592", "530,395,531,493,518,592", "925,395,920,493,905,592", "1222,393,1232,488,1230,590", "1581,393,1587,488,1584,590" };
        string[] kB = { "233,395,231,493,235,592", "604,395,600,493,598,592", null, "1302,393,1302,488,1302,590", "1664,393,1662,488,1668,590" };
        // lower hair that hangs beside the shoulders: x limits on both sides, and the bottom row
        double[][] hair = { new double[] { 112, 271 }, new double[] { 475, 622 }, new double[] { 861, 9999 }, new double[] { 1183, 1340 }, new double[] { 1537, 1704 } };
        string[] neck = { "150,246,232,246,232,264,150,264", "520,246,625,246,625,266,520,266", "895,246,945,246,945,266,895,266", "1225,246,1290,246,1290,280,1225,280", "1580,246,1660,246,1660,270,1580,270" };
        VS = new Vw[5]; var rows = File.ReadAllLines(patch).Select(q => q.Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries)).Where(q => q.Length > 3).ToList(); string[] vn = { "S", "SE", "E", "NE", "N" };
        for (int i = 0; i < 5; i++)
        {
            int a = runs[i][0] - 4, b = runs[i][1] + 4; var v = VS[i] = new Vw { cx = AXIS[i] }; double sum = i == 0 ? 382.5 : 3241;
            var pa = D(armA[i]); var pb = i == 2 ? pa : armB[i] != null ? D(armB[i]) : Flip(pa, sum); var la = D(legA[i]); var lb = i == 2 ? la : D(legB[i]); var hr = hair[i]; var nk = D(neck[i]);
            Func<double, double, bool> isHead = (x, y) => y < 262 || (y < 294 && (x < hr[0] || x > hr[1])) || (i == 3 && y < 280 && x > 1226 && x < 1290) || (i == 4 && y < 268);
            v.head = Cut(a, b, (x, y) => isHead(x, y) && !(y >= 262 && (In(pa, x, y) || In(pb, x, y))));
            v.body = Cut(a, b, (x, y) => (!isHead(x, y) || In(nk, x, y)) && !(y > 262 && (In(pa, x, y) || In(pb, x, y))) && !In(la, x, y) && !In(lb, x, y));
            if (i == 2) for (int x = 893; x < 930; x++) for (int y = 250; y < 336; y++) if (!v.body.m[x, y] && In(D("893,250,928,250,928,336,905,336,898,310,893,285"), x, y)) { v.body.m[x, y] = true; back[x, y] = Hex(x < 901 ? "#262529" : "#38373b"); v.body.x0 = Math.Min(v.body.x0, x); v.body.y0 = Math.Min(v.body.y0, y); }
            v.armA = Arm(a, b, pa, D(jA[i])); v.armB = i == 2 ? v.armA : Arm(a, b, pb, D(jB[i])); v.legA = Leg(a, b, la, D(kA[i]), i, pa, pb); v.legB = i == 2 ? v.legA : Leg(a, b, lb, D(kB[i]), i, pa, pb);
            v.face = rows.Where(q => q[0] == vn[i] && int.Parse(q[2]) >= 58 && int.Parse(q[2]) <= 75).SelectMany(q => q.Skip(3).Select((c, k) => new[] { int.Parse(q[1]) + k, int.Parse(q[2]), c == "." || c == "-" ? 0 : Hex(c) })).Where(q => q[2] != 0).ToArray();
        }
        SWORD = Cut(runs[5][0] - 4, runs[5][1] + 4, (x, y) => true);
    }
    static Limb Arm(int a, int b, double[] p, double[] j)
    { return new Limb { a = new[] { j[0], j[1] }, b = new[] { j[2], j[3] }, c = new[] { j[4], j[5] }, s1 = Cut(a, b, (x, y) => y > 262 && y < j[3] + 6 && In(p, x, y)), s2 = Cut(a, b, (x, y) => y > j[3] - 14 && In(p, x, y)) }; }
    static Limb Leg(int a, int b, double[] poly, double[] j, int vi, double[] armA, double[] armB)
    {   // the knee plate goes with the thigh in front views; straps behind the knee do too
        var p = poly; Func<double, double, bool> own = (x, y) => In(poly, x, y) && !In(armA, x, y) && !In(armB, x, y); bool rear = vi > 2; double k = j[2]; Func<double, double, bool> plate = (x, y) => rear ? y < 499 : vi == 2 ? y < 500 || (x > 920 && y < 519 - Math.Max(0, 930 - x)) : y < 519 - Math.Abs(x - k) * .75;
        double lo = p.Where((q, i) => i % 2 == 0).Min(), hi = p.Where((q, i) => i % 2 == 0).Max();
        return new Limb { a = new[] { j[0], j[1] }, b = new[] { j[2], j[3] }, c = new[] { j[4], j[5] },
            s1 = Cut(a, b, (x, y) => y > 398 && plate(x, y) && (own(x, y) || (y < 445 && Math.Abs(x - j[0]) < 26))), s2 = Cut(a, b, (x, y) => y > 482 && y < (vi == 2 ? 594 : 604) && own(x, y)), s3 = Cut(a, b, (x, y) => y > 586 && own(x, y)) };
    }
    static int[,] back;

    // paints a part; inv: game point -> picture point
    static int[,] Paint(Seg s, Func<double, double, double[]> inv, double[] box, int shade, bool sword, bool filled, int[,] exact = null)
    {
        var r = new int[W, H]; const int N = 6; var by = new double[6][]; for (int i = 0; i < 6; i++) by[i] = new double[N * N]; var ct = new int[6]; bool turn = XR != 0; var own = box; if (turn) box = new double[] { 0, 0, W, H }; int bottom = turn ? H - 2 : GY;
        for (int X = Math.Max(2, (int)box[0]); X < Math.Min(W - 2, box[2]); X++) for (int Y = Math.Max(2, (int)box[1]); Y < Math.Min(bottom, box[3]); Y++)
        {
            int n = 0, ne = 0, mid = 0; Array.Clear(ct, 0, 6);
            for (int i = 0; i < N; i++) for (int j = 0; j < N; j++)
            {
                double gx = X + (i + .5) / N, gy = Y + (j + .5) / N; if (turn) { var w = XI(gx, gy); gx = w[0]; gy = w[1]; if (gx < own[0] || gy < own[1] || gx > own[2] || gy > own[3]) continue; } var q = inv(gx, gy); int x = (int)Math.Floor(q[0]), y = (int)Math.Floor(q[1]); if (x < s.x0 || y < s.y0 || x > s.x1 || y > s.y1 || !s.m[x, y]) continue;
                if (exact != null && exact[x, y] != 0) { ne++; if (mid == 0 || (i == 3 && j == 3)) mid = exact[x, y]; } n++; bool bk = filled && back[x, y] != 0; int c = bk ? back[x, y] : src[x, y], k = bk ? 4 : Kind(c, y, sword); by[k][ct[k]++] = Lum(c);
            }
            if (n * 2 < N * N) continue; if (ne * 2 >= N * N) { r[X, Y] = mid; continue; } int best = 0; for (int i = 1; i < 6; i++) if (ct[i] > ct[best]) best = i; if (ct[1] * (sword ? 3 : 2.2) > n) best = 1; else if (ct[0] * 100 > n * 45) best = 0;
            Array.Sort(by[best], 0, ct[best]); double m = by[best][ct[best] / 2] * (shade > 1 ? .86 : shade > 0 ? .72 : 1);
            r[X, Y] = best == 0 ? LINE : best == 1 ? Tone(GLOW, GCUT, m) : best == 2 ? Tone(SKIN, KCUT, m) : best == 3 ? Tone(HAIR, HCUT, m) : best == 4 ? Tone(SUIT, SCUT, m) : Tone(ARM, ACUT, m);
        }
        return r;
    }
    // a part that passes in front of another gets a one-pixel edge there, except close to its own joint
    static void Over(int[,] d, int[,] s, bool edge, double jx, double jy, double rad)
    {
        if (edge) for (int x = 1; x < W - 1; x++) for (int y = 1; y < H - 1; y++) if (s[x, y] == 0 && d[x, y] != 0 && (x + .5 - jx) * (x + .5 - jx) + (y + .5 - jy) * (y + .5 - jy) > rad * rad)
            foreach (int c in new[] { s[x - 1, y], s[x + 1, y], s[x, y - 1], s[x, y + 1] }) if (c != 0 && c != LINE) { d[x, y] = LINE; break; }
        for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (s[x, y] != 0) d[x, y] = s[x, y];
    }
    // part whose picture segment p->q is laid on the game segment g0->g1 (length may change, width does not)
    static int[,] Bone(Seg s, double[] p, double[] q, double[] g0, double[] g1, int shade)
    {
        double vx = q[0] - p[0], vy = q[1] - p[1], L = Math.Sqrt(vx * vx + vy * vy), ex = vx / L, ey = vy / L, wx = g1[0] - g0[0], wy = g1[1] - g0[1], M = Math.Max(1, Math.Sqrt(wx * wx + wy * wy)), fx = wx / M, fy = wy / M, sc = L / M;
        double r = 26; return Paint(s, (X, Y) => { double ux = X - g0[0], uy = Y - g0[1], al = (ux * fx + uy * fy) * sc, pe = (-ux * fy + uy * fx) * K; return new[] { p[0] + al * ex - pe * ey, p[1] + al * ey + pe * ex }; }, new[] { Math.Min(g0[0], g1[0]) - r, Math.Min(g0[1], g1[1]) - r, Math.Max(g0[0], g1[0]) + r, Math.Max(g0[1], g1[1]) + r }, shade, false, false);
    }

    // joints move by whole pixels from where they are in the still, so the armour pattern does not flicker
    static double[] Snap(double[] g, double[] rest) { return new[] { rest[0] + Math.Round(g[0] - rest[0]), rest[1] + Math.Round(g[1] - rest[1]) }; }
    // The greatsword floats behind her and never touches her. Approved still: pommel x,y, tip x,y (picture pixels from the figure's axis), width; S SE E NE N NW W SW
    static readonly double[][] CARRY = {
        new[] { -145, 137, 101, 557, .82 }, new[] { -177, 137, 69, 555, .78 }, new[] { -154, 137, -132, 560, .62 }, new[] { -16, 143, -164, 563, .70 }, new[] { 124, 143, -128, 563, .82 },
        new[] { 185, 137, 1, 560, .78 }, new[] { 154, 137, 132, 560, .62 }, new[] { -3, 137, 128, 557, .70 } };
    const int LIT = unchecked((int)0xfeffffff); // light has alpha 254 while a frame is put together: it gets no dark outline
    class Drift { public double[] g0, g1; public double w; }
    // at: point of the standing still -> point of the moving figure
    static Drift Hover(int d, Func<double, double, double[]> at)
    { var c = CARRY[d]; int m = d > 4 ? -1 : 1; return new Drift { g0 = at(CX + m * c[0] / K, GY + 1 + (c[1] - FOOT) / K), g1 = at(CX + m * c[2] / K, GY + 1 + (c[3] - FOOT) / K), w = c[4] }; }
    // ring: size of the ring around the grip (0 = none), spin: where the bright spot is (turns), broken: the ring is bursting
    static int[,] Floater(Drift f, double ring, double spin, bool broken)
    {
        double wx = f.g1[0] - f.g0[0], wy = f.g1[1] - f.g0[1], L = Math.Sqrt(wx * wx + wy * wy), fx = wx / L, fy = wy / L, sc = 583 / L; var g0 = f.g0;
        var p = Paint(SWORD, (X, Y) => { double ux = X - g0[0], uy = Y - g0[1]; return new[] { 1897 + (ux * fy - uy * fx) * K / f.w, 57 + (ux * fx + uy * fy) * sc }; }, new[] { g0[0] - 84, g0[1] - 84, g0[0] + 84, g0[1] + 84 }, 0, true, false);
        var s = (int[,])p.Clone(); for (int x = 1; x < W - 1; x++) for (int y = 1; y < H - 1; y++) if (p[x, y] == 0) foreach (int e in new[] { p[x - 1, y], p[x + 1, y], p[x, y - 1], p[x, y + 1] }) if (e != 0 && e != LINE) { s[x, y] = LINE; break; }
        if (ring <= 0) return s; double cx = g0[0] + fx * L * .115, cy = g0[1] + fy * L * .115;
        foreach (bool near in new[] { false, true }) for (int i = 0; i < 360; i++)
        {
            double a = i * Math.PI / 360 + (near ? 0 : Math.PI), u = Math.Cos(a) * 5.2 * ring, v = Math.Sin(a) * 2 * ring; int x = (int)Math.Floor(cx + u * fy + v * fx), y = (int)Math.Floor(cy - u * fx + v * fy); if (x < 2 || y < 2 || x > W - 3 || y > H - 3 || (broken && i % 60 < 24)) continue;
            double o = a / (2 * Math.PI) - spin; o -= Math.Floor(o); bool hot = ring > 1.05 || o < .16 || o > .84; if (near) s[x, y] = (hot ? GLOW[3] : GLOW[2]) & LIT; else if (s[x, y] == 0) s[x, y] = (hot ? GLOW[3] : GLOW[1]) & LIT;
        }
        return s;
    }
    // lines inside the figure take a dark shade of what they divide; only the silhouette stays black
    static readonly int LARM = Hex("#403f50"), LHAIR = Hex("#2b262c");
    static int[,] Soft(int[,] a)
    {
        var r = (int[,])a.Clone(); for (int x = 1; x < W - 1; x++) for (int y = 1; y < H - 1; y++) if (a[x, y] == LINE && a[x - 1, y] != 0 && a[x + 1, y] != 0 && a[x, y - 1] != 0 && a[x, y + 1] != 0)
            { int m = 0, h = 0; for (int i = -1; i < 2; i++) for (int j = -1; j < 2; j++) { int c = a[x + i, y + j]; if (Array.IndexOf(ARM, c) >= 0) m++; else if (Array.IndexOf(HAIR, c) >= 0) h++; } if (h >= 4) r[x, y] = LHAIR; else if (m >= 3) r[x, y] = LARM; }
        return r;
    }
    static bool Light(int c) { return c != 0 && (c >> 24 & 255) == 254; }
    static bool Solid(int c) { return c != 0 && !Light(c); }
    // from the front, slivers of blade in the gaps between arms, waist and legs only look like dirt: leave them out
    static int[,] Tidy(int[,] s, bool all) { var r = (int[,])s.Clone(); for (int x = 0; x < W; x++) for (int y = 82; y < H; y++) if (all || y <= 100 || Math.Abs(x + .5 - CX) < 9) r[x, y] = 0; return r; }
    // side view: grip and guard lie over the hair, the blade stays behind the arm
    static int[,] Grip(int[,] s, Drift f) { var r = new int[W, H]; double lim = f.g0[1] + .31 * (f.g1[1] - f.g0[1]); for (int x = 0; x < W; x++) for (int y = 0; y < H && y < lim; y++) r[x, y] = s[x, y]; return r; }
    class Pz { public double hip, sway, hsway, chest, armUp, head, hairX, hairY, zR, yR, rR, zL, yL, rL, aR, bR, aL, bL, fx, fy, spin; }
    // screen direction of the blade from her right hand for each heading, x to the right, y down, 1 = full length
    static readonly double[][] BLADE = { new[] { -.60, .32 }, new[] { -.88, .33 }, new[] { -.82, .34 }, new[] { .48, .33 }, new[] { .60, .33 }, new[] { .88, .33 }, new[] { .82, .28 }, new[] { -.58, .31 } };

    static int[,] Frame(Pz p, int d)
    {
        bool mir = d > 4; int vi = mir ? 8 - d : d; var v = VS[vi]; double th = vi * Math.PI / 4, sn = Math.Sin(th), cs = Math.Cos(th); if (vi == 4) sn = 0; if (vi == 2) cs = 0; bool side = vi == 2;
        Func<double[], double[]> G = q => new[] { CX + (q[0] - v.cx) / K, GY + 1 + (q[1] - FOOT) / K };
        double sway = Math.Round(p.sway * Math.Abs(cs)) * (mir ? -1 : 1), hsw = Math.Round(p.hsway * Math.Abs(cs)) * (mir ? -1 : 1), hip = Math.Round(p.hip), chest = Math.Round(p.chest), armUp = Math.Round(p.armUp), head = Math.Round(p.head);
        var o = new int[W, H];
        // which picture limb is her right one
        bool rightIsA = (vi < 2) != mir; if (side) rightIsA = true;
        double floor = side ? 0 : Math.Min(p.yR - Math.Min(0, p.zR * cs * .26), p.yL - Math.Min(0, p.zL * cs * .26)); // the lower foot always stands on the ground
        Action<bool, bool> leg = (right, far) =>
        {
            var L = right == rightIsA || side ? v.legA : v.legB; double z = right ? p.zR : p.zL, up = right ? p.yR : p.yL, pitch = (right ? p.rR : p.rL) * sn; var h0 = G(L.a); var k0 = G(L.b); var a0 = G(L.c); double off = far ? 2.6 : 0;
            double l1 = k0[1] - h0[1], l2 = a0[1] - k0[1], ty = l1 + l2 - hip - up, D2 = Math.Sqrt(z * z + ty * ty), st = Math.Min(1, (l1 + l2 - .02) / D2);
            double tz = z, ang = Math.Atan2(tz, ty), dd = Math.Min(D2, l1 + l2 - .02), co = Math.Acos(Math.Max(-1, Math.Min(1, (l1 * l1 + dd * dd - l2 * l2) / (2 * l1 * dd)))), kz = Math.Sin(ang + co) * l1 / st, ky = Math.Cos(ang + co) * l1 / st;
            double lift = Math.Min(0, z * cs * .26) + floor;
            var hp = new[] { h0[0] + sway + off * .5, h0[1] + hip }; var kn = new[] { k0[0] + sway * .5 + kz * sn + off, h0[1] + hip + ky + lift * .5 }; var an = new[] { a0[0] + z * sn + off, a0[1] - up + lift }; if (!side && sn == 0) { an[0] = a0[0]; an[1] = Math.Round(an[1] - a0[1]) + a0[1]; }
            hp = Snap(hp, h0); kn = Snap(kn, k0); an = Snap(an, a0); if (Math.Abs(pitch) < .05) pitch = 0;
            int sh = far ? 1 : 0; var t = new int[W, H]; Over(t, Bone(L.s2, L.b, L.c, kn, an, sh), false, 0, 0, 0); Over(t, Bone(L.s1, L.a, L.b, hp, kn, sh), false, 0, 0, 0);
            double c1 = Math.Cos(pitch), s1 = Math.Sin(pitch); Over(t, Paint(L.s3, (X, Y) => { double ux = (X - an[0]) * K, uy = (Y - an[1]) * K; return new[] { L.c[0] + ux * c1 - uy * s1, L.c[1] + ux * s1 + uy * c1 }; }, new[] { an[0] - 14, an[1] - 14, an[0] + 16, an[1] + 14 }, sh, false, false), false, 0, 0, 0);
            Over(o, t, true, hp[0], hp[1], 6);
        };
        Action<bool, bool> arm = (right, far) =>
        {
            var L = right == rightIsA || side ? v.armA : v.armB; double a = right ? p.aR : p.aL, b = a + (right ? p.bR : p.bL); var s0 = G(L.a); var e0 = G(L.b); var f0 = G(L.c);
            var s = new[] { s0[0] + sway + (far ? 1 : 0), s0[1] + hip - armUp }; Func<double[], double[], double, double[], double[]> go = (q0, q1, an, at) => { double l = q1[1] - q0[1], z = l * Math.Sin(an); double ax = q1[0] - q0[0] + z * sn * (side ? 1 : vi == 3 ? .32 : .5), ay = l * Math.Cos(an) + z * cs * .22, m = Math.Min(1, 1.03 * Math.Sqrt((q1[0] - q0[0]) * (q1[0] - q0[0]) + l * l) / Math.Sqrt(ax * ax + ay * ay)); return new[] { at[0] + ax * m, at[1] + ay * m }; };
            var e = go(s0, e0, a, s); var f = go(e0, f0, b, e); s = Snap(s, s0); e = Snap(e, e0); f = Snap(f, f0);
            int sh = far ? 1 : 0; var t = new int[W, H]; Over(t, Bone(L.s1, L.a, L.b, s, e, sh), false, 0, 0, 0); Over(t, Bone(L.s2, L.b, L.c, e, f, sh), false, 0, 0, 0); Over(o, t, true, s[0], s[1], 7);
        };
        Action body = () => Over(o, Paint(v.body, (X, Y) => { double y = Y - hip; if (y < 92) y = Math.Min(92, y + chest); return new[] { v.cx + (X - sway - CX) * K, FOOT + (y - GY - 1) * K }; }, new double[] { 60, 70, 132, 110 }, 0, false, true), false, 0, 0, 0);
        bool rightNear = d == 1 || d == 2 || d == 3; // her right side faces the viewer
        double fx = Math.Round(p.fx * Math.Abs(cs)) * (mir ? -1 : 1), fy = Math.Round(p.fy); var fl = Hover(d, (x, y) => new[] { x + fx, y + fy }); var sw = Floater(fl, 1, p.spin, false); bool rearView = vi > 2; if (vi < 2) sw = Tidy(sw, d == 1); if (!rearView) Over(o, sw, false, 0, 0, 0);
        if (side)
        {
            bool nr = !mir; arm(!nr, true); leg(!nr, true); leg(nr, false); body(); arm(nr, false);
        }
        else
        {
            if (vi == 1) arm(mir, false); // far arm goes behind the chest
            bool rf = vi == 1 || vi == 3 ? !rightNear : (p.zR > p.zL) != (cs > 0); leg(rf, false); leg(!rf, false); body();
            if (vi == 1) arm(!mir, false); else { arm(true, false); arm(false, false); }
        }
        
        double hy = hip - head; // hair ends trail behind the head
        double hx = p.hairX * (side ? 1 : Math.Abs(cs)) * (mir && !side ? -1 : 1);
        var hd = Paint(v.head, (X, Y) =>
        {
            double x = v.cx + (X - hsw - CX) * K, y = FOOT + (Y - hy - GY - 1) * K, t = Math.Max(0, Math.Min(1.2, (y - 165) / 95)); t *= t;
            double far = vi == 0 ? Math.Max(0, Math.Min(1, (Math.Abs(x - v.cx) - 62) / 40)) : vi == 1 ? Math.Max(0, Math.Min(1, Math.Max((505 - x) / 60, (x - 612) / 25))) : vi == 2 ? Math.Max(0, Math.Min(1, (890 - x) / 60)) : vi == 3 ? Math.Max(0, Math.Min(1, (1290 - x) / 60)) : 1;
            return new[] { x - Math.Round(hx * t * far) * K, y - Math.Round(p.hairY * t * far) * K };
        }, new double[] { 50, 40, 142, 100 }, 0, false, false);
        foreach (var q in v.face) { int x = q[0] + (int)hsw, y = q[1] + (int)hy; if (hd[x, y] != 0 || q[2] == LINE) hd[x, y] = q[2]; }
        Over(o, hd, false, 0, 0, 0); if (rearView) Over(o, sw, false, 0, 0, 0); else if (side) Over(o, Grip(sw, fl), false, 0, 0, 0);
        var r = new int[W, H]; for (int x = 1; x < W - 1; x++) for (int y = 1; y < H - 1; y++) { int c = o[x, y]; if (c == 0 && (Solid(o[x - 1, y]) || Solid(o[x + 1, y]) || Solid(o[x, y - 1]) || Solid(o[x, y + 1]))) c = LINE; if (Light(c)) c |= unchecked((int)0xff000000); if (c != 0) r[mir ? W - 1 - x : x, y] = c; } r = Soft(r);
        return r;
    }

    static double Breath(double i) { return .5 - .5 * Math.Cos(2 * Math.PI * i / 8); }
    static readonly double[] BR = { 0, .6, 1.5, 2, 2, 1.5, .7, .1 }; // Onyx's breathing curve
    static double Lag(double i) { i = (i % 8 + 8) % 8; int k = (int)i; return BR[k] + (BR[(k + 1) % 8] - BR[k]) * (i - k); }
    static Pz IdleP(int i)
    {   // chest first, then shoulders and head, then the hair: one pixel at a time
        double c = Math.Round(Lag(i) * .5); return new Pz { chest = c, armUp = Math.Round(Lag(i - .8) * .5), head = c + Math.Round(Lag(i - 1.4) * .5), hairX = .75 * Math.Sin(2 * Math.PI * (i - 2.5) / 8), hairY = -.45 * Lag(i - 2.4), aL = .035 * Lag(i - 1), bL = .03 * Lag(i - 2), aR = .03 * Lag(i - 1), bR = .03 * Lag(i - 2), fy = -.8 * Lag(i - 3), spin = i / 8.0 };
    }
    static void Step(double u, double st, double up, double T, out double z, out double y, out double r)
    {
        u -= Math.Floor(u); y = 0; r = 0;
        if (u < T) { z = st - 2 * st * u / T; if (up > 3 && u < .09) r = -.24 * (1 - u / .09); if (u > T - .16) { double e = (u - T + .16) / .16; r = .42 * e * e; y = 1.2 * e * e; } }
        else { double q = (u - T) / (1 - T); z = -st + 2 * st * (q * q * (3 - 2 * q)); y = 1.2 * (1 - q) + up * Math.Sin(Math.PI * Math.Pow(q, up < 3 ? .75 : 1)); r = .42 + .12 * Math.Sin(Math.PI * q) - .66 * q; if (up < 3) r = Math.Max(0, r); }
    }
    static Pz WalkP(int i)
    {   // contact, down, recovery, passing, high, approach; planted feet keep the speed Onyx has
        int k = (i % 12 + 12) % 12, h = k % 6; double u = k / 12.0, P = 2 * Math.PI; var p = new Pz(); Step(u, 7.5, 1.55, .58, out p.zR, out p.yR, out p.rR); Step(u + .5, 7.5, 1.55, .58, out p.zL, out p.yL, out p.rL); p.rR *= .72; p.rL *= .72;
        double[] hips = { 1, 1, 1, 0, 0, 0 }, headY = { 1, 2, 2, 1, 0, 0 }, shoulders = { 0, 0, 0, 0, 1, 1 }; p.hip = hips[h]; p.chest = p.armUp = shoulders[h]; p.head = p.hip - headY[h];
        p.sway = -1.25 * Math.Sin(P * (u - .015)); p.hsway = -1.05 * Math.Sin(P * (u - .09)); // over the foot that carries her, the head a little later
        p.hairX = 1.15 * Math.Sin(P * (u - .16)); p.hairY = -.95 * Math.Cos(2 * P * (u - .21)); p.fx = 0; p.fy = -1.1 * Math.Cos(P * (u - .18)); p.spin = u; return p;
    }
    // shoulder and elbow swing: middle and size of each, the elbow follows the shoulder
    static void Swing(Pz p, double u, double mid, double size, double bend, double give)
    { double P = 2 * Math.PI, a = Math.Cos(P * (u - .03)), b = Math.Cos(P * (u - .12)); p.aR = mid - size * a; p.aL = mid + size * a; p.bR = bend - give * b; p.bL = bend + give * b; }
    static Pz Get(string n, int i, int d)
    {
        if (n == "idle") return IdleP(i); var p = WalkP(i); int vi = d > 4 ? 8 - d : d; double u = i / 12.0, f = vi == 2 ? 1.6 : vi % 2 == 1 ? .8 : 0; p.zR += f; p.zL += f;
        if (vi == 0) Swing(p, u, -.04, .52, .24, .13); else if (vi == 1) Swing(p, u, .06, .46, .24, .11); else if (vi == 2) Swing(p, u, .17, .42, .22, .12); else if (vi == 3) Swing(p, u, .02, .50, .23, .12); else Swing(p, u, -.12, .52, .24, .13);
        if (vi == 2) p.hairX = -1 + .65 * Math.Sin(4 * Math.PI * (u - .16)); if (vi > 2) { p.sway = -p.sway; p.hsway = -p.hsway; p.hairX = -p.hairX; } return p; // from behind, her right side is on the right
    }

    static int[,] Walk(int i, int d) { return d == 2 || d == 6 ? SideWalk(i, d) : TurnWalk(i, d); }
    public static string Animate(string png, string patch, string dir)
    {
        GAPS = GAPS.Concat(new[] { new Point(1552, 263), new Point(1690, 262), new Point(1193, 270) }).ToArray(); var runs = Load(png); if (runs.Count != 6) return "figures " + runs.Count; back = new int[SW, SH]; Rig(runs, patch); Directory.CreateDirectory(Path.Combine(dir, "gif"));
        var log = new List<string>(); var gif = typeof(Cutout).GetMethod("SaveGif", BindingFlags.NonPublic | BindingFlags.Static); string[] dn = { "S", "SE", "E", "NE", "N", "NW", "W", "SW" }; var sheet = new int[W * 20, H * 8]; int at = 0;
        foreach (var n in new[] { "idle", "walk" })
        {
            int ct = n == "idle" ? 8 : 12, ms = n == "idle" ? 140 : 70; var all = new int[8 * ct][,]; Parallel.For(0, all.Length, k => all[k] = n == "walk" ? Walk(k % ct, k / ct) : Frame(Get(n, k % ct, k / ct), k / ct));
            for (int k = 0; k < all.Length; k++)
            {
                int x0 = W, x1 = 0, y0 = H, y1 = 0; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (all[k][x, y] != 0) { sheet[(at + k % ct) * W + x, k / ct * H + y] = all[k][x, y]; x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); y1 = Math.Max(y1, y); }
                if (x0 < 2 || x1 > W - 3 || y0 < 2) log.Add("EDGE " + n + dn[k / ct] + k % ct); if (y1 != GY) log.Add("sole " + n + dn[k / ct] + k % ct + "=" + y1);
            }
            const int cw = 156, ch = 92; var board = new int[ct][][,]; for (int i = 0; i < ct; i++) { var g = new int[cw * 4, ch * 2]; for (int d = 0; d < 8; d++) for (int x = 0; x < cw; x++) for (int y = 0; y < ch; y++) g[d % 4 * cw + x, d / 4 * ch + y] = all[d * ct + i][x + 18, y + 42]; board[i] = new[] { g }; }
            gif.Invoke(null, new object[] { Path.Combine(dir, "gif", n + "_8dir.gif"), board, Enumerable.Repeat(ms, ct).ToArray(), cw * 4, ch * 2 });
            for (int d = 0; d < 8; d++) gif.Invoke(null, new object[] { Path.Combine(dir, "gif", n + "_" + dn[d] + ".gif"), Enumerable.Range(0, ct).Select(i => new[] { all[d * ct + i] }).ToArray(), Enumerable.Repeat(ms, ct).ToArray(), W, H }); at += ct;
        }
        Save(sheet, Path.Combine(dir, "idle_walk_sheet.png")); return "done\n" + string.Join("\n", log);
    }
}
