using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Globalization;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading.Tasks;

// Cut-out animator: takes the parts of a turnaround picture and poses them at game size (76 px tall, 192x160 frames).
// Everything about one character lives in <name>.txt; this file holds only the drawing, the poses and the file writers.
public static class Cutout
{
    const int W = 192, H = 160; const double K = 8.15, FOOT = 638, GY = 127, CX = 96; // picture px per game px, picture sole row, game sole edge
    static int C(int rgb) { return unchecked((int)0xff000000) | rgb; }
    static int LINE = C(0x171516), CYAN = C(0x63d2d8), CYAN2 = C(0x37848c), HOT = C(0xb9f4f1), GL = C(0xe6fbfa), SKIN = C(0xecc0a3), SKIN2 = C(0xc98f76), MOUTH = C(0x94685a);
    static int[] TONE; static double[] CUT; static double[] GLOWHUE; static string FX = "gun"; static int TRACK = 0; // walk only: each foot lands this many game pixels closer to the midline
    class Ramp { public double h0, h1, chroma; public int[] tone; public double[] cut; }
    static List<Ramp> RAMPS = new List<Ramp>();
    class Part { public bool[,] m; public int x0, y0, w, h; }
    class View { public double cx, rx, lx, sy = 312; public Part head, body, gun, arm, sR, sL, tR, tL; public double fR, fL, neck, split, x0, x1, hx, hy; public List<double[]> dots = new List<double[]>(), face = new List<double[]>(); public double[] strip; public Dictionary<string, double[]> poly = new Dictionary<string, double[]>(); public List<object[]> fill = new List<object[]>(); }
    static int SW, SH; static int[,] src; static bool[,] ink; static View[] V;

