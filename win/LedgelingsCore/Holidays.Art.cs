using Ledgelings.Core.PixelFX;

namespace Ledgelings.Core;

/// <summary>The props' pixels, the Mac's <c>Holidays+Art.swift</c> pixel for pixel, in Blocky's style (square pixels,
/// flat fill, a 1-pixel dark-tint outline, a light line top-left, a shade line bottom-right, no curves).</summary>
public static partial class Holidays
{
    // MARK: The hanukkiah

    /// <summary>30 × 26: eight candles in a row, four each side, and the shamash raised in the middle on its own post.</summary>
    public static readonly (int W, int H) HanukkiahSize = (30, 26);
    /// <summary>The left column of each candle, 2 pixels wide, from the RIGHT: candle 0 is the rightmost, as candles are
    /// added from the right.</summary>
    public static readonly IReadOnlyList<int> CandleColumns = new[] { 27, 24, 21, 18, 10, 7, 4, 1 };
    public const int ShamashColumn = 14;
    /// <summary>The top row of a candle's flame (3 rows), of an ordinary candle and of the shamash.</summary>
    private const int FlameTop = 4, ShamashFlameTop = 0;

    /// <summary>What is drawn on the hanukkiah: whether the shamash burns, which candles burn, and the flicker's step.</summary>
    public sealed record Flames(bool Shamash = false, IReadOnlySet<int>? Candles = null, int Step = 0)
    {
        public IReadOnlySet<int> Lit => Candles ?? new HashSet<int>();

        /// <summary>Night <paramref name="n"/>'s candles all burning, with the shamash.</summary>
        public static Flames Night(int n, int step = 0) =>
            new(n > 0, Enumerable.Range(0, Math.Max(0, Math.Min(8, n))).ToHashSet(), step);

        public static readonly Flames Dark = new();

        /// <summary>A key naming the picture, for the colony's cache.</summary>
        public string Key => $"h {Shamash} {string.Join(",", Lit.OrderBy(c => c))} {(Lit.Count == 0 && !Shamash ? 0 : Step % 3)}";
    }

