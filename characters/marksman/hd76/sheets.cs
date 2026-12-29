using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Imaging; using System.Linq; using System.Runtime.InteropServices; using System.Threading.Tasks;
// game sheets: board walk 36 x 16 cells, battle 12 x 12 cells (192 x 160 each), board piece 14 x 4 cells (86 x 86)
public static partial class Marks
{
    static int[] ReadRaw(string f, out int w) { using (var b = new Bitmap(f)) { w = b.Width; var d = b.LockBits(new Rectangle(0, 0, b.Width, b.Height), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb); var r = new int[b.Width * b.Height]; Marshal.Copy(d.Scan0, r, 0, r.Length); b.UnlockBits(d); return r; } }
    static void SaveRaw(string f, int[] raw, int w) { int h = raw.Length / w; using (var b = new Bitmap(w, h, PixelFormat.Format32bppArgb)) { var d = b.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, b.PixelFormat); Marshal.Copy(raw, 0, d.Scan0, raw.Length); b.UnlockBits(d); b.Save(f, ImageFormat.Png); } }
    static string Join(string file, int[][,] f, int cols, int rows)
    {
        int w = cols * W; var raw = new int[w * rows * H]; for (int k = 0; k < f.Length; k++) for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) raw[(k / cols * H + y) * w + k % cols * W + x] = f[k][x, y];
        SaveRaw(file, raw, w); int rw, bad = 0, empty = 0; var back = ReadRaw(file, out rw); for (int i = 0; i < raw.Length; i++) if (back[i] != raw[i]) bad++; foreach (var q in f) if (!q.Cast<int>().Any(c => c != 0)) empty++;
        return System.IO.Path.GetFileName(file) + " " + rw + "x" + back.Length / rw + " frames=" + f.Length + " empty=" + empty + " readback diff=" + bad;
    }
    public static string[] Sheets(string dir)
    {
        var o = new ParallelOptions { MaxDegreeOfParallelism = 4 }; var field = new List<object[]>(); string[] n = { "idle", "walk", "run", "attack", "lowhp", "death" }; int[] c0 = { 8, 12, 12, 14, 10, 16 }; for (int q = 0; q < 6; q++) for (int i = 0; i < c0[q]; i++) field.Add(new object[] { n[q], i });
        int m = field.Count; var a = new int[m * 8][,]; Parallel.For(0, a.Length, o, k => { var s = field[k % m]; a[k] = Field((string)s[0], (int)s[1], k / m); });
        var fight = new List<object[]>(); for (int q = 0; q < BN.Length; q++) for (int i = 0; i < BCT[q]; i++) fight.Add(new object[] { BN[q], i }); var b = new int[fight.Count][,]; Parallel.For(0, b.Length, o, k => { b[k] = Fight((string)fight[k][0], (int)fight[k][1]); });
        // board piece: rows down left right up; columns idle 4, walk 6, strike 4
        int[] ds = { 0, 6, 2, 4 }, fs = { 0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 36, 39, 42, 44 }; int w = 14 * 86, cut = 0, cutS = 0; var piece = new int[w * 4 * 86];
        for (int r = 0; r < 4; r++) for (int c = 0; c < 14; c++) { var f = a[ds[r] * m + fs[c]]; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (f[x, y] != 0) { int X = x - 53, Y = y - 47; if (X < 0 || Y < 0 || X > 85 || Y > 85) { if (c > 9) cutS++; else cut++; } else piece[(r * 86 + Y) * w + c * 86 + X] = f[x, y]; } }
        SaveRaw(dir + "\\classes\\marksman_sheet.png", piece, w); var res = new List<string> { Join(dir + "\\walk\\marksman.png", a, 36, 16), Join(dir + "\\battle\\marksman.png", b, 12, 12), "marksman_sheet.png 1204x344 pixels cut off: idle/walk " + cut + ", strike " + cutS };
        // where the barrel ends: art pixels ahead of the middle and above the ground
        foreach (var s in new[] { "attack", "skill", "cast" }) foreach (int i in new[] { 5, 8 }) { var p = Get(s, i); Draw(p, 2); var t = p.tip; res.Add(s + " " + i + ": ahead " + (t[0] - 96).ToString("0") + ", up " + (128 - t[1]).ToString("0")); }
        return res.ToArray();
    }
}
