using System;

// Side-view walk with a finer skeleton: chest and hips turn against each other, the boot bends at the toe cap, the hair moves as a wave.
public static partial class Still
{
    const double BALLX = 955, BALLY = 636; // toe joint of the boot in the side picture; the toe cap starts at x 968
    // foot over one step: z and up of the toe joint, pitch of the boot (+ = heel up), pitch of the toe cap
    static void Roll(double u, double st, double T, out double z, out double up, out double pitch, out double toe)
    {
        u -= Math.Floor(u); up = 0; toe = 0;
        if (u < T)
        {   // heel lands, flat, then the heel leaves the ground while the toe cap stays
            z = st - 2 * st * u / T; double land = Math.Max(0, 1 - u / .10), off = Math.Max(0, (u - .34) / (T - .34)); pitch = -.24 * land + .55 * Math.Pow(off, 1.5); toe = Math.Min(0, pitch);
        }
        else
        {
            double q = (u - T) / (1 - T), e = q * q * (3 - 2 * q); z = -st + 2 * st * e; pitch = .55 + (-.24 - .55) * Ease(q * 1.12); up = 1.7 * Math.Sin(Math.PI * Math.Pow(q, .8)); toe = pitch * Ease(q * 3);
        }
        up += Math.Max(0, -pitch) * 9.5; // standing on the heel
    }
    static int[,] SideWalk(int i, int d)
    {
        bool mir = d == 6; var v = VS[2]; double u = i / 12.0, P = 2 * Math.PI; var p = Get("walk", i, d); var o = new int[W, H];
        Func<double, double, double[]> G = (x, y) => new[] { CX + (x - v.cx) / K, GY + 1 + (y - FOOT) / K };
        double hip = Math.Round(p.hip), chest = Math.Round(p.chest), head = Math.Round(p.head), lean = 1, turnH = Math.Cos(P * (u - .02)), turnS = Math.Cos(P * (u - .07)); // right hip forward with the right foot, right shoulder back
        Action<bool, bool> leg = (right, far) =>
        {
            var L = v.legA; double z, up, pitch, toe; Roll(right ? u : u + .5, 7.5, .58, out z, out up, out pitch, out toe); double off = far ? 2.6 : 0, hs = Math.Round((right ? 1 : -1) * turnH); int sh = far ? 1 : 0;
            var h0 = G(L.a[0], L.a[1]); var k0 = G(L.b[0], L.b[1]); var a0 = G(L.c[0], L.c[1]); var b0 = G(BALLX, BALLY); double c1 = Math.Cos(pitch), s1 = Math.Sin(pitch), c2 = Math.Cos(toe), s2 = Math.Sin(toe);
            var b = new[] { b0[0] + Math.Round(z + 1.6 + off), b0[1] - Math.Round(up) }; double rx = a0[0] - b0[0], ry = a0[1] - b0[1]; var an = new[] { b[0] + rx * c1 - ry * s1, b[1] + rx * s1 + ry * c1 };
            var hp = new[] { h0[0] + hs + off * .5, h0[1] + hip }; double l1 = k0[1] - h0[1], l2 = a0[1] - k0[1], zz = an[0] - a0[0] - (hp[0] - h0[0]), ty = Math.Max(4, l1 + l2 - hip + an[1] - a0[1]), D2 = Math.Sqrt(zz * zz + ty * ty), dd = Math.Min(D2, l1 + l2 - .02), ex = D2 / dd, ang = Math.Atan2(zz, ty), co = Math.Acos(Math.Max(-1, Math.Min(1, (l1 * l1 + dd * dd - l2 * l2) / (2 * l1 * dd))));
            var kn = new[] { k0[0] + (hp[0] - h0[0]) + Math.Sin(ang + co) * l1 * ex, hp[1] + Math.Cos(ang + co) * l1 * ex }; hp = Snap(hp, h0); kn = Snap(kn, k0); an = Snap(an, a0);
            var t = new int[W, H]; Over(t, Bone(L.s2, L.b, L.c, kn, an, sh), false, 0, 0, 0); Over(t, Bone(L.s1, L.a, L.b, hp, kn, sh), false, 0, 0, 0); var box = new[] { b[0] - 18, b[1] - 16, b[0] + 12, b[1] + 8 };
            Over(t, Paint(L.s3, (X, Y) => { double x = (X - b[0]) * K, y = (Y - b[1]) * K, sx = BALLX + x * c2 + y * s2; return new[] { sx < 958 ? -1 : sx, BALLY - x * s2 + y * c2 }; }, box, sh, false, false), false, 0, 0, 0);
            Over(t, Paint(L.s3, (X, Y) => { double x = (X - b[0]) * K, y = (Y - b[1]) * K, sx = BALLX + x * c1 + y * s1; return new[] { sx > 968 ? -1 : sx, BALLY - x * s1 + y * c1 }; }, box, sh, false, false), false, 0, 0, 0);
            Over(o, t, true, hp[0], hp[1], 6);
        };
        Action<bool, bool> arm = (right, far) =>
        {
            var L = v.armA; double a = right ? p.aR : p.aL, b = a + (right ? p.bR : p.bL); var s0 = G(L.a[0], L.a[1]); var e0 = G(L.b[0], L.b[1]); var f0 = G(L.c[0], L.c[1]); var s = new[] { s0[0] + lean + Math.Round((right ? -1.3 : 1.3) * turnS) + (far ? 1 : 0), s0[1] + hip - Math.Round(p.armUp) };
            Func<double[], double[], double, double[], double[]> go = (q0, q1, g, at) => { double l = q1[1] - q0[1], ax = q1[0] - q0[0] + l * Math.Sin(g), ay = l * Math.Cos(g), m = Math.Min(1, 1.03 * Math.Sqrt((q1[0] - q0[0]) * (q1[0] - q0[0]) + l * l) / Math.Sqrt(ax * ax + ay * ay)); return new[] { at[0] + ax * m, at[1] + ay * m }; };
            var e = go(s0, e0, a, s); var f = go(e0, f0, b, e); s = Snap(s, s0); e = Snap(e, e0); f = Snap(f, f0); int sh = far ? 1 : 0; var t = new int[W, H]; Over(t, Bone(L.s1, L.a, L.b, s, e, sh), false, 0, 0, 0); Over(t, Bone(L.s2, L.b, L.c, e, f, sh), false, 0, 0, 0); Over(o, t, true, s[0], s[1], 7);
        };
        var fl = Hover(d, (x, y) => new[] { x, y + Math.Round(p.fy) }); var sw = Floater(fl, 1, p.spin, false); Over(o, sw, false, 0, 0, 0); bool nr = !mir; arm(!nr, true); leg(!nr, true); leg(nr, false);
        // the back bends: hips stay under her, the chest leans one pixel into the walk
        Over(o, Paint(v.body, (X, Y) => { double y = Y - hip; if (y < 92) y = Math.Min(92, y + chest); double sx = y < 90 ? lean : 0; return new[] { v.cx + (X - sx - CX) * K, FOOT + (y - GY - 1) * K }; }, new double[] { 60, 70, 132, 110 }, 0, false, true), false, 0, 0, 0);
        arm(nr, false); double hy = hip - head;
        var hd = Paint(v.head, (X, Y) =>
        {   // the wave runs from the scalp to the tips
            double x = v.cx + (X - lean - CX) * K, y = FOOT + (Y - hy - GY - 1) * K, t = Math.Max(0, Math.Min(1.2, (y - 165) / 95)), far = Math.Max(0, Math.Min(1, (890 - x) / 60)), k = t * t * far, w = 2 * P * (u - .14) - 1.8 * t * far;
            return new[] { x + Math.Round(k * (.9 - 1.5 * Math.Sin(w))) * K, y + Math.Round(k * 1.4 * Math.Cos(w)) * K };
        }, new double[] { 50, 40, 142, 100 }, 0, false, false);
        foreach (var q in v.face) { int x = q[0] + (int)lean, y = q[1] + (int)hy; if (hd[x, y] != 0 || q[2] == LINE) hd[x, y] = q[2]; }
        Over(o, hd, false, 0, 0, 0); Over(o, Grip(sw, fl), false, 0, 0, 0);
        var r = new int[W, H]; for (int x = 1; x < W - 1; x++) for (int y = 1; y < H - 1; y++) { int c = o[x, y]; if (c == 0 && (Solid(o[x - 1, y]) || Solid(o[x + 1, y]) || Solid(o[x, y - 1]) || Solid(o[x, y + 1]))) c = LINE; if (Light(c)) c |= unchecked((int)0xff000000); if (c != 0) r[mir ? W - 1 - x : x, y] = c; } return Soft(r);
    }
}
