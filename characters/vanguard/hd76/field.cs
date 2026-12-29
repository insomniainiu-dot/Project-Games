using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

// Vanguard on the board: run, attack, lowhp and death in eight directions.
// The poses are the approved battle poses (battle.cs). East uses those frames as they are, west swaps the arms,
// the other six directions project the same pose onto the pieces of that view.
public static partial class Vanguard
{
    [ThreadStatic] static double ROLL; // whole figure turned while it falls over
    static void Rolled(ref double x, ref double y) { if (ROLL == 0) return; double c = Math.Cos(ROLL), s = Math.Sin(ROLL), a = x - CX, b = y - 78; x = CX + a * c - b * s; y = 78 + a * s + b * c; }
    static double Sin8(int d) { return Math.Round(Math.Sin(d * Math.PI / 4), 6); }
    static double Cos8(int d) { return Math.Round(Math.Cos(d * Math.PI / 4), 6); }

    static Pose Project(string n, double f, int d)
    {
        var v = BPose(n, f); var p = new Pose { hip = v[0] * .8, by = Math.Round(v[1] - 2), lean = v[2], tilt = v[3], zR = v[13], yR = v[14], rR = v[15], zL = v[16], yL = v[17], rL = v[18] };
        p.hy = p.by + Math.Round(Math.Max(0, v[2]) * .12 + Math.Max(0, v[3]) * .1); p.ay = p.sy = p.by; double o = n == "attack" ? 15 + (d == 4 ? 20 : -40) * Smooth(Math.Max(0, Math.Min(1, (f - 6) / 2))) * (1 - Smooth(Math.Max(0, Math.Min(1, (f - 10.4) / 2.6)))) : 9;
        p.arm = new[] { v[4], v[5], v[6], o }; double a = v[7] * Math.PI / 180, b = v[8] * Math.PI / 180; p.shz = (Math.Sin(a) * L1 + Math.Sin(b) * L2 * .9) * .45; p.shy = (Math.Cos(a) * L1 + Math.Cos(b) * L2 * .9 - 17.5) * .35; return p;
    }
    // one limb piece in space, seen from direction d: a = swing in the walking plane, o = outward to the character's right
    static double[] Limb(double a, double o, double len, int d) { a *= Math.PI / 180; o *= Math.PI / 180; double sn = Sin8(d), cs = Cos8(d), f = Math.Sin(a) * Math.Cos(o) * len, r = Math.Sin(o) * len, w = Math.Cos(a) * Math.Cos(o) * len; return new[] { f * sn - r * cs, w + f * cs * .3 + r * sn * .26 }; }
    static double[] Hinge(Pose p, int d, double x, double y)
    {   // a point of the upper body after the lean
        double r = p.lean * Sin8(d) * .7 * Math.PI / 180; if (r == 0) return new[] { x, y }; double hx = CX + Side(p, d), hy = GY + (455 - FOOT) / K + p.by + Fore(p, d), c = Math.Cos(r), s = Math.Sin(r), a = x - hx, b = y - hy; return new[] { hx + a * c - b * s, hy + a * s + b * c };
    }
    static double Side(Pose p, int d) { return Math.Round(p.sway * .8 * Math.Abs(Cos8(d))) + Math.Round(p.hip * Sin8(d)); }
    static double Fore(Pose p, int d) { return Math.Round(p.hip * Cos8(d) * .26); }
    // shoulder, elbow, hand, baton head
    static double[][] Arm(Pose p, int d, double along)
    {
        double[] at = { (146 - 256) / K, (618 - 706) / K, 0, (1516 - 1442) / K, (1980 - 1875) / K, 12, 0, -11.5 }; var s = Hinge(p, d, CX + at[d] + Side(p, d), GY + (284 - FOOT) / K + p.ay + Fore(p, d));
        var u = Limb(p.arm[0], p.arm[3], L1, d); var f = Limb(p.arm[1], p.arm[3] * .8, L2, d); var b = Limb(p.arm[2], p.arm[3] * .6, along, d); var e = new[] { s[0] + u[0], s[1] + u[1] }; var h = new[] { e[0] + f[0], e[1] + f[1] }; return new[] { s, e, h, new[] { h[0] + b[0], h[1] + b[1] } };
    }
    static void DrawArm(int[,] o, Pose p, int d, int shade)
    {
        var q = Arm(p, d, 17); double[] len = { L1, L2, 17 }; var an = new double[3]; var sc = new double[3]; for (int i = 0; i < 3; i++) { double x = q[i + 1][0] - q[i][0], y = q[i + 1][1] - q[i][1]; an[i] = Math.Atan2(x, y); sc[i] = Math.Max(i == 2 ? .4 : .62, Math.Min(1, Math.Sqrt(x * x + y * y) / len[i])); }
        Put(o, UP, 1047, 278, q[0][0], q[0][1], -an[0], false, shade, 1, sc[0]); Put(o, BATON, 2182, 360, q[2][0], q[2][1], Math.PI / 2 - an[2], false, shade, sc[2]); Put(o, FORE, 1050, 348, q[1][0], q[1][1], -an[1], false, shade, 1, sc[1]);
    }

