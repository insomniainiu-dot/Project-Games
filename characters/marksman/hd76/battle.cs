using System; using System.Collections.Generic; using System.Drawing; using System.Linq; using System.Threading.Tasks;
// Marksman in battle: the raised revolver (cut from hold.png, the approved picture) and the key poses of a one-handed gunslinger
public static partial class Marks
{
    static readonly double[][] RHAND = { new double[]{ 92, 452 }, new double[]{ 469, 450 }, new double[]{ 874, 450 }, new double[]{ 1369, 450 }, new double[]{ 1741, 453 } }; // right fist in design.png, per view
    static readonly double[] GUNCUT = { 1100,259, 1111,261, 1113,271, 1121,272, 1125,290, 1147,343, 1144,352, 1130,354, 1107,308, 1095,303, 1084,293, 1083,280, 1090,270, 1092,262 };
    static readonly double[] GHAND = { 1083, 258 }, GTIP = { 1137, 350 }; static Part GUN8;
    // revolver in a raised hand: (dx,dy) where the barrel points on screen, len how much of its length is seen
    static int[,] Aimed(double dx, double dy, bool flip, double len, double[] at, int shade, double floor, Pose p)
    {
        double hx = Math.Floor(at[0]) + .5, hy = Math.Floor(at[1]) + .5, sa = Math.Atan2(.91, .42), ga = Math.Atan2(dy, dx), ec = Math.Cos(sa), es = Math.Sin(sa), tc = Math.Cos(ga), ts = Math.Sin(ga), m = flip ? -1 : 1;
        var g = Ras(GUN8, (X, Y) => { double x = (X - hx) * K8, y = (Y - hy) * K8, a = (x * tc + y * ts) / len, c = (-x * ts + y * tc) * m; return new[] { GHAND[0] + a * ec - c * es, GHAND[1] + a * es + c * ec }; }, shade, hx, hy, 26, floor);
        for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (Lit(g[x, y]) || Gold(g[x, y])) g[x, y] = C(0x5e5d62);
        Func<double, double, double[]> to = (px, py) => { double a = ((px - GHAND[0]) * ec + (py - GHAND[1]) * es) * len, c = (-(px - GHAND[0]) * es + (py - GHAND[1]) * ec) * m; return new[] { hx + (a * tc - c * ts) / K8, hy + (a * ts + c * tc) / K8 }; };
        Action<double, double, int> dot = (px, py, c) => { var q = to(px, py); int X = (int)Math.Floor(q[0]), Y = (int)Math.Floor(q[1]); if (X > 0 && Y > 0 && X < W && Y < H && g[X, Y] != 0) g[X, Y] = c; };
        var l = LIT8[2]; for (int n = 0; n < l.Length; n += 2) dot(l[n], l[n + 1], n % 4 == 0 ? CYAN : CYAN2); l = GLD8[2]; for (int n = 0; n < l.Length; n += 2) dot(l[n], l[n + 1], C(0xe8b548));
        p.tip = to(GTIP[0], GTIP[1]); return g;
    }
    static void InitGun() { var s = src; var k = ink; int w = SW, h = SH; Load(HOLDFILE); SOFT = true; GUN8 = Cut(1080, 1150, (x, y) => In(GUNCUT, x, y)); GUN8.from = src; GUN8.dim = .84; SOFT = false; src = s; ink = k; SW = w; SH = h; }

