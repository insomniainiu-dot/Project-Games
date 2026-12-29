using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Threading.Tasks;

// Onyx battle poses: side view facing right, both hands on the rifle.
// The rifle is placed first (grip point and angle); the arms then reach for it, so the hands never leave it by accident.
public static partial class Onyx
{
    // ---- keys. Offsets in game px; angles in degrees (0 = right, 90 = down, negative = up).
    // hip x,y | lean | head tilt,dy | gun x,y from the near shoulder, angle | fore = grip to front hand
    // L x,y from the far shoulder, 1 = on the rifle | R x,y from the near shoulder, 1 = on the grip | abs = rifle lying at a fixed place x,y, weight
    // fR (near) / fL (far) foot x,lift,roll | front: 1 = rifle in front of the face | eyes: 1 = shut
    class Key { public double t; public bool snap; public double[] v; }
    static readonly Dictionary<string, int[]> IX = new Dictionary<string, int[]> { { "hip", new[] { 0, 1 } }, { "lean", new[] { 2 } }, { "head", new[] { 3, 4 } }, { "gun", new[] { 5, 6, 7 } }, { "fore", new[] { 8 } }, { "L", new[] { 9, 10, 11 } }, { "R", new[] { 12, 13, 14 } }, { "abs", new[] { 15, 16, 17 } }, { "fR", new[] { 18, 19, 20 } }, { "fL", new[] { 21, 22, 23 } }, { "front", new[] { 24 } }, { "eyes", new[] { 25 } } };
    const int NV = 26; const string ST = "hip=0,2.5 lean=4 head=0,0 gun=4.5,10,16 fore=12 L=12,8,1 R=4,12,1 abs=106,121,0 fR=-6,0,0 fL=6,0,0 front=0 eyes=0";
    static readonly Dictionary<string, Key[]> KEYS = new Dictionary<string, Key[]> {
        { "stance", Keys("0 ST; 1 ST") },
        // rifle to the shoulder by frame 4 (the game holds 4 and 5), fires on 8, muzzle climbs, settles
        { "attack", Keys("0 ST; 2 hip=0,3 lean=5 gun=8,4.5,-4 fore=12; 4 hip=.6,4 lean=6 head=0,1 gun=9,1.5,0 fore=11 fR=-8,0,0 fL=7,0,0 front=1; 7 hip=.8,4.2; 8! hip=-1.4,4 lean=0 head=0,1 gun=6,1.5,0; 9 hip=-2.4,4.2 lean=-4 head=-4,0 gun=5.5,.5,-13; 10.6 hip=-1.2,4 lean=2 head=0,1 gun=7.5,1.5,-5; 11.6 hip=-.4,3.2 lean=4 head=0,0 gun=7,5,-4 fore=12 front=0; 13 ST") },
        // Overload Shot: drops to one knee, charges the rails, fires on 8, thrown back
        { "skill", Keys("0 ST; 1.6 hip=-.6,5 lean=7 gun=7,6,-2 fR=-9,0,.3; 3.4 hip=-1.6,12 lean=7 head=0,1 gun=9,1.5,0 fore=11 fR=-13,0,.75 fL=8,0,0 front=1; 7 hip=-2,12 lean=8 gun=8.6,1.5,0; 8! hip=-3.5,12 lean=-2 head=0,0 gun=5.5,1,-2; 9 hip=-4.5,12 lean=-9 head=-8,0 gun=5,1,-16; 10.6 hip=-3,11 lean=0 head=0,0 gun=7,2,-8; 11.8 hip=-1.6,5 lean=4 gun=7,6,-4 fR=-9,0,.3 front=0; 13 ST") },
        // rifle down in one hand, power gathers in the other palm, pushed out on 8
        { "cast", Keys("0 ST; 2 hip=-.8,3 lean=2 gun=3,12,30 L=9,5,0; 5 hip=-2,3.6 lean=-3 head=-4,0 gun=0,12.5,44 L=8,1,0; 7 hip=-2.4,4 lean=-4 L=7,.5,0; 8! hip=2.6,3.4 lean=9 head=0,0 gun=-3,12.5,50 L=17,-1,0 fL=10,0,0; 10 hip=2.8,3.6 lean=9 L=17,-.5,0; 11.4 hip=1.4,3 lean=6 gun=2,12,24 L=14,6,.5 fL=8,1.4,0; 13 ST") },
        // sinks behind the rifle, held upright across the body; the game holds 4 and the last frame
        { "guard", Keys("0 ST; 1.6 hip=-1,5 lean=6 gun=10,9,-48 fore=11; 3 hip=-1.8,6.6 lean=8 head=4,1 gun=12,8.5,-66 fore=11 fR=-9,0,0 fL=7,0,0; 4.4 hip=-2.2,7 lean=9; 7 hip=-1.8,6.4 lean=8") },
        { "dodge", Keys("0 ST; 1 hip=-1,7 lean=12 head=4,1 gun=4,9,8; 2.4 hip=-3.4,-1.6 lean=-6 head=0,0 gun=4,8,-20 fR=-10,5,.3 fL=3,6,-.1; 3.6 hip=-4,-2.2 lean=-5 fR=-10,5.6,.2 fL=1,6.4,-.1; 4.6 hip=-3,6.4 lean=10 head=4,1 gun=4.5,9,0 fR=-9,0,0 fL=4,0,0; 5.6 hip=-2,5 lean=8; 7 ST") },
        { "hit", Keys("0 hip=-2.4,2.6 lean=-8 head=-6,0 gun=5,9,-14 fore=12 L=12,8,1 R=4,12,1 abs=106,121,0 fR=-6,0,0 fL=6,0,0 front=0 eyes=1; 1 hip=-5,3.6 lean=-18 head=-14,0 gun=6,8,-28 fR=-9,0,0 fL=7,1.6,-.24; 2.4 hip=-4.6,4 lean=-12 head=-6,0 gun=5,9,-18 fL=6,.6,-.1 eyes=1; 3 eyes=0; 3.8 hip=-2.4,4 lean=0 head=4,1 gun=5,10,2 fR=-8,0,0 fL=6,0,0; 5 ST") },
        // front hand leaves the rifle, takes a cell from the belt, lifts it (the game holds 6)
        { "item", Keys("0 ST; 2 hip=0,3 lean=6 head=5,0 gun=2,12.5,38 L=4,14,0; 4 hip=0,2.4 lean=2 head=0,0 gun=1,12.5,46 L=13,4,0; 6 hip=-.4,2 lean=0 head=-4,0 L=15,-3,0; 8.6 hip=-.4,1.8 L=15,-3.6,0; 10 hip=0,2.6 lean=4 head=0,0 gun=3,12,26 L=11,8,0; 11 ST") },
        // bent over, muzzle on the ground, free hand on the ribs
        { "lowhp", Keys("0 hip=-1.6,6.4 lean=20 head=10,2 gun=8,9.6,58 fore=13 L=1.5,10,0 R=4,12,1 abs=106,121,0 fR=-8,0,0 fL=5,0,0 front=0 eyes=0; 1 hip=-1.6,6.4") },
        // staggers, knees give way, rifle slips out of the hands, falls on her back
        { "death", Keys("0 hip=-2.4,2.6 lean=-8 head=-6,0 gun=5,9,-14 fore=12 L=12,8,1 R=4,12,1 abs=126,120,0 fR=-6,0,0 fL=6,0,0 front=0 eyes=1; 1.4 hip=-5,3.6 lean=-17 head=-14,0 gun=6,8,-26 fR=-9,0,0 fL=6,1.4,-.2; 3.4 hip=-2.4,6 lean=8 head=8,1 gun=6,11,20 L=8,13,0 eyes=0; 5.6 hip=-3,11 lean=15 head=14,2 gun=7,12,16 L=5,14,0 R=4,13,.6 abs=122,119,.45 eyes=1; 7.4 hip=-3.4,11.6 lean=14 head=16,2 gun=7,12,2 R=3,14,0 abs=126,125,1; 9 hip=-6,13 lean=-26 head=-10,0 gun=7,12,0 L=8,10,0 R=2,14,0 fR=2,0,-.2 fL=9,0,-.2; 10.6 hip=-3,15.6 lean=-68 head=-40,0 L=9,6,0 R=2,12,0 fR=15,1,-1.0 fL=15,2,-1.0; 11.6 hip=-2,16.6 lean=-84 head=-66,0 L=11,4,0 R=5,8.6,0 fR=18,2,-1.45 fL=17,2.6,-1.35; 12.4 hip=-2,15.6 lean=-80 head=-60,0 fR=18,3.4,-1.4 fL=17,4.2,-1.3; 13.4 hip=-2,16.6 lean=-84 head=-66,0 fR=18,2,-1.45 fL=17,2.6,-1.35; 15 hip=-2,16.6") } };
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
    { f = Math.Max(0, Math.Min(k[k.Length - 1].t, f)); int i = 0; while (i < k.Length - 2 && f >= k[i + 1].t) i++; double q = (f - k[i].t) / (k[i + 1].t - k[i].t); if (!k[i + 1].snap) q = Smooth(q); return k[i].v.Select((a, j) => a + (k[i + 1].v[j] - a) * q).ToArray(); }
    static double[] BPose(string n, double f)
    {
        double P2 = 2 * Math.PI;
        if (n == "stance")
        {   // ready: knees give a little, chest and rifle follow a beat later; one blink
            Func<double, double> b = q => .5 - .5 * Math.Cos(P2 * (f - q) / 8); var s = At(KEYS[n], 0); s[1] += .5 - 1.0 * b(0); s[6] -= 1.0 * b(1.6); s[4] -= .8 * b(1); s[25] = f == 5 ? 1 : 0; return s;
        }
        if (n == "run")
        {   // low sprint, rifle carried across the body
            double u = (f + 10) % 12 / 12; var s = At(KEYS["stance"], 0); double z, y, r; Step(u, 11, 7, .42, out z, out y, out r); s[18] = z; s[19] = y; s[20] = r * 1.7; Step(u + .5, 11, 7, .42, out z, out y, out r); s[21] = z; s[22] = y; s[23] = r * 1.7;
            s[0] = 0; s[1] = 1.8 + 1.7 * Math.Cos(2 * P2 * (u - .13)); s[2] = 14; s[3] = 0; s[4] = 1; s[5] = 5 + 1.4 * Math.Cos(P2 * (u - .1)); s[6] = 9.5 + .8 * Math.Cos(2 * P2 * (u - .22)); s[7] = 24 + 4 * Math.Cos(2 * P2 * (u - .2)); s[8] = 12; return s;
        }
        if (n == "lowhp")
        { Func<double, double> b = q => .5 - .5 * Math.Cos(P2 * (f - q) / 10); var s = At(KEYS[n], 0); s[1] -= 1.2 * b(0); s[2] -= 4 * b(.4); s[4] -= 1 * b(1.2); s[6] += 1.0 * b(0); s[25] = f == 7 || f == 8 ? 1 : 0; return s; }
        return At(KEYS[n], f);
    }

