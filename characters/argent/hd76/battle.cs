using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Threading.Tasks;

// Run and sword-fighting poses. Idle and walk stay in anim.cs. Angles are degrees: 0 = down, 90 = forward, 180 = up, negative = behind her.
public static partial class Still
{
    [ThreadStatic] static double XR; // falling over: the whole figure turns by this angle (radians)
    static double[] XG(double x, double y) { if (XR == 0) return new[] { x, y }; double c = Math.Cos(XR), s = Math.Sin(XR), a = x - CX, b = y - 119; return new[] { CX + a * c + b * s + 34 * s, 119 - a * s + b * c }; }
    static double[] XI(double x, double y) { double c = Math.Cos(XR), s = Math.Sin(XR), a = x - CX - 34 * s, b = y - 119; return new[] { CX + a * c - b * s, 119 + a * s + b * c }; }
    static int[,] EYES, SHUT; // exact face pixels, stored on the picture so they follow the head
    static void Faces()
    {
        EYES = new int[SW, SH]; SHUT = new int[SW, SH]; int lid = Hex("#f3cdb6");
        foreach (var v in VS) foreach (var q in v.face)
        {
            bool skin = Array.IndexOf(SKIN, q[2]) >= 0 || q[2] == Hex("#e9b9a2") || q[2] == Hex("#f0b8a4"); int shut = q[1] < 68 || q[1] > 72 || skin ? q[2] : q[1] == 71 ? Hex("#221719") : lid;
            for (int x = (int)Math.Floor(v.cx + (q[0] - CX) * K); x < v.cx + (q[0] + 1 - CX) * K; x++) for (int y = (int)Math.Floor(FOOT + (q[1] - GY - 1) * K); y < FOOT + (q[1] - GY) * K; y++) { EYES[x, y] = q[2]; SHUT[x, y] = shut; }
        }
    }