    // ready: revolver level at the hip, free hand loose behind
    const string ST = " hip=0,2 lean=2 head=0,0 R=-10,8,60,-4,82 L=-16,10,24,4 fR=-6,0,0 fL=6,0,0 coat=0,0";
    static readonly Dictionary<string, Anim> AN = new Dictionary<string, Anim> {
        // one-handed shot: draw up to the eye line, hold, fire on 8, the barrel kicks up
        { "attack", Parse("0 ST; 2 hip=-1.4,2.8 lean=-1 R=24,8,96,-2,108 L=-24,12,18,6; 4 hip=.4,2.4 lean=4 R=82,3,89,0,90 L=-30,12,6,6; 7 hip=.9,2.6 lean=5; 8! hip=.2,2.4 lean=3 R=84,3,91,0,90; 9! hip=-2.4,2.8 lean=-5 R=76,4,112,0,132 head=-4,0; 10.5 hip=-1.8,2.6 lean=-2 R=70,4,98,0,108 head=-1,0; 13 ST") },
        // power shot: low, both hands on the grip, fire on 8 (the game shoots on 8)
        { "skill", Parse("0 ST; 3 hip=-3,6.4 lean=7 R=74,0,86,0,90 L=62,-4,84,-26 fR=-11,0,.2 fL=8,0,0; 6.4 hip=-3.6,7.2 lean=9; 8! hip=-2.4,6.4 lean=5 R=78,0,90,0,90; 9! hip=-6,5.6 lean=-7 R=72,2,110,0,128 L=60,-2,104,-22 head=-6,0; 10.4 hip=-6.4,6 lean=-6 R=68,3,106,0,120; 13 ST") },
        // tech shot: the revolver is raised and drinks in energy, then swings down and fires it on 8
        { "cast", Parse("0 ST; 3 hip=-2,3.2 lean=-3 R=56,6,112,2,146 L=40,8,104,-30; 6.4 hip=-3,4 lean=-5 R=58,6,115,2,150; 8! hip=2,2.8 lean=6 R=84,2,90,0,90 L=-28,12,8,6 fL=9,0,0; 9! hip=.2,3 lean=-2 R=74,4,108,0,124; 10.6 hip=1,2.8 lean=1 R=72,4,97,0,105; 13 ST") },
        { "guard", Parse("0 ST; 2 hip=-2,5 lean=3 head=6,1 L=62,-8,128,-18 R=-18,10,56,2,70 fR=-9,0,0 fL=6,0,0; 5 hip=-2.6,5.4; 7 ST") },
        { "dodge", Parse("0 ST; 1 hip=1,6 lean=9; 3 hip=-15,-4 lean=15 R=30,14,80,8,88 fR=-20,7,.5 fL=-9,9,.3; 5 hip=-17,6 lean=9 fR=-24,0,0 fL=-11,0,0; 7 ST hip=-5,2 fR=-11,0,0 fL=1,0,0") },
        { "hit", Parse("0 ST hip=-1.5,1.5 lean=-4; 1! hip=-6,2.4 lean=-15 head=-9,0 R=30,24,56,24,50 L=56,24,84,14 fL=5,3,-.3; 3 hip=-7,4.5 lean=-9 head=8,1 fL=4,0,0; 5 ST") },
        { "item", Parse("0 mR=0 hip=0,0 R=0,0,0,0,0 L=20,6,60,-10 fR=-1.5,0,0 fL=2,0,0; 3 hip=0,1.5 L=36,8,112,-14; 5.5 hip=0,0 L=50,16,140,-50 head=-4,0; 9 hip=0,-.6; 11 hip=0,0 L=20,6,60,-10 head=0,0") },
        // spins the revolver once, then rests it muzzle up by the shoulder
        { "win", Parse("0 ST lean=0; 1.5 hip=0,2.6 R=14,10,84,-6,90; 6.5! R=14,10,84,-6,450; 8.5 hip=0,.4 R=10,34,118,30,526 L=-8,16,30,-10 fR=-3,0,0 fL=3,0,0 head=-3,0; 11 hip=0,-.2 R=10,35,120,31,528") },
        { "death", Parse("0 ST hip=-2,2 lean=-5; 1.6 hip=-6,3 lean=-15 head=-9,0 R=30,20,40,20,30 L=56,24,84,14; 2.4 mR=1; 2.5! mR=0; 5 hip=-1,12 lean=9 head=14,2 R=0,0,0,0,0 L=10,10,16,8 fR=-6,0,.6 fL=5,0,0; 7.5 hip=-1,12.6 lean=13 head=18,3; 11 rot=80 hip=0,1 lean=0 head=0,0 R=0,0,0,0,0 L=6,14,8,14 fR=-1,0,0 fL=1,0,0; 12! rot=94; 13.5 rot=89; 15 rot=90") } };