    public static Weather.Art Hanukkiah(Flames? flames = null)
    {
        flames ??= Flames.Dark;
        FXColor gold = FX.Hex("#e0a72c"), wax = FX.Hex("#cfe3ff"), waxShade = FX.Hex("#8fb1e0"), wick = FX.Hex("#3a2a1e");
        var a = new Weather.Art(HanukkiahSize.W, HanukkiahSize.H);
        void Rect(int x0, int y0, int x1, int y1, FXColor c)
        {
            for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) a.Set(x, y, c);
        }
        // The metal: cups, the arm, the shamash's post, the stem and a stepped foot.
        foreach (var x in CandleColumns) Rect(x - 1, 13, x + 2, 13, gold);
        Rect(0, 14, 29, 16, gold);
        Rect(ShamashColumn - 1, 9, ShamashColumn + 2, 9, gold);
        Rect(ShamashColumn, 10, ShamashColumn + 1, 13, gold);
        Rect(13, 17, 16, 21, gold);
        Rect(9, 22, 20, 23, gold);
        Rect(6, 24, 23, 25, gold);
        a.ShapeUp(gold);
        // The candles: the left column lit, the right in shade, a dark wick on top.
        void Flame(int x, int top, int phase)
        {
            FXColor outer = FX.Hex("#f08a24"), inner = FX.Hex("#ffe36b"), tip = FX.Hex("#fff6c8");
            // Three looks in pixel steps: leaning left, standing tall, ducking low.
            switch (((phase % 3) + 3) % 3)
            {
                case 0:
                    a.Set(x, top, tip); a.Set(x, top + 1, inner); a.Set(x + 1, top + 1, outer); a.Set(x, top + 2, outer); a.Set(x + 1, top + 2, outer);
                    break;
                case 1:
                    a.Set(x + 1, top, tip); a.Set(x, top + 1, outer); a.Set(x + 1, top + 1, inner); a.Set(x, top + 2, outer); a.Set(x + 1, top + 2, outer);
                    break;
                default:
                    a.Set(x, top + 1, tip); a.Set(x + 1, top + 1, inner); a.Set(x, top + 2, outer); a.Set(x + 1, top + 2, outer);
                    break;
            }
        }
        void Candle(int x, int top, bool burning, int phase)
        {
            Rect(x, top + 3, x, top + 8, wax);
            Rect(x + 1, top + 3, x + 1, top + 8, waxShade);
            if (burning) Flame(x, top, phase); else a.Set(x, top + 2, wick);
        }
        for (int i = 0; i < CandleColumns.Count; i++)
            Candle(CandleColumns[i], FlameTop, flames.Lit.Contains(i), flames.Step + i * 2);
        Candle(ShamashColumn, ShamashFlameTop, flames.Shamash, flames.Step + 1);
        return a;
    }

    // MARK: The tree

    /// <summary>23 × 30: a star, three stepped tiers of green, a trunk, and room under the branches for presents.</summary>
    public static readonly (int W, int H) TreeSize = (23, 30);
    /// <summary>Where the bulbs hang, by colour slot (0 red, 1 yellow, 2 blue, 3 pink).</summary>
    private static readonly (int X, int Y, int Colour)[] bulbs =
    {
        (11, 8, 0), (9, 11, 2), (13, 11, 1),
        (7, 14, 1), (11, 15, 3), (15, 14, 0),
        (6, 19, 3), (9, 20, 0), (13, 20, 2), (16, 19, 1),
        (3, 23, 2), (7, 24, 1), (11, 23, 0), (15, 24, 3), (19, 23, 2),
    };

    /// <summary>What the tree wears: how dressed it is (0 bare, 1 lights, 2 lights and the star), whether the lights are
    /// on, the twinkle's step, and presents.</summary>
    public sealed record Dress(int Stage = 2, bool LightsOn = false, int Step = 0, bool Presents = false)
    {
        /// <summary>A key naming the picture, for the colony's cache.</summary>
        public string Key => $"t {Stage} {LightsOn} {(LightsOn ? Step % 6 : 0)} {Presents}";
    }

    public static Weather.Art Tree(Dress? dress = null)
    {
        dress ??= new Dress();
        FXColor green = FX.Hex("#2f9e4a"), trunk = FX.Hex("#8a5a32"), star = FX.Hex("#ffd84a");
        var a = new Weather.Art(TreeSize.W, TreeSize.H);
        const int c = 11;
        // Three tiers, each a stack of rows growing a pixel each side per row: steps, never a slope.
        void Tier(int top, int rows, int startHalf)
        {
            for (int r = 0; r < rows; r++) { var half = startHalf + r; for (int x = c - half; x <= c + half; x++) a.Set(x, top + r, green); }
        }
        Tier(5, 6, 0);
        Tier(10, 7, 2);
        Tier(16, 9, 3);
        a.ShapeUp(green);
        var t = new Weather.Art(a.W, a.H);
        for (int y = 25; y < 29; y++) for (int x = c - 1; x <= c + 1; x++) t.Set(x, y, trunk);
        t.ShapeUp(trunk);
        Over(a, t);
        if (dress.Stage >= 1)
        {
            FXColor[] lit = { FX.Hex("#ff4a4a"), FX.Hex("#ffe14a"), FX.Hex("#4ab4ff"), FX.Hex("#ff7ad9") };
            for (int k = 0; k < bulbs.Length; k++)
            {
                var b = bulbs[k];
                // Twinkling: each bulb skips one step in three, at its own place in the round.
                var on = dress.LightsOn && (k + dress.Step) % 3 != 0;
                a.Set(b.X, b.Y, on ? lit[b.Colour] : FX.Scale(lit[b.Colour], 0.45));
            }
        }
        if (dress.Stage >= 2)
        {
            var s = new Weather.Art(a.W, a.H);
            s.Set(c, 0, star);
            for (int x = c - 1; x <= c + 1; x++) s.Set(x, 1, star);
            for (int x = c - 2; x <= c + 2; x++) s.Set(x, 2, star);
            for (int x = c - 1; x <= c + 1; x++) s.Set(x, 3, star);
            s.Set(c - 1, 4, star); s.Set(c + 1, 4, star);
            var shine = dress.LightsOn && dress.Step % 2 == 0 ? FX.Hex("#fff6c8") : FX.Hex("#ffeb8a");
            Over(a, s);
            a.Set(c, 2, shine);
        }
        if (dress.Presents)
        {
            Present(a, 3, 25, 5, 5, FX.Hex("#d8343a"), FX.Hex("#ffd84a"));
            Present(a, 15, 26, 4, 4, FX.Hex("#3a7bd8"), FX.Hex("#f4f8ff"));
            Present(a, 19, 27, 3, 3, FX.Hex("#9a4ad8"), FX.Hex("#ffd84a"));
        }
        return a;
    }

    /// <summary>Every drawn pixel of <paramref name="top"/> laid over <paramref name="a"/>.</summary>
    private static void Over(Weather.Art a, Weather.Art top)
    {
        for (int i = 0; i < top.Pixels.Length; i++) if (top.Pixels[i] != 0) a.Pixels[i] = top.Pixels[i];
    }

    /// <summary>A present: a box with a ribbon cross, outlined like everything else.</summary>
    private static void Present(Weather.Art a, int x, int y, int w, int h, FXColor box, FXColor ribbon)
    {
        var p = new Weather.Art(a.W, a.H);
        for (int yy = y; yy < y + h; yy++) for (int xx = x; xx < x + w; xx++) p.Set(xx, yy, box);
        p.ShapeUp(box);
        Over(a, p);
        var mx = x + w / 2;
        for (int yy = y; yy < y + h; yy++) a.Set(mx, yy, ribbon);
        if (h > 3) for (int xx = x + 1; xx < x + w - 1; xx++) a.Set(xx, y + h / 2, ribbon);
    }

    /// <summary>A prop's picture for a menu or a page.</summary>
    public static Weather.Art Icon(Prop prop) => prop == Prop.Hanukkiah ? Hanukkiah(Flames.Night(8)) : Tree(new Dress(LightsOn: true));
}
