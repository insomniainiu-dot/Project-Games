using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Imaging; using System.Linq; using System.Runtime.InteropServices; using System.Threading.Tasks;
// game sheets: board walk 36 x 16 cells, battle 12 x 12 cells (192 x 160 each), board piece 14 x 4 cells (86 x 86)
public static class Sheets
{
    const int W = 192, H = 160;
    static int[] Read(string f, out int w) { using (var b = new Bitmap(f)) { w = b.Width; var d = b.LockBits(new Rectangle(0, 0, b.Width, b.Height), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb); var r = new int[b.Width * b.Height]; Marshal.Copy(d.Scan0, r, 0, r.Length); b.UnlockBits(d); return r; } }
    static void Save(string f, int[] raw, int w) { int h = raw.Length / w; using (var b = new Bitmap(w, h, PixelFormat.Format32bppArgb)) { var d = b.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, b.PixelFormat); Marshal.Copy(raw, 0, d.Scan0, raw.Length); b.UnlockBits(d); b.Save(f, ImageFormat.Png); } }
    static string Join(string file, int[][,] f, int cols, int rows)
    {
        int w = cols * W; var raw = new int[w * rows * H]; for (int k = 0; k < f.Length; k++) for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) raw[(k / cols * H + y) * w + k % cols * W + x] = f[k][x, y];
        Save(file, raw, w); int rw, bad = 0, empty = 0; var back = Read(file, out rw); for (int i = 0; i < raw.Length; i++) if (back[i] != raw[i]) bad++; foreach (var q in f) if (!q.Cast<int>().Any(c => c != 0)) empty++;
        return System.IO.Path.GetFileName(file) + " " + rw + "x" + back.Length / rw + " frames=" + f.Length + " empty=" + empty + " readback diff=" + bad;
    }
    public static string[] Make(string design, string dir)
    {
        Onyx.Init(design); var o = new ParallelOptions { MaxDegreeOfParallelism = 4 }; var field = new List<string>(); foreach (var p in new[] { "idle:8", "walk:12", "run:12", "attack:14", "lowhp:10", "death:16" }) for (int i = 0; i < int.Parse(p.Split(':')[1]); i++) field.Add(p.Split(':')[0] + ":" + i);
        var a = new int[field.Count * 8][,]; Parallel.For(0, a.Length, o, k => { var s = field[k % field.Count].Split(':'); a[k] = (s[0] == "idle" || s[0] == "walk" ? Onyx.Get(s[0], int.Parse(s[1]), k / field.Count) : Onyx.Field(s[0], int.Parse(s[1]), k / field.Count)); });
        var names = Onyx.BN; var fight = new List<string>(); foreach (var n in names) for (int i = 0; i < Onyx.BC[Array.IndexOf(names, n)]; i++) fight.Add(n + ":" + i);
        var b = new int[fight.Count][,]; Parallel.For(0, b.Length, o, k => { var s = fight[k].Split(':'); b[k] = Onyx.Battle(s[0], int.Parse(s[1])); });
        // board piece: rows down left right up; columns idle 4, walk 6, strike 4
        int[] ds = { 0, 6, 2, 4 }, fs = { 0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 36, 39, 42, 44 }; int w = 14 * 86, cut = 0, cutS = 0; var piece = new int[w * 4 * 86]; for (int r = 0; r < 4; r++) for (int c = 0; c < 14; c++) { var f = a[ds[r] * field.Count + fs[c]]; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (f[x, y] != 0) { int X = x - 53, Y = y - 47; if (X < 0 || Y < 0 || X > 85 || Y > 85) { if (c > 9) cutS++; else cut++; } else piece[(r * 86 + Y) * w + c * 86 + X] = f[x, y]; } }
        var res = new[] { Join(dir + "\\walk\\onyx.png", a, 36, 16), Join(dir + "\\battle\\onyx.png", b, 12, 12), "onyx_sheet.png 1204x344 pixels cut off: idle/walk " + cut + ", strike " + cutS }; Save(dir + "\\classes\\onyx_sheet.png", piece, w); return res;
    }
}
