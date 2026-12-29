using System; using System.Collections.Generic; using System.Drawing; using System.Linq; using System.Threading.Tasks;
// Marksman on the board: run, attack, low health and fall in eight directions (previews and checks)
public static partial class Marks
{
    static int[,] Field(string n, int i, int d) { return Flat(Draw(Get(n, i), d), W, H); }
    public static void Board(string path, string n, int[] frames, int z)
    {
        const int x0 = 36, y0 = 44, cw = 120, ch = 88; var o = new int[frames.Length * cw * z, 8 * ch * z];
        Parallel.For(0, 8 * frames.Length, k => Blit(o, Field(n, frames[k % frames.Length], k / frames.Length), k % frames.Length * cw * z, k / frames.Length * ch * z, x0, y0, cw, ch, z, BACK)); Save(path, o);
    }
    static readonly string[] FN = { "run", "attack", "lowhp", "death" }; static readonly int[] FCT = { 12, 14, 10, 16 }, FMS = { 60, 60, 140, 80 };
    // compass layout: NW N NE / W . E / SW S SE
    public static void BoardGif(string path, string n)
    {
        int[] at = { 5, 4, 3, 6, -1, 2, 7, 0, 1 }; const int x0 = 36, y0 = 40, cw = 120, ch = 92; int a = Array.IndexOf(FN, n), c = FCT[a], hold = n == "attack" || n == "death" ? 8 : 0; var all = new int[c + hold][][,];
        Parallel.For(0, c, i => { var o = new int[3 * cw, 3 * ch]; for (int k = 0; k < 9; k++) Blit(o, at[k] < 0 ? new int[W, H] : Field(n, i, at[k]), k % 3 * cw, k / 3 * ch, x0, y0, cw, ch, 1, BACK); all[i] = new[] { o }; }); for (int i = c; i < c + hold; i++) all[i] = all[c - 1];
        SaveGif(path, all, Enumerable.Repeat(FMS[a], c + hold).ToArray(), 3 * cw, 3 * ch);
    }
    public static string BoardCheck()
    {
        var r = new List<string>(); for (int a = 0; a < 4; a++) for (int d = 0; d < 8; d++) for (int i = 0; i < FCT[a]; i++) { var f = Field(FN[a], i, d); int x0 = 999, x1 = 0, y0 = 999, y1 = 0; for (int x = 0; x < W; x++) for (int y = 0; y < H; y++) if (f[x, y] != 0) { x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); y1 = Math.Max(y1, y); }
            if (x0 < 2 || y0 < 2 || x1 > W - 3) r.Add("EDGE " + FN[a] + " " + DN[d] + " " + i + " x" + x0 + "-" + x1 + " top " + y0); if (y1 != 127) r.Add("sole " + FN[a] + " " + DN[d] + " " + i + " " + y1); } return r.Count == 0 ? "board poses: no edge or sole problem" : string.Join("\n", r);
    }
}