    const double GUN = .92; // rifle length, 1 = 58 px
    static double Rad(double a) { return a * Math.PI / 180; }
    static double Near(double a, double step) { return Math.Round(a / step) * step; }
    class Body { public double hx, hy, lean; public double[] P(double x, double y) { double ux = (x - 912) / K, uy = (y - 420) / K, c = Math.Cos(lean), s = Math.Sin(lean); return new[] { hx + ux * c - uy * s, hy + ux * s + uy * c }; } }
    class Hands { public Body b; public double[] sN, sF, grip, fore, hN, hF, tip; public double a; }
    static double Mix(double a, double b, double q) { return a + (b - a) * q; }
    static Hands Solve(double[] v)
    {
        var g = new Body { hx = 96.375 + Math.Round(v[0]), hy = 100 + Math.Round(v[1]), lean = Rad(Near(v[2], 2)) }; var r = new Hands { b = g, sN = g.P(897, 284), sF = g.P(925, 292), a = Rad(Near(v[7], 2)) };
        r.grip = new[] { Math.Round(Mix(r.sN[0] + v[5], v[15], v[17])), Math.Round(Mix(r.sN[1] + v[6], v[16], v[17])) }; double c = Math.Cos(r.a), s = Math.Sin(r.a), L = 42.3 * GUN;
        r.fore = new[] { r.grip[0] + c * v[8], r.grip[1] + s * v[8] }; r.tip = new[] { r.grip[0] + c * L + 2.6 * s, r.grip[1] - 1 + s * L - 2.6 * c };
        r.hN = new[] { Mix(r.sN[0] + v[12], r.grip[0], v[14]), Mix(r.sN[1] + v[13], r.grip[1], v[14]) }; r.hF = new[] { Mix(r.sF[0] + v[9], r.fore[0], v[11]), Mix(r.sF[1] + v[10], r.fore[1] + 1, v[11]) }; return r;
    }

