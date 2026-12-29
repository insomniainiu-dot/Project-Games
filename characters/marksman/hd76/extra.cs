using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Imaging; using System.Linq; using System.Runtime.InteropServices; using System.Threading.Tasks;
// Marksman only: the revolver in the hanging right hand, the left forearm screen seen from the side, the blink, previews and checks
public static partial class Marks
{
    // the right arm holding the revolver, cut from hold.png (the user's own eight-view picture), pictures px. SW takes the arm of S, W the arm of E turned round.
    const double K8 = 5.5; static readonly Part[] ARM8 = new Part[8];
    static readonly double[][] SH8 = { new double[]{ 262, 169 }, new double[]{ 667, 163 }, new double[]{ 1067, 166 }, new double[]{ 1498, 170 }, new double[]{ 347, 615 }, new double[]{ 738, 612 } };
    static readonly double[][] CUT8 = {
        new double[]{ 240,152, 262,152, 269,160, 270,178, 275,185, 273,200, 260,217, 250,230, 243,245, 244,262, 244,278, 238,288, 225,297, 222,307, 212,337, 200,368, 175,370, 172,350, 186,300, 190,270, 198,250, 200,235, 210,215, 225,195, 241,181 },
        new double[]{ 650,147, 673,147, 681,156, 680,182, 678,188, 668,202, 665,217, 673,227, 677,237, 686,253, 696,262, 697,271, 711,279, 713,294, 729,347, 729,355, 712,358, 687,308, 675,302, 664,301, 664,282, 645,274, 642,253, 632,237, 626,217, 626,197, 636,183, 639,157 },
        new double[]{ 1053,148, 1071,148, 1081,156, 1081,183, 1076,200, 1079,220, 1088,233, 1096,247, 1101,261, 1111,262, 1113,271, 1121,272, 1125,290, 1147,343, 1144,352, 1130,354, 1107,308, 1095,303, 1084,293, 1081,289, 1063,288, 1053,267, 1057,250, 1054,238, 1041,227, 1037,210, 1039,183, 1042,157 },
        new double[]{ 1488,152, 1511,152, 1518,160, 1518,180, 1514,187, 1523,203, 1529,220, 1541,236, 1554,249, 1562,259, 1577,265, 1583,285, 1599,345, 1593,354, 1579,352, 1556,306, 1539,297, 1535,286, 1521,283, 1515,267, 1517,257, 1512,243, 1499,227, 1487,210, 1479,187, 1476,177, 1477,157 },
        new double[]{ 345,599, 364,599, 370,606, 370,627, 376,643, 384,663, 394,683, 400,703, 400,723, 405,729, 407,747, 415,816, 393,821, 377,757, 369,748, 366,734, 361,727, 358,719, 349,718, 346,699, 365,697, 359,687, 349,670, 341,647, 338,630, 337,608 },
        new double[]{ 740,594, 757,599, 762,630, 767,647, 774,660, 774,690, 764,692, 759,707, 762,720, 767,747, 771,777, 760,778, 751,743, 741,733, 738,707, 736,687, 739,667, 739,653, 728,647, 723,633, 729,623, 731,603 } };
    // gold bar on the shoulder pad (x0,x1,y), lights of the cylinder, gold marks of the barrel
    static readonly double[][] BAR8 = { new double[]{ 246, 261, 169 }, new double[]{ 645, 666, 162 }, new double[]{ 1050, 1072, 166 }, new double[]{ 1491, 1512, 170 }, new double[]{ 350, 364, 615 }, new double[]{ 741, 754, 612 } };
    static readonly double[][] LIT8 = { new double[]{ 200, 286, 199, 292, 210, 287, 209, 293 }, new double[0], new double[]{ 1105, 282, 1108, 288, 1113, 279, 1116, 285 }, new double[]{ 1558, 280, 1560, 287, 1567, 277, 1569, 284 }, new double[0], new double[0] };
    static readonly double[][] GLD8 = { new double[]{ 197, 323, 194, 334, 191, 345 }, new double[]{ 705, 316, 709, 326, 714, 336 }, new double[]{ 1121, 312, 1126, 322, 1131, 332 }, new double[]{ 1576, 312, 1581, 322, 1586, 332 }, new double[]{ 393, 768, 396, 780, 399, 794 }, new double[]{ 755, 747, 758, 757 } };
    static void LoadHold(string f)
    {
        var s = src; var k = ink; int w = SW, h = SH; Load(f); SOFT = true;
        for (int i = 0; i < 6; i++) { var q = CUT8[i]; int a = 9999, b = 0; for (int n = 0; n < q.Length; n += 2) { a = Math.Min(a, (int)q[n] - 2); b = Math.Max(b, (int)q[n] + 2); } ARM8[i] = Cut(a, b, (x, y) => In(q, x, y)); ARM8[i].from = src; ARM8[i].dim = .84; } SOFT = false;
        src = s; ink = k; SW = w; SH = h;
    }
    static void GunArm(int[,] to, int d, double[] sp, double sy, Func<double, double> bend, int shade, double floor)
    {
        int i = d == 7 ? 0 : d == 6 ? 2 : d; double am = d == 6 ? -1 : 1, ax = SH8[i][0], ay = SH8[i][1]; if (d == 6) sp = new[] { sp[0] - 2, sp[1] };
        var im = Ras(ARM8[i], (X, Y) => { double ux = X - sp[0], uy = Y - sp[1]; var r = Rot(ux, uy, bend(Math.Sqrt(ux * ux + uy * uy))); return new[] { ax + r[0] * K8 * am, ay + r[1] / sy * K8 }; }, shade, sp[0], sp[1], 46, floor);
        for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (Gold(im[x, y]) || Lit(im[x, y])) im[x, y] = C(0x5e5d62);
        Action<double, double, int> dot = (px, py, c) => { double ux = (px - ax) / K8 * am, uy = (py - ay) / K8 * sy; var r = Rot(ux, uy, -bend(Math.Sqrt(ux * ux + uy * uy))); int X = (int)Math.Floor(sp[0] + r[0]), Y = (int)Math.Floor(sp[1] + r[1]); if (X > 0 && Y > 0 && X < W && Y < H && im[X, Y] != 0) im[X, Y] = c; };
        var b = BAR8[i]; for (double x = b[0]; x <= b[1]; x += 2) dot(x, b[2], C(0xf0bf55));
        var l = LIT8[i]; for (int n = 0; n < l.Length; n += 2) dot(l[n], l[n + 1], n % 4 == 0 ? CYAN : CYAN2); l = GLD8[i]; for (int n = 0; n < l.Length; n += 2) dot(l[n], l[n + 1], C(0xe8b548)); Put(to, im, true);
    }
    // small signs the reduction would smear: gold bar on the shoulder pad (x0,x1,y) and the screen on the left forearm (x,y), picture pixels
    static readonly double[][] BARR = { new double[]{ 108, 122, 311 }, new double[]{ 475, 495, 311 }, new double[]{ 880, 904, 311 }, new double[]{ 1321, 1341, 311 }, new double[]{ 1713, 1731, 311 } };
    static readonly double[][] BARL = { new double[]{ 289, 302, 311 }, null, new double[]{ 880, 904, 311 }, null, new double[]{ 1543, 1558, 311 } };
    static readonly double[][] SCR = { new double[]{ 312, 397 }, null, new double[]{ 882, 394 }, new double[]{ 1179, 392 }, new double[]{ 1531, 397 } };
    static bool Gold(int c) { int r = c >> 16 & 255, b = c & 255; return c != 0 && r - b > 70; }
    static void Marksigns(int[,] im, int an, bool right, bool side, bool nearLeft, double[] sp, double sx, double am, double sy, Func<double, double> bend)
    {
        Func<double, double, int[]> at = (px, py) => { double ux = (px - sx) / K * am, uy = (py - 312) / K * sy; var r = Rot(ux, uy, -bend(Math.Sqrt(ux * ux + uy * uy))); return new[] { (int)Math.Floor(sp[0] + r[0]), (int)Math.Floor(sp[1] + r[1]) }; };
        for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (Gold(im[x, y]) || Lit(im[x, y])) im[x, y] = C(0x5e5d62);
        var b = right ? BARR[an] : BARL[an]; if (b != null) for (double x = b[0]; x <= b[1]; x += 2) { var q = at(x, b[2]); if (im[q[0], q[1]] != 0) im[q[0], q[1]] = C(0xf0bf55); }
        if (right || SCR[an] == null || (side && !nearLeft)) return; var s = at(SCR[an][0], SCR[an][1]); int X = s[0], Y = s[1];
        for (int x = -2; x < 2; x++) for (int y = -2; y < 3; y++) { bool lit = x > -2 && x < 1 && y > -2 && y < 2; if (im[X + x, Y + y] != 0) im[X + x, Y + y] = lit ? y == -1 ? HOT : CYAN : C(y < 0 ? 0x97959a : 0x777679); }
    }
    // face lights and cartridges, in cells of the still frame (x,y pairs); G light, B gold, b dark gold, K dark, M metal
    static readonly string[] FACE = {
        "K 90,68 91,68 92,68 92,69 93,69 101,68 100,68 99,68 99,69 98,69|G 90,69 91,69 90,70 91,70 92,70 93,70 92,71 93,71 101,69 100,69 101,70 100,70 99,70 98,70 99,71 98,71|B 91,66 91,67 100,66 100,67|b 92,67 99,67",
        "K 94,68 95,68 96,68 96,69 97,69 98,69 103,68 104,68 102,69|G 94,69 95,69 94,70 95,70 96,70 97,70 98,70 96,71 97,71 98,71 103,69 104,69 102,70 103,70 104,70 102,71|B 95,66 95,67 104,66 103,67|b 96,67",
        "K 100,68 101,68 102,68 103,68 102,69 103,69|G 100,69 101,69 100,70 101,70 102,70 103,70 102,71 103,71|B 101,66 101,67|b 102,67",
        "K 104,68 105,68 105,69|G 104,69 104,70 105,70 105,71|B 105,66|b 105,67", "" };
    static readonly string[] BELT = { "B 91,96 93,96|M 91,97 93,97|b 91,98 93,98|K 92,96 92,97 92,98 90,96 90,97 90,98", "B 94,96 96,96|M 94,97 96,97|b 94,98 96,98|K 95,96 95,97 95,98 93,96 93,97 93,98", "B 100,96 102,96|M 100,97 102,97|b 100,98 102,98|K 101,96 101,97 101,98", "", "" };
    static void Stamp(int[,] px, A T, int vi, bool head)
    {
        for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (Lit(px[x, y]) || (Gold(px[x, y]) && (head || y < 101))) px[x, y] = C(head ? 0x3d3c3f : 0x302f31);
        foreach (var g in (head ? FACE : BELT)[vi].Split('|')) { if (g == "") continue; int c = g[0] == 'G' ? CYAN : C(g[0] == 'B' ? 0xf0bf55 : g[0] == 'b' ? 0xbb8838 : g[0] == 'M' ? 0x97959a : 0x19181a);
            foreach (var s in g.Substring(2).Split(' ')) { var n = Nums(s); var q = T.P(V[vi].cx + (n[0] + .5 - CX) * K, FOOT + (n[1] + .5 - GY) * K); int X = (int)Math.Floor(q[0]), Y = (int)Math.Floor(q[1]); if (X > 0 && Y > 0 && X < W && Y < H && px[X, Y] != 0) px[X, Y] = c; } }
    }
    // the lenses go dark, one thin line of light stays
    static void Shut(int[,] h)
    {
        for (int x = 0; x < W; x++) for (int y = H - 2; y > 0; y--) if (Lit(h[x, y])) { h[x, y] = CYAN2; for (int k = y - 1; k > y - 6; k--) if (Lit(h[x, k])) h[x, k] = C(0x242324); break; }
    }
    static bool Lit(int c) { return c == CYAN || c == CYAN2 || c == HOT || c == GL; }

