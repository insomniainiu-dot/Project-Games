using System;

// Walk with the finer skeleton for the front, back and diagonal views (the side view is in side.cs).
public static partial class Still
{
    // toe joint of both boots in the picture, A = limb on the left of the picture
    static readonly double[][] BALL = { null, new double[] { 535, 634, 637, 634 }, null, new double[] { 1240, 634, 1342, 634 }, null };
    // the picture stands with her feet apart; walking, both feet land closer to the line under her body (game pixels per foot, S SE E NE N)
    static double[] TRACK = { 2, 2, 0, 2, 2 };
    static int[,] TurnWalk(int i, int d)
    {
        bool mir = d > 4; int vi = mir ? 8 - d : d; var v = VS[vi]; bool flat = vi == 0 || vi == 4, rear = vi > 2; double sn = flat ? 0 : Math.Sin(vi * Math.PI / 4), cs = Math.Cos(vi * Math.PI / 4), P = 2 * Math.PI; var p = Get("walk", i, d); var o = new int[W, H];
        bool rightIsA = (vi < 2) != mir; double uA = i / 12.0 + (rightIsA ? 0 : .5), wide = flat ? 1 : .75; // a mirrored view is the same walk half a cycle later
        Func<double, double, double[]> G = (x, y) => new[] { CX + (x - v.cx) / K, GY + 1 + (y - FOOT) / K };
        // hips go over the foot that carries her, chest and head less and later
        double hip = Math.Round(p.hip), chest = Math.Round(p.chest), head = Math.Round(p.head), sway = Math.Round(-1.6 * wide * Math.Sin(P * (uA - .01))), csway = Math.Round(-1.0 * wide * Math.Sin(P * (uA - .07))), hsw = Math.Round(-.9 * wide * Math.Sin(P * (uA - .12)));
        double[] fz = new double[2], fu = new double[2], fp = new double[2], ft = new double[2]; for (int k = 0; k < 2; k++) Roll(uA + .5 * k, 7.5, .58, out fz[k], out fu[k], out fp[k], out ft[k]);
        for (int k = 0; k < 2; k++) fu[k] -= Math.Max(0, -fp[k]) * (flat ? 9.5 : rear ? 7 : 3);
        if (!flat) for (int k = 0; k < 2; k++) { double w = uA + .5 * k; w -= Math.Floor(w); if (w > .58) fu[k] += Math.Sin(Math.PI * (w - .58) / .42); } // the boots pass each other: a little more air
        double floor = Math.Min(Math.Round(fu[0] - Math.Min(0, fz[0] * cs * .26)), Math.Round(fu[1] - Math.Min(0, fz[1] * cs * .26))); // one boot is always on the ground
        Action<int> leg = k =>
        {
            var L = k == 0 ? v.legA : v.legB; double w = uA + .5 * k, z = fz[k], up = fu[k], pitch = fp[k], toe = ft[k], lift = Math.Min(0, z * cs * .26) + floor, low = Math.Round(Math.Max(0, -.9 * Math.Sin(P * (w - .02)))); int inn = k == 0 ? 1 : -1; bool farLeg = vi == 1 ? k == 1 : vi == 3 && k == 0; int sh = farLeg ? 2 : 0; double tr = inn * (TRACK[vi] + (farLeg ? 1 : 0)); // the far leg comes in one more and is a little darker
            var h0 = G(L.a[0], L.a[1]); var k0 = G(L.b[0], L.b[1]); var a0 = G(L.c[0], L.c[1]); double[] an; var t = new int[W, H]; Action foot;
            if (flat)
            {   // heel up: from the front the boot gets taller, from behind the sole shows; toe up: the sole shows from the front
                double rise = Math.Round(Math.Sin(Math.Max(0, pitch)) * (rear ? 5 : 3.6)), tip = rear ? 0 : Math.Round(Math.Max(0, -pitch) * 6), dy = Math.Round(lift - up), sole = rear ? rise : tip, tall = rear ? 0 : rise, dx = tr + Math.Round(inn * .8 * Math.Max(0, -Math.Sin(P * (w - .04))));
                an = new[] { a0[0] + dx, a0[1] + dy - sole - tall };
                foot = () => Over(t, Paint(L.s3, (X, Y) => { double q = GY + 1 + dy - Y; if (q < 2.4 + sole) q = q < 1 ? q : 1 + (q - 1) * 1.4 / (1.4 + sole); else { q -= sole; if (q > 2.4) q = 2.4 + (q - 2.4) * 4.9 / (4.9 + tall); } return new[] { v.cx + (X - dx - CX) * K, FOOT - q * K }; }, new[] { an[0] - 14, an[1] - 8, an[0] + 16, GY + 1 }, 0, false, false), false, 0, 0, 0);
            }
            else
            {
                double bx = BALL[vi][k * 2], by = BALL[vi][k * 2 + 1], a1 = pitch * .8, a2 = toe * .8, c1 = Math.Cos(a1), s1 = Math.Sin(a1), c2 = Math.Cos(a2), s2 = Math.Sin(a2); var b0 = G(bx, by); var b = new[] { b0[0] + tr + Math.Round(z * sn), b0[1] + Math.Round(lift - up) }; double rx = a0[0] - b0[0], ry = a0[1] - b0[1];
                an = new[] { b[0] + rx * c1 - ry * s1, b[1] + rx * s1 + ry * c1 }; var box = new[] { b[0] - 16, b[1] - 16, b[0] + 12, b[1] + 8 };
                foot = () =>
                {
                    Over(t, Paint(L.s3, (X, Y) => { double x = (X - b[0]) * K, y = (Y - b[1]) * K, sx = bx + x * c2 + y * s2; return new[] { sx < bx + 2 ? -1 : sx, by - x * s2 + y * c2 }; }, box, sh, false, false), false, 0, 0, 0);
                    Over(t, Paint(L.s3, (X, Y) => { double x = (X - b[0]) * K, y = (Y - b[1]) * K, sx = bx + x * c1 + y * s1; return new[] { sx > bx + 10 ? -1 : sx, by - x * s1 + y * c1 }; }, box, sh, false, false), false, 0, 0, 0);
                };
            }
            double turn = Math.Round(Math.Cos(P * (w - .02)) * sn); var hp = new[] { h0[0] + sway + turn, h0[1] + hip + low };
            double l1 = k0[1] - h0[1], l2 = a0[1] - k0[1], zz = flat ? z + 5 * Math.Max(0, pitch) : (an[0] - a0[0] - turn - tr) / sn, ty = Math.Max(4, l1 + l2 - hip - low + an[1] - a0[1] - lift), D2 = Math.Sqrt(zz * zz + ty * ty), dd = Math.Min(D2, l1 + l2 - .02), ex = D2 / dd, ang = Math.Atan2(zz, ty), co = Math.Acos(Math.Max(-1, Math.Min(1, (l1 * l1 + dd * dd - l2 * l2) / (2 * l1 * dd))));
            double kz = Math.Sin(ang + co) * l1 * ex, ky = Math.Cos(ang + co) * l1 * ex; var kn = new[] { k0[0] + (hp[0] - h0[0]) * .6 + (an[0] - a0[0]) * (flat ? .4 : 0) + (flat ? 0 : tr * .5) + kz * sn, hp[1] + ky + lift * .5 };
            hp = Snap(hp, h0); kn = Snap(kn, k0); an = Snap(an, a0); Over(t, Bone(L.s2, L.b, L.c, kn, an, sh), false, 0, 0, 0); Over(t, Bone(L.s1, L.a, L.b, hp, kn, sh), false, 0, 0, 0); foot(); Over(o, t, true, hp[0], hp[1], 6);
        };
        double[] mid = { .02, .10, 0, .06, -.04 }, size = { .56, .42, 0, .36, .56 };
        Action<int> arm = k =>
        {
            var L = k == 0 ? v.armA : v.armB; double w = uA + .5 * k, a = mid[vi] - size[vi] * Math.Cos(P * (w - .03)), b = a + (flat ? .26 : .18) - (flat ? .20 : .12) * Math.Cos(P * (w - .12)); int inn = k == 0 ? 1 : -1; var s0 = G(L.a[0], L.a[1]); var e0 = G(L.b[0], L.b[1]); var f0 = G(L.c[0], L.c[1]);
            double drop = Math.Round(Math.Max(0, .8 * Math.Sin(P * (w - .06)))), turn = Math.Round(-1.2 * sn * Math.Cos(P * (w - .07))); var s = new[] { s0[0] + csway + turn, s0[1] + hip - Math.Round(p.armUp) + drop };
            Func<double[], double[], double, double, double[], double[]> go = (q0, q1, g, cross, at) => { double l = q1[1] - q0[1], z = l * Math.Sin(g), ax = q1[0] - q0[0] + z * sn * (vi == 3 ? .3 : .44) + inn * z * cross * Math.Abs(cs), ay = l * Math.Cos(g) + z * cs * .22, m = Math.Min(1, 1.03 * Math.Sqrt((q1[0] - q0[0]) * (q1[0] - q0[0]) + l * l) / Math.Sqrt(ax * ax + ay * ay)); return new[] { at[0] + ax * m, at[1] + ay * m }; };
            var e = go(s0, e0, a, flat ? .12 : 0, s); var f = go(e0, f0, b, flat ? .38 : 0, e); s = Snap(s, s0); e = Snap(e, e0); f = Snap(f, f0); var t = new int[W, H]; Over(t, Bone(L.s1, L.a, L.b, s, e, 0), false, 0, 0, 0); Over(t, Bone(L.s2, L.b, L.c, e, f, 0), false, 0, 0, 0); Over(o, t, true, s[0], s[1], 7);
        };
        var fl = Hover(d, (x, y) => new[] { x, y + Math.Round(p.fy) }); var sw = Floater(fl, 1, p.spin, false); if (vi < 2) sw = Tidy(sw, d == 1); if (!rear) Over(o, sw, false, 0, 0, 0);
        if (vi == 1) arm(1); int first = vi == 1 ? 1 : vi == 3 ? 0 : (fz[0] > fz[1]) == (cs > 0) ? 1 : 0; leg(first); leg(1 - first);
        // the back bends at the waist
        Over(o, Paint(v.body, (X, Y) => { double y = Y - hip, sx = y < 92 ? csway : sway; if (y < 92) y = Math.Min(92, y + chest); return new[] { v.cx + (X - sx - CX) * K, FOOT + (y - GY - 1) * K }; }, new double[] { 60, 70, 132, 110 }, 0, false, true), false, 0, 0, 0);
        if (vi != 1) arm(1); arm(0); double hy = hip - head;
        var hd = Paint(v.head, (X, Y) =>
        {   // the wave runs from the scalp to the tips
            double x = v.cx + (X - hsw - CX) * K, y = FOOT + (Y - hy - GY - 1) * K, t = Math.Max(0, Math.Min(1.2, (y - 165) / 95));
            double far = vi == 0 ? Math.Max(0, Math.Min(1, (Math.Abs(x - v.cx) - 62) / 40)) : vi == 1 ? Math.Max(0, Math.Min(1, Math.Max((505 - x) / 60, (x - 612) / 25))) : vi == 3 ? Math.Max(0, Math.Min(1, (1290 - x) / 60)) : 1, m = t * t * far;
            return new[] { x + Math.Round(m * 1.25 * Math.Sin(P * (uA - .16) - 1.4 * t)) * K, y + Math.Round(m * 1.1 * Math.Cos(2 * P * (uA - .14) - 1.4 * t)) * K };
        }, new double[] { 50, 40, 142, 100 }, 0, false, false);
        foreach (var q in v.face) { int x = q[0] + (int)hsw, y = q[1] + (int)hy; if (hd[x, y] != 0 || q[2] == LINE) hd[x, y] = q[2]; }
        Over(o, hd, false, 0, 0, 0); if (rear) Over(o, sw, false, 0, 0, 0);
        var r = new int[W, H]; for (int x = 1; x < W - 1; x++) for (int y = 1; y < H - 1; y++) { int c = o[x, y]; if (c == 0 && (Solid(o[x - 1, y]) || Solid(o[x + 1, y]) || Solid(o[x, y - 1]) || Solid(o[x, y + 1]))) c = LINE; if (Light(c)) c |= unchecked((int)0xff000000); if (c != 0) r[mir ? W - 1 - x : x, y] = c; } return Soft(r);
    }
}
