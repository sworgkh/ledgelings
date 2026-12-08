using Ledgelings.Core.PixelFX;

namespace Ledgelings.Core;

public static partial class Weather
{
    /// <summary>A prop's pixels, row by row from the top, 0 for nothing, the Mac's <c>Weather+Art.swift</c>: drawn in
    /// Blocky's style (square pixels, flat fill, a 1-pixel dark-tint outline, a light line top-left, a shade line
    /// bottom-right, no curves: a dome is steps).</summary>
    public sealed class Art
    {
        public readonly int W, H;
        public readonly FXColor[] Pixels;
        public Art(int w, int h) { W = w; H = h; Pixels = new FXColor[w * h]; }
        public FXColor At(int x, int y) => x >= 0 && y >= 0 && x < W && y < H ? Pixels[y * W + x] : 0;
        public void Set(int x, int y, FXColor c) { if (x >= 0 && y >= 0 && x < W && y < H) Pixels[y * W + x] = c; }

        /// <summary>The pixels as straight RGBA bytes, for a picture.</summary>
        public byte[] Rgba
        {
            get
            {
                var o = new byte[W * H * 4];
                for (int i = 0; i < Pixels.Length; i++)
                {
                    var c = Pixels[i];
                    if (c == 0) continue;
                    o[i * 4] = (byte)(c & 255); o[i * 4 + 1] = (byte)((c >> 8) & 255); o[i * 4 + 2] = (byte)((c >> 16) & 255); o[i * 4 + 3] = 255;
                }
                return o;
            }
        }

        /// <summary>The outline, light and shade of a filled shape (every pixel of <paramref name="fill"/> colour), as Blocky is drawn.</summary>
        public void ShapeUp(FXColor fill)
        {
            var inside = Pixels.Select(p => p == fill).ToArray();
            bool Filled(int x, int y) => x >= 0 && y >= 0 && x < W && y < H && inside[y * W + x];
            FXColor dark = FX.Scale(fill, 0.45), light = FX.Mix(fill, FX.White, 0.45), shade = FX.Scale(fill, 0.78);
            for (int y = 0; y < H; y++)
                for (int x = 0; x < W; x++)
                {
                    if (!Filled(x, y)) continue;
                    if (!Filled(x - 1, y) || !Filled(x + 1, y) || !Filled(x, y - 1) || !Filled(x, y + 1)) { Set(x, y, dark); continue; }
                    if (!Filled(x - 2, y) || !Filled(x, y - 2)) Set(x, y, light);
                    else if (!Filled(x + 2, y) || !Filled(x, y + 2)) Set(x, y, shade);
                }
        }
    }

    /// <summary>A tiny snowman: two square blocks of snow, black square eyes, a carrot nose.</summary>
    public static Art Snowman()
    {
        FXColor white = FX.Hex("#eef4fc"), eye = FX.Hex("#000000"), carrot = FX.Hex("#f08a24");
        var a = new Art(11, 15);
        for (int y = 0; y < 6; y++) for (int x = 3; x < 9; x++) a.Set(x, y, white);      // the head, a square
        for (int y = 6; y < 15; y++) for (int x = 1; x < 10; x++) a.Set(x, y, white);     // the body, a bigger square
        a.ShapeUp(white);
        a.Set(5, 2, eye); a.Set(7, 2, eye);
        a.Set(8, 3, carrot); a.Set(9, 3, carrot);
        foreach (var y in new[] { 9, 12 }) a.Set(5, y, FX.Hex("#3a2a1e"));              // two buttons
        return a;
    }

    /// <summary>A snowball, four pixels square.</summary>
    public static Art Snowball()
    {
        var white = FX.Hex("#f4f8ff");
        var a = new Art(4, 4);
        for (int i = 0; i < a.Pixels.Length; i++) a.Pixels[i] = white;
        a.ShapeUp(white);
        return a;
    }

    /// <summary>The sun, a square with four stubby rays: Clear sky's picture.</summary>
    public static Art Sun()
    {
        var c = FX.Hex("#f6c63c");
        var a = new Art(14, 14);
        for (int y = 3; y < 11; y++) for (int x = 3; x < 11; x++) a.Set(x, y, c);
        for (int k = 6; k < 8; k++) { a.Set(k, 0, c); a.Set(k, 1, c); a.Set(k, 12, c); a.Set(k, 13, c); a.Set(0, k, c); a.Set(1, k, c); a.Set(12, k, c); a.Set(13, k, c); }
        a.ShapeUp(c);
        return a;
    }

    /// <summary>Snow's picture, and Clear sky's (null): for a menu or a button.</summary>
    public static Art Icon(Kind? kind) => kind is null ? Sun() : Snowman();
}