    public static int FieldCount(string n) { return n == "run" ? 12 : n == "attack" ? 14 : n == "lowhp" ? 10 : 16; }
    static readonly double[] FALL = { 24, 56, 82, 93, 90 }; static readonly int[] HOP = { 0, 0, 0, 2, 0 };
    public static int[,] Field(string n, int i, int d)
    {
        if (d == 2) return Battle(n, i); int[,] o; if (d == 6) { o = BattleWest(n, i); return n == "death" && i >= 14 ? Ground(o, 0) : o; }
        if (n == "death" && i >= 9)
        {   // over backwards: every piece is turned, so the pixels stay clean
            int k = Math.Min(4, i - 9); var p = Project("death", 8, d); double left = k == 0 ? .6 : k == 1 ? .25 : 0; p.by = Math.Round(p.by * left); p.hy = Math.Round(p.hy * left); p.ay = p.sy = p.by; p.hip = 0; p.lean = 0; p.tilt = 0; p.zR = p.zL = p.yR = p.yL = p.rR = p.rL = 0; p.shz = 0; p.shy = 0; p.arm = k < 2 ? new double[] { 12, 26, 30, 16 } : new double[] { 2, 6, 4, 5 };
            ROLL = FALL[k] * Math.PI / 180 * (d == 1 || d == 3 ? -1 : 1); try { o = Draw(p, d); } finally { ROLL = 0; }
            return Ground(o, HOP[k]);
        }
        o = Draw(Project(n, i, d), d); if (n == "attack") Swing(o, i, d); return o;
    }
    // moves the drawing up or down until its lowest pixel is hop rows above the ground row
    static int[,] Ground(int[,] o, int hop) { int low = 0; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (o[x, y] != 0) low = Math.Max(low, y); int go = 127 - hop - low; var r = new int[W, H]; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (y - go >= 0 && y - go < H) r[x, y] = o[x, y - go]; return r; }
    static void Swing(int[,] o, int i, int d)
    {
        int at = i - 8; if (at < -1 || at > 1) return; bool under = at < 0 || Cos8(d) < 0; double from = at < 0 ? 6.35 : at == 0 ? 7.2 : 8.3, to = at > 0 ? 8.75 : i;
        Action<double, double, int> dot = (x, y, c) => { int X = (int)Math.Floor(x), Y = (int)Math.Floor(y); if (X > 0 && Y > 0 && X < W - 1 && Y < 128 && (!under || o[X, Y] == 0)) o[X, Y] = c; };
        for (double f = from; f <= to; f += .004) { double q = (f - from) / (to - from), wd = (at > 0 ? 2 : 6) * q; var p = Project("attack", f, d); for (double a = 0; a <= wd; a += .5) { var t = Arm(p, d, 17 - a)[3]; dot(t[0], t[1], q > .72 && a < wd * .6 ? FX0 : q > .35 ? FX1 : FX2); } }
        if (at < 0) return; var e = Arm(Project("attack", at == 0 ? 8 : 8.2, d), d, 18)[3]; int len = at == 0 ? 9 : 12; for (int k = 0; k < 8; k++) { double a = k * Math.PI / 4 + .2; for (double r = at == 0 ? 0 : 7; r < (k % 2 == 0 ? len : len * .66); r += .5) dot(e[0] + Math.Cos(a) * r, e[1] + Math.Sin(a) * r, at == 0 && r < 4 ? FX0 : at == 0 ? FX1 : FX2); }
    }
    public static string FieldCheck(string design, string n)
    {
        Init(design); var log = new System.Collections.Concurrent.ConcurrentBag<string>(); int c = FieldCount(n);
        Parallel.For(0, c * 8, new ParallelOptions { MaxDegreeOfParallelism = 4 }, k => { int d = k / c, i = k % c; var f = Field(n, i, d); int x0 = 999, x1 = 0, y0 = 999, y1 = 0; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (f[x, y] != 0) { x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); y1 = Math.Max(y1, y); } bool hop = n == "death" && i >= 11 && i <= 13 && y1 >= 125; if (x0 < 3 || x1 > W - 4 || y0 < 3 || (y1 != 127 && !hop)) log.Add(n + i + " dir" + d + " x" + x0 + "-" + x1 + " y" + y0 + "-" + y1); });
        return log.Count == 0 ? "field " + n + " ok (" + c * 8 + " frames)" : string.Join("\n", log.OrderBy(q => q));
    }
}
