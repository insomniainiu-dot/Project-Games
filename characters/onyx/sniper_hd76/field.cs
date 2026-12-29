using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

// Onyx board poses in 8 directions: run, attack, lowhp, death. Same pieces, same hold and same legs as the approved idle and walk.
public static partial class Onyx
{
    // rifle at the shoulder, one row per direction; columns as in RIFLE
    static readonly double[][] AIM = {
        new double[]{ 93, 86, 80, .5, 17 }, new double[]{ 98, 87, 10, .9, 14 }, new double[]{ 103, 87, 0, .92, 12 }, new double[]{ 103, 90, -20, .78, 14 },
        new double[]{ 96, 85, 260, .92, 13 }, new double[]{ 95, 90, 200, .78, 14 }, new double[]{ 93, 87, 180, .92, 13 }, new double[]{ 98, 88, 170, .88, 13 } };
    static double Curve(double f, params double[] tv) { int n = tv.Length / 2; if (f <= tv[0]) return tv[1]; for (int i = 1; i < n; i++) if (f <= tv[i * 2]) return Mix(tv[i * 2 - 1], tv[i * 2 + 1], Smooth((f - tv[i * 2 - 2]) / (tv[i * 2] - tv[i * 2 - 2]))); return tv[tv.Length - 1]; }
    static double[] Blend(double[] a, double[] b, double q) { return a.Select((x, i) => Mix(x, b[i], q)).ToArray(); }
    static double Side(double[] q) { return Math.Cos(Rad(q[2])) < 0 ? -1 : 1; } // rifle points left or right on the picture
    static void Bend(Pose p, double deg, int d) { double t = d * Math.PI / 4; p.shear = Math.Tan(Rad(deg)) * Math.Round(Math.Sin(t), 6); double low = Math.Round(Math.Abs(Math.Cos(t)) * deg / 7); p.hy += low; }