    static readonly string[] BN = { "stance", "run", "attack", "skill", "cast", "guard", "dodge", "hit", "item", "win", "lowhp", "death" };
    static readonly int[] BCT = { 8, 12, 14, 14, 14, 8, 8, 6, 12, 12, 10, 16 }, BMS = { 140, 50, 60, 70, 70, 80, 70, 90, 80, 90, 120, 80 };
    static int Dir(string n) { return n == "win" || n == "item" ? 1 : 2; }
    static int[,] Fight(string n, int i) { int d = Dir(n); var p = Get(n, i); var L = Draw(p, d); Fx(n, i, p, L, d); return Flat(L, W, H); }
    // one row per pose; cells cropped to the same window so movement shows
    public static void Rows(string path, string[] names, int z)
    {
        const int x0 = 44, y0 = 40, cw = 112, ch = 92; int cols = names.Max(n => BCT[Array.IndexOf(BN, n)]); var o = new int[cols * cw * z, names.Length * ch * z]; for (int x = 0; x < o.GetLength(0); x++) for (int y = 0; y < o.GetLength(1); y++) o[x, y] = BACK;
        for (int r = 0; r < names.Length; r++) { int c = BCT[Array.IndexOf(BN, names[r])]; int rr = r; Parallel.For(0, c, i => Blit(o, Fight(names[rr], i), i * cw * z, rr * ch * z, x0, y0, cw, ch, z, BACK)); } Save(path, o);
    }
    public static void Keys(string path, string[] list, int cols, int z)
    {
        const int x0 = 44, y0 = 40, cw = 112, ch = 92; var o = new int[cols * cw * z, (list.Length + cols - 1) / cols * ch * z]; for (int k = 0; k < list.Length; k++) { var q = list[k].Split(' '); Blit(o, Fight(q[0], int.Parse(q[1])), k % cols * cw * z, k / cols * ch * z, x0, y0, cw, ch, z, BACK); } Save(path, o);
    }
    public static void FightGif(string path, string[] names, int z)
    {
        // poses one after another in one picture, each in its own cell and looping at its own length
        const int x0 = 36, y0 = 30, cw = 124, ch = 102; int cols = 4, rows = (names.Length + 3) / 4, T = 48; var fr = names.Select(n => Enumerable.Range(0, BCT[Array.IndexOf(BN, n)]).Select(i => Fight(n, i)).ToArray()).ToArray(); var all = new int[T][][,];
        Parallel.For(0, T, t => { var o = new int[cols * cw * z, rows * ch * z]; for (int k = 0; k < names.Length; k++) { int a = Array.IndexOf(BN, names[k]), n = BCT[a]; bool loop = names[k] == "stance" || names[k] == "run" || names[k] == "lowhp"; int f = t * 75 / BMS[a]; Blit(o, fr[k][loop ? f % n : Math.Min(n - 1, f % (n + 8))], k % cols * cw * z, k / cols * ch * z, x0, y0, cw, ch, z, BACK); } all[t] = new[] { o }; });
        SaveGif(path, all, Enumerable.Repeat(80, T).ToArray(), cols * cw * z, rows * ch * z);
    }
    public static string FightCheck()
    {
        var r = new List<string>(); for (int a = 0; a < BN.Length; a++) for (int i = 0; i < BCT[a]; i++) { var p = Get(BN[a], i); var L = Draw(p, Dir(BN[a])); int x0 = 999, x1 = 0, y0 = 999, y1 = 0; for (int l = 0; l < 6; l++) for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (L[l][x, y] != 0) { x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); y1 = Math.Max(y1, y); }
            if (x0 < 2 || y0 < 2 || x1 > W - 3) r.Add("EDGE " + BN[a] + i + " " + x0 + "-" + x1 + " top " + y0); if (y1 != 127) r.Add("sole " + BN[a] + i + " " + y1); } return string.Join("\n", r);
    }
}