    public static int[,] Battle(string n, int i)
    {
        if (n == "win") return Win(i);
        var o = new int[W, H]; var v = BPose(n, i); var q = Solve(v); var g = q.b; var vw = V["E"]; bool front = v[24] > .5, lying = n == "death" && i >= 10;
        Action<bool> leg = near =>
        {
            int b = near ? 18 : 21, shade = near ? 0 : 2; double off = near ? 0 : 2, ax = 93.875 + v[b] + off, ay = 121.5 - v[b + 1], hx = g.hx + off, hy = g.hy; var kn = Elbow(hx, hy, ax, ay, 11.2, 10.8, -1);
            if (Math.Sqrt((ax - hx) * (ax - hx) + (ay - hy) * (ay - hy)) > 20.6) kn = new[] { Mix(hx, ax, .51) + .8, Mix(hy, ay, .51) };
            Lay(o, Bone(vw.tA, hx, hy, kn[0], kn[1], false, shade)); Lay(o, Bone(vw.sA, kn[0], kn[1], ax, ay, false, shade)); Lay(o, Put(vw.bA, vw.bA.a[0], vw.bA.a[1], ax, ay, 0, v[b + 2], K, K, false, shade));
        };
        var eF = Elbow(q.sF[0], q.sF[1], q.hF[0], q.hF[1], 8.3, 9.2, 1); var eN = Elbow(q.sN[0], q.sN[1], q.hN[0], q.hN[1], 8.2, 8.6, 1);
        Action farU = () => Lay(o, Bone(P["Ue"], q.sF[0], q.sF[1], eF[0], eF[1], false, 2)), farF = () => Lay(o, Bone(P["Fe"], eF[0], eF[1], q.hF[0], q.hF[1], false, 1)), nearU = () => Lay(o, Bone(P["Ue"], q.sN[0], q.sN[1], eN[0], eN[1], false, 0)), nearF = () => Lay(o, Bone(P["Fe"], eN[0], eN[1], q.hN[0], q.hN[1], false, -1));
        Action gun = () => Lay(o, Rifle(q.grip[0], q.grip[1], q.a));
        Action head = () =>
        {
            var nk = g.P(925, 252); int hx = (int)Math.Round(nk[0]), hy = (int)Math.Round(nk[1] + v[4]); double t = Near(v[3], 6); bool shut = v[25] > .5;
            if (t == 0) Lay(o, shut ? vw.shut : vw.head, hx - 98, hy - 79); else Lay(o, Turn(shut ? vw.shut : vw.head, 98, 79, hx, hy, Rad(t)));
        };
        bool down = v[17] > .5; if (down) gun(); // on the floor behind her
        farU(); leg(false); leg(true); Lay(o, Put(vw.bp, 912, 420, g.hx, g.hy, 0, g.lean, K, K, false, 0), 0, 0, false, lying ? 999 : (int)g.hy - 1);
        if (lying) { nearU(); nearF(); farF(); head(); }
        else if (front) { head(); farF(); gun(); nearU(); nearF(); }
        else { farF(); if (!down) gun(); if (n == "item" && i >= 3 && i <= 9) Cell(o, q.hF[0] + 2, q.hF[1] - 5); nearU(); nearF(); head(); }
        for (int x = 0; x < W; x++) { bool cut = false; for (int y = 128; y < H; y++) if (o[x, y] != 0) { o[x, y] = 0; cut = true; } if (cut) o[x, 127] = LINE; }
        Fx(o, n, i, v, q); return o;
    }
    static int[,] Rifle(double x, double y, double a, bool right = false) { return Put(P["gun"], 1846, 478, x, y - 1, -Math.PI / 2, a, 606 / (58 * GUN), 10.2, right || Math.Cos(a) >= 0, 0); }
    // turns a finished drawing by nearest pixel, so eyes and lens lights keep their colours
    static int[,] Turn(int[,] s, double px, double py, double gx, double gy, double a)
    {
        var r = new int[W, H]; double c = Math.Cos(a), n = Math.Sin(a); for (int x = 1; x < W - 1; x++) for (int y = 1; y < H - 1; y++) { double ux = x - gx, uy = y - gy; int X = (int)Math.Round(px + ux * c + uy * n), Y = (int)Math.Round(py - ux * n + uy * c); if (X >= 0 && Y >= 0 && X < W && Y < H) r[x, y] = s[X, Y]; }
        // no single pixels sticking out of the edge
        var e = (int[,])r.Clone(); for (int x = 1; x < W - 1; x++) for (int y = 1; y < H - 1; y++) if (r[x, y] != 0 && (r[x - 1, y] != 0 ? 1 : 0) + (r[x + 1, y] != 0 ? 1 : 0) + (r[x, y - 1] != 0 ? 1 : 0) + (r[x, y + 1] != 0 ? 1 : 0) < 2) e[x, y] = 0; return e;
    }