    class Kf { public double[] v = new double[25]; public double hairX, hairY; public double this[int i] { get { return v[i]; } set { v[i] = value; } } }
    const int HX = 0, HY = 1, LEAN = 2, TILT = 3, RA = 4, SW0 = 8, LA = 10, TWO = 14, FR = 15, FL = 18, ROT = 21, EYE = 22, TAB = 23, AIR = 24;
    static readonly Dictionary<string, int> KEY = new Dictionary<string, int> { { "hip", 0 }, { "lean", 2 }, { "head", 3 }, { "R", 4 }, { "S", 8 }, { "L", 10 }, { "two", 14 }, { "fR", 15 }, { "fL", 18 }, { "rot", 21 }, { "shut", 22 }, { "tab", 23 }, { "air", 24 } };
    const string STAND = " hip=0,2.5 lean=6 head=-3 R=22,6,72,0 S=122,28 L=40,0,80,0 two=1 fR=-7,0,0 fL=7,0,0 rot=0 shut=0 tab=0 air=0";
    class Clip { public List<double> t = new List<double>(); public List<double[]> v = new List<double[]>(); public List<bool> snap = new List<bool>(); }
    static Clip Read(string s)
    {
        var a = new Clip(); var cur = new double[25];
        foreach (var kf in s.Replace("ST", STAND).Split(';')) { var w = kf.Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries); cur = (double[])cur.Clone(); foreach (var q in w.Skip(1)) { var kv = q.Split('='); int at = KEY[kv[0]]; foreach (var n in kv[1].Split(',')) cur[at++] = double.Parse(n, CultureInfo.InvariantCulture); } a.snap.Add(w[0].EndsWith("!")); a.t.Add(double.Parse(w[0].TrimEnd('!'), CultureInfo.InvariantCulture)); a.v.Add(cur); }
        return a;
    }
    static readonly Dictionary<string, Clip> CLIP = new Dictionary<string, Clip> {
        // overhead cut, lands on frame 8
        { "draw", Read("0 hip=0,1 lean=0 R=8,4,30,0 S=218,34 tab=0 L=8,4,30,0 fR=-4,0,0 fL=4,0,0; 2 hip=-1.6,2 lean=-3 R=-40,30,164,12 L=16,2,50,0; 3.6 hip=-2.4,2.6 lean=-4 R=-34,18,152,8 S=216,32 fR=-9,0,0 fL=5,0,0; 5.6 hip=-4,3.6 lean=-7 S=224,32 R=-32,8,134,4 two=1; 7 hip=0,3.2 lean=3 R=38,4,120,2 S=178,18 fL=11,3,-.2; 8 hip=5,5 lean=14 head=2 R=62,0,76,-4 S=84,-18 fL=13,0,0; 9 hip=5.4,5.6 lean=16 S=58,-34; 10 hip=4.4,5 lean=12 S=62,-30; 11.2 hip=1.6,3 lean=4 head=0 R=50,8,84,4 S=70,10 two=0 L=20,4,60,0 fL=8,0,0; 13 hip=0,1 lean=0 R=8,4,30,0 S=60,20 L=8,4,30,0 fR=-4,0,0 fL=4,0,0") },
        { "hurt", Read("0 hip=-1,5 lean=13 head=8 R=14,4,30,2 tab=2 L=22,0,80,-25 fR=-5,0,0 fL=5,0,0; 1 hip=-1,5") },
        { "attack", Read("0 ST; 2 hip=-1,3 lean=2 head=-3 R=46,6,96,2 S=146,22; 4 hip=-4,4.8 lean=-4 head=-4 R=70,2,98,0 S=163,10 fR=-9,0,0; 5 hip=-4,6 lean=-5 head=-5 R=80,2,98,0 S=173,6 fL=6,0,0; 6 hip=-3,4.6 lean=-3 head=-5 R=86,2,104,0 S=181,4 fL=9,4,.12; 7 hip=1,3 lean=6 head=-1 R=72,2,100,0 S=146,14 fL=13,3,-.18; 8! hip=5,6 lean=16 head=2 R=62,0,76,-4 S=84,-26 fL=15,0,0; 9 hip=7,8 lean=20 head=4 R=52,2,64,-2 S=58,-36 fR=-9,1,.28; 10 hip=6,7 lean=16 head=3 R=42,4,62,0 S=55,-34 fR=-8,1,.18; 11 hip=4,5 lean=12 head=0 R=34,6,68,0 S=72,-18 fR=-7,0,0 fL=13,2,.12; 12 hip=1,3 lean=8 head=-2 R=26,6,72,0 S=100,8 fL=9,2,-.1; 13 ST") },
        // she lifts her hand and the free sword follows it: down on frame 7, up again on frame 10
        { "skill", Read("0 ST; 1.6 hip=0,4 lean=7 R=30,8,86,4 two=0 L=30,4,60,0 S=122,10; 3.4 hip=-3,1 lean=-6 head=-8 R=98,0,116,0 L=-18,14,4,8 fR=-7,0,0 fL=5,0,0; 5.6 hip=-6,3 lean=-13 head=-8 R=112,0,126,0 L=24,14,50,8 fR=-10,0,0 fL=5,3,-.15; 7 hip=-3,8 lean=10 head=4 R=50,4,58,0 L=-52,16,-26,8 fR=-10,0,.3 fL=14,0,0; 8 hip=-3,9 lean=11 head=5 R=34,4,42,0; 10 hip=-1,.6 lean=-9 head=-9 R=108,0,122,0 L=-26,16,-4,8 fR=-8,0,0 fL=11,0,0; 11.6 hip=.4,2.6 lean=3 head=-3 R=36,6,86,2 L=22,4,60,0 fL=8,0,0 fR=-7,0,0; 12.6 ST; 13 ST") },
        // she points, the sword darts out by itself and strikes on frame 8, then glides back
        { "cast", Read("0 ST; 1.6 hip=0,3.4 lean=5 R=50,4,92,2 two=0 L=26,4,50,0; 3.6 hip=-2,1.4 lean=-4 head=-8 R=98,0,118,0 L=-14,14,2,8 fR=-7,0,0 fL=6,0,0; 5.2 hip=-3,1.6 lean=-6 head=-9 R=106,0,122,0 L=-20,14,-2,8; 7 hip=-6,6 lean=-11 head=-4 R=70,8,150,6 L=50,8,84,4 fL=6,3,-.2; 8! hip=-6,6.6 lean=6 head=2 R=80,0,90,0 L=-46,14,-22,8 fR=-11,0,.2 fL=13,0,0; 9.4 hip=-7,6 lean=2 head=0 R=80,0,92,0; 10.6 hip=-4,4 lean=0 head=-2 R=78,2,94,0 L=-16,14,6,8 fR=-9,0,0 fL=10,0,0; 11.8 hip=-.4,2.4 lean=4 head=-3 R=36,6,86,2 L=22,4,60,0 fL=7,0,0 fR=-7,0,0; 12.6 ST; 13 ST") },
        { "guard", Read("0 ST; 2 hip=-2,5 lean=1 head=5 R=60,4,92,0 S=161,8 fR=-9,0,0 fL=6,0,0; 5 hip=-2.6,5.4; 7 ST") },
        { "dodge", Read("0 ST; 1 hip=1,6 lean=9; 3 hip=-15,-4 lean=13 S=146,16 fR=-20,7,.5 fL=-9,9,.3 air=1; 5 hip=-17,6 lean=9 fR=-24,0,0 fL=-11,0,0 air=0; 7 ST hip=-5,3 fR=-11,0,0 fL=1,0,0") },
        { "hit", Read("0 ST hip=-1.5,2.5 lean=-4 shut=1; 1! hip=-6,3 lean=-15 head=-9 S=140,30 R=36,20,66,10 two=0 L=56,24,84,14 fL=5,3,-.3; 3 hip=-7,5 lean=-8 head=8 fL=4,0,0 shut=1; 4 shut=0; 5 ST") },
        { "item", Read("0 R=0,0,2,0 tab=1 L=20,6,60,-10 fR=-1.5,0,0 fL=2,0,0; 3 hip=0,1.5 L=36,8,112,-14; 6 hip=0,0 L=64,22,164,-26 head=-5; 9 hip=0,0; 11 hip=0,0 L=20,6,60,-10 head=0") },
        { "win", Read("0 ST lean=0 fR=0,0,0 fL=0,0,0 two=0 L=14,30,40,10; 2 hip=0,5 R=20,16,60,10 S=110,40; 4 hip=0,-5 R=126,24,168,16 S=176,30 L=20,40,40,30 fR=0,5,0 fL=0,5,0 air=1; 6 hip=0,3 R=120,26,166,18 S=174,30 L=14,38,24,-46 fR=0,0,0 fL=0,0,0 air=0; 8 hip=0,0 R=126,24,170,16 S=177,28; 11 hip=0,0") },
        { "lowhp", Read("0 hip=-1,5 lean=13 head=8 R=-6,6,6,4 tab=1 L=22,0,80,-25 fR=-5,0,0 fL=5,0,0; 1 hip=-1,5") },
        // field version of death: the ring goes out and the sword drops, tip first, into the ground behind her
        { "fall", Read("0 hip=0,1 lean=0 R=8,6,20,2 L=8,6,20,2 fR=-3,0,0 fL=3,0,0; 1.8 hip=-2.4,2 lean=-7 head=-6 R=16,18,34,10 L=26,18,48,12; 4 hip=-1,4 lean=4 head=6 R=6,8,16,4 L=10,8,22,6 fR=-5,0,0; 6.6 hip=0,13 lean=10 head=10 R=2,6,8,2 L=4,6,10,2 fR=-11,0,.9 fL=-9,0,.9 shut=1; 7.6 hip=0,12.4 lean=13 head=13; 10.5 hip=0,13.4 lean=20 head=22 R=10,4,14,2 L=12,4,16,2; 15 hip=0,13.4 lean=21 head=24") },
        { "death", Read("0 ST hip=-2,2.5 lean=-6; 1.4 hip=-6,3 lean=-18 head=-10 R=26,20,46,10 S=70,24 two=0 L=60,24,92,14 fR=-9,0,0; 3.4 hip=-5,9 lean=2 head=12 R=8,8,20,6 S=74,14 L=14,10,24,8 fR=-10,0,.5 fL=5,0,0 shut=1; 5 hip=-5,12 lean=6 head=16 fR=-10,0,.7; 6.4 hip=-6,12.6 lean=-6 head=6 rot=14 S=60,10; 8 hip=-4,10 lean=-4 head=-4 rot=54 S=26,6 R=6,8,10,4 L=30,16,44,8 fR=-5,0,.2 fL=4,0,0; 9.4 rot=88 hip=0,4 lean=0 head=-4 S=3,4 fR=-2,0,0 fL=2,0,0; 10! rot=94 hip=0,2 head=2 R=3,2,4,2 L=8,8,12,8; 11.4 rot=87 hip=0,1 head=-3; 12.8 rot=90 hip=0,0 head=0 fR=-1,0,0 fL=1,0,0 L=5,8,8,8; 15 rot=90") } };

    static double[] At(Clip a, double g)
    {
        // cubic through the keys: she flows through a pose instead of stopping at each one, and never overshoots it
        g = Math.Max(0, g); int k = 0, n = a.t.Count; while (k < n - 2 && g >= a.t[k + 1]) k++; double h = a.t[k + 1] - a.t[k], t = Math.Max(0, Math.Min(1, (g - a.t[k]) / h)), t2 = t * t, t3 = t2 * t; var r = new double[25];
        Func<int, int, double> slope = (j, i) => { if (j == 0 || j == n - 1) return 0; double h0 = a.t[j] - a.t[j - 1], h1 = a.t[j + 1] - a.t[j], d0 = (a.v[j][i] - a.v[j - 1][i]) / h0, d1 = (a.v[j + 1][i] - a.v[j][i]) / h1; return d0 * d1 <= 0 ? 0 : 3 * (h0 + h1) / ((2 * h1 + h0) / d0 + (h1 + 2 * h0) / d1); };
        for (int i = 0; i < 25; i++) { double y0 = a.v[k][i], y1 = a.v[k + 1][i]; r[i] = i == TAB || i == EYE ? (t < .5 ? y0 : y1) : y0 == y1 ? y0 : y0 * (2 * t3 - 3 * t2 + 1) + h * slope(k, i) * (t3 - 2 * t2 + t) + y1 * (3 * t2 - 2 * t3) + h * slope(k + 1, i) * (t3 - t2); } return r;
    }
    static Kf Pose(string n, double f)
    {
        var p = new Kf(); double P = 2 * Math.PI;
        if (n == "run" || n == "dash")
        {
            double u = f / 12; double z, y, r; Step(u, 11, 7, .42, out z, out y, out r); p[FR] = z; p[FR + 1] = y; p[FR + 2] = r; Step(u + .5, 11, 7, .42, out z, out y, out r); p[FL] = z; p[FL + 1] = y; p[FL + 2] = r;
            p[HY] = 1.6 + 1.6 * Math.Cos(2 * P * (u - .13)); p[LEAN] = 12; p[TILT] = -7; double a = Math.Cos(P * (u - .05)), b = Math.Cos(P * (u - .12)); p[RA] = -22 - 7 * a; p[RA + 1] = 4; p[RA + 2] = -12 - 5 * b; p[RA + 3] = 4; p[LA] = 6 + 36 * a; p[LA + 2] = 48 + 48 * b; p[TAB] = 1; if (n == "dash") { double w = Math.Sin(2 * P * (u - .22)); Step(u, 12.5, 7.5, .43, out z, out y, out r); p[FR] = z; p[FR + 1] = y; p[FR + 2] = r; Step(u + .5, 12.5, 7.5, .43, out z, out y, out r); p[FL] = z; p[FL + 1] = y; p[FL + 2] = r; p[LEAN] = 15 + 1.5 * Math.Cos(2 * P * (u - .1)); p[RA] = -28 - 16 * a; p[RA + 2] = -20 - 20 * b; p[TAB] = 0; p[SW0] = -76 - 8 * w - 10 * Math.Cos(P * (u - .2)); p[SW0 + 1] = 14; } if (n == "run") { p[TAB] = 2; p[RA] = 6 - 36 * a; p[RA + 1] = 0; p[RA + 2] = 48 - 48 * b; p[RA + 3] = 0; }
            p.hairX = -1.9 + .5 * Math.Sin(2 * P * (u - .2)); p.hairY = -1.1 - .8 * Math.Cos(2 * P * (u - .25)); return p;
        }
        if (n == "stance") { p.v = At(CLIP["attack"], 0); double b = Breath(f), c = Breath(f - 1); p[HY] = 3 - 1.2 * b; p[RA] += 2 * c; p[RA + 2] += 3 * c; p[SW0] += 2.5 * Breath(f - 1.6); p.hairX = .5 * Math.Sin(P * (f - 1.5) / 8); return p; }
        if (n == "lowhp" || n == "hurt") { p.v = At(CLIP[n], 0); double w = P / 10, a = Math.Sin(w * f), b = Math.Sin(w * (f - .8)), c = Math.Sin(w * (f - 1.8)); p[HY] += .9 * a; p[LEAN] += 1.6 * b; p[TILT] += 2.5 * c; p[RA] += 1.5 * c; p[LA] += 2 * c; p.hairX = .5 * c; p[EYE] = f >= 6 && f < 8 ? 1 : 0; return p; }
        p.v = At(CLIP[n], f); var was = At(CLIP[n], f - 1.1); p[TILT] = At(CLIP[n], f - .6)[TILT]; Func<double[], double> hx = q => q[HX] + 34 * Math.Sin(q[LEAN] * Math.PI / 180); // hair is left behind when the head moves
        p.hairX = Math.Max(-2.6, Math.Min(2.6, (hx(was) - hx(p.v)) * .4)); p.hairY = Math.Max(-1.8, Math.Min(1.8, (was[HY] - p[HY]) * .35)); return p;
    }

    class Rigd { public double hip, hx, la, sn, cs; public bool mir, side; public int vi; public double[] sR, eR, fR, sL, eL, fL, blade; public double dR, dL, dS; public Func<double, double, double[]> LN; }
    static Rigd Solve(Kf p, int d, bool snap = true)
    {
        var q = new Rigd(); q.mir = d > 4; q.vi = q.mir ? 8 - d : d; double th = q.vi * Math.PI / 4; q.sn = q.vi == 4 ? 0 : Math.Sin(th); q.cs = q.vi == 2 ? 0 : Math.Cos(th); q.side = q.vi == 2; double sn = q.sn, cs = q.cs, R = Math.PI / 180; var v = VS[q.vi];
        q.hip = Math.Round(p[HY]) + (cs > 0 ? Math.Round(p[HX] * cs * .2) : 0); q.hx = Math.Round(p[HX] * sn); q.la = (snap ? Math.Round(p[LEAN] / 2) * 2 : p[LEAN]) * R * sn; double dip = Math.Round(Math.Max(0, p[LEAN]) * .1 * Math.Max(0, cs)), c0 = Math.Cos(q.la), s0 = Math.Sin(q.la), px = CX, py = 100;
        q.LN = (x, y) => { double a = x - px, b = y - py; return new[] { px + q.hx + a * c0 - b * s0, py + q.hip + dip + a * s0 + b * c0 }; };
        Func<double[], double[]> G = w => new[] { CX + (w[0] - v.cx) / K, GY + 1 + (w[1] - FOOT) / K };
        Func<double, double, double, double[]> P3 = (el, ou, rs) => { double e = el * R, o = ou * R, fw = Math.Cos(o) * Math.Sin(e), dn = Math.Cos(o) * Math.Cos(e), ot = Math.Sin(o), dep = fw * cs + ot * sn * rs; return new[] { fw * sn - ot * cs * rs, dn + dep * .22, dep }; };
        bool rightIsA = q.side || (q.vi < 2) != q.mir;
        for (int k = 0; k < 2; k++)
        {
            bool right = k == 0; double rs = right != q.mir ? 1 : -1; int b0 = right ? RA : LA; var L = right == rightIsA || q.side ? v.armA : v.armB; var a = G(L.a); var b = G(L.b); var c = G(L.c); var s = q.LN(a[0] + (q.side && right == q.mir ? 1.5 : 0), a[1]);
            Func<double[], double[], double, double, double[]> seg = (m, n, el, ou) => { double vx = n[0] - m[0], l = n[1] - m[1], rest = Math.Sqrt(vx * vx + l * l), keep = Math.Max(0, Math.Min(1, 1 - (Math.Abs(el) - 35) / 35)); var g = P3(el, ou, rs); double X = vx * keep + l * g[0], Y = l * g[1], z = Math.Min(1, 1.03 * rest / Math.Sqrt(X * X + Y * Y + 1e-6)); return new[] { X * z, Y * z, g[2] * l }; };
            var u1 = seg(a, b, p[b0], p[b0 + 1]); var u2 = seg(b, c, p[b0 + 2], p[b0 + 3]); var e1 = new[] { s[0] + u1[0], s[1] + u1[1] }; var f1 = new[] { e1[0] + u2[0], e1[1] + u2[1] }; double dep1 = u1[2] + u2[2]; if (snap) { s = Snap(s, a); e1 = Snap(e1, b); f1 = Snap(f1, c); }
            if (right)
            {
                q.sR = s; q.eR = e1; q.fR = f1; q.dR = dep1; double lean0 = p[SW0 + 1]; if (q.vi == 4) lean0 += 62 * Math.Max(0, Math.Sin(p[SW0] * R)); /* seen from behind, the cut passes on her right where it is not hidden */ if (Math.Abs(sn) > .1 && !q.side && lean0 > 0) lean0 *= Math.Max(-1, Math.Min(1, -8 * Math.Sin(p[SW0] * R) * sn * cs * rs)); var bl = P3(p[SW0], lean0, rs); double tb = Math.Min(1, p[TAB]), tx = BLADE[d][0] * (q.mir ? -1 : 1), x = tb * tx + (1 - tb) * bl[0], y = tb * BLADE[d][1] + (1 - tb) * bl[1], M = Math.Sqrt(x * x + y * y);
                if (M > 1 || M < .34) { double g = (M > 1 ? 1 : .34) / Math.Max(.01, M); if (M < .01) { x = 0; y = 1; g = .34; } x *= g; y *= g; M = Math.Min(1, Math.Max(.34, M)); }
                double room = (125 - f1[1]) / 64.4; if (p[ROT] == 0 && y > room) { y = room; x = (x < 0 ? -1 : 1) * Math.Sqrt(Math.Max(.01, M * M - y * y)); } // the tip stops at the ground
                q.blade = new[] { x, y }; bool rightNear = d >= 1 && d <= 3; q.dS = tb > .5 ? (d == 3 || d == 4 || d == 2 ? 1 : -1) : q.side ? (rightNear && Math.Abs(p[SW0]) < 186 ? 1 : -1) : bl[2] + .02;
            }
            else
            {
                double w = p[TWO]; q.sL = s; q.eL = e1; q.fL = f1; q.dL = dep1;
                if (w > .01)
                {   // the left fist closes on the same grip, next to the right one
                    double tx = q.fR[0] - q.blade[0] * 5.2, ty = q.fR[1] - q.blade[1] * 5.2; tx = f1[0] + (tx - f1[0]) * w; ty = f1[1] + (ty - f1[1]) * w; double l1 = Math.Sqrt((b[0] - a[0]) * (b[0] - a[0]) + (b[1] - a[1]) * (b[1] - a[1])), l2 = Math.Sqrt((c[0] - b[0]) * (c[0] - b[0]) + (c[1] - b[1]) * (c[1] - b[1])), dx = tx - s[0], dy = ty - s[1], D0 = Math.Max(1, Math.Sqrt(dx * dx + dy * dy)), st = Math.Max(1, D0 / (l1 + l2 - .05)), al = Math.Acos(Math.Max(-1, Math.Min(1, (l1 * l1 + D0 * D0 / st / st - l2 * l2) / (2 * l1 * D0 / st)))), an = Math.Atan2(dy, dx);
                    double y1 = Math.Sin(an + al), y2 = Math.Sin(an - al), use = y1 > y2 ? an + al : an - al; q.eL = new[] { s[0] + Math.Cos(use) * l1 * st, s[1] + Math.Sin(use) * l1 * st }; q.fL = new[] { tx, ty }; if (snap) { q.eL = Snap(q.eL, b); q.fL = Snap(q.fL, c); } if (w > .5) q.dL = q.dR;
                }
            }
        }
        return q;
    }

    static double Ease(double x) { x = Math.Max(0, Math.Min(1, x)); return x * x * (3 - 2 * x); }
    // 1 = the sword is on its own, 0 = it is in her hand; in between it flies from one to the other
    static double Afloat(string n, double f, Kf p)
    {
        if (n == "fall") return 1; if (n == "draw") return f < 7 ? Ease((4 - f) / 2.5) : Ease((f - 10.5) / 2.5);
        if (n == "skill" || n == "cast") return f < 7 ? Ease((f - 1) / 2.5) : Ease((12.6 - f) / 2.6); return p[TAB] > 1.5 ? 1 : 0;
    }
    // the sword fighting by itself: centre x,y and angle (0 = tip to the right)
    static double[] Orbit(string n, double f)
    {
        if (n == "skill") {   // it is swung by nobody: up behind the raised hand, down on frame 7, and up again on frame 10, always on her far side of the hand
            double[] tk = { 1, 3.4, 5.6, 7, 8, 10, 11.4, 13 }, an = { -.5, -1.9, -2.4, .2, .5, -1.15, -.75, -.5 }, gx = { 112, 122, 118, 122, 122, 122, 116, 112 }, gy = { 76, 72, 66, 90, 93, 77, 76, 76 }; int k = 0; while (k < 6 && f >= tk[k + 1]) k++; double e = Ease((f - tk[k]) / (tk[k + 1] - tk[k])), a = an[k] + (an[k + 1] - an[k]) * e, l = 28; double hx = gx[k] + (gx[k + 1] - gx[k]) * e, hy = gy[k] + (gy[k + 1] - gy[k]) * e; return new[] { hx + Math.Cos(a) * l, hy + Math.Sin(a) * l, a };
        }
        if (f >= 7) { double go = Ease(f - 7), r = Ease((f - 10) / 2.6); return new[] { 92 + 58 * go - 10 * r, 50 + 34 * go - 6 * r, .22 * (1 - go) - .3 * r }; }
        return new[] { 134 - 16 * Ease((f - 2) / 2.5) - 18 * Ease((f - 4) / 3), 40 - 6 * Ease((f - 2) / 2.5) + 6 * Ease((f - 5) / 2), -.3 + .46 * Ease((f - 2.5) / 4.5) };
    }
    static Drift Flying(string n, double f) { var c = Orbit(n, f); double u = Math.Cos(c[2]) * 36.6, v = Math.Sin(c[2]) * 36.6; return new Drift { g0 = new[] { c[0] - u, c[1] - v }, g1 = new[] { c[0] + u, c[1] + v }, w = 1 }; }
    // it stands beside her, a little farther away from us (nearer when we see her back), so it never seems to go through her
    static int Ground(double f, int d) { return d >= 3 && d <= 5 ? 125 : 121; }
    // the falling sword: waits, drops, stays in the ground (what is below the ground is cut off)
    static int[,] Planted(double f, int d)
    {
        double keep = XR; XR = 0; var g = Hover(d, Solve(Pose("fall", Math.Min(f, 1) - 1.3), d).LN); double t = Math.Max(0, Math.Min(1, (f - 2.4) / 2.2)), u = t * t; int ground = Ground(f, d);
        double gx = CX + (d == 4 ? 23 : -23), side = g.g0[0] < g.g1[0] ? -1 : 1; var e0 = new[] { gx + side * 4, ground + 8 - 57 }; var e1 = new[] { gx, (double)ground + 8 }; for (int k = 0; k < 2; k++) { g.g0[k] += (e0[k] - g.g0[k]) * u; g.g1[k] += (e1[k] - g.g1[k]) * u; } if (t >= 1 && f < 6) g.g0[0] += 1; g.w += (.75 - g.w) * u;
        var s = Floater(g, f < 1 ? 1 : f < 2 ? 1.3 : f < 3 ? 1.7 : 0, f / 8, f >= 2); if (d < 2 || d == 7) if (f < 3) s = Tidy(s, d == 1); for (int x = 0; x < W; x++) for (int y = t < .5 ? GY : ground; y < H; y++) s[x, y] = 0; XR = keep; return s;
    }
    static int[][,] Fight(string n, double f, int d)
    {
        var p = Pose(n, f); XR = p[ROT] * Math.PI / 180; var q = Solve(p, d); var v = VS[q.vi]; double sn = q.sn, cs = q.cs; bool mir = q.mir, side = q.side; var o = new int[W, H]; int low = 0; double aw = Afloat(n, f, p); Drift fl = null; int[,] fs = null;
        Func<double[], double[]> G = w => new[] { CX + (w[0] - v.cx) / K, GY + 1 + (w[1] - FOOT) / K };
        Action<int[,], bool, double[], double> put = (t, edge, j, rad) => { var g = XG(j[0], j[1]); Over(o, t, edge, g[0], g[1], rad); for (int y = H - 1; y > low; y--) for (int x = 0; x < W; x++) if (t[x, y] != 0) { low = y; break; } };
        bool rightIsA = side || (q.vi < 2) != mir;
        double floor = side || p[AIR] > 0 ? 0 : Math.Min(p[FR + 1] - Math.Min(0, p[FR] * cs * .26), p[FL + 1] - Math.Min(0, p[FL] * cs * .26));
        Action<bool, bool> leg = (right, far) =>
        {
            var L = right == rightIsA || side ? v.legA : v.legB; int b = right ? FR : FL; double z = p[b], up = p[b + 1], pitch = p[b + 2] * sn; var h0 = G(L.a); var k0 = G(L.b); var a0 = G(L.c); double off = far ? 2.6 : 0, zz = z - p[HX];
            double l1 = k0[1] - h0[1], l2 = a0[1] - k0[1], lift = Math.Min(0, z * cs * .26) + floor, ty = Math.Max(4, l1 + l2 - q.hip - up + lift), D2 = Math.Sqrt(zz * zz + ty * ty), dd = Math.Min(D2, l1 + l2 - .02), st = D2 / dd, ang = Math.Atan2(zz, ty), co = Math.Acos(Math.Max(-1, Math.Min(1, (l1 * l1 + dd * dd - l2 * l2) / (2 * l1 * dd)))), kz = Math.Sin(ang + co) * l1 * st, ky = Math.Cos(ang + co) * l1 * st;
            var hp = new[] { h0[0] + q.hx + off * .5, h0[1] + q.hip }; var an = new[] { a0[0] + z * sn + off, a0[1] - up + lift }; if (sn == 0) an[1] = Math.Round(an[1] - a0[1]) + a0[1]; double spread = sn == 0 || !side ? (h0[0] < CX ? -1 : 1) * Math.Max(0, q.hip - 3) * .35 * Math.Abs(cs) : 0; // knees open when she crouches facing us
            var kn = new[] { k0[0] + q.hx + kz * sn + off + spread, hp[1] + ky }; hp = Snap(hp, h0); kn = Snap(kn, k0); an = Snap(an, a0); if (Math.Abs(pitch) < .05) pitch = 0; int sh = far ? 1 : 0; var t = new int[W, H]; Over(t, Bone(L.s2, L.b, L.c, kn, an, sh), false, 0, 0, 0); Over(t, Bone(L.s1, L.a, L.b, hp, kn, sh), false, 0, 0, 0);
            double c1 = Math.Cos(pitch), s1 = Math.Sin(pitch); Over(t, Paint(L.s3, (X, Y) => { double ux = (X - an[0]) * K, uy = (Y - an[1]) * K; return new[] { L.c[0] + ux * c1 - uy * s1, L.c[1] + ux * s1 + uy * c1 }; }, new[] { an[0] - 14, an[1] - 14, an[0] + 16, an[1] + 14 }, sh, false, false), false, 0, 0, 0); put(t, true, hp, 6);
        };
        Action<bool> arm = right =>
        {
            var L = right == rightIsA || side ? v.armA : v.armB; var s = right ? q.sR : q.sL; var e = right ? q.eR : q.eL; var g = right ? q.fR : q.fL; int sh = side && right == mir ? 1 : 0; var t = new int[W, H]; Over(t, Bone(L.s1, L.a, L.b, s, e, sh), false, 0, 0, 0); Over(t, Bone(L.s2, L.b, L.c, e, g, sh), false, 0, 0, 0); put(t, true, s, 7);
        };
        Action sword = () =>
        {
            if (XR != 0 || aw > 0) return;
            double M = Math.Sqrt(q.blade[0] * q.blade[0] + q.blade[1] * q.blade[1]), fx = q.blade[0] / M, fy = q.blade[1] / M; var h = q.fR; var j = XG(h[0], h[1]);
            Over(o, Paint(SWORD, (X, Y) => { double ux = (X - h[0]) * K, uy = (Y - h[1]) * K; return new[] { 1897 + ux * fy - uy * fx, 120 + (ux * fx + uy * fy) / M }; }, new[] { h[0] - 80, h[1] - 80, h[0] + 80, h[1] + 80 }, 0, true, false), true, j[0], j[1], 0);
        };
        Action body = () => { double c = Math.Cos(q.la), s = Math.Sin(q.la); var b0 = q.LN(CX, 100); put(Paint(v.body, (X, Y) => { double a = X - b0[0], b = Y - b0[1]; return new[] { v.cx + (a * c + b * s) * K, FOOT + (100 - a * s + b * c - GY - 1) * K }; }, new double[] { b0[0] - 34, b0[1] - 36, b0[0] + 34, b0[1] + 16 }, 0, false, true), false, b0, 0); };
        Action head = () =>
        {
            double t0 = (p[TILT] + p[LEAN] * .55) * Math.PI / 180 * sn; t0 = Math.Round(t0 / .05) * .05; var nk = q.LN(CX, 80); double nx = Math.Round(nk[0]), ny = Math.Round(nk[1] + Math.Max(0, p[TILT]) * .12 * Math.Max(0, cs)), c = Math.Cos(t0), s = Math.Sin(t0), hx = p.hairX * (side ? 1 : sn != 0 ? Math.Abs(sn) : 0), hv = p.hairY, lay = side ? Math.Max(0, Math.Min(1, (p[ROT] - 40) / 40)) : 0; /* lying down, the hair is pressed flat under her head */
            put(Paint(v.head, (X, Y) =>
            {
                double a = X - nx, b = Y - ny, x = v.cx + (a * c + b * s) * K, y = FOOT + (80 - a * s + b * c - GY - 1) * K, t = Math.Max(0, Math.Min(1.2, (y - 165) / 95)); t *= t;
                double far = q.vi == 0 ? Math.Max(0, Math.Min(1, (Math.Abs(x - v.cx) - 62) / 40)) : q.vi == 1 ? Math.Max(0, Math.Min(1, Math.Max((505 - x) / 60, (x - 612) / 25))) : q.vi == 2 ? Math.Max(0, Math.Min(1, (890 - x) / 60)) : q.vi == 3 ? Math.Max(0, Math.Min(1, (1290 - x) / 60)) : 1;
                if (lay > 0 && x < 905) x = 905 - (905 - x) * (1 + 1.1 * lay); return new[] { x - Math.Round(hx * t * far) * K, y - Math.Round(hv * t * far) * K };
            }, new double[] { nx - 50, ny - 50, nx + 50, ny + 34 }, 0, false, false, p[EYE] >= .5 ? SHUT : EYES), false, new[] { nx, ny }, 0);
        };
        bool swFront = q.dS > 0; Func<bool, bool> behind = right => side ? right == mir : q.vi == 1 && right == mir && (right ? q.dR : q.dL) < 9 ? true : (right ? q.dR : q.dL) < -4; Func<bool, bool> over = right => (right ? q.fR : q.fL)[1] < q.LN(CX, 80)[1] + 1;
        bool solo = n == "skill" || n == "cast"; if (aw > 0 && n != "fall")
        {   // it follows the torso a little late
            fl = solo ? Flying(n, f) : Hover(d, Solve(Pose(n, f - 1.3), d).LN); double size = 1;
            if (aw < 1)
            {   // turns about its grip on the way to the hand
                double ax = fl.g1[0] - fl.g0[0], ay = fl.g1[1] - fl.g0[1], l0 = Math.Sqrt(ax * ax + ay * ay), l1 = 73.3 * Math.Sqrt(q.blade[0] * q.blade[0] + q.blade[1] * q.blade[1]), a0 = Math.Atan2(ay, ax), a1 = Math.Atan2(q.blade[1], q.blade[0]), da = a1 - a0; while (da > Math.PI) da -= 2 * Math.PI; while (da < -Math.PI) da += 2 * Math.PI;
                double e = 1 - aw, an = a0 + da * e, l = l0 + (l1 - l0) * e, c = Math.Cos(an), s = Math.Sin(an), hx = fl.g0[0] + ax * .11, hy = fl.g0[1] + ay * .11; hx += (q.fR[0] - hx) * e; hy += (q.fR[1] - hy) * e; if (solo) hx += 9 * Math.Sin(Math.PI * e); else if (f > 7) hy -= 10 * Math.Sin(Math.PI * e); hy = Math.Min(hy, 123 - s * l * .89); /* it rises on the way back and never dips into the ground */ fl = new Drift { g0 = new[] { hx - c * l * .11, hy - s * l * .11 }, g1 = new[] { hx + c * l * .89, hy + s * l * .89 }, w = fl.w + (1 - fl.w) * e }; size = 1.6;
            }
            else if (n == "draw") size = f >= .5 && f < 3 ? 1.4 : 1;
            fs = Floater(fl, size, n == "hurt" ? f / 10 : n == "run" ? f / 12 : f / 14, aw < 1); if (q.vi < 2 && aw >= 1) fs = Tidy(fs, d == 1); if (q.vi < 3 && !solo) Over(o, fs, false, 0, 0, 0);
        } if (!swFront) sword(); foreach (bool r in new[] { true, false }) if (behind(r)) arm(r);
        bool rf = side ? mir : q.vi == 1 || q.vi == 3 ? mir : (p[FR] > p[FL]) != (cs > 0); leg(rf, side); leg(!rf, false); body();
        bool swLate = swFront && (over(true) || q.blade[1] < -.3); if (swFront && !swLate) sword(); foreach (bool r in new[] { false, true }) if (!behind(r) && !over(r)) arm(r); int lowBody = low; head(); if (fs == null || solo) { } else if (aw > 0 && (q.vi > 2 || (d == 2 && aw < 1 && f > 7))) Over(o, fs, false, 0, 0, 0); else if (aw >= 1 && side) Over(o, Grip(fs, fl), false, 0, 0, 0); if (swLate) { sword(); if (!behind(true) && !over(true)) arm(true); if (!behind(false) && !over(false) && p[TWO] > .5) arm(false); } foreach (bool r in new[] { false, true }) if (!behind(r) && over(r)) arm(r);
        if (solo && fs != null) Over(o, fs, false, 0, 0, 0);
        // hands on the grip stay visible when the sword was drawn over a far arm
        double lie = Math.Max(0, Math.Min(1, (p[ROT] - 30) / 45)); int shift = XR != 0 ? GY - 1 - (int)Math.Round(low * (1 - lie) + Math.Min(low, lowBody + 3) * lie) : 0; /* lying down, her back rests on the ground, not on her hair */ var fx1 = new int[W, H]; Effects(n, f, d, p, q, fx1);
        var c1o = new int[W, H]; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (o[x, y] != 0 && y + shift >= 0 && y + shift < GY) c1o[x, y + shift] = o[x, y];
        if (n == "fall")
        {
            var pl = Planted(f, d); bool rear = q.vi > 2; for (int x = 1; x < W - 1; x++) for (int y = 1; y < H - 1; y++) if (pl[x, y] != 0) { if (rear) c1o[x, y] = pl[x, y]; else if (c1o[x, y] == 0) c1o[x, y] = o[x, Math.Max(0, y - shift)] != 0 ? c1o[x, y] : Near(o, x, y - shift) && !Light(pl[x, y]) ? LINE : pl[x, y]; }
        }
        else if (XR != 0)
        {
            var h = XG(q.fR[0], q.fR[1]); var e = XG(q.fR[0] + q.blade[0], q.fR[1] + q.blade[1]); double w = Math.Max(0, Math.Min(1, p[ROT] / 75)), dx = e[0] - h[0], dy = e[1] - h[1], hx = h[0], hy = (h[1] + shift) * (1 - w) + 120.5 * w; dx = dx * (1 - w) + w; dy = dy * (1 - w) + .02 * w; double M = Math.Sqrt(dx * dx + dy * dy), ux0 = dx / M, uy0 = dy / M; M = Math.Min(1, Math.Max(.5, M)); XR = 0;
            Over(c1o, Paint(SWORD, (X, Y) => { double ux = (X - hx) * K, uy = (Y - hy) * K; return new[] { 1897 + ux * uy0 - uy * ux0, 120 + (ux * ux0 + uy * uy0) / M }; }, new[] { hx - 80, hy - 80, hx + 80, hy + 80 }, 0, true, false), true, 0, 0, 0);
        }
        var ch = new int[W, H]; var ef = new int[W, H]; bool back = q.vi >= 3;
        for (int x = 1; x < W - 1; x++) for (int y = 1; y < H - 1; y++) { int c = c1o[x, y]; if (c == 0 && (Solid(c1o[x - 1, y]) || Solid(c1o[x + 1, y]) || Solid(c1o[x, y - 1]) || Solid(c1o[x, y + 1]))) c = LINE; if (Light(c)) c |= unchecked((int)0xff000000); int X = mir ? W - 1 - x : x; if (c != 0) ch[X, y] = c; if (fx1[x, y] != 0 && !((back || (side && (n == "attack" || n == "skill" || n == "cast"))) && c != 0)) ef[X, y] = fx1[x, y]; }
        XR = 0; return new[] { Soft(ch), ef };
    }

    static bool Near(int[,] o, int x, int y) { return x > 0 && y > 0 && x < W - 1 && y < H - 1 && (o[x - 1, y] != 0 || o[x + 1, y] != 0 || o[x, y - 1] != 0 || o[x, y + 1] != 0); }

    // ---- effects
    static void Dot(int[,] g, double x, double y, int c) { int X = (int)Math.Floor(x), Y = (int)Math.Floor(y); if (X > 1 && Y > 1 && X < W - 2 && Y < GY) g[X, Y] = c; }
    static void Ball(int[,] g, double x, double y, double r, int c0, int c1) { for (int Y = (int)(y - r - 1); Y <= y + r + 1; Y++) for (int X = (int)(x - r - 1); X <= x + r + 1; X++) { double e = Math.Sqrt((X + .5 - x) * (X + .5 - x) + (Y + .5 - y) * (Y + .5 - y)); if (e <= r) Dot(g, X, Y, e < r * .6 ? c0 : c1); } }
    static void Line(int[,] g, double x, double y, double an, double a, double b, int c) { for (double t = a; t < b; t += .5) Dot(g, x + Math.Cos(an) * t, y + Math.Sin(an) * t, c); }
    static void Effects(string n, double f, int d, Kf p, Rigd q, int[,] g)
    {
        int i = (int)Math.Round(f); string key = n; if (n == "draw") n = "attack"; int hit = n == "skill" ? 7 : 8;
        if ((n == "attack" && i >= 7 && i <= 10))
        {   // the path the blade really travelled during the last frames
            double span = n == "skill" ? 1.5 : 1.3;
            for (double t = Math.Max(6, f - span); t <= f; t += .002) { var w = Solve(Pose(key, t), d, false); if (n == "skill" && w.blade[0] < .2) continue; double age = (f - t) / span; for (double r = 26 + 26 * age; r <= 64; r += .4) { int c = age > .78 ? GLOW[0] : age > .48 ? GLOW[1] : r > 58 || age < .12 ? GLOW[3] : GLOW[2]; double x = w.fR[0] + w.blade[0] * r, y = w.fR[1] + w.blade[1] * r; if (age > .6 && ((int)Math.Floor(x) + (int)Math.Floor(y)) % 2 == 0) continue; Dot(g, x, y, c); } }
        }
        double tx = q.fR[0] + q.blade[0] * 62, ty = q.fR[1] + q.blade[1] * 62;
        if (n == "attack" && i == hit) for (int k = 0; k < 8; k++) Line(g, tx, ty, k * Math.PI / 4 + .2, 2, k % 2 == 0 ? 9 : 6, k % 2 == 0 ? GLOW[3] : GLOW[2]);
        if (n == "skill" && i >= 7 && i <= 10)
        {   // the path the blade really cut during the last frame
            for (double t = f - 1; t <= f; t += .003) { var c = Orbit(n, t); double age = f - t, cx = Math.Cos(c[2]), cy = Math.Sin(c[2]); for (double r = 8 + 14 * age; r <= 37; r += .5) { double x = c[0] + cx * r, y = c[1] + cy * r; if (age > .55 && ((int)Math.Floor(x) + (int)Math.Floor(y)) % 2 == 0) continue; Dot(g, x, y, age > .75 ? GLOW[0] : age > .45 ? GLOW[1] : r > 33 ? GLOW[3] : GLOW[2]); } }
            if (i == 7 || i == 10) { var tip = Orbit(n, f); double x = tip[0] + Math.Cos(tip[2]) * 35, y = tip[1] + Math.Sin(tip[2]) * 35; for (int k = 0; k < 8; k++) Line(g, x, y, k * Math.PI / 4 + i * .3, 2, k % 2 == 0 ? 9 : 5, k % 2 == 0 ? GLOW[3] : GLOW[2]); }
        }
        if (n == "cast" && i >= 3 && i <= 11)
        {
            var c = Orbit(n, f); double ux = Math.Cos(c[2]), uy = Math.Sin(c[2]), px = c[0] + ux * 38, py = c[1] + uy * 38;
            if (i < 8) for (int k = 0; k < 10; k++) { double u = (k * .37 + i * .21) % 1, w = (1 - u) * 13, r = -10 + 46 * ((k * .29) % 1); Dot(g, c[0] + ux * r + Math.Cos(k * 2.4) * w, c[1] + uy * r + Math.Sin(k * 2.4) * w, k % 3 == 0 ? GLOW[3] : k % 3 == 1 ? GLOW[2] : GLOW[1]); }
            if (i == 8) { foreach (int k in new[] { -13, -9, 9, 13 }) for (double r = 0; r < 58 - Math.Abs(k) * 2; r += .5) { if (r > 18 && (int)r % 4 == 0) continue; Dot(g, c[0] + 22 - r, c[1] + k, r < 10 ? GLOW[3] : r < 22 ? GLOW[2] : GLOW[1]); } for (int k = 0; k < 8; k++) Line(g, px - 3, py, k * Math.PI / 4 + .2, 1, k % 2 == 0 ? 10 : 6, k % 2 == 0 ? GLOW[3] : GLOW[2]); }
            if (i == 9 || i == 10) { double w = 9 + (i - 9) * 7; for (int k = 0; k < 120; k++) { if (i == 10 && k % 6 < 2) continue; double an = k * Math.PI / 60; Dot(g, 176 + Math.Cos(an) * w * .5, 84 + Math.Sin(an) * w * 1.3, i == 9 ? GLOW[3] : GLOW[1]); } }
        }
        if (n == "guard" && i >= 1 && i <= 6) for (double a = -1.05; a <= 1.05; a += .012) { if ((i == 1 || i == 6) && ((int)((a + 2) * 12) & 1) == 0) continue; Dot(g, 104 + Math.Cos(a) * 24 + q.hx, 86 + Math.Sin(a) * 36, i == 3 ? GLOW[3] : GLOW[2]); if (i > 1 && i < 6) Dot(g, 102.5 + Math.Cos(a) * 24 + q.hx, 86 + Math.Sin(a) * 34, GLOW[1]); }
        if (n == "hit" && i <= 1) for (int k = 0; k < 6; k++) Line(g, 106 + q.hx, 90, k * Math.PI / 3 + .3, i * 3, 5 + i * 5, k % 2 == 0 ? Hex("#f2e3c0") : GLOW[2]);
        if (n == "item" && i >= 2 && i <= 10)
        {
            string[] fl = { ".ooo.", ".oMo.", ".oGo.", "oGEEo", "oGCCo", "oGCCo", "oCCDo", ".ooo." }; int left = i < 7 ? 3 : Math.Min(7, i - 3); for (int Y = 0; Y < 8; Y++) for (int X = 0; X < 5; X++) { char ch = fl[Y][X]; if (ch != '.') Dot(g, q.fL[0] + X - 2, q.fL[1] - 4 + Y - 6, ch == 'o' ? LINE : ch == 'M' ? ARM[3] : Y < left && Y > 2 ? SUIT[3] : ch == 'G' || ch == 'E' ? GLOW[3] : ch == 'C' ? GLOW[2] : GLOW[1]); }
            if (i >= 7) for (int k = 0; k < 6; k++) { double x = 96 + (k * 11 % 31) - 15, y = 112 - (i - 7) * 7 - k * 5 % 13; Dot(g, x, y, k % 2 == 0 ? GLOW[2] : GLOW[3]); Dot(g, x, y - 1, GLOW[1]); }
        }
        if (n == "win" && i >= 6 && i <= 9) for (int k = 0; k < 4; k++) Line(g, tx, ty + 3, k * Math.PI / 2, 0, i == 7 || i == 8 ? 6 : 3, i == 7 ? GLOW[3] : GLOW[2]);
    }

    public static string BuildAll(string png, string patch, string dir, string name, string tpl)
    {
        var log = new List<string> { Animate(png, patch, dir) }; Faces(); var F = BindingFlags.NonPublic | BindingFlags.Static; var T = typeof(Cutout); var gif = T.GetMethod("SaveGif", F); var save = T.GetMethod("Save", F); T.GetField("NAMES", F).SetValue(null, new[] { "character", "effects" });
        string[] dn = { "S", "SE", "E", "NE", "N", "NW", "W", "SW" }; Directory.CreateDirectory(Path.Combine(dir, "8dir"));
        for (int set = 0; set < 2; set++)
        {
            string[] nm = set == 0 ? new[] { "idle", "walk", "run", "attack", "lowhp", "death" } : new[] { "stance", "run", "attack", "skill", "cast", "guard", "dodge", "hit", "item", "win", "lowhp", "death" };
            int[] ct = set == 0 ? new[] { 8, 12, 12, 14, 10, 16 } : new[] { 8, 12, 14, 14, 14, 8, 8, 6, 12, 12, 10, 16 }, ms = set == 0 ? new[] { 140, 70, 60, 60, 140, 80 } : new[] { 140, 50, 60, 70, 70, 80, 70, 90, 80, 90, 120, 80 };
            var jobs = new List<object[]>(); var tags = new List<string>(); var span = new List<int[]>();
            for (int d = 0; d < (set == 0 ? 8 : 1); d++) for (int a = 0; a < nm.Length; a++) { int st = jobs.Count, dd = set == 0 ? d : nm[a] == "win" ? 0 : nm[a] == "item" ? 1 : 2; for (int i = 0; i < ct[a]; i++) jobs.Add(new object[] { nm[a], i, dd, ms[a] }); if (d == 0) tags.Add("{\"name\":\"" + nm[a] + "\",\"color\":\"" + (a % 2 == 0 ? "4fb0c6ff" : "e0a83aff") + "\",\"from\":" + (st + 1) + ",\"to\":" + jobs.Count + ",\"user_data\":\"\"}"); span.Add(new[] { a, st, ct[a], dd }); }
            var all = new int[jobs.Count][][,]; Parallel.For(0, all.Length, k => { var j = jobs[k]; string n = (string)j[0]; int i = (int)j[1], d = (int)j[2]; all[k] = n == "idle" || n == "walk" ? new[] { n == "walk" ? Walk(i, d) : Frame(Get(n, i, d), d), new int[W, H] } : Fight(set == 0 ? (n == "attack" ? "draw" : n == "lowhp" ? "hurt" : n == "death" ? "fall" : n) : n == "run" ? "dash" : n, i, d); }); var dt = jobs.Select(j => (int)j[3]).ToArray();
            for (int k = 0; k < all.Length; k++) { int x0 = W, x1 = 0, y0 = H, y1 = 0; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (all[k][0][x, y] != 0) { x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); y1 = Math.Max(y1, y); } string id = jobs[k][0] + "_" + dn[(int)jobs[k][2]] + jobs[k][1]; if (x0 < 2 || x1 > W - 3 || y0 < 2) log.Add("EDGE " + id + " " + x0 + "-" + x1 + " top " + y0); if (y1 != GY) log.Add("sole " + id + "=" + y1); }
            T.GetField("TAGS", F).SetValue(null, string.Join(",", tags));
            if (set == 0)
            {
                var sheet = new int[36 * W, 16 * H]; for (int k = 0; k < all.Length; k++) foreach (var l in all[k]) for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (l[x, y] != 0) sheet[k % 36 * W + x, k / 36 * H + y] = l[x, y]; Save(sheet, Path.Combine(dir, name + "_8dir_sheet.png"));
                for (int d = 0; d < 8; d++) save.Invoke(null, new object[] { Path.Combine(dir, "8dir"), name + "_" + dn[d], all.Skip(d * 72).Take(72).ToArray(), dt.Skip(d * 72).Take(72).ToArray(), W, H, tpl, 36 });
                foreach (int a in new[] { 2, 3, 4, 5 })
                {   // one board with all eight headings
                    const int cw = 188, ch = 122; var board = new int[ct[a]][][,]; for (int i = 0; i < ct[a]; i++) { var g = new int[cw * 4, ch * 2]; for (int d = 0; d < 8; d++) { var fr = all[span[d * 6 + a][1] + i]; foreach (var l in fr) for (int x = 0; x < cw; x++) for (int y = 0; y < ch; y++) if (l[x + 2, y + 10] != 0) g[d % 4 * cw + x, d / 4 * ch + y] = l[x + 2, y + 10]; } board[i] = new[] { g }; }
                    gif.Invoke(null, new object[] { Path.Combine(dir, "gif", nm[a] + "_8dir.gif"), board, Enumerable.Repeat(ms[a], ct[a]).ToArray(), cw * 4, ch * 2 });
                }
            }
            else { save.Invoke(null, new object[] { dir, name + "_battle", all, dt, W, H, tpl, 12 }); foreach (var s in span) gif.Invoke(null, new object[] { Path.Combine(dir, "gif", "battle_" + nm[s[0]] + ".gif"), all.Skip(s[1]).Take(s[2]).ToArray(), dt.Skip(s[1]).Take(s[2]).ToArray(), W, H }); }
        }
        return string.Join("\n", log);
    }
}