    static void Load(string f)
    {
        using (var b = new Bitmap(f))
        {
            SW = b.Width; SH = b.Height; src = new int[SW, SH]; ink = new bool[SW, SH]; for (int x = 0; x < SW; x++) for (int y = 0; y < SH; y++) { src[x, y] = b.GetPixel(x, y).ToArgb(); ink[x, y] = true; }
        }
        var q = new Stack<Point>(); for (int x = 0; x < SW; x++) { q.Push(new Point(x, 0)); q.Push(new Point(x, SH - 1)); }
        // enclosed gaps between arm and coat
        for (int x = 0; x < SW; x += 3) for (int y = 330; y < 530; y += 3) { var c = Color.FromArgb(src[x, y]); if (Math.Min(c.R, Math.Min(c.G, c.B)) > 226) q.Push(new Point(x, y)); }
        while (q.Count > 0)
        {
            var p = q.Pop(); if (p.X < 0 || p.Y < 0 || p.X >= SW || p.Y >= SH || !ink[p.X, p.Y]) continue; var c = Color.FromArgb(src[p.X, p.Y]); int lo = Math.Min(c.R, Math.Min(c.G, c.B)), hi = Math.Max(c.R, Math.Max(c.G, c.B));
            if (lo < 205 || hi - lo > 14) continue; ink[p.X, p.Y] = false; q.Push(new Point(p.X + 1, p.Y)); q.Push(new Point(p.X - 1, p.Y)); q.Push(new Point(p.X, p.Y + 1)); q.Push(new Point(p.X, p.Y - 1));
        }
        for (int n = 0; n < 7; n++) // peel the thick black contour; a one-pixel contour is redrawn at game size
        {
            var kill = new List<Point>(); for (int x = 1; x < SW - 1; x++) for (int y = 1; y < SH - 1; y++) if (ink[x, y] && (n < 2 || Lum(src[x, y]) < 24) && (!ink[x - 1, y] || !ink[x + 1, y] || !ink[x, y - 1] || !ink[x, y + 1])) kill.Add(new Point(x, y));
            foreach (var p in kill) ink[p.X, p.Y] = false;
        }
    }
    static double Lum(int c) { var k = Color.FromArgb(c); return .3 * k.R + .59 * k.G + .11 * k.B; }
    static bool In(double[] p, double x, double y)
    { bool r = false; for (int i = 0, j = p.Length / 2 - 1; i < p.Length / 2; j = i++) { double xi = p[i * 2], yi = p[i * 2 + 1], xj = p[j * 2], yj = p[j * 2 + 1]; if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) r = !r; } return r; }
    static Part Cut(int a, int b, Func<int, int, bool> f)
    { var p = new Part { x0 = a, y0 = 0, w = b - a, h = SH, m = new bool[b - a, SH] }; for (int x = a; x < b; x++) for (int y = 0; y < SH; y++) p.m[x - a, y] = ink[x, y] && f(x, y); return p; }
    static double[] Nums(string s) { return s.Split(new[] { ',', ' ' }, StringSplitOptions.RemoveEmptyEntries).Select(q => double.Parse(q, CultureInfo.InvariantCulture)).ToArray(); }
    static int Hex(string s) { return C(int.Parse(s.TrimStart('#'), NumberStyles.HexNumber)); }
    static readonly string[] VN = { "S", "SE", "E", "NE", "N" };
    static double[] WBOX = { 0, 0, 0, 0 }, WGRIP = { 0, 0 }, WTIP = { 0, 0 }, WLIGHT;
    // character file: one instruction per line, '#' at the start of a line is a comment
    static void ReadSheet(string file)
    {
        V = VN.Select(q => new View()).ToArray(); RAMPS.Clear(); GLOWHUE = null; WLIGHT = null; FX = "gun"; TRACK = 0; int ln = 0;
        foreach (var raw in File.ReadAllLines(file))
        {
            ln++; var line = raw.Trim(); if (line == "" || line[0] == '#') continue; var w = line.Split(new[] { ' ', '\t' }, StringSplitOptions.RemoveEmptyEntries);
            try
            {
                Func<string, string> kv = n => { var hit = w.FirstOrDefault(q => q.StartsWith(n + "=")); return hit == null ? null : hit.Substring(n.Length + 1); };
                Func<int, View> vw = i => { int n = Array.IndexOf(VN, w[i]); if (n < 0) throw new Exception("unknown view " + w[i]); return V[n]; };
                switch (w[0])
                {
                    case "color": { int c = Hex(w[2]); switch (w[1]) { case "line": LINE = c; break; case "glow": CYAN = c; break; case "glow_dark": CYAN2 = c; break; case "glow_hot": HOT = c; break; case "glow_white": GL = c; break; case "skin": SKIN = c; break; case "skin_dark": SKIN2 = c; break; case "mouth": MOUTH = c; break; default: throw new Exception("unknown color " + w[1]); } break; }
                    case "glow_hue": GLOWHUE = Nums(w[1]); break;
                    case "tones": TONE = w.Skip(1).Select(Hex).ToArray(); break;
                    case "cuts": CUT = Nums(w[1]); break;
                    case "ramp": { var h = Nums(kv("hue")); RAMPS.Add(new Ramp { h0 = h[0], h1 = h[1], chroma = double.Parse(kv("chroma"), CultureInfo.InvariantCulture), tone = kv("tones").Split(',').Select(Hex).ToArray(), cut = kv("cuts") == null ? null : Nums(kv("cuts")) }); break; }
                    case "fx": FX = w[1]; break;
                    case "track": TRACK = int.Parse(w[1], CultureInfo.InvariantCulture); if (TRACK < 0 || TRACK > 3) throw new Exception("track is 0 to 3"); break;
                    case "weapon": WBOX = Nums(kv("box")); WGRIP = Nums(kv("grip")); WTIP = Nums(kv("tip")); if (kv("light") != null) WLIGHT = Nums(kv("light")); break;
                    case "view": { var v = vw(1); var x = Nums(kv("x")); v.x0 = x[0]; v.x1 = x[1]; v.cx = Nums(kv("cx"))[0]; v.neck = Nums(kv("neck"))[0]; v.split = kv("split") == null ? 1e6 : Nums(kv("split"))[0]; v.rx = Nums(kv("shR"))[0]; v.lx = Nums(kv("shL"))[0]; v.fR = Nums(kv("footR"))[0]; v.fL = Nums(kv("footL"))[0]; if (kv("hand") != null) { var h = Nums(kv("hand")); v.hx = h[0]; v.hy = h[1]; } break; }
                    case "poly": vw(1).poly[w[2]] = Nums(w[3]); break;
                    case "fill": vw(1).fill.Add(new object[] { Hex(w[2]), Nums(w[3]), kv("box") == null ? null : Nums(kv("box")) }); break;
                    case "dot": vw(1).dots.Add(Nums(w[2])); break;
                    case "bar": { var n = Nums(w[2]); vw(1).face.Add(new[] { n[0], n[1], n[2], 1 }); break; }
                    case "mouth": { var n = Nums(w[2]); vw(1).face.Add(new[] { n[0], n[1], n[2], 0 }); break; }
                    case "strip": vw(1).strip = Nums(w[2]); break;
                    case "pose": { int i = line.IndexOf(w[1]) + w[1].Length; if (!AN.ContainsKey(w[1])) throw new Exception("unknown pose " + w[1]); AN[w[1]] = Parse(line.Substring(i).Trim()); break; }
                    default: throw new Exception("unknown instruction " + w[0]);
                }
            }
            catch (Exception e) { throw new Exception(Path.GetFileName(file) + " line " + ln + ": " + e.Message); }
        }
        if (TONE == null || CUT == null || CUT.Length != TONE.Length - 1) throw new Exception("need 'tones' and one fewer 'cuts'");
        foreach (var r in RAMPS) if ((r.cut ?? CUT).Length != r.tone.Length - 1) throw new Exception("a ramp needs one fewer cuts than tones");
    }
    static void Views()
    {
        srcB = (int[,])src.Clone(); const double TOP = 550;
        for (int i = 0; i < 5; i++)
        {
            var v = V[i]; int a = (int)v.x0, b = (int)v.x1; foreach (var need in i == 2 ? new[] { "weapon_arm", "legs", "near_leg", "hold" } : new[] { "weapon_arm", "arm", "legs" }) if (!v.poly.ContainsKey(need)) throw new Exception("view " + VN[i] + " has no poly " + need);
            var gun = v.poly["weapon_arm"]; var legs = v.poly["legs"]; double[] arm; v.poly.TryGetValue("arm", out arm);
            v.gun = Cut(a, b, (x, y) => In(gun, x, y)); v.arm = arm == null ? null : Cut(a, b, (x, y) => In(arm, x, y)); v.head = Cut(a, b, (x, y) => y < 283);
            v.body = Cut(a, b, (x, y) => (y >= 283 || (y > 262 && Math.Abs(x - v.neck) < 24)) && !In(gun, x, y) && (arm == null || !In(arm, x, y)) && !In(legs, x, y));
            v.tR = Cut(a, b, (x, y) => y > 455 && y < TOP + 6 && x < v.split && In(legs, x, y)); v.tL = Cut(a, b, (x, y) => y > 455 && y < TOP + 6 && x >= v.split && In(legs, x, y)); v.sR = Cut(a, b, (x, y) => y >= TOP && x < v.split); v.sL = Cut(a, b, (x, y) => y >= TOP && x >= v.split);
            if (i > 2) { var t = v.sR; v.sR = v.sL; v.sL = t; t = v.tR; v.tR = v.tL; v.tL = t; } // seen from behind, her right is on the right
            if (i == 2)
            {   // side view: one arm and one leg stand in for both; the body behind the near arm is painted in
                var near = v.poly["near_leg"]; var hold = v.poly["hold"]; v.sR = v.sL = Cut(a, b, (x, y) => In(near, x, y)); v.arm = Cut(a, b, (x, y) => In(gun, x, y) && !In(hold, x, y));
                var was = (bool[,])v.body.m.Clone(); foreach (var f in v.fill) { var p = (double[])f[1]; var bx = (double[])f[2]; for (int x = a; x < b; x++) for (int y = 262; y < 550; y++) if (!was[x - a, y] && In(p, x, y) && (bx == null || (x >= bx[0] && x <= bx[2] && y >= bx[1] && y <= bx[3]))) { v.body.m[x - a, y] = true; srcB[x, y] = (int)f[0]; } }
            }
        }
    }
    static int[,] srcB;

    static Part PISTOL;
    struct A { public double a, b, c, d, e, f; public A(double a1, double b1, double c1, double d1, double e1, double f1) { a = a1; b = b1; c = c1; d = d1; e = e1; f = f1; }
        public double[] P(double x, double y) { return new[] { a * x + b * y + e, c * x + d * y + f }; }
        public A After(A q) { return new A(a * q.a + b * q.c, a * q.b + b * q.d, c * q.a + d * q.c, c * q.b + d * q.d, a * q.e + b * q.f + e, c * q.e + d * q.f + f); } // this(q(x))
        public A Inv() { double t = a * d - b * c; return new A(d / t, -b / t, -c / t, a / t, (b * f - d * e) / t, (c * e - a * f) / t); } }
    static A Mv(double x, double y) { return new A(1, 0, 0, 1, x, y); }
    static A Turn(double r, double x, double y) { double c = Math.Cos(r), s = Math.Sin(r); return new A(c, -s, s, c, x - c * x + s * y, y - s * x - c * y); }
    static double[] Rot(double x, double y, double a) { return new[] { x * Math.Cos(a) + y * Math.Sin(a), -x * Math.Sin(a) + y * Math.Cos(a) }; }

    static bool HueIn(int R, int G, int B, double h0, double h1, double chroma)
    { int hi = Math.Max(R, Math.Max(G, B)), lo = Math.Min(R, Math.Min(G, B)), c = hi - lo; if (c < chroma || c == 0) return false; double h = hi == R ? (G - B) / (double)c : hi == G ? 2 + (B - R) / (double)c : 4 + (R - G) / (double)c; h = (h * 60 + 360) % 360; return h0 <= h1 ? h >= h0 && h <= h1 : h >= h0 || h <= h1; }
    static int Which(int R, int G, int B) { for (int i = 0; i < RAMPS.Count; i++) if (HueIn(R, G, B, RAMPS[i].h0, RAMPS[i].h1, RAMPS[i].chroma)) return i; return -1; }
    // raster around (qx,qy) with half-size rad; inv: game point -> source point; the median sample keeps pixels crisp
    static int[,] Ras(Part p, Func<double, double, double[]> inv, int shade, double qx, double qy, int rad, double floor)
    {
        var r = new int[W, H]; const int N = 5; var from = p == V[2].body ? srcB : src; var ls = new double[N * N]; var cnt = RAMPS.Count > 0 ? new int[RAMPS.Count] : null; var rl = RAMPS.Count > 0 ? new double[RAMPS.Count, N * N] : null;
        for (int X = Math.Max(1, (int)qx - rad); X < Math.Min(W - 1, qx + rad); X++) for (int Y = Math.Max(1, (int)qy - rad); Y < Math.Min(floor, qy + rad); Y++)
        {
            int n = 0, cy = 0, sk = 0, sd = 0, nl = 0; if (cnt != null) Array.Clear(cnt, 0, cnt.Length);
            for (int i = 0; i < N; i++) for (int j = 0; j < N; j++)
            {
                var s = inv(X + (i + .5) / N, Y + (j + .5) / N); int x = (int)s[0] - p.x0, y = (int)s[1]; if (x < 0 || y < 0 || x >= p.w || y >= p.h || !p.m[x, y]) continue;
                n++; int c = from[x + p.x0, y], R = c >> 16 & 255, G = c >> 8 & 255, B = c & 255;
                int rr = cnt == null ? -1 : Which(R, G, B); if (GLOWHUE == null ? B - R > 50 : HueIn(R, G, B, GLOWHUE[0], GLOWHUE[1], GLOWHUE[2])) cy++; else if (rr >= 0) rl[rr, cnt[rr]++] = .3 * R + .59 * G + .11 * B; else if (R - B > 28 && R > 100) { if (R > 222) sk++; else sd++; } else ls[nl++] = .3 * R + .59 * G + .11 * B;
            }
            if (n * 2 < N * N) continue; int o;
            if (cy * 3 > n) o = cy * 3 > n * 2 ? CYAN : CYAN2; else if ((sk + sd) * 2 > n) o = sd > sk ? SKIN2 : SKIN;
            else if (cnt != null && cnt.Max() * 2 > n) { int k = Array.IndexOf(cnt, cnt.Max()); var q = new double[cnt[k]]; for (int i = 0; i < q.Length; i++) q[i] = rl[k, i]; Array.Sort(q); var rp = RAMPS[k]; var cu = rp.cut ?? CUT; int t = 0; while (t < cu.Length && q[q.Length / 2] >= cu[t]) t++; o = rp.tone[Math.Max(0, t - shade)]; }
            else { Array.Sort(ls, 0, nl); double u = nl > 0 ? ls[nl / 2] : 0; int t = 0; while (t < CUT.Length && u >= CUT[t]) t++; o = TONE[Math.Max(0, t - shade)]; }
            r[X, Y] = o;
        }
        return r;
    }
    static void Put(int[,] d, int[,] s, bool line)
    {
        if (line) for (int x = 1; x < W - 1; x++) for (int y = 1; y < H - 1; y++) if (s[x, y] == 0 && (s[x - 1, y] != 0 || s[x + 1, y] != 0 || s[x, y - 1] != 0 || s[x, y + 1] != 0)) d[x, y] = LINE;
        for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (s[x, y] != 0) d[x, y] = s[x, y];
    }

    // arms: upper elevation, upper outward, fore elevation, fore outward, gun elevation (0 = down, 90 = forward, 180 = up)
    class Pose { public double by, hy, zR, yR, rR, zL, yL, rL, c0, c1, wide, sway, hsway, hip, lean, tilt, rot, mR, mL, track; public double[] R = new double[5], Lf = new double[5]; public int glow; public double[] tip, dirv, handL; }
    static double[] Proj(double el, double ou, bool right, double cs, double sn)
    { double e = el * Math.PI / 180, o = ou * Math.PI / 180, x = Math.Sin(o) * (right ? -1 : 1), y = -Math.Cos(o) * Math.Cos(e), z = Math.Cos(o) * Math.Sin(e); return new[] { x * cs + z * sn, -y + z * cs * .2, z * cs - x * sn }; }
    static void Set(int[,] g, double x, double y, int c) { int X = (int)Math.Floor(x), Y = (int)Math.Floor(y); if (X > 0 && Y > 0 && X < W - 1 && Y < H - 1) g[X, Y] = c; }

    static int[][,] Draw(Pose p, int d)
    {
        var L = new int[7][,]; for (int i = 0; i < 7; i++) L[i] = new int[W, H]; // far arm, legs, body, near arms, head, raised arms, effects
        bool mir = d > 4; int vi = mir ? 8 - d : d; var v = V[vi]; double th = d * Math.PI / 4, sn = Math.Sin(th), cs = Math.Cos(th), m = mir ? -1 : 1; if (Math.Abs(cs) < 1e-6) cs = 0; if (Math.Abs(sn) < 1e-6) sn = 0; bool side = d == 2 || d == 6;
        double sway = Math.Round(p.sway * Math.Abs(cs)), hs = Math.Round(p.hsway * Math.Abs(cs)), fall = d >= 5 || d == 0 ? 1 : -1, ga = p.rot * Math.PI / 180 * fall, la = p.lean * Math.PI / 180 * sn, floor = p.rot != 0 ? H - 1 : GY;
        A G = Mv(-fall * 34 * Math.Sin(Math.Abs(ga)), -fall * 0).After(Turn(ga, CX, GY - 8)), Gi = G.Inv(); if (p.rot == 0) { G = Mv(0, 0); Gi = G; }
        double hx0 = Math.Round(p.hip * sn), hy0 = Math.Round(p.hip * cs * .25), by = Math.Round(p.by) + hy0, hy = Math.Round(p.hy + p.lean * .1 * Math.Max(0, cs)) + hy0;
        A S0 = new A(m / K, 0, 0, 1 / K, CX - v.cx * m / K, GY - FOOT / K), LN = G.After(Turn(la, CX + hx0, GY - 26 + by)), U = LN.After(Mv(sway + hx0, by)).After(S0), Ui = U.Inv();
        bool rightFirst = side ? mir : (p.zR > p.zL) != (cs > 0);
        foreach (bool right in new[] { rightFirst, !rightFirst })
        {
            double z = right ? p.zR : p.zL, up = right ? p.yR : p.yL, ro = (right ? p.rR : p.rL) * sn; bool far = side && right == mir, useR = right != mir || side; var part = useR ? v.sR : v.sL; double fx = useR ? v.fR : v.fL;
            double bx = CX + (fx - v.cx) / K * m + (far ? 2 * m : 0), ax = bx + z * sn, dy = Math.Min(0, z * cs * .26) - up; if (!side) { ax = bx + Math.Round(z * sn); dy = Math.Round(dy); }
            bool farD = false; if (!side && p.track > 0) { double dir = Math.Sign((useR ? v.fL : v.fR) - fx); farD = vi == 1 ? dir < 0 : vi == 3 && dir > 0; ax += dir * m * (p.track + (farD ? 1 : 0)); } // on the diagonals the far leg comes in one more and is a tone darker
            double ay = GY - (FOOT - 598) / K, hx = bx - (far ? 2 * m : 0) + hx0, hyy = GY - 21 + by, kx = ax - Math.Sin(ro) * -5.5, ky = ay + dy - 5.5 * Math.Cos(ro); var t = new int[W, H]; int sh = far ? 2 : farD ? 1 : 0;
            // knee pushes forward when the hip drops
            double len = Math.Sqrt((kx - hx) * (kx - hx) + (ky - hyy) * (ky - hyy)), bow = Math.Sqrt(Math.Max(0, 81 - len * len / 4 * 1.7)) * .8; if (by <= 2.5) bow = 0; double mx = (hx + kx) / 2 + bow * sn, my = (hyy + ky) / 2 - bow * .15;
            var c = G.P((hx + kx) / 2, (hyy + ky) / 2);
            for (int X = (int)c[0] - 26; X < c[0] + 26; X++) for (int Y = (int)c[1] - 24; Y < Math.Min(floor, c[1] + 24); Y++)
            {
                if (X < 1 || Y < 1 || X >= W - 1) continue; var g = Gi.P(X + .5, Y + .5); double best = 99, bex = 0;
                for (int s = 0; s < 2; s++) { double ax0 = s == 0 ? hx : mx, ay0 = s == 0 ? hyy : my, vx = (s == 0 ? mx : kx) - ax0, vy = (s == 0 ? my : ky) - ay0, q = Math.Max(0, Math.Min(1, ((g[0] - ax0) * vx + (g[1] - ay0) * vy) / (vx * vx + vy * vy + .01))), ex = g[0] - ax0 - q * vx, ey = g[1] - ay0 - q * vy, e2 = ex * ex + ey * ey; if (e2 < best) { best = e2; bex = ex; } }
                if (best < 3.4 * 3.4) t[X, Y] = TONE[Math.Max(0, (bex < -1.6 ? 3 : bex < 1.2 ? 2 : 1) - sh)];
            }
            Put(L[1], t, true);
            var thp = useR ? v.tR : v.tL; if (thp != null && bow < 1) { double ta = Math.Atan2(kx - hx, ky - hyy), sy = Math.Max(.5, len / ((598 - 5.5 * K - FOOT) / K + 21)); Put(L[1], Ras(thp, (X, Y) => { var g = Gi.P(X, Y); var r = Rot(g[0] - hx, g[1] - hyy, -ta); return new[] { fx + r[0] * K * m, FOOT - 21 * K + r[1] / sy * K }; }, sh, c[0], c[1], 24, floor), false); }
            var fc = G.P(ax, ay + dy); Put(L[1], Ras(part, (X, Y) => { var g = Gi.P(X, Y); var r = Rot(g[0] - ax, g[1] - ay - dy, ro); return new[] { fx + r[0] * K * m, 598 + r[1] * K }; }, sh, fc[0], fc[1], 18, floor), true);
        }
        var bc = U.P(v.cx, 412);
        Put(L[2], Ras(v.body, (X, Y) => { var s = Ui.P(X, Y); double t = Math.Max(0, Math.Min(1.1, (s[1] - 400) / 145)); return new[] { v.cx + (s[0] - v.cx) / (1 + p.wide * t) - (p.c0 * t + p.c1 * t * t) * K * m, s[1] }; }, 0, bc[0], bc[1], 30, floor), true);
        foreach (bool right in side ? new[] { mir, !mir } : new[] { true, false })
        {
            bool far = side && right == mir, posed = (right ? p.mR : p.mL) >= .5; double at = side ? v.rx : mir ? (right ? v.lx : v.rx) : (right ? v.rx : v.lx); var q = right ? p.R : p.Lf;
            var sp = U.P(at, v.sy); if (far) { var k = LN.P(3 * m, 0); var k0 = LN.P(0, 0); sp[0] += k[0] - k0[0]; sp[1] += k[1] - k0[1]; } double tw = la + ga;
            if (!posed)
            {
                var part = right ? v.gun : v.arm; double sx = right ? v.rx : v.lx, am = side ? m : 1, f = q[0] * Math.PI / 180, be = (q[2] - q[0]) * Math.PI / 180, sy = 1 - .22 * f * cs;
                Func<double, double> bend = z => tw - sn * (f + be * Math.Max(0, Math.Min(1, (z - 7) / 9)));
                var im = Ras(part, (X, Y) => { double ux = X - sp[0], uy = Y - sp[1]; var r = Rot(ux, uy, bend(Math.Sqrt(ux * ux + uy * uy))); return new[] { sx + r[0] * K * am, v.sy + r[1] / sy * K }; }, far ? 2 : 0, sp[0], sp[1], 34, floor);
                if (right && v.strip != null) { var g = v.strip; for (int k = 0; k <= 12; k++) { double ux = (g[0] + (g[2] - g[0]) * k / 12 - sx) / K * am, uy = (g[1] + (g[3] - g[1]) * k / 12 - v.sy) / K * sy; var r = Rot(ux, uy, -bend(Math.Sqrt(ux * ux + uy * uy))); int gx = (int)Math.Floor(sp[0] + r[0]), gy = (int)Math.Floor(sp[1] + r[1]); if (gx > 0 && gy > 0 && gx < W && gy < H && im[gx, gy] != 0) im[gx, gy] = CYAN; } }
                Put(L[far ? 0 : 3], im, true); continue;
            }
            // posed arm: upper arm and forearm each follow their own direction, foreshortened toward or away from the viewer
            bool backV = cs < -.1; var sv = side ? V[2] : backV ? V[4] : V[0]; double ox = side ? sv.rx : sv.lx, rx = sv.hx - ox, ry = sv.hy - 312, fl = side ? m : right ? -1 : 1; double rl = Math.Sqrt(rx * rx + ry * ry), nx = rx / rl, ny = ry / rl;
            var d1 = Proj(q[0], q[1], right, cs, sn); var d2 = Proj(q[2], q[3], right, cs, sn); const double UP = 72, FO = 88, HAND = 44; int lay = far || (d2[2] < -.3 && backV) ? 0 : 5, shd = far ? 2 : 0;
            Func<double[], double[]> tn = w => { var r = Rot(w[0], w[1], -tw); return r; }; var w1 = tn(d1); var w2 = tn(d2); double n1 = Math.Max(.12, Math.Sqrt(w1[0] * w1[0] + w1[1] * w1[1])), n2 = Math.Max(.05, Math.Sqrt(w2[0] * w2[0] + w2[1] * w2[1])); double[] e1 = { w1[0] / n1, w1[1] / n1 }, e2 = { w2[0] / n2, w2[1] / n2 };
            if (n2 <= .06) e2 = new[] { 0.0, 1 }; double[] elb = { sp[0] + e1[0] * UP * n1 / K, sp[1] + e1[1] * UP * n1 / K }; double fp = HAND + (FO - HAND) * n2;
            double hs0 = fl; // perpendicular side of the picture's arm
            var a1 = Ras(sv.arm, (X, Y) => { double ux = (X - sp[0]) * K, uy = (Y - sp[1]) * K, al = (ux * e1[0] + uy * e1[1]) / n1, pe = (ux * -e1[1] + uy * e1[0]) * hs0; if (al > UP + 8) return new double[] { -1, -1 }; return new[] { ox + al * nx - pe * ny, 312 + al * ny + pe * nx }; }, shd, sp[0], sp[1], 26, floor);
            var a2 = Ras(sv.arm, (X, Y) => { double ux = (X - elb[0]) * K, uy = (Y - elb[1]) * K, al = ux * e2[0] + uy * e2[1], pe = (ux * -e2[1] + uy * e2[0]) * hs0; al = al > fp - HAND ? al + FO - fp : n2 < .02 ? al : al * (FO - HAND) / Math.Max(1, fp - HAND); if (al < -10) return new double[] { -1, -1 }; al += UP; return new[] { ox + al * nx - pe * ny, 312 + al * ny + pe * nx }; }, shd, elb[0], elb[1], 26, floor);
            var hand = new[] { elb[0] + e2[0] * (fp - 20) / K, elb[1] + e2[1] * (fp - 20) / K }; if (!right) p.handL = hand;
            var arm = new int[W, H]; Put(arm, a1, true); 
            if (right)
            {
                var pg = Proj(q[4], 0, true, cs, sn); var dg = Rot(pg[0], pg[1], -ga); double ng = Math.Sqrt(dg[0] * dg[0] + dg[1] * dg[1]); p.dirv = ng < .3 ? new[] { 0.0, 0 } : new[] { dg[0] / ng, dg[1] / ng };
                if (ng < .3)
                {   // pistol seen end-on
                    p.tip = new[] { hand[0], hand[1] - 2 }; if (cs > 0) { var g = new int[W, H]; for (int x = -2; x <= 2; x++) for (int y = -4; y <= 2; y++) Set(g, hand[0] + x, hand[1] + y, TONE[y < -2 ? 6 : x < 0 ? 4 : 3]); Put(arm, a2, true); Put(arm, g, true); Set(arm, hand[0], hand[1] - 2, CYAN); Set(arm, hand[0], hand[1] - 1, LINE); Put(L[lay], arm, false); }
                    else Put(L[0], arm, false); continue;
                }
                double fc = sn >= 0 ? 1 : -1, qx = dg[0] / ng, qy = dg[1] / ng, wx = -qy * fc, wy = qx * fc, sc = Math.Max(.55, ng);
                var gi = Ras(PISTOL, (X, Y) => { double ux = (X - hand[0]) * K, uy = (Y - hand[1]) * K; return new[] { WGRIP[0] + (ux * qx + uy * qy) / sc, WGRIP[1] + ux * wx + uy * wy }; }, shd, hand[0], hand[1], 18, floor);
                if (WLIGHT != null) for (double s = WLIGHT[0]; s <= WLIGHT[1]; s += 3) { double ux = (s - WGRIP[0]) * sc / K, uy = (WLIGHT[2] - WGRIP[1]) / K; int X = (int)Math.Floor(hand[0] + ux * qx + uy * wx), Y = (int)Math.Floor(hand[1] + ux * qy + uy * wy); if (X > 0 && Y > 0 && X < W && Y < H && gi[X, Y] != 0) gi[X, Y] = CYAN; }
                Put(arm, gi, true); p.tip = new[] { hand[0] + ((WTIP[0] - WGRIP[0]) * sc * qx + (WTIP[1] - WGRIP[1]) * wx) / K, hand[1] + ((WTIP[0] - WGRIP[0]) * sc * qy + (WTIP[1] - WGRIP[1]) * wy) / K };
            }
            Put(arm, a2, true); Put(L[lay], arm, false);
        }
        A HD = LN.After(Mv(hs + hx0, hy)).After(Turn(p.tilt * Math.PI / 180 * sn, CX, GY - 43)).After(S0), Hi = HD.Inv(); var hc = HD.P(v.cx, 162);
        var hd = Ras(v.head, (X, Y) => Hi.P(X, Y), 0, hc[0], hc[1], 26, floor); int lit = p.glow > 0 ? HOT : p.glow < 0 ? CYAN2 : CYAN;
        foreach (var q in v.dots) { var s = HD.P(q[0], q[1]); int x = (int)Math.Floor(s[0]), y = (int)Math.Floor(s[1]); if (x < 1 || y < 1 || x > W - 2 || y > H - 2) continue; if (hd[x, y] != 0) hd[x, y] = lit; if (hd[x, y + 1] != 0) hd[x, y + 1] = CYAN2; }
        foreach (var q in v.face) for (double k = q[0]; k <= q[1]; k += 2) { var s = HD.P(k, q[2]); int x = (int)Math.Floor(s[0]), y = (int)Math.Floor(s[1]); if (x < 1 || y < 1 || x > W - 2 || y > H - 2) continue; if (hd[x, y] != 0 && (q[3] == 1 || hd[x, y] == SKIN || hd[x, y] == SKIN2)) hd[x, y] = q[3] == 1 ? lit : MOUTH; }
        Put(L[4], hd, true);
        if (p.rot != 0) { int lo = 0; foreach (var l in L) lo = Math.Max(lo, Low(l)); for (int i = 0; i < 7; i++) L[i] = Shift(L[i], 127 - lo); }
        else if (p.yR <= 1.3 || p.yL <= 1.3) L[1] = Shift(L[1], Math.Max(0, 127 - Low(L[1])));
        return L;
    }
    static int Low(int[,] l) { for (int y = H - 1; y >= 0; y--) for (int x = 0; x < W; x++) if (l[x, y] != 0) return y; return 0; }
    static int[,] Shift(int[,] l, int n) { if (n == 0) return l; var r = new int[W, H]; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (l[x, y] != 0 && y + n >= 0 && y + n < H) r[x, y + n] = l[x, y]; return r; }

    static readonly double[] BR = { 0, .6, 1.5, 2, 2, 1.5, .7, .1 };
    static double Lag(double i) { i = (i % 8 + 8) % 8; int k = (int)i; return BR[k] + (BR[(k + 1) % 8] - BR[k]) * (i - k); }
    const double DG = 180 / Math.PI;
    static Pose Idle(int i) { double b = Lag(i - .4), c = Lag(i - 1.6); var p = new Pose { by = -Math.Round(Lag(i)), hy = -Math.Round(Lag(i - .8)), c0 = .2 * b, c1 = .3 * c, glow = i == 6 ? 1 : i == 7 ? -1 : 0 }; Hang(p, .02 - .02 * b, .02 * c, .02 + .02 * b, .02 * c); return p; }
    static void Hang(Pose p, double aR, double bR, double aL, double bL) { p.R[0] = aR * DG; p.R[2] = (aR + bR) * DG; p.Lf[0] = aL * DG; p.Lf[2] = (aL + bL) * DG; }
    static void Step(double u, double st, double up, double T, out double z, out double y, out double r)
    {
        u -= Math.Floor(u); y = 0; r = 0;
        if (u < T) { z = st - 2 * st * u / T; if (u < .09) r = -.24 * (1 - u / .09); if (u > T - .16) { double e = (u - T + .16) / .16; r = .42 * e * e; y = 1.2 * e * e; } }
        else { double q = (u - T) / (1 - T); z = -st + 2 * st * (q * q * (3 - 2 * q)); y = 1.2 * (1 - q) + up * Math.Sin(Math.PI * q); r = .42 + (up > 5 ? .6 : .12) * Math.Sin(Math.PI * q) - .66 * q; }
    }
    static Pose Walk(int i)
    {
        double u = i / 12.0, P2 = 2 * Math.PI; var p = new Pose { track = TRACK }; Step(u, 7.5, 3.8, .58, out p.zR, out p.yR, out p.rR); Step(u + .5, 7.5, 3.8, .58, out p.zL, out p.yL, out p.rL);
        Func<double, double> bob = q => Math.Round(1 + Math.Cos(2 * P2 * (q - .05))); p.by = bob(u); p.hy = bob(u - .07);
        double a = Math.Cos(P2 * (u - .06)), b = Math.Cos(P2 * (u - .16)); Hang(p, -.26 * a, .06 - .12 * b, .28 * a, .08 + .14 * b);
        p.c0 = -.7 + .7 * Math.Sin(2 * P2 * (u - .08)); p.c1 = -.5 + 1.1 * Math.Sin(2 * P2 * (u - .16)); p.wide = .07 * Math.Abs(Math.Cos(P2 * u)); p.sway = 1.3 * Math.Sin(P2 * (u + .02)); p.hsway = 1.3 * Math.Sin(P2 * (u - .05)); return p;
    }
    static Pose RunP(int i)
    {
        double u = i / 12.0, P2 = 2 * Math.PI; var p = new Pose(); Step(u, 11, 8, .42, out p.zR, out p.yR, out p.rR); Step(u + .5, 11, 8, .42, out p.zL, out p.yL, out p.rL);
        Func<double, double> bob = q => 1.2 + 1.8 * Math.Cos(2 * P2 * (q - .13)); p.by = bob(u); p.hy = bob(u - .05) + .5; p.lean = 11; p.tilt = -5;
        double a = Math.Cos(P2 * (u - .05)), b = Math.Cos(P2 * (u - .12)); Hang(p, .1 - .62 * a, .55 - .2 * b, .1 + .66 * a, .65 + .25 * b);
        p.c0 = -2.6 + .9 * Math.Sin(2 * P2 * (u - .1)); p.c1 = -3 + 1.8 * Math.Sin(2 * P2 * (u - .2)); p.wide = .12; return p;
    }
    static Pose LowHp(int i)
    {
        double w = 2 * Math.PI / 10, a = Math.Sin(w * i), b = Math.Sin(w * (i - .8)), c = Math.Sin(w * (i - 1.8)); var p = new Pose(); p.by = 5 + .9 * a; p.hy = 6.4 + 1.1 * b; p.lean = 13 + 1.5 * b; p.tilt = 7 + 2.5 * c;
        p.zR = -4; p.zL = 5; Hang(p, .30 + .03 * c, .05, 0, 0); p.mL = 1; p.Lf = new[] { 22 + 2 * c, 14, 78 + 2 * c, -52, 0 }; p.c0 = -1; p.c1 = .4 * c; p.glow = i == 2 || i == 3 || i == 6 ? -1 : 0; return p;
    }

    // ---- key poses: "frame key=v,v ..." separated by ';' ('!' = snap straight into it)
    static readonly Dictionary<string, int[]> KY = new Dictionary<string, int[]> { { "hip", new[] { 0, 1 } }, { "lean", new[] { 2 } }, { "head", new[] { 3, 4 } }, { "R", new[] { 5, 6, 7, 8, 9 } }, { "L", new[] { 10, 11, 12, 13 } }, { "mR", new[] { 14 } }, { "mL", new[] { 15 } }, { "fR", new[] { 16, 17, 18 } }, { "fL", new[] { 19, 20, 21 } }, { "coat", new[] { 22, 23 } }, { "rot", new[] { 24 } } };
    const string ST = " hip=0,1.5 lean=3 head=0,0 R=28,8,80,6,86 L=40,4,84,-30 fR=-6,0,0 fL=6,0,0 coat=0,0";
    class Anim { public List<double> t = new List<double>(); public List<double[]> v = new List<double[]>(); public List<bool> lin = new List<bool>(); }
    static Anim Parse(string s)
    {
        var a = new Anim(); var cur = new double[25]; cur[14] = cur[15] = 1; s = s.Replace("ST", ST);
        foreach (var kf in s.Split(';')) { var w = kf.Trim().Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries); cur = (double[])cur.Clone(); for (int i = 1; i < w.Length; i++) { var kv = w[i].Split('='); var ix = KY[kv[0]]; var vs = kv[1].Split(','); for (int j = 0; j < vs.Length; j++) cur[ix[j]] = double.Parse(vs[j], CultureInfo.InvariantCulture); } a.lin.Add(w[0].EndsWith("!")); a.t.Add(double.Parse(w[0].TrimEnd('!'), CultureInfo.InvariantCulture)); a.v.Add(cur); }
        return a;
    }
    static Pose Key(Anim a, double f)
    {
        Func<double, double[]> at = g => { g = Math.Max(0, g); int k = 0; while (k < a.t.Count - 2 && g >= a.t[k + 1]) k++; double t = Math.Max(0, Math.Min(1, (g - a.t[k]) / (a.t[k + 1] - a.t[k]))); if (!a.lin[k + 1]) t = t * t * (3 - 2 * t); var r = new double[25]; for (int i = 0; i < 25; i++) r[i] = a.v[k][i] + (a.v[k + 1][i] - a.v[k][i]) * t; return r; };
        var v = at(f); var l = at(f - .6); var c = at(f - 1.3); // head, then coat, arrive later
        var p = new Pose { hip = v[0], by = v[1], hy = l[1] + l[4], lean = v[2], tilt = l[3], mR = v[14], mL = v[15], zR = v[16], yR = v[17], rR = v[18], zL = v[19], yL = v[20], rL = v[21], rot = v[24] };
        Array.Copy(v, 5, p.R, 0, 5); Array.Copy(v, 10, p.Lf, 0, 4); p.c0 = v[22] + (c[0] - v[0]) * .5; p.c1 = v[23] + (c[0] - v[0]) * .4 + (c[1] - v[1]) * .2; p.c0 = Math.Max(-5, Math.Min(5, p.c0)); p.c1 = Math.Max(-4, Math.Min(4, p.c1)); return p;
    }
    static readonly Dictionary<string, Anim> AN = new Dictionary<string, Anim> {
        { "attack", Parse("0 ST; 2 hip=-1.5,2.2 lean=0 R=50,8,96,4,104; 4 hip=0,1.8 lean=4 R=84,2,90,0,90 L=64,0,86,-34; 7 hip=.8,2 lean=5; 8! hip=0,2 lean=3 R=86,2,93,0,90; 9! hip=-2.5,2.4 lean=-5 R=80,4,112,0,122 head=-5,0; 10.5 hip=-2,2.4 lean=-3 R=76,4,104,0,108; 13 ST") },
        { "skill", Parse("0 ST; 3 hip=-3,6.5 lean=7 R=80,0,88,0,90 L=66,-4,86,-30 fR=-11,0,.2 fL=8,0,0; 6.4 hip=-3.6,7.4 lean=9; 7! hip=-2,6.5 lean=4 R=84,0,91,0,90; 8! hip=-6,5.5 lean=-7 R=78,2,108,0,116 head=-6,0; 9.5 hip=-6.5,6 lean=-6 R=74,4,108,0,114; 13 ST") },
        { "cast", Parse("0 ST; 3 hip=-1.5,2.5 lean=0 R=4,14,24,10,18 L=48,8,118,-14; 7 hip=-2.5,3 lean=-3 L=34,12,122,-14; 8! hip=2,2.5 lean=7 L=86,0,91,0 fL=9,0,0; 10.5 hip=2.4,2.6 lean=6; 13 ST") },
        { "guard", Parse("0 ST; 2 hip=-2,5 lean=3 head=6,1 L=62,-8,128,-18 R=20,10,70,8,76 fR=-9,0,0 fL=6,0,0; 5 hip=-2.6,5.4; 7 ST") },
        { "dodge", Parse("0 ST; 1 hip=1,6 lean=9; 3 hip=-15,-4 lean=15 R=40,14,86,8,90 fR=-20,7,.5 fL=-9,9,.3; 5 hip=-17,6 lean=9 fR=-24,0,0 fL=-11,0,0; 7 ST hip=-5,2 fR=-11,0,0 fL=1,0,0") },
        { "hit", Parse("0 ST hip=-1.5,1.5 lean=-4; 1! hip=-6,2.4 lean=-15 head=-9,0 R=40,24,66,24,60 L=56,24,84,14 fL=5,3,-.3; 3 hip=-7,4.5 lean=-9 head=8,1 fL=4,0,0; 5 ST") },
        { "item", Parse("0 mR=0 hip=0,0 R=2,0,3,0,0 L=20,6,60,-10 fR=-1.5,0,0 fL=2,0,0; 3 hip=0,1.5 L=36,8,112,-14; 6 hip=0,0 L=64,22,164,-26 head=-5,0; 9 hip=0,-.6; 11 hip=0,0 L=20,6,60,-10 head=0,0") },
        { "win", Parse("0 ST fR=0,0,0 fL=1,0,0 lean=0; 2 hip=0,5 R=20,16,60,10,120; 4 hip=0,-5 R=120,30,172,14,180 L=20,40,40,30 fR=0,4,0 fL=1,4.6,0; 6 hip=0,3 R=60,34,160,14,178 L=14,38,24,-46 fR=0,0,0 fL=1,0,0; 8 hip=0,0; 11 hip=0,-.8 R=62,34,162,14,179") },
        { "death", Parse("0 ST hip=-2,2 lean=-5; 1.6 hip=-6,3 lean=-15 head=-9,0 R=30,20,40,20,30 L=56,24,84,14; 2.4 mR=1; 2.5! mR=0; 5 hip=-1,12 lean=9 head=14,2 R=12,0,14,0,0 L=10,10,16,8 fR=-6,0,.6 fL=5,0,0; 7.5 hip=-1,12.6 lean=13 head=18,3; 11 rot=80 hip=0,1 lean=0 head=0,0 R=4,0,4,0,0 L=6,14,8,14 fR=-1,0,0 fL=1,0,0; 12! rot=94; 13.5 rot=89; 15 rot=90") } };

    static Pose Get(string n, int i)
    {
        switch (n)
        {
            case "idle": return Idle(i); case "walk": return Walk(i); case "run": return RunP(i); case "lowhp": return LowHp(i);
            case "stance": { double b = Lag(i), c = Lag(i - 1); var p = Key(AN["attack"], 0); p.by = 2.4 - b * .8; p.hy = 2.4 - Lag(i - .8) * .8; p.R[0] += c * .8; p.R[2] += c * 1.2; p.Lf[0] += c * .8; p.Lf[2] += c * 1.2; p.c0 = .2 * c; p.c1 = .4 * Lag(i - 2) - .3; p.glow = i == 6 ? 1 : 0; return p; }
        }
        var k = Key(AN[n], i); if (n == "hit" && i < 3) k.glow = -1; if (n == "death") k.glow = i > 6 ? -1 : i % 2 == 0 ? -1 : 0; if (n == "skill" && i > 3 && i < 9) k.glow = 1; return k;
    }

    // ---- effects
    static void Disc(int[,] g, double x, double y, double r, int c0, int c1) { for (int Y = (int)(y - r - 1); Y <= y + r + 1; Y++) for (int X = (int)(x - r - 1); X <= x + r + 1; X++) { double d = Math.Sqrt((X + .5 - x) * (X + .5 - x) + (Y + .5 - y) * (Y + .5 - y)); if (d <= r) Set(g, X, Y, d < r * .6 ? c0 : c1); } }
    static void Ray(int[,] g, double x, double y, double dx, double dy, double a, double b, int half, int core, int rim, int gap)
    { for (double t = a; t < b; t += .4) { if (gap > 0 && (int)(t / 3) % gap == 0) continue; int h = t > b - 5 ? Math.Max(0, half - 1) : half; for (int k = -h; k <= h; k++) Set(g, x + dx * t - dy * k, y + dy * t + dx * k, Math.Abs(k) == h && h > 0 ? rim : core); } }
    static void Fx(string n, int i, Pose p, int[][,] L, int d)
    {
        var g = L[6]; bool back = d == 3 || d == 4 || d == 5;
        if ((n == "attack" || n == "skill") && p.tip != null && FX == "gun")
        {
            double x = p.tip[0], y = p.tip[1], dx = p.dirv[0], dy = p.dirv[1]; bool on = dx == 0 && dy == 0; if (d == 4) { int h0 = n == "skill" ? 7 : 8; if (i == h0) { for (int k = 0; k < 12; k++) { double an = k * Math.PI / 6; Ray(L[0], x, y - 2, Math.Cos(an), Math.Sin(an), 0, k % 2 == 0 ? 19 : 14, 1, GL, CYAN, 0); } } return; } bool big = n == "skill"; int hit = big ? 7 : 8;
            if (big && i >= 3 && i < 7) { double r = 1 + (i - 3) * .9; Disc(g, x + dx * r, y + dy * r, r, GL, CYAN); for (int k = 0; k < 6; k++) { double an = k * Math.PI / 3 + i * .5, q = 13 - (i - 3) * 2.6; Set(g, x + Math.Cos(an) * q, y + Math.Sin(an) * q, k % 2 == 0 ? CYAN : CYAN2); } }
            if (i == hit) { Disc(g, x + dx * 2, y + dy * 2, big ? 6 : 4, GL, CYAN); for (int k = 0; k < 8; k++) { double an = k * Math.PI / 4 + .2, q = big ? 9 : 6.5; Ray(g, x + dx * 2, y + dy * 2, Math.Cos(an), Math.Sin(an), big ? 6 : 4, q, 0, CYAN, CYAN, 0); } if (!on) Ray(g, x, y, dx, dy, 2, big ? 52 : 44, big ? 2 : 1, GL, CYAN, 0); }
            double fa = d * Math.PI / 4, fx = Math.Sin(fa), fy = Math.Cos(fa) * .2, fn = Math.Sqrt(fx * fx + fy * fy); if (i == hit + 1 && d != 0) Ray(g, x, y + (big ? 6 : 7), fx / fn, fy / fn, big ? 8 : 16, big ? 52 : 44, big ? 1 : 0, big ? GL : CYAN, CYAN, 3);
            if (i == hit + 2) for (int k = 0; k < 5; k++) Set(g, x + dx * 3 + (k - 2), y - 4 - k % 3 * 2, k % 2 == 0 ? TONE[7] : TONE[6]);
        }
        if (n == "cast" && p.handL != null && i >= 2 && i <= 10)
        {
            double sgn = 1, x = p.handL[0] + (i < 8 ? 1 : 7) * sgn, y = p.handL[1] - (i < 8 ? 7 : 1);
            if (i < 8) { double r = 1 + (i - 2) * .8; Disc(g, x, y, r, GL, CYAN); for (int k = 0; k < 5; k++) { double an = k * 1.257 + i * .7; Set(g, x + Math.Cos(an) * (r + 4), y + Math.Sin(an) * (r + 3), k % 2 == 0 ? CYAN : CYAN2); } }
            else { if (i == 8) Disc(g, x, y, 6, GL, CYAN); double q = 8 + (i - 8) * 6; for (int k = 0; k < 40; k++) { if (i > 8 && k % 3 == 0) continue; double an = k * Math.PI / 20; Set(g, x + Math.Cos(an) * q * .5, y + Math.Sin(an) * q, i == 10 ? CYAN2 : CYAN); } }
        }
        if (n == "guard" && p.handL != null && i >= 1 && i <= 6)
        {   // hex shield in front of the forearm
            double x = p.handL[0] + 8, y = p.handL[1] + 8, r = i == 1 ? 9 : i == 6 ? 12 : 17; for (int k = 0; k < 6; k++) { double a = k * Math.PI / 3 + Math.PI / 6, b = a + Math.PI / 3; for (double t = 0; t <= 1; t += .03) Set(g, x + (Math.Cos(a) * (1 - t) + Math.Cos(b) * t) * r * .42, y + (Math.Sin(a) * (1 - t) + Math.Sin(b) * t) * r, i == 1 || i == 6 ? CYAN2 : i == 3 ? GL : CYAN); }
            if (i > 1 && i < 6) for (int Y = -9; Y <= 9; Y += 3) for (int X = -3; X <= 3; X += 3) Set(g, x + X + (Y / 3 % 2 == 0 ? 0 : 1), y + Y, CYAN2);
        }
        if (n == "item" && p.handL != null && i >= 2 && i <= 10)
        {
            double x = p.handL[0], y = p.handL[1] - 4; string[] fl = { ".ooo.", ".oMo.", ".oGo.", "oGEEo", "oGCCo", "oGCCo", "oCCDo", ".ooo." }; int left = i < 7 ? 3 : Math.Min(7, i - 3);
            for (int Y = 0; Y < 8; Y++) for (int X = 0; X < 5; X++) { char ch = fl[Y][X]; if (ch != '.') Set(L[5], x + X - 2, y + Y - 7, ch == 'o' ? LINE : ch == 'M' ? TONE[7] : Y < left && Y > 2 ? TONE[3] : ch == 'G' || ch == 'E' ? GL : ch == 'C' ? CYAN : CYAN2); }
            if (i >= 7) for (int k = 0; k < 6; k++) { double yy = 112 - (i - 7) * 7 - k * 5 % 13; Set(g, 96 + (k * 11 % 31) - 15, yy, k % 2 == 0 ? CYAN : GL); Set(g, 96 + (k * 11 % 31) - 15, yy - 1, CYAN2); }
        }
        if (n == "win" && i >= 6 && i <= 8 && p.tip != null) { double q = 2 + (i - 6); for (int k = 0; k < 4; k++) Ray(g, p.tip[0], p.tip[1] - 2, Math.Cos(k * Math.PI / 2), Math.Sin(k * Math.PI / 2), 0, i == 7 ? 4 : 2, 0, i == 7 ? GL : CYAN, CYAN, 0); }
        if (n == "hit" && i <= 1) { double x = 104, y = 92; for (int k = 0; k < 6; k++) { double an = k * Math.PI / 3 + .3; Ray(g, x, y, Math.Cos(an), Math.Sin(an), i * 3, 4 + i * 5, 0, C(0xf2e3c0), CYAN, 0); } }
    }

    static readonly string[] DN = { "S", "SE", "E", "NE", "N", "NW", "W", "SW" };
    static int[][,] Crop(int[][,] f, int x0, int y0, int w, int h) { var r = new int[w, h]; foreach (var l in f) for (int x = 0; x < w; x++) for (int y = 0; y < h; y++) if (l[x + x0, y + y0] != 0) r[x, y] = l[x + x0, y + y0]; return new[] { r }; }
    public static string Run(string dir, string name0, string sheet, string file, string tpl, bool full)
    {
        Directory.CreateDirectory(dir); Directory.CreateDirectory(Path.Combine(dir, "gif")); Directory.CreateDirectory(Path.Combine(dir, "8dir")); ReadSheet(sheet); Load(file); Views(); var log = new List<string>();
        PISTOL = Cut((int)WBOX[0], (int)WBOX[1], (x, y) => y > WBOX[2] && y < WBOX[3]); NAMES = new[] { "far arm", "legs", "body", "near arms", "head", "raised arms", "effects" };
        for (int set = 0; set < 2; set++)
        {
            string[] nm = set == 0 ? new[] { "idle", "walk", "run", "attack", "lowhp", "death" } : new[] { "stance", "run", "attack", "skill", "cast", "guard", "dodge", "hit", "item", "win", "lowhp", "death" };
            int[] ct = set == 0 ? new[] { 8, 12, 12, 14, 10, 16 } : new[] { 8, 12, 14, 14, 14, 8, 8, 6, 12, 12, 10, 16 }, ms = set == 0 ? new[] { 140, 70, 60, 60, 140, 80 } : new[] { 140, 50, 60, 70, 70, 80, 70, 90, 80, 90, 120, 80 };
            var jobs = new List<object[]>(); var tags = new List<string>(); var part = new List<string>(); var span = new List<object[]>();
            for (int d = 0; d < (set == 0 ? 8 : 1); d++) for (int a = 0; a < nm.Length; a++) { int st = jobs.Count, dd = set == 0 ? d : nm[a] == "win" ? 0 : nm[a] == "item" ? 1 : 2; for (int i = 0; i < ct[a]; i++) jobs.Add(new object[] { nm[a], i, dd, ms[a] }); string tg = "{\"name\":\"" + nm[a] + "\",\"color\":\"" + (a % 2 == 0 ? "4fb0c6ff" : "e0a83aff") + "\",\"from\":" + (st + 1) + ",\"to\":" + jobs.Count + ",\"user_data\":\"\"}"; tags.Add(tg); if (d == 0) part.Add(tg); span.Add(new object[] { nm[a], st, ct[a], dd }); }
            var all = new int[jobs.Count][][,]; var dt = new int[jobs.Count];
            Parallel.For(0, all.Length, k => { var j = jobs[k]; var p = Get((string)j[0], (int)j[1]); all[k] = Draw(p, (int)j[2]); Fx((string)j[0], (int)j[1], p, all[k], (int)j[2]); dt[k] = (int)j[3]; });
            for (int k = 0; k < all.Length; k++)
            {
                int x0 = 999, x1 = -1, y0 = 999, y1 = -1; for (int l = 0; l < 7; l++) for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (all[k][l][x, y] != 0) { x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); if (l < 6) y1 = Math.Max(y1, y); }
                string id = jobs[k][0] + "_" + DN[(int)jobs[k][2]] + " " + jobs[k][1]; if (x0 < 1 || y0 < 1 || x1 > W - 2) log.Add("EDGE " + id + " " + x0 + "-" + x1 + " top " + y0); if (y1 != 127) log.Add("sole " + id + " = " + y1);
            }
            TAGS = string.Join(",", tags); string name = set == 0 ? name0 + "_8dir" : name0 + "_battle";
            if (set == 0) { using (var b = new Bitmap(36 * W, 16 * H, PixelFormat.Format32bppArgb)) { var data = b.LockBits(new Rectangle(0, 0, b.Width, b.Height), ImageLockMode.WriteOnly, b.PixelFormat); var raw = new int[b.Width * b.Height]; for (int k = 0; k < all.Length; k++) foreach (var l in all[k]) for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (l[x, y] != 0) raw[(k / 36 * H + y) * b.Width + k % 36 * W + x] = l[x, y]; Marshal.Copy(raw, 0, data.Scan0, raw.Length); b.UnlockBits(data); b.Save(Path.Combine(dir, name + "_sheet.png")); } }
            else Save(dir, name, all, dt, W, H, tpl, 12);
            if (full)
            {
                if (set == 0) { TAGS = string.Join(",", part); for (int d = 0; d < 8; d++) { var s = new int[72][][,]; Array.Copy(all, d * 72, s, 0, 72); var q = new int[72]; Array.Copy(dt, d * 72, q, 0, 72); Save(Path.Combine(dir, "8dir"), name0 + "_" + DN[d], s, q, W, H, tpl, 36); } }
                foreach (var s in span) { if (set == 0 && ((string)s[0] != "walk" && (string)s[0] != "run" && (string)s[0] != "idle")) continue; int st = (int)s[1], n = (int)s[2]; var g = new int[n][][,]; var gm = new int[n]; for (int i = 0; i < n; i++) { g[i] = Crop(all[st + i], 40, 30, 146, 104); gm[i] = dt[st + i]; } SaveGif(Path.Combine(dir, "gif", set == 0 ? s[0] + "_" + DN[(int)s[3]] + ".gif" : "battle_" + s[0] + ".gif"), g, gm, 146, 104); }
            }
            log.Add(name + " " + all.Length);
        }
        return string.Join("\n", log);
    }

    // ---- tracing help: normalise the picture and draw rulers / the current outlines over it
    public static string Prepare(string file, string outPng)
    {
        using (var b = new Bitmap(file))
        {
            int w = b.Width, h = b.Height; Load(file); int y0 = h, y1 = 0; var runs = new List<int[]>(); int st = -1;
            for (int x = 0; x <= w; x++) { int n = 0; if (x < w) for (int y = 0; y < h; y++) if (ink[x, y]) n++; if (n > 1 && st < 0) st = x; if (n <= 1 && st >= 0) { if (x - st > w / 60) runs.Add(new[] { st, x }); st = -1; } }
            if (runs.Count != 6) return "found " + runs.Count + " separate figures, expected 6 (5 views + the weapon). Ask for wider gaps, or a plain light gray background.";
            var full = new bool[w, h]; for (int x = 0; x < w; x++) for (int y = 0; y < h; y++) { var c = b.GetPixel(x, y); if (x >= runs[0][0] && x < runs[4][1] && Math.Min(c.R, Math.Min(c.G, c.B)) < 120) { y0 = Math.Min(y0, y); y1 = Math.Max(y1, y); } }
            double s = 605.0 / (y1 - y0 + 1); if (Math.Abs(s - 1) < .006 && Math.Abs(y0 - 40) < 3 && Math.Abs(h - 667) < 3) b.Save(outPng, ImageFormat.Png);
            else using (var o = new Bitmap((int)(w * s), 667, PixelFormat.Format32bppArgb)) using (var g = Graphics.FromImage(o)) { var bg = b.GetPixel(2, 2); g.Clear(bg); g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.NearestNeighbor; g.PixelOffsetMode = System.Drawing.Drawing2D.PixelOffsetMode.Half; g.DrawImage(b, new Rectangle(0, (int)Math.Round(40 - y0 * s), (int)(w * s), (int)Math.Round(h * s)), 0, 0, w, h, GraphicsUnit.Pixel); o.Save(outPng, ImageFormat.Png); }
            return "scale " + s.ToString("0.000", CultureInfo.InvariantCulture) + "; figures x: " + string.Join("  ", runs.Select(r => (int)(r[0] * s) + "-" + (int)(r[1] * s)));
        }
    }
    // first guess for a new character: the example's outlines, moved onto the new figures
    public static void Guess(string example, string png, string outTxt)
    {
        Load(png); var runs = new List<int[]>(); int st = -1; for (int x = 0; x <= SW; x++) { int n = 0; if (x < SW) for (int y = 0; y < SH; y++) if (ink[x, y]) n++; if (n > 1 && st < 0) st = x; if (n <= 1 && st >= 0) { if (x - st > SW / 60) runs.Add(new[] { st, x }); st = -1; } }
        ReadSheet(example); var shift = new Dictionary<string, double>(); for (int i = 0; i < 5; i++) { int a = SW, b = 0; for (int x = runs[i][0]; x < runs[i][1]; x++) for (int y = 580; y < 640; y++) if (ink[x, y]) { a = Math.Min(a, x); b = Math.Max(b, x); } shift[VN[i]] = (a + b) / 2.0 - EXFEET[i]; } double ws = runs[5][0] - EXW;
        var o = new List<string>(); foreach (var raw in File.ReadAllLines(example))
        {
            var w = raw.Split(' '); if (raw.Length == 0 || raw[0] == '#' || w.Length < 3) { o.Add(raw); continue; }
            Func<double, double, string> f = (v, d) => (v + d).ToString("0.##", CultureInfo.InvariantCulture); double dx;
            if (w[0] == "weapon") { for (int k = 1; k < w.Length; k++) { var p = w[k].Split('='); var n = Nums(p[1]); if (p[0] == "box" || p[0] == "light") { n[0] += ws; n[1] += ws; } else n[0] += ws; w[k] = p[0] + "=" + string.Join(",", n.Select(q => f(q, 0))); } o.Add(string.Join(" ", w)); continue; }
            if (!shift.TryGetValue(w[1], out dx)) { o.Add(raw); continue; } dx = Math.Round(dx);
            if (w[0] == "view") { int vi = Array.IndexOf(VN, w[1]); for (int k = 2; k < w.Length; k++) { var p = w[k].Split('='); var n = Nums(p[1]); if (p[0] == "x") { n[0] = Math.Max(0, runs[vi][0] - 5); n[1] = Math.Min(SW, runs[vi][1] + 5); } else n[0] += dx; w[k] = p[0] + "=" + string.Join(",", n.Select(q => f(q, 0))); } }
            else { int at = w[0] == "poly" || w[0] == "fill" ? 3 : 2; var n = Nums(w[at]); if (w[0] == "bar" || w[0] == "mouth") { n[0] += dx; n[1] += dx; } else for (int k = 0; k < n.Length; k += 2) n[k] += dx; w[at] = string.Join(",", n.Select(q => f(q, 0))); if (w.Length > at + 1 && w[at + 1].StartsWith("box=")) { var n2 = Nums(w[at + 1].Substring(4)); n2[0] += dx; n2[2] += dx; w[at + 1] = "box=" + string.Join(",", n2.Select(q => f(q, 0))); } }
            o.Add(string.Join(" ", w));
        }
        File.WriteAllLines(outTxt, o);
    }
    static readonly double[] EXFEET = { 213.5, 608.5, 970, 1311, 1660.5 }; const double EXW = 1860; // feet centres and weapon edge in examples/onyx/design.png
    public static void Trace(string sheet, string png, string dir)
    {
        ReadSheet(sheet); Directory.CreateDirectory(dir); using (var b = new Bitmap(png)) for (int i = 0; i < 6; i++)
        {
            double x0 = i < 5 ? V[i].x0 - 8 : WBOX[0] - 8, x1 = i < 5 ? V[i].x1 + 8 : WBOX[1] + 8; const int Z = 3; int y0 = 30, w = (int)((x1 - x0) * Z), h = 620 * Z;
            using (var o = new Bitmap(w, h)) using (var g = Graphics.FromImage(o)) using (var f = new Font("Arial", 11)) using (var ia = new ImageAttributes())
            {
                ia.SetGamma(.6f); g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.NearestNeighbor; g.PixelOffsetMode = System.Drawing.Drawing2D.PixelOffsetMode.Half; g.DrawImage(b, new Rectangle(0, 0, w, h), (int)x0, y0, w / Z, 620, GraphicsUnit.Pixel, ia);
                for (int x = (int)Math.Ceiling(x0 / 25) * 25; x < x1; x += 25) { g.DrawLine(x % 50 == 0 ? Pens.IndianRed : Pens.RosyBrown, (float)(x - x0) * Z, 0, (float)(x - x0) * Z, h); if (x % 50 == 0) g.DrawString(x.ToString(), f, Brushes.Blue, (float)(x - x0) * Z, 0); }
                for (int y = 50; y < 650; y += 25) { g.DrawLine(y % 50 == 0 ? Pens.IndianRed : Pens.RosyBrown, 0, (y - y0) * Z, w, (y - y0) * Z); if (y % 50 == 0) g.DrawString(y.ToString(), f, Brushes.Blue, 0, (y - y0) * Z); }
                Func<double, double, PointF> pt = (x, y) => new PointF((float)((x - x0) * Z), (float)((y - y0) * Z)); Action<Color, double, double, string> mark = (c, x, y, s) => { using (var br = new SolidBrush(c)) { var q = pt(x, y); g.FillEllipse(br, q.X - 5, q.Y - 5, 10, 10); g.DrawString(s, f, br, q.X + 6, q.Y - 8); } };
                if (i < 5)
                {
                    var cols = new Dictionary<string, Color> { { "weapon_arm", Color.OrangeRed }, { "arm", Color.LimeGreen }, { "legs", Color.DodgerBlue }, { "near_leg", Color.Magenta }, { "hold", Color.Gold } }; foreach (var p in V[i].poly) using (var pen = new Pen(cols.ContainsKey(p.Key) ? cols[p.Key] : Color.Black, 3)) { var n = p.Value; var l = new PointF[n.Length / 2]; for (int k = 0; k < l.Length; k++) l[k] = pt(n[k * 2], n[k * 2 + 1]); g.DrawPolygon(pen, l); }
                    mark(Color.OrangeRed, V[i].rx, 312, "shR"); mark(Color.LimeGreen, V[i].lx, 312, "shL"); mark(Color.Purple, V[i].fR, 598, "footR"); mark(Color.Purple, V[i].fL, 598, "footL"); if (V[i].hy > 0) mark(Color.Teal, V[i].hx, V[i].hy, "hand"); foreach (var q in V[i].dots) mark(Color.Cyan, q[0], q[1], "");
                }
                else { mark(Color.OrangeRed, WGRIP[0], WGRIP[1], "grip"); mark(Color.Purple, WTIP[0], WTIP[1], "tip"); }
                o.Save(Path.Combine(dir, "trace_" + (i < 5 ? VN[i] : "weapon") + ".png"), ImageFormat.Png);
            }
        }
    }

    // ---- file writers
    static string TAGS = ""; static string[] NAMES;
    static int[,] Flat(int[][,] L, int w, int h) { var r = new int[w, h]; foreach (var l in L) for (int x = 0; x < w; x++) for (int y = 0; y < h; y++) if (l[x, y] != 0) r[x, y] = l[x, y]; return r; }
    static byte[] Raw(int[,] f, bool rgba) { int w = f.GetLength(0), h = f.GetLength(1); var r = new byte[w * h * 4]; int q = 0; for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) { int c = f[x, y]; r[q++] = (byte)(rgba ? c >> 16 : c); r[q++] = (byte)(c >> 8); r[q++] = (byte)(rgba ? c : c >> 16); r[q++] = (byte)(c >> 24); } return r; }
    static byte[] Png(int[,] f) { int w = f.GetLength(0), h = f.GetLength(1); using (var b = new Bitmap(w, h, PixelFormat.Format32bppArgb)) using (var m = new MemoryStream()) { var d = b.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, b.PixelFormat); var r = Raw(f, false); Marshal.Copy(r, 0, d.Scan0, r.Length); b.UnlockBits(d); b.Save(m, ImageFormat.Png); return m.ToArray(); } }
    static void Save(string dir, string name, int[][][,] all, int[] ms, int w, int h, string tpl, int cols)
    {
        int n = all.Length, rows = (n + cols - 1) / cols; var sheet = new int[w * cols, h * rows]; int[,] first = null; for (int i = 0; i < n; i++) { var f = Flat(all[i], w, h); if (i == 0) first = f; for (int x = 0; x < w; x++) for (int y = 0; y < h; y++) sheet[i % cols * w + x, i / cols * h + y] = f[x, y]; }
        if (cols == 12) File.WriteAllBytes(Path.Combine(dir, name + "_sheet.png"), Png(sheet));
        string j = File.ReadAllText(tpl), lay = "\"layers\":["; int a = j.IndexOf(lay) + lay.Length, b = j.IndexOf("],\"license\""); string one = j.Substring(a, b - a), cel = "{\"image_size\":\"Vector2i(" + w + ", " + h + ")\",\"metadata\":{},\"offset\":\"(0, 0)\",\"opacity\":1.0,\"ui_color\":\"(0.0, 0.0, 0.0, 0.0)\",\"z_index\":0}";
        j = j.Substring(0, a) + string.Join(",", NAMES.Select(q => one.Replace("@NAME", q))) + j.Substring(b);
        j = j.Replace("\"frames\":[]", "\"frames\":[" + string.Join(",", ms.Select(m => "{\"cels\":[" + string.Join(",", NAMES.Select(q => cel)) + "],\"duration\":" + (m / 100.0).ToString("0.0#", CultureInfo.InvariantCulture) + ",\"metadata\":{}}")) + "]").Replace("\"tags\":[]", "\"tags\":[" + TAGS + "]");
        string path = Path.Combine(dir, name + ".pxo"); if (File.Exists(path)) File.Delete(path);
        using (var z = ZipFile.Open(path, ZipArchiveMode.Create))
        {
            Add(z, "data.json", new UTF8Encoding(false).GetBytes(j)); Add(z, "mimetype", Encoding.ASCII.GetBytes("application/x-pixelorama")); Add(z, "preview.png", Png(first));
            for (int i = 0; i < n; i++) for (int k = 0; k < NAMES.Length; k++) { Add(z, "image_data/frames/" + (i + 1) + "/layer_" + (k + 1), Raw(all[i][k], true)); Add(z, "image_data/frames/" + (i + 1) + "/indices_layer_" + (k + 1), new byte[] { 0 }); }
        }
    }
    static void Add(ZipArchive z, string n, byte[] d) { using (var s = z.CreateEntry(n).Open()) s.Write(d, 0, d.Length); }
    static void SaveGif(string path, int[][][,] all, int[] ms, int w, int h)
    {
        const int Z = 4; var fr = all.Select(q => Flat(q, w, h)).ToArray(); var pal = new Dictionary<int, byte>(); var list = new List<int> { C(0x788296) }; foreach (var f in fr) foreach (var c in f) if (c != 0 && !pal.ContainsKey(c) && list.Count < 256) { pal[c] = (byte)list.Count; list.Add(c); }
        using (var o = new BinaryWriter(File.Create(path)))
        {
            o.Write(Encoding.ASCII.GetBytes("GIF89a")); o.Write((ushort)(w * Z)); o.Write((ushort)(h * Z)); o.Write(new byte[] { 0xF7, 0, 0 }); for (int i = 0; i < 256; i++) { int c = i < list.Count ? list[i] : 0; o.Write((byte)(c >> 16)); o.Write((byte)(c >> 8)); o.Write((byte)c); }
            o.Write(new byte[] { 0x21, 0xFF, 11 }); o.Write(Encoding.ASCII.GetBytes("NETSCAPE2.0")); o.Write(new byte[] { 3, 1, 0, 0, 0 });
            for (int i = 0; i < fr.Length; i++)
            {
                o.Write(new byte[] { 0x21, 0xF9, 4, 4 }); o.Write((ushort)(ms[i] / 10)); o.Write(new byte[] { 0, 0, 0x2C, 0, 0, 0, 0 }); o.Write((ushort)(w * Z)); o.Write((ushort)(h * Z)); o.Write(new byte[] { 0, 8 });
                var px = new byte[w * h * Z * Z]; int q = 0; for (int y = 0; y < h * Z; y++) for (int x = 0; x < w * Z; x++) { byte v; pal.TryGetValue(fr[i][x / Z, y / Z], out v); px[q++] = v; }
                var d = Lzw(px); for (q = 0; q < d.Count; q += 255) { int m = Math.Min(255, d.Count - q); o.Write((byte)m); o.Write(d.GetRange(q, m).ToArray()); } o.Write((byte)0);
            }
            o.Write((byte)0x3B);
        }
    }
    static List<byte> Lzw(byte[] px)
    {
        var o = new List<byte>(); int acc = 0, bits = 0, size = 9, next = 258; var dict = new Dictionary<int, int>(); Action<int> put = c => { acc |= c << bits; bits += size; while (bits >= 8) { o.Add((byte)acc); acc >>= 8; bits -= 8; } };
        put(256); int cur = px[0]; for (int i = 1; i < px.Length; i++) { int key = cur << 8 | px[i], hit; if (dict.TryGetValue(key, out hit)) { cur = hit; continue; } put(cur); if (next < 4096) { dict[key] = next; if (next == 1 << size && size < 12) size++; next++; } else { put(256); dict.Clear(); size = 9; next = 258; } cur = px[i]; }
        put(cur); put(257); if (bits > 0) o.Add((byte)acc); return o;
    }
}