    // win: turns to the viewer, stands the rifle up at her side, free hand on the hip, a glint on the muzzle, a blink
    static int[,] Win(int i)
    {
        if (i < 2) return Battle("stance", 0); if (i == 2) return Get("idle", 0, 1);
        var o = new int[W, H]; var v = V["SE"]; double q = Smooth(Math.Min(1, (i - 2) / 3.0)); int up = i == 5 || i == 6 ? -1 : 0; double a = Rad(Near(Mix(13, -100, q) + (i == 6 ? -4 : 0), 2)), gx = Math.Round(Mix(94, 81, q)), gy = Math.Round(Mix(93.5, 92, q)) + up;
        if (i == 4) { gx = 80; gy = 92; a = Rad(-88); } Pose p = new Pose { cy = up, sy = up, hy = up, shut = i == 9 }; double hx = Mix(110, 107.5, q), hy = Mix(97, 97.5, q);
        Func<double, double, double, double, double, double, double, double[]> el = Elbow; var eF = el(104.5, 83.1 + up, hx, hy, 8, 9, -1); var eN = el(88.6, 83.1 + up, gx, gy, 8, 8.6, 1);
        Lay(o, Bone(P["U"], 104.5, 83.1 + up, eF[0], eF[1], true, 1)); Still(o, v); Lay(o, up < 0 ? Fill(v.body) : v.body, 0, 0, false, 99); Lay(o, Bone(P["F"], eF[0], eF[1], hx, hy, true, 0)); Lay(o, Bone(P["U"], 88.6, 83.1 + up, eN[0], eN[1], false, 0));
        Lay(o, p.shut ? v.shut : v.head, 0, up); Lay(o, Rifle(gx, gy, a, true)); Lay(o, Bone(P["F"], eN[0], eN[1], gx, gy, false, -1));
        if (i >= 6 && i <= 8) { double L = 42.3 * GUN; Star(o, gx + Math.Cos(a) * L + 2.6 * Math.Sin(a), gy - 1 + Math.Sin(a) * L - 2.6 * Math.Cos(a) + 2, 4, i == 7 ? 6 : 4, F0, F1); } return o;
    }
    // legs of a standing diagonal view
    static void Still(int[,] o, View v)
    { foreach (bool A in new[] { false, true }) { Part t = A ? v.tA : v.tB, s = A ? v.sA : v.sB, b = A ? v.bA : v.bB; Lay(o, Rest(v, t, 0)); Lay(o, Rest(v, s, 0)); Lay(o, Rest(v, b, 0)); } }

