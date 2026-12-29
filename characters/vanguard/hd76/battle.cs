using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;

// Vanguard battle poses: side view facing right, baton in the near hand, shield on the far arm.
// Angles are degrees from hanging straight down: 90 = forward, 180 = up, negative = behind.
public static partial class Vanguard
{
    static Part UP, FORE, BATON; const double L1 = 70 / K, L2 = 76 / K;
    static void BattleParts()
    {
        string fist = "1002,328,1090,328,1096,350,1096,420,1088,446,1046,446,1020,446,1016,390,1002,386", bt = "1050,434,1084,426,1096,446,1096,480,1046,480";
        UP = Cut("1012,262,1084,262,1084,300,1080,338,1016,338,1012,300", NONE, new[] { "3a393c|1020,262,1076,262,1076,292,1020,292", "4a494c|1026,325,1074,325,1074,348,1026,348" });
        FORE = Cut(fist, new[] { bt }, new[] { "4a494c|1034,425,1080,425,1076,440,1038,440" });
        BATON = Cut("2120,320,2350,320,2350,400,2120,400", NONE, NONE);
    }

    // ---- keys: hip x,y  lean  head tilt  R upper,fore,baton  L upper,fore  shield wide,turn,dx,dy  fR/fL x,lift,roll  front (shield over the body)
    class Key { public double t; public bool snap; public double[] v; }
    static readonly Dictionary<string, int[]> IX = new Dictionary<string, int[]> { { "hip", new[] { 0, 1 } }, { "lean", new[] { 2 } }, { "head", new[] { 3 } }, { "R", new[] { 4, 5, 6 } }, { "L", new[] { 7, 8 } }, { "sh", new[] { 9, 10, 11, 12 } }, { "fR", new[] { 13, 14, 15 } }, { "fL", new[] { 16, 17, 18 } }, { "front", new[] { 19 } } };
    const int NV = 20; const string ST = "hip=0,2 lean=4 head=0 R=-20,62,146 L=48,88 sh=.85,0,2,2 fR=-6,0,0 fL=6,0,0 front=0";
    static readonly Dictionary<string, Key[]> KEYS = new Dictionary<string, Key[]> {
        { "stance", Keys("0 ST; 1 ST") },
        // wind-up behind the helmet, step in, smash down, take the feet back one at a time
        { "attack", Keys("0 ST; 2 hip=-1.5,2.8 lean=-2 R=-30,96,170 L=52,92; 4 hip=-3,3.4 lean=-7 head=3 R=-72,150,214 L=60,98 fL=5,0,0; 6 hip=-3.8,3.9 lean=-9 head=4 R=-80,160,226 L=62,100; 7! hip=2.5,2.6 lean=6 head=0 R=80,140,140 L=36,74 fL=11,2,-.12; 8! hip=6.5,4.6 lean=15 head=-4 R=74,80,70 L=8,44 sh=.85,0,0,2 fL=14,0,0 fR=-6,.8,.3; 9 hip=7,5.4 lean=17 head=-3 R=54,58,38; 10.4 hip=6.4,5 lean=15 R=50,56,40 fR=-6,.6,.24; 11.6 hip=3,3 lean=8 head=0 R=30,66,90 L=30,68 sh=.85,0,2,2 fR=-6,0,0 fL=10,1.6,0; 13 ST") },
        // shield up in front, knees bent, weight behind it; the game holds the last frame, so it ends with the shield still up
        { "guard", Keys("0 ST; 1.6 hip=-1,4 lean=8 L=70,96 sh=.95,0,0,-2 R=-20,30,64 front=1; 3 hip=-1.6,5.4 lean=11 head=5 L=76,96 sh=1.05,0,0,-2 R=-34,20,58 fR=-9,0,0; 4 hip=-2.2,5.8 lean=11 head=6; 5.4 hip=-1.8,5.4 lean=11 head=5; 7 hip=-1.8,5.2 lean=10 head=4") },
        // heavy blow: baton straight up, long lunge, slam. The game lands it on frame 7
        { "skill", Keys("0 ST; 1.6 hip=-1,5 lean=6 R=-60,70,150 L=56,92; 3.4 hip=-3,2.6 lean=-8 head=3 R=-116,150,196 L=64,100 fL=4,0,0; 5 hip=-4,3 lean=-11 head=5 R=-124,164,208 L=66,102; 6! hip=2,1.6 lean=4 head=0 R=96,150,146 L=30,66 fL=13,3.4,-.2; 7! hip=8,6.4 lean=20 head=-4 R=64,68,56 L=-4,30 sh=.85,0,0,0 fL=17,0,0 fR=-8,1,.34; 8 hip=8.6,7.2 lean=22 head=-3 R=46,48,30; 10.4 hip=8,6.8 lean=20 R=42,46,32 fR=-8,.8,.3; 11.8 hip=3.6,3.6 lean=9 head=0 R=20,60,96 L=30,68 sh=.85,0,2,2 fR=-6,0,0 fL=11.5,1.8,0; 13 ST") },
        // cast: gather behind the shield, then push it out. Released on frame 8
        { "cast", Keys("0 ST; 2 hip=-1,3 lean=0 L=22,84 sh=.9,0,1,0 R=-30,20,40 front=1; 5 hip=-2.6,3.7 lean=-5 head=2 L=8,96 sh=.95,0,0,0 R=-36,14,30; 7 hip=-3,4 lean=-6 head=3 L=4,98; 8! hip=4,3.6 lean=10 head=0 L=78,92 sh=1.05,0,1,0 fL=11,0,0 R=-44,-10,10; 9.6 hip=4.4,3.8 lean=11 L=82,92; 11.4 hip=2,2.8 lean=6 L=60,90 sh=.85,0,2,2 R=-30,40,90 fL=8.5,1.4,0 front=0; 13 ST") },
        // short heavy hop back
        { "dodge", Keys("0 ST; 1 hip=-1,5.6 lean=10 head=2 R=-26,40,90; 2.4 hip=-3.4,-1 lean=-9 head=0 R=-6,60,100 L=62,92 fR=-10,4,.24 fL=3,5.4,-.1; 3.6 hip=-4,-1.6 lean=-8 fR=-10,4.6,.1 fL=2,5.4,-.16; 4.6 hip=-3,5.6 lean=9 head=3 R=-24,44,100 L=52,90 fR=-9,0,0 fL=4,0,0; 5.6 hip=-2,4.6 lean=8; 7 ST") },
        { "hit", Keys("0 hip=-2,2.6 lean=-8 head=-4 R=-6,56,110 L=56,78 sh=.85,0,2,2 fR=-6,0,0 fL=6,0,0; 1 hip=-5,3.4 lean=-19 head=-8 R=24,70,76 L=70,58 fR=-9,0,0 fL=7,1.6,-.24; 2.4 hip=-5,3.8 lean=-17 head=-4 R=18,66,84 L=64,64 fL=6,.6,-.1; 3.8 hip=-2.4,3.4 lean=-2 head=4 R=-6,60,120 L=52,82 fR=-8,0,0 fL=6,0,0; 5 ST") },
        // baton goes to the belt (see Stowed), hand comes up with a capsule, baton comes back
        { "item", Keys("0 ST; 2 hip=0,2.4 lean=5 R=-8,8,0 L=24,54 sh=.85,0,2,2; 4 hip=0,2 lean=3 R=20,100,0 L=12,40; 6 hip=-.6,1.8 lean=0 R=50,134,0; 8 hip=-.6,1.4 lean=-2 head=-1 R=54,140,0; 9 R=50,136,0; 10 hip=0,2.4 lean=4 head=0 R=-8,8,0 L=24,54; 11 ST") },
        // hunched, baton propped on the ground, shield hanging
        { "lowhp", Keys("0 hip=-1,6 lean=20 head=8 R=10,24,14 L=8,34 sh=.85,0,1,1 fR=-8,0,0 fL=6,0,0 front=0; 1 hip=-1,6") },
        // staggers, drops to his knees, goes over backwards; the shield ends up on his chest
        { "death", Keys("0 hip=-2,2.6 lean=-8 head=-4 R=-6,56,110 L=56,78 sh=.85,0,2,2 fR=-6,0,0 fL=6,0,0 front=0; 1.4 hip=-5,3.6 lean=-18 head=-8 R=24,60,70 L=66,58 fR=-9,0,0 fL=6,1.4,-.2; 3.4 hip=-2.4,5 lean=6 head=8 R=6,30,40 L=24,48 sh=.85,0,1,0 fR=-8,0,0 fL=6,0,0; 6 hip=-3,10 lean=16 head=14 R=4,34,60 L=16,60 sh=.85,0,1,-2; 7.4 hip=-3.4,10.6 lean=15 head=14 front=1; 9 hip=-6,12.4 lean=-26 head=-6 R=30,60,80 L=60,96 sh=.75,30,0,-2 fR=2,0,-.2 fL=9,0,-.2; 10.6 hip=-3,15 lean=-70 head=-36 R=80,90,100 L=90,108 sh=.6,66,-3,-4 fR=13,2,-1.0 fL=15,3,-1.0; 11.6 hip=-2,15.4 lean=-86 head=-56 R=74,82,90 L=95,110 sh=.55,84,-5,-6 fR=15,2,-1.45 fL=16,2.6,-1.35; 12.4 hip=-2,14.2 lean=-82 head=-50 R=84,92,92 fR=15,3.6,-1.4 fL=16,4.4,-1.3; 13.4 hip=-2,15.4 lean=-85 head=-55 R=74,80,89 fR=15,2,-1.45 fL=16,2.6,-1.35; 15 hip=-2,15.4") } };
    static Key[] Keys(string s)
    {
        var cur = new double[NV]; var r = new List<Key>(); foreach (var part in s.Replace("ST", ST).Split(';'))
        {
            var w = part.Trim().Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries); cur = (double[])cur.Clone();
            foreach (var q in w.Skip(1)) { var kv = q.Split('='); var ix = IX[kv[0]]; var n = D(kv[1]); for (int j = 0; j < n.Length; j++) cur[ix[j]] = n[j]; }
            r.Add(new Key { t = double.Parse(w[0].TrimEnd('!'), CultureInfo.InvariantCulture), snap = w[0].EndsWith("!"), v = cur });
        }
        return r.ToArray();
    }
    static double[] At(Key[] k, double f)
    {
        f = Math.Max(0, Math.Min(k[k.Length - 1].t, f)); int i = 0; while (i < k.Length - 2 && f >= k[i + 1].t) i++; double q = (f - k[i].t) / (k[i + 1].t - k[i].t); if (!k[i + 1].snap) q = Smooth(q); return k[i].v.Select((a, j) => a + (k[i + 1].v[j] - a) * q).ToArray();
    }
    static double[] BPose(string n, double f)
    {
        if (n == "stance")
        {   // ready: slow breath through the knees, baton and shield follow a beat later
            Func<double, double> b = q => .5 - .5 * Math.Cos(2 * Math.PI * (f - q) / 8); var s = At(KEYS["stance"], 0); s[1] += .3 - 1.0 * b(0); s[4] += 2 * b(1); s[5] += 4 * b(1.4); s[6] += 6 * b(1.8); s[8] += 3 * b(1.2); s[12] -= .9 * b(1); return s;
        }
        if (n == "run")
        {   // heavy charge behind the shield, baton held low and back
            double u = f / 12, P2 = 2 * Math.PI; var s = At(KEYS["stance"], 0); double z, y, r; Step(u, 11, 5.6, .42, out z, out y, out r); s[13] = z; s[14] = y; s[15] = r * 1.4; Step(u + .5, 11, 5.6, .42, out z, out y, out r); s[16] = z; s[17] = y; s[18] = r * 1.4;
            s[0] = 0; s[1] = 1.8 + 1.5 * Math.Cos(2 * P2 * (u - .13)); s[2] = 12; s[3] = -4; double a = Math.Cos(P2 * (u - .06)); s[4] = -30 - 20 * a; s[5] = 6 - 24 * a; s[6] = 40 - 22 * a; s[7] = 56 + 7 * a; s[8] = 92 + 6 * a; s[9] = .9; s[10] = 0; s[11] = 1; s[12] = 0; s[19] = 0; return s;
        }
        if (n == "lowhp")
        {   // laboured breathing: the whole back rises, shield and head follow late
            Func<double, double> b = q => .5 - .5 * Math.Cos(2 * Math.PI * (f - q) / 10); var s = At(KEYS[n], 0); s[1] -= 1.4 * b(0); s[2] -= 4 * b(.4); s[4] += 3 * b(.4); s[7] -= 3 * b(1); s[12] -= 1.2 * b(1.2); return s;
        }
        return At(KEYS[n], f);
    }

    class Rig { public double hx, hy, lean; public double[] P(double sx, double sy) { double ux = (sx - 1060) / K, uy = (sy - 455) / K, c = Math.Cos(lean), s = Math.Sin(lean); return new[] { hx + ux * c - uy * s, hy + ux * s + uy * c }; } }
    static double[] End(double[] p, double deg, double len) { double a = deg * Math.PI / 180; return new[] { p[0] + Math.Sin(a) * len, p[1] + Math.Cos(a) * len }; }
    // whole-pixel steps, so the visor and armour plates do not shimmer between frames
    static double Snap(double a, double phase) { return Math.Round(a - phase) + phase; }
    static double Rad(double d) { return d * Math.PI / 180; }
    static Rig RigOf(double[] v) { return new Rig { hx = CX + (1060 - 1072) / K + v[0], hy = GY + (455 - FOOT) / K + v[1], lean = Rad(v[2]) }; }
    [ThreadStatic] static bool WEST; // drawing for the west view: the baton is in the far hand
    static double[] Tip(string n, double f, double along) { var v = BPose(n, f); var r = RigOf(v); var hand = End(End(WEST ? r.P(1084, 282) : r.P(1047, 278), v[4], L1), v[5], L2); return End(hand, v[6], along); }

    public static int[,] BattleWest(string n, int i) { WEST = true; try { return Battle(n, i); } finally { WEST = false; } }
    public static int[,] Battle(string n, int i)
    {
        if (n == "win") return Win(i);
        var o = new int[W, H]; var v = BPose(n, i); var late = n == "stance" || n == "run" || n == "lowhp" ? BPose(n, i - .7) : BPose(n, Math.Max(0, i - .5)); var g = RigOf(v); var vw = V["E"];
        // legs: right leg is the near one
        Action<bool> leg = near =>
        {
            int b = near != WEST ? 13 : 16; int shade = near ? 0 : 2; double z = v[b], up = v[b + 1], ro = v[b + 2]; double fx = CX + (1052 - 1072) / K + z + (near ? 0 : 1), a0 = GY + (592 - FOOT) / K, fy = a0 - up, hx = g.hx - 1 + (near ? 0 : 1), hy = g.hy - 1.2;
            double L = (592 - 503) / K, full = (592 - 445) / K, len = Math.Sqrt((fx - hx) * (fx - hx) + (fy - hy) * (fy - hy)), fold = Math.Sqrt(Math.Max(0, full * full - len * len)) * .46, t = L / full, kx = fx + (hx - fx) * t + fold, ky = fy + (hy - fy) * t; double turn = Math.Atan2(kx - fx, n == "death" ? fy - ky : Math.Max(3, fy - ky));
            Tube(o, hx, hy, kx, ky, 4.4, shade); Put(o, vw.p["shin"], 1052, 592, fx, fy, turn, false, shade); Put(o, vw.p["boot"], 1052, 592, fx, fy, ro, false, shade);
        };
        var sR = g.P(1047, 278); var sL = g.P(1084, 282); var eL = End(sL, v[7], L1); var hL = End(eL, v[8], L2 * .9); var eR = End(sR, v[4], L1); var hR = End(eR, v[5], L2);
        if (WEST)
        {   // drawn facing right, then turned over; the shield goes on last so its stripe keeps its direction
            var a1 = End(sL, v[4], L1); var a2 = End(a1, v[5], L2); var b1 = End(sR, v[7], L1); var b2 = End(b1, v[8], L2 * .9);
            Put(o, UP, 1047, 278, sL[0], sL[1], -Rad(v[4]), false, 2); Put(o, BATON, 2182, 360, a2[0], a2[1], Rad(90 - v[6]), false, 1); Put(o, FORE, 1050, 348, a1[0], a1[1], -Rad(v[5]), false, 2); Trail(o, n, i);
            leg(false); leg(true); Put(o, vw.p["torso"], 1060, 455, Snap(g.hx, .48), Snap(g.hy, .34), g.lean, false, 0); Put(o, UP, 1047, 278, sR[0], sR[1], -Rad(v[7]), false, 0);
            var pq = g.P(1047, 250); Put(o, vw.p["pauldron"], 1047, 250, pq[0], pq[1], g.lean - Rad(Math.Max(-22, Math.Min(22, v[7] * .2))), false, 0); var gl = RigOf(late); var ne = gl.P(1075, 215); var nf = g.P(1075, 215);
            Put(o, vw.p["head"], 1075, 215, Snap((ne[0] + nf[0]) / 2, .38), Snap((ne[1] + nf[1]) / 2, .96), Rad(6 * Math.Round((v[2] * .35 + late[3]) / 6)), false, 0); Put(o, FORE, 1050, 348, b1[0], b1[1], -Rad(v[8]), false, 0); Sparks(o, n, i);
            var w = new int[W, H]; for (int x = 0; x < W; x++) for (int y = 0; y < 128; y++) w[W - 1 - x, y] = o[x, y];
            Put(w, V["S"].p["shield"], 392, 387, Math.Round(W - b2[0] - v[11]), Math.Round(b2[1] + v[12]), -Rad(v[10]), false, 0, v[9] * .95);
            for (int x = 0; x < W; x++) { bool cut = false; for (int y = 128; y < H; y++) if (w[x, y] != 0) { w[x, y] = 0; cut = true; } if (cut) w[x, 127] = LINE; } return w;
        }
        Action shield = () => Put(o, V["SE"].p["shield"], 828, 387, Math.Round(hL[0] + v[11]), Math.Round(hL[1] + v[12]), Rad(v[10]), false, 0, v[9]);
        bool front = v[19] > .5;
        Put(o, UP, 1047, 278, sL[0], sL[1], -Rad(v[7]), false, 2); Put(o, FORE, 1050, 348, eL[0], eL[1], -Rad(v[8]), false, 2);
        if (i == Contact(n) - 1) Trail(o, n, i); // the swing passes behind the helmet
        if (!front) shield();
        leg(false); leg(true);
        Put(o, vw.p["torso"], 1060, 455, Snap(g.hx, .48), Snap(g.hy, .34), g.lean, false, 0);
        Put(o, UP, 1047, 278, sR[0], sR[1], -Rad(v[4]), false, 0);
        var pp = g.P(1047, 250); Put(o, vw.p["pauldron"], 1047, 250, pp[0], pp[1], g.lean - Rad(Math.Max(-22, Math.Min(22, v[4] * .2))), false, 0);
        var g2 = RigOf(late); var nk = g2.P(1075, 215); nk[0] = (nk[0] + g.P(1075, 215)[0]) / 2; nk[1] = (nk[1] + g.P(1075, 215)[1]) / 2; Put(o, vw.p["head"], 1075, 215, Snap(nk[0], .38), Snap(nk[1], .96), Rad(6 * Math.Round((v[2] * .35 + late[3]) / 6)), false, 0);
        if (front) shield();
        if (i != Contact(n) - 1) Trail(o, n, i);
        bool stowed = n == "item" && i >= 2 && i <= 10; var hB = stowed ? End(End(sR, -8, L1), 8, L2) : hR;
        if (stowed) { Put(o, BATON, 2182, 360, hB[0], hB[1], Rad(90), false, 0); if (i > 2 && i < 10) Capsule(o, hR[0] + 2, hR[1] - 4); } else Put(o, BATON, 2182, 360, hB[0], hB[1], Rad(90 - v[6]), false, 0);
        Put(o, FORE, 1050, 348, eR[0], eR[1], -Rad(v[5]), false, 0);
        for (int x = 0; x < W; x++) { bool cut = false; for (int y = 128; y < H; y++) if (o[x, y] != 0) { o[x, y] = 0; cut = true; } if (cut) o[x, 127] = LINE; }
        Sparks(o, n, i); return o;
    }
    static readonly int FX0 = C(0xfff4dc), FX1 = C(0xf0c48a), FX2 = C(0xc98a52);
    static void Dot(int[,] o, double x, double y, int c) { int X = (int)Math.Floor(x), Y = (int)Math.Floor(y); if (X > 0 && Y > 0 && X < W - 1 && Y < 128) o[X, Y] = c; }
    // the path of the baton head over the last moment, thin at the old end
    static int Contact(string n) { return n == "attack" ? 8 : n == "skill" ? 7 : -9; }
    static void Trail(int[,] o, string n, int i)
    {
        int hit = Contact(n), at = i - hit; if (hit < 0 || at < -1 || at > 1) return; bool big = n == "skill"; double from = hit + (at < 0 ? -1.65 : at == 0 ? -.8 : .3), to = at > 0 ? hit + .75 : i, thick = big ? 9 : 6;
        for (double f = from; f <= to; f += .004) { double q = (f - from) / (to - from), wd = (at > 0 ? 2 : thick) * q; for (double a = 0; a <= wd; a += .5) { var p = Tip(n, f, 17 - a); Dot(o, p[0], p[1], q > .72 && a < wd * .6 ? FX0 : q > .35 ? FX1 : big ? RUST[RUST.Length - 1] : FX2); } }
    }
    static void Star(int[,] o, double x, double y, int arms, double r0, double len, int core, int rim) { for (int k = 0; k < arms; k++) { double a = k * 2 * Math.PI / arms; for (double r = r0; r < len; r += .5) Dot(o, x + Math.Cos(a) * r, y + Math.Sin(a) * r, r < 2.2 ? core : rim); } }
    static void Capsule(int[,] o, double x, double y) { int X = (int)Math.Round(x), Y = (int)Math.Round(y); for (int a = -2; a <= 2; a++) for (int b = -4; b <= 3; b++) { bool edge = Math.Abs(a) == 2 || b == -4 || b == 3; if (Math.Abs(a) == 2 && (b == -4 || b == 3)) continue; Dot(o, X + a, Y + b, edge ? LINE : b == -3 || b == 2 ? FX2 : a < 0 ? FX0 : FX1); } }
    // win: turns to the viewer (three-quarter, then front) and raises the baton beside the helmet
    static readonly double[][] WIN = { new double[] { 0, 0, -8, -14, -18, 0 }, new double[] { 2, 0, -8, -14, -18, 0 }, new double[] { 3.4, 2, -20, 6, 0, 1 }, new double[] { 6, -1, -132, -176, -186, -2 }, new double[] { 7.4, 0, -118, -170, -180, 0 }, new double[] { 11, 0, -120, -172, -182, 0 } };
    static int[,] Win(int i)
    {
        if (i == 0) return Get("idle", 0, 1); var o = new int[W, H]; int s = 0; while (s < WIN.Length - 2 && i >= WIN[s + 1][0]) s++; double q = Smooth((i - WIN[s][0]) / (WIN[s + 1][0] - WIN[s][0])); var v = WIN[s].Select((a, j) => a + (WIN[s + 1][j] - a) * q).ToArray(); double up = Math.Round(v[1]);
        var vw = V["S"]; Func<double, double> X = x => CX + (x - vw.cx) / K, Y = y => GY + (y - FOOT) / K; Action<string, double> part = (p, dy) => Put(o, vw.p[p], vw.cx, 400, CX, Y(400) + dy, 0, false, 0);
        part("shinA", 0); part("bootA", 0); part("shinB", 0); part("bootB", 0);
        var sh = new[] { X(146), Y(290) + up }; var el = End(sh, v[2], L1); var hd = End(el, v[3], L2); Put(o, UP, 1047, 278, sh[0], sh[1], -Rad(v[2]), false, 0); Put(o, BATON, 2182, 360, hd[0], hd[1], Rad(90 - v[4]), false, 0); Put(o, FORE, 1050, 348, el[0], el[1], -Rad(v[3]), false, 0);
        part("torso", up); part("head", up); part("shield", up + Math.Round(v[5]));
        if (i == 7 || i == 8) { var tip = End(hd, v[4], 17); Star(o, tip[0], tip[1], 4, 0, i == 7 ? 7 : 4, FX0, FX1); } return o;
    }
    static void Sparks(int[,] o, string n, int i)
    {
        if (n == "attack" && (i == 8 || i == 9)) { var p = Tip(n, i == 8 ? 8 : 8.2, 18); int len = i == 8 ? 9 : 12; for (int k = 0; k < 8; k++) { double a = k * Math.PI / 4 + .2; for (double r = i == 8 ? 0 : 7; r < (k % 2 == 0 ? len : len * .66); r += .5) Dot(o, p[0] + Math.Cos(a) * r, p[1] + Math.Sin(a) * r, i == 8 && r < 4 ? FX0 : i == 8 ? FX1 : FX2); } }
        if (n == "skill" && i >= 7 && i <= 9) { var p = Tip(n, 7, 18); int len = i == 7 ? 14 : i == 8 ? 18 : 20, r0 = i == 7 ? 0 : i == 8 ? 9 : 15; for (int k = 0; k < 12; k++) { double a = k * Math.PI / 6 + .15; for (double r = r0; r < (k % 2 == 0 ? len : len * .7); r += .5) Dot(o, p[0] + Math.Cos(a) * r, p[1] + Math.Sin(a) * r, i == 7 && r < 6 ? FX0 : i == 7 ? FX1 : i == 8 ? FX2 : RUST[RUST.Length - 1]); } }
        if (n == "cast" && i >= 3 && i <= 10)
        {
            var v = BPose(n, i); var g = RigOf(v); var h = End(End(g.P(1084, 282), v[7], L1), v[8], L2 * .9); double x = Math.Round(h[0] + v[11]) + 1, y = Math.Round(h[1] + v[12]);
            if (i < 8) Star(o, x + 6, y, 4, 0, i - 1.5, FX0, CYAN); else for (double a = -1.2; a <= 1.2; a += .02) { double r = 6 + (i - 8) * 5; if (i < 10 || (int)(a * 10 + 20) % 3 != 0) { Dot(o, x + 3 + Math.Cos(a) * r, y + Math.Sin(a) * r * 1.7, i == 8 ? FX0 : CYAN); if (i < 10) Dot(o, x + 4 + Math.Cos(a) * r, y + Math.Sin(a) * r * 1.7, i == 8 ? CYAN : CYAN2); } }
        }
        if (n == "item" && (i == 7 || i == 8)) { var h = Tip(n, i, 0); Star(o, h[0] + 1.5, h[1] - 9, 4, i == 7 ? 0 : 3, i == 7 ? 4 : 6, FX0, FX1); }
        if (n == "guard" && (i == 2 || i == 3)) { var v = BPose(n, i); var g = RigOf(v); var h = End(End(g.P(1084, 282), v[7], L1), v[8], L2 * .9); double x = h[0] + v[11] + 5, y = h[1] + v[12] - 9; for (int k = 0; k < 4; k++) for (double r = 0; r < (i == 2 ? 3 : 5); r += .5) Dot(o, x + Math.Cos(k * Math.PI / 2) * r, y + Math.Sin(k * Math.PI / 2) * r, r < 2 ? FX0 : FX1); }
    }
    public static int Count(string n) { return n == "stance" || n == "guard" || n == "dodge" ? 8 : n == "run" || n == "item" || n == "win" ? 12 : n == "hit" ? 6 : n == "lowhp" ? 10 : n == "death" ? 16 : 14; }
    public static string BattleCheck(string design, string[] names)
    {
        Init(design); var log = new List<string>(); foreach (var n in names) for (int i = 0; i < Count(n); i++) { var f = Battle(n, i); int x0 = 999, x1 = 0, y0 = 999, y1 = 0; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (f[x, y] != 0) { x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); y1 = Math.Max(y1, y); } if (x0 < 3 || x1 > W - 4 || y0 < 3 || (y1 != 127 && !(n == "dodge" && i >= 2 && i <= 4) && !(n == "death" && i >= 11 && i <= 13 && y1 >= 125))) log.Add(n + i + " x" + x0 + "-" + x1 + " y" + y0 + "-" + y1); }
        return log.Count == 0 ? "battle frames ok" : string.Join("\n", log);
    }
}