    public static int[,] Field(string n, int i, int d)
    {
        double P2 = 2 * Math.PI; var p = new Pose { track = TRACK }; var q = (double[])RIFLE[d].Clone(); double sn = Math.Sin(d * Math.PI / 4), sd = Side(RIFLE[d]), ft = d == 3 || d == 7 ? -1 : 1; // ft: which foot is back, so the boots never cover each other
        if (n == "run")
        {
            double u = (i + 10) % 12 / 12.0; Step(u, 11, 7, .42, out p.zR, out p.yR, out p.rR); Step(u + .5, 11, 7, .42, out p.zL, out p.yL, out p.rL); p.rR *= 1.6; p.rL *= 1.6;
            Func<double, double> bob = w => Math.Round(1.8 + 1.5 * Math.Cos(2 * P2 * (w - .13))); p.by = bob(u); p.hy = bob(u - .05); p.sy = p.by; p.ay = bob(u - .08); p.ax = Math.Round(1.2 * Math.Sin(P2 * (u - .05))); Bend(p, 11, d); return Draw(p, d);
        }
        if (n == "lowhp")
        {   // bent knees, back rising and falling, rifle hanging lower, head and hands late
            Func<double, double> b = w => .5 - .5 * Math.Cos(P2 * (i - w) / 10); p.zR = -4 * ft; p.zL = 4 * ft; p.by = 5; double up = Math.Round(b(0)); p.sy = 5 - up; p.cy = -up; p.hy = 6 - Math.Round(b(1)); p.ay = 6 - Math.Round(b(1.6)); Bend(p, 13, d);
            q[2] += 26 * sd; p.hold = q; p.shut = i == 7 || i == 8; return Draw(p, d);
        }
        if (n == "attack")
        {
            double aim = Curve(i, 0, 0, 3.6, 1, 11, 1, 13, 0), st = Curve(i, 0, 0, 3, 1, 11.4, 1, 13, 0), kick = Curve(i, 7.01, 0, 8, .45, 9, 1, 10, .7, 12, 0); q = Blend(RIFLE[d], AIM[d], aim); if (d == 7) q[3] -= 1.6 * aim * (1 - aim); /* foreshortened while it swings across */ double si = Side(q), a = Rad(q[2]);
            if (d != 0) q[2] -= 10 * si * kick; else q[2] -= 4 * kick; q[0] -= Math.Cos(a) * 2.6 * kick; q[1] -= Math.Sin(a) * 1.6 * kick; q[0] = Math.Round(q[0] * 2) / 2; q[1] = Math.Round(q[1] * 2) / 2; q[2] = Near(q[2], 2); p.hold = q;
            p.zR = -6 * st * ft; p.zL = 6 * st * ft; p.by = Math.Round(3 * st); p.sy = p.ay = p.by; p.hy = p.by + Math.Round(aim) - Math.Round(kick); p.front = d == 2 && aim > .5; Bend(p, 5 * aim - 11 * kick, d); var o = Draw(p, d); Shot(o, d, i, p, q); return o;
        }
        if (d == 2) return Battle("death", i);
        bool left = d > 3; if (i > 7) { var s = Battle("death", i); return left ? Mirror(s) : s; }
        // staggers and sinks in her own direction; front and back turn to the diagonal before the fall
        int e = i > 5 ? d == 0 ? 1 : d == 4 ? 5 : d == 7 ? 6 : d : d; q = (double[])RIFLE[e].Clone(); p.zR = ft * Curve(i, 0, -4, 1.4, -8, 3.4, -6, 8, -5); p.zL = ft * Curve(i, 0, 4, 1.4, 6, 3.4, 5, 8, 4); p.yL = Curve(i, 0, 0, 1.4, 1.4, 3, 0); p.by = Math.Round(Curve(i, 0, 2, 1.4, 3, 3.4, 6, 6, 11, 8, 12));
        p.sy = p.by; p.ay = p.by + Curve(i, 2, 0, 6, 2, 8, 3); p.ay = Math.Round(p.ay); p.hy = p.by + Math.Round(Curve(i, 0, 0, 3.4, 1, 6, 2)); Bend(p, Curve(i, 0, -5, 1.4, -13, 3.4, 5, 6, 12, 8, 12), e); if (p.hy < p.by) p.hy = p.by; p.shut = i < 3 || i > 4;
        q[2] += Side(q) * Curve(i, 0, -10, 1.4, -18, 4, 18, 6, 24); p.hold = q; double drop = i < 6 ? 0 : i == 6 ? .55 : 1;
        if (drop > 0) { p.empty = true; double gx = left ? 191 - 126 : 126, ga = left ? 180 : 0; double a0 = q[2]; p.floor = new[] { Mix(q[0], gx, drop), Mix(q[1] + p.ay, 125, drop), Mix(a0, ga, drop) }; }
        return Draw(p, e);
    }
    static int[,] Mirror(int[,] s) { var r = new int[W, H]; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) r[W - 1 - x, y] = s[x, y]; return r; }

    // muzzle flash and beam; facing away they stay behind her
    static double[] TipOf(double[] q, Pose p) { double a = Rad(q[2]), L = 42.3 * q[3], s = Side(q); return new[] { q[0] + p.ax + Slide(p) + Math.Cos(a) * L + 2.6 * Math.Sin(a) * s, q[1] - 1 + p.ay + Math.Sin(a) * L - 2.6 * Math.Cos(a) * s }; }
    static void Shot(int[,] o, int d, int i, Pose p, double[] q)
    {
        if (i < 8 || i > 11) return; var t = TipOf(q, p); double a = Rad(AIM[d][2]); var f = new int[W, H]; bool on = d == 0;
        if (i == 8) { if (!on) Beam(f, t, a, 2, d == 4 ? 18 : 30, 1, 0); Star(f, t[0], t[1], 8, on ? 12 : 9, F0, F1, 0, .2); Ball(f, t[0], t[1], on ? 5 : 4); }
        if (i == 9) Star(f, t[0], t[1] + 1, 8, 9, F2, F2, 6, .2);
        if (i > 9) for (int k = 0; k < 4; k++) Dot(f, t[0] + (k * 5 % 7) - 3, t[1] - (i - 9) * 4 - k * 2, C(k % 2 == 0 ? 0xb9b6bd : 0x777679));
        bool away = d > 2 && d < 6; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (f[x, y] != 0 && (!away || o[x, y] == 0)) o[x, y] = f[x, y];
    }

    public static readonly string[] FN = { "run", "attack", "lowhp", "death" }; public static readonly int[] FC = { 12, 14, 10, 16 }; public static readonly double[] FF = { 18, 17, 7, 13 };
    public static string FieldCheck()
    {
        var log = new System.Collections.Concurrent.ConcurrentBag<string>(); Parallel.For(0, 32, k =>
        {
            int d = k / 4; string n = FN[k % 4]; double wide = 0; for (int i = 0; i < FC[k % 4]; i++)
            {
                var f = Field(n, i, d); int x0 = 999, x1 = 0, y0 = 999, y1 = 0; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (f[x, y] != 0) { x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); y1 = Math.Max(y1, y); }
                if (x0 < 3 || x1 > W - 4 || y0 < 3 || y1 != 127) log.Add("BAD " + n + i + " dir" + d + " x" + x0 + "-" + x1 + " y" + y0 + "-" + y1);
                if (n == "run") { int lo = 999, hi = 0; for (int x = 0; x < W; x++) for (int y = 119; y < 128; y++) if (f[x, y] != 0) { lo = Math.Min(lo, x); hi = Math.Max(hi, x); } wide = Math.Max(wide, hi - lo + 1); }
            }
            if (n == "run") log.Add("run dir" + d + " feet at most " + wide + " px apart");
        });
        return string.Join("\n", log.OrderBy(q => q));
    }
}