    // ---- effects, in the colours of the rifle
    static readonly int F0 = C(0xeafdff), F1 = C(0x6fe6f4), F2 = C(0x2b98ab);
    static void Dot(int[,] o, double x, double y, int c) { int X = (int)Math.Round(x), Y = (int)Math.Round(y); if (X > 2 && Y > 2 && X < W - 3 && Y < 127) o[X, Y] = c; }
    static void Star(int[,] o, double x, double y, int arms, double len, int core, int rim, double from = 0, double turn = 0) { for (int k = 0; k < arms; k++) { double a = turn + k * 2 * Math.PI / arms, l = k % 2 == 0 || arms < 6 ? len : len * .62; for (double r = from; r < l; r += .5) Dot(o, x + Math.Cos(a) * r, y + Math.Sin(a) * r, r < len * .45 ? core : rim); } }
    static void Ball(int[,] o, double x, double y, double r) { for (int a = -8; a <= 8; a++) for (int b = -8; b <= 8; b++) { double d = Math.Sqrt(a * a + b * b); if (d <= r) Dot(o, x + a, y + b, d < r * .6 ? F0 : F1); } }
    static void Beam(int[,] o, double[] p, double a, double from, double to, int half, int gap) { double c = Math.Cos(a), s = Math.Sin(a); for (double t = from; t < to; t += .4) { if (gap > 0 && (int)(t / 3) % gap == 0) continue; int h = t > to - 6 ? Math.Max(0, half - 1) : half; for (int k = -h; k <= h; k++) Dot(o, p[0] + c * t - s * k, p[1] + s * t + c * k, gap > 0 ? F2 : Math.Abs(k) == h && h > 0 ? F1 : F0); } }
    static void Cell(int[,] o, double x, double y) { int X = (int)Math.Round(x), Y = (int)Math.Round(y); for (int a = -2; a <= 2; a++) for (int b = -4; b <= 4; b++) { bool ex = Math.Abs(a) == 2, ey = Math.Abs(b) == 4; if (ex && ey) continue; Dot(o, X + a, Y + b, ex || ey ? LINE : Math.Abs(b) == 3 ? C(0x97959a) : a < 0 ? F0 : F1); } }
    static void Fx(int[,] o, string n, int i, double[] v, Hands q)
    {
        if (n == "attack" || n == "skill")
        {
            bool big = n == "skill"; var p = q.tip; double a = q.a;
            if (big && i >= 4 && i < 8) { Ball(o, p[0] + 2, p[1], 1 + (i - 4) * .9); for (int k = 0; k < 6; k++) { double an = k * Math.PI / 3 + i * .5, r = 15 - (i - 4) * 2.8; Dot(o, p[0] + 2 + Math.Cos(an) * r, p[1] + Math.Sin(an) * r, F1); Dot(o, p[0] + 2 + Math.Cos(an) * (r + 1), p[1] + Math.Sin(an) * (r + 1), F2); } }
            if (i == 8) { Beam(o, p, a, 2, big ? 44 : 32, big ? 2 : 1, 0); Star(o, p[0] + 2, p[1], 8, big ? 14 : 9, F0, F1, 0, .2); Ball(o, p[0] + 2, p[1], big ? 6 : 4); }
            if (i == 9) { Star(o, p[0] + 2, p[1] + 2, 8, big ? 13 : 9, F2, F2, big ? 8 : 6, .2); }
            if (i == 10 || i == 11) for (int k = 0; k < (big ? 7 : 4); k++) Dot(o, p[0] + (k * 5 % 7) - 3, p[1] - (i - 9) * 4 - k * 2, C(k % 2 == 0 ? 0xb9b6bd : 0x777679));
        }
        if (n == "cast" && i >= 3 && i <= 10)
        {
            double x = q.hF[0] + (i < 8 ? 2 : 5), y = q.hF[1] - (i < 8 ? 6 : 1); if (i < 8) { double r = 1 + (i - 3) * .7; Ball(o, x, y, r); for (int k = 0; k < 5; k++) { double an = k * 1.257 + i * .7; Dot(o, x + Math.Cos(an) * (r + 4), y + Math.Sin(an) * (r + 3), k % 2 == 0 ? F1 : F2); } }
            else { if (i == 8) Ball(o, x, y, 5); double r = 8 + (i - 8) * 6; for (int k = -13; k <= 13; k++) { if (i > 8 && k % 3 == 0) continue; double an = k * .1; Dot(o, x + Math.Cos(an) * r, y + Math.Sin(an) * r * 1.5, i == 10 ? F2 : i == 8 ? F0 : F1); Dot(o, x + 1 + Math.Cos(an) * r, y + Math.Sin(an) * r * 1.5, i == 8 ? F1 : F2); } }
        }
        if (n == "guard" && i >= 1)
        {   // hexagon field in front of the rifle; stays up while the game holds the pose
            double x = q.grip[0] + 17, y = q.grip[1] - 6, r = i == 1 ? 9 : i == 2 ? 15 : 19; for (int k = 0; k < 6; k++) { double a = k * Math.PI / 3 + Math.PI / 6, b = a + Math.PI / 3; for (double t = 0; t <= 1; t += .02) { double X = x + (Math.Cos(a) * (1 - t) + Math.Cos(b) * t) * r * .42, Y = y + (Math.Sin(a) * (1 - t) + Math.Sin(b) * t) * r; Dot(o, X, Y, i == 1 ? F2 : i == 3 ? F0 : F1); } }
            if (i > 1) for (int Y = -9; Y <= 9; Y += 3) for (int X = -3; X <= 3; X += 3) Dot(o, x + X + (Y / 3 % 2 == 0 ? 0 : 1), y + Y, F2);
        }
        if (n == "item" && (i == 6 || i == 7 || i == 8)) Star(o, q.hF[0] + 2, q.hF[1] - 6, 4, i == 7 ? 9 : 7, F0, F1, 5, Math.PI / 4);
        if (n == "hit" && i <= 1) Star(o, 108, 90, 6, 5 + i * 5, C(0xfff4dc), F1, i * 4, .3);
    }