    static bool ready;
    public static void Init(string dir) { if (ready) return; ReadSheet(dir + "\\marksman.txt"); Load(dir + "\\design.png"); Views(); PISTOL = Cut((int)WBOX[0], (int)WBOX[1], (x, y) => y > WBOX[2] && y < WBOX[3]); HOLDFILE = dir + "\\hold.png"; LoadHold(HOLDFILE); InitGun(); ready = true; } static string HOLDFILE;
    public static int[,] Get(string n, int i, int d) { return Flat(Draw(Get(n, i), d), W, H); }

    const int BACK = unchecked((int)0xff6e7684);
    static void Save(string p, int[,] o) { int w = o.GetLength(0), h = o.GetLength(1); using (var b = new Bitmap(w, h, PixelFormat.Format32bppArgb)) { var raw = new int[w * h]; for (int x = 0; x < w; x++) for (int y = 0; y < h; y++) raw[y * w + x] = o[x, y]; var d = b.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, b.PixelFormat); Marshal.Copy(raw, 0, d.Scan0, raw.Length); b.UnlockBits(d); b.Save(p); } }
    static void Blit(int[,] o, int[,] f, int ox, int oy, int x0, int y0, int w, int h, int z, int back) { for (int x = 0; x < w * z; x++) for (int y = 0; y < h * z; y++) { int c = f[x0 + x / z, y0 + y / z]; o[ox + x, oy + y] = c == 0 ? back : c; } }
    public static void Zoom(string p, string anim, int i, int[] ds, int cols, int z)
    { const int cw = 66, ch = 84; var o = new int[cols * cw * z, (ds.Length + cols - 1) / cols * ch * z]; for (int k = 0; k < ds.Length; k++) Blit(o, Get(anim, i, ds[k]), k % cols * cw * z, k / cols * ch * z, 63, 47, cw, ch, z, BACK); Save(p, o); }
    public static void Strip(string p, string anim, int n, int[] ds, int z)
    { const int cw = 66, ch = 84; var o = new int[n * cw * z, ds.Length * ch * z]; Parallel.For(0, n * ds.Length, k => Blit(o, Get(anim, k % n, ds[k / n]), k % n * cw * z, k / n * ch * z, 63, 47, cw, ch, z, BACK)); Save(p, o); }
    static readonly int[] AT = { 7, 0, 1, 2, 6, 5, 4, 3 };
    public static void Gif(string p, string anim, int n, int ms, int z)
    { const int cw = 70, ch = 84; int w = 4 * cw * z, h = 2 * ch * z; var a = new int[n][][,]; Parallel.For(0, n, i => { var o = new int[w, h]; for (int k = 0; k < 8; k++) Blit(o, Get(anim, i, AT[k]), k % 4 * cw * z, k / 4 * ch * z, 61, 47, cw, ch, z, BACK); a[i] = new[] { o }; }); SaveGif(p, a, Enumerable.Repeat(ms, n).ToArray(), w, h); }
    // the locked picture above, the same five views at game size below
    public static void Against(string p)
    {
        int[] mid = { 206, 566, 912, 1270, 1635 }; const int cw = 288, z = 4; int bg = C(0xeeeeee); var o = new int[5 * cw, 640 + 84 * z]; for (int x = 0; x < o.GetLength(0); x++) for (int y = 0; y < o.GetLength(1); y++) o[x, y] = bg;
        for (int k = 0; k < 5; k++) { for (int x = 0; x < cw; x++) for (int y = 25; y < 655; y++) o[k * cw + x, y - 15] = src[mid[k] - cw / 2 + x, y]; Blit(o, Get("idle", 0, k), k * cw, 640, 60, 47, cw / z, 84, z, bg); }
        Save(p, o);
    }
    public static string Check()
    {
        var r = new List<string>(); for (int d = 0; d < 8; d++) { var a = Get("idle", 0, d); int low = 0, blink = 0; string bad = ""; foreach (var n in new[] { "idle", "walk" }) for (int i = 0; i < (n == "idle" ? 8 : 12); i++) { var f = Get(n, i, d); int x0 = 999, x1 = 0, y0 = 999, y1 = 0; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (f[x, y] != 0) { x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); y1 = Math.Max(y1, y); if (n == "idle" && y > 121 && f[x, y] != a[x, y]) low++; } if (y1 != 127 || x0 < 3 || x1 > W - 4) bad += " " + n + i + ":" + y1; if (n == "idle" && Idle(i).shut) blink++; if (n == "idle" && i == 0) bad += " top " + y0 + " x" + x0 + "-" + x1; } r.Add("dir" + d + " boot pixels moving in idle " + low + ", blink " + blink + "," + bad); } return string.Join("\n", r);
    }
}