    public static readonly string[] BN = { "stance", "run", "attack", "skill", "cast", "guard", "dodge", "hit", "item", "win", "lowhp", "death" };
    public static readonly int[] BC = { 8, 12, 14, 14, 14, 8, 8, 6, 12, 12, 10, 16 };
    public static readonly double[] FPS = { 7, 20, 17, 15, 15, 12, 15, 11, 13, 11, 8, 13 };
    // soles on the ground row, nothing at the frame edge, hands on the rifle, where the muzzle is when the shot leaves
    public static string BattleCheck()
    {
        var log = new List<string>(); for (int a = 0; a < BN.Length; a++) for (int i = 0; i < BC[a]; i++)
        {
            string n = BN[a]; var f = Battle(n, i); int x0 = 999, x1 = 0, y0 = 999, y1 = 0; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (f[x, y] != 0) { x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); y1 = Math.Max(y1, y); }
            if (x0 < 3 || x1 > W - 3 || y0 < 3 || (y1 != 127 && !(n == "dodge" && i >= 2 && i <= 4))) log.Add("BAD " + n + i + " x" + x0 + "-" + x1 + " y" + y0 + "-" + y1);
            if (n == "win") continue; var v = BPose(n, i); var q = Solve(v); double rf = Math.Sqrt(Math.Pow(q.hF[0] - q.sF[0], 2) + Math.Pow(q.hF[1] - q.sF[1], 2)), rn = Math.Sqrt(Math.Pow(q.hN[0] - q.sN[0], 2) + Math.Pow(q.hN[1] - q.sN[1], 2)); if (rf > 20 || rn > 19) log.Add("REACH " + n + i + " far " + rf.ToString("0.0") + " near " + rn.ToString("0.0"));
            if ((n == "attack" || n == "skill") && i == 8) log.Add("muzzle " + n + ": " + (q.tip[0] - 96).ToString("0") + " px ahead, " + (128 - q.tip[1]).ToString("0") + " px up");
        }
        return string.Join("\n", log);
    }
}
