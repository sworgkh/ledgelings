using Ledgelings.Core.PixelFX;

namespace Ledgelings.Core;

public static partial class Weather
{
    /// <summary>A window's top as the sky sees it: where it is in art pixels (y down, from the monitor's top-left), and
    /// which of its columns are open to the sky (not under another window in front).</summary>
    public sealed record Ledge(int X, int Y, bool[] Open)
    {
        public int Width => Open.Length;
    }

    /// <summary>The winter's light snow (Settings › Snow, "Winter snow"): a few flakes falling from above the top edge
    /// the whole height and gone at the bottom, apart from the weather. <c>Intensity</c> 0…1 rises as it comes out.</summary>
    public readonly record struct Light(double Count, double Intensity = 1)
    {
        /// <summary>Pixels a second it falls: flakes float.</summary>
        public const double Fall = 12;
    }

    /// <summary>
    /// What falls on one monitor and what lies there, the Mac's <c>Weather+Sky.swift</c>: the flakes (the shared
    /// <see cref="FXParticles"/>, in art pixels, y down) and the snow along the bottom and on the window tops. Drawn into an <see cref="FXFrame"/> the size of the monitor in art pixels; the
    /// overlay scales it up, pixel for pixel.
    /// </summary>
    public sealed class Sky
    {
        public readonly int W, H;
        public readonly FXParticles Particles;
        /// <summary>Where blown snow and the shower off a window come down: on the bottom pile.</summary>
        public Pile Bottom { get; }
        readonly Dictionary<int, (Ledge Ledge, Pile Pile)> ledges = new();
        readonly Rng rng;
        /// <summary>Snow showers off windows that moved or closed, as they start (for the film's steps).</summary>
        public Action<int, int>? OnShower;

        public static readonly FXColor[] SnowColours = new[] { "#ffffff", "#eef4ff", "#dce8f8" }.Select(FX.Hex).ToArray();
        // The pile in Blocky's style: a dark-tint outline on top, a light line under it, a flat fill, a shade low down.
        static readonly FXColor SnowOutline = FX.Hex("#8aa2c0"), SnowLight = FX.Hex("#ffffff"), SnowFill = FX.Hex("#e6eef8"), SnowShade = FX.Hex("#c4d3e6");
        static readonly FXColor PrintShade = FX.Hex("#b2c4dc");

        public Sky(int width, int height, Level depth, double seed = 7)
        {
            W = Math.Max(1, width);
            H = Math.Max(1, height);
            rng = new Rng(seed);
            Particles = new FXParticles(seed: seed + 1, sparks: SnowColours);
            Bottom = new Pile(W, BottomCap(depth));
            Particles.Ground = gx => GroundY((int)gx);
        }

        /// <summary>The row the bottom pile's surface is on at column <paramref name="x"/>.</summary>
        public int GroundY(int x) => H - 1 - (int)Math.Floor(Bottom.Height(Math.Min(Math.Max(0, x), W - 1)));

        public bool IsEmpty => Particles.Count == 0 && Bottom.IsEmpty && ledges.Values.All(v => v.Pile.IsEmpty);

        /// <summary>The depth settings changed: the caps follow.</summary>
        public void SetDepth(Level depth)
        {
            Bottom.Cap = BottomCap(depth);
            foreach (var v in ledges.Values) v.Pile.Cap = WindowCap(depth);
        }

        // MARK: Windows

        /// <summary>The windows as they stand now. A window gone, moved or resized drops its snow as a little shower; a new one starts bare.</summary>
        public void SetLedges(IReadOnlyDictionary<int, Ledge> now, Level depth)
        {
            foreach (var (id, was) in ledges.ToList())
            {
                if (now.TryGetValue(id, out var still) && still.X == was.Ledge.X && still.Y == was.Ledge.Y && still.Width == was.Ledge.Width) continue;
                Shower(was.Ledge, was.Pile);
                ledges.Remove(id);
            }
            foreach (var (id, ledge) in now)
            {
                if (ledges.TryGetValue(id, out var have)) ledges[id] = (ledge, have.Pile);
                else ledges[id] = (ledge, new Pile(ledge.Width, WindowCap(depth)));
            }
        }

        void Shower(Ledge ledge, Pile pile)
        {
            if (pile.Average <= 0.3) return;
            var flakes = 0;
            for (int x = 0; x < ledge.Width; x++)
            {
                if (pile.Height(x) <= 0.3 || !ledge.Open[x]) continue;
                var n = (int)Math.Ceiling(pile.Height(x));
                for (int k = 0; k < n; k++)
                {
                    if ((x + k) % 2 != 0) continue;
                    Particles.Spawn(FXKind.Grit, ledge.X + x, ledge.Y - k, rng.Range(-12, 12), rng.Range(-30, 5), 3, SnowColours[k % 3], 1);
                    flakes++;
                }
            }
            OnShower?.Invoke(ledge.X, flakes);
        }

        /// <summary>Snow on a window top, as an outsider sees it (tests, the film).</summary>
        public Pile? LedgePile(int id) => ledges.TryGetValue(id, out var v) ? v.Pile : null;

        // MARK: Every frame

        /// <summary>One step: snow falling at <paramref name="intensity"/> (0 once it is over, or when <paramref name="kind"/>
        /// is null), as <paramref name="s"/> say; and <paramref name="light"/>, the winter's light snow, if it is out.
        /// Reduce motion halves them all.</summary>
        public void Update(double dt, Kind? kind, double intensity, Switches s, Light? light = null)
        {
            Particles.Wind = 0;
            if (kind is not null && intensity > 0) Spawn(dt, intensity, s);
            if (light is { } l && l.Intensity > 0) SpawnLight(dt, l, s.ReduceMotion);
            Particles.Update(dt);
            Land(s);
            var snowing = kind is not null && intensity > 0 && s.SnowPiles;
            if (snowing)
            {
                Bottom.Grow(dt * Snowfall(s.SnowDepth) * intensity);
                if (s.WindowTops) foreach (var v in ledges.Values) v.Pile.Grow(dt * Snowfall(s.SnowDepth) * intensity * 0.6);
            }
            else
            {
                Bottom.Melt(dt * MeltRate);
                foreach (var v in ledges.Values) v.Pile.Melt(dt * MeltRate * 1.5);
            }
            if (!s.WindowTops) foreach (var v in ledges.Values) if (!v.Pile.IsEmpty) v.Pile.Clear();
        }

        /// <summary>Everything gone at once: what falls and what lies (Stop, once the picture has faded).</summary>
        public void ClearAll()
        {
            Particles.List.Clear();
            Bottom.Clear();
            foreach (var v in ledges.Values) v.Pile.Clear();
        }

        /// <summary>The lowest row anything has been born on so far (rows count down from the monitor's top edge): below
        /// zero, everything starts above the screen and falls the whole height.</summary>
        public double SpawnTop { get; private set; } = double.NegativeInfinity;
        /// <summary>The falling flakes on the monitor now, not the puffs.</summary>
        public int Falling => Particles.List.Count(p => p.K == FXKind.Flake);

        double owedSnow, owedLight;

        /// <summary>Particles a second that keep <paramref name="count"/> on a monitor this wide, each falling the whole
        /// height at <paramref name="fall"/> pixels a second: as many are born as reach the bottom.</summary>
        public static double BirthRate(double count, double fall, int width, int height) =>
            height <= 0 || fall <= 0 ? 0 : count * width / ReferenceWidth * fall / height;

        /// <summary>How fast snow falls, in pixels a second.</summary>
        public static double SnowFall(Switches s) => 16 * s.SnowSpeed;

        void Born(double y) => SpawnTop = Math.Max(SpawnTop, y);

        void Spawn(double dt, double intensity, Switches s)
        {
            var k = intensity * (s.ReduceMotion ? 0.5 : 1);
            var fall = SnowFall(s);
            owedSnow += dt * k * BirthRate(s.SnowCount, fall, W, H);
            while (owedSnow >= 1)
            {
                owedSnow -= 1;
                double x = rng.Range(0, W), y = rng.Range(-6, -1);
                var big = rng.Chance(s.FlakeSize.BigShare());
                Particles.Spawn(FXKind.Flake, x, y, 0, fall * rng.Range(0.5, 1), (double)H / fall * 3 + 30, rng.Pick(SnowColours), big ? 1.6 : 1, fall: fall);
                Born(y);
            }
        }

        void SpawnLight(double dt, Light light, bool reduced)
        {
            var fall = Light.Fall;
            owedLight += dt * light.Intensity * (reduced ? 0.5 : 1) * BirthRate(light.Count, fall, W, H);
            while (owedLight >= 1)
            {
                owedLight -= 1;
                double x = rng.Range(0, W), y = rng.Range(-6, -1), life = (double)H / fall * 3 + 10;
                Particles.Spawn(FXKind.Flake, x, y, 0, fall * 0.6, life, rng.Pick(SnowColours), rng.Chance(0.2) ? 1.6 : 1, 0, FXFlag.Light, fall);
                Born(y);
            }
        }

        /// <summary>Flakes that reached a surface stop there, on a pile. The winter's light ones are simply gone.</summary>
        void Land(Switches s)
        {
            var list = Particles.List;
            for (int i = list.Count - 1; i >= 0; i--)
            {
                var p = list[i];
                if (!(p.K == FXKind.Flake && p.Delay <= 0)) continue;
                var x = (int)Math.Floor(p.X);
                if (x < -Math.Max(40, W) || x > W * 2 || p.Y > H + 4) { list.RemoveAt(i); continue; }
                var light = (p.Flag & FXFlag.Light) != 0;
                var before = p.Y - p.Vy / 60;
                if (!light && s.WindowTops && LedgeHit(x, before, p.Y) is int id)
                {
                    list.RemoveAt(i);
                    if (s.SnowPiles) ledges[id].Pile.Land(x - ledges[id].Ledge.X, 0.35);
                    continue;
                }
                if (x < 0 || x >= W) continue;
                var g = GroundY(x);
                if (p.Y >= g)
                {
                    list.RemoveAt(i);
                    if (!light && s.SnowPiles) Bottom.Land(x, 0.35);
                }
            }
        }

        /// <summary>The ledge a flake at column <paramref name="x"/> crossed falling from <paramref name="from"/> to <paramref name="to"/>.</summary>
        int? LedgeHit(int x, double from, double to)
        {
            foreach (var (id, v) in ledges)
            {
                var col = x - v.Ledge.X;
                if (col < 0 || col >= v.Ledge.Width || !v.Ledge.Open[col]) continue;
                var top = v.Ledge.Y - (int)Math.Floor(v.Pile.Height(col));
                if (from < top && to >= top) return id;
            }
            return null;
        }

        // MARK: Creatures in it

        /// <summary>A creature walked over column <paramref name="x"/> of the bottom: a footprint, a dent in the snow.</summary>
        public void Footprint(int x) => Bottom.Step(x);

        /// <summary>How deep the snow is at column <paramref name="x"/>, and the cap.</summary>
        public (double Depth, double Cap) Depth(int x) => (Bottom.Height(x), Bottom.Cap);

        /// <summary>A puff of snow kicked up, or a snowball bursting.</summary>
        public void Puff(double x, double y, int count = 6)
        {
            for (int k = 0; k < count; k++) Particles.Spawn(FXKind.Grit, x, y, rng.Range(-30, 30), rng.Range(-80, -20), 1.2, rng.Pick(SnowColours), 1);
        }

        /// <summary>Snow lies thick enough here for a snowman.</summary>
        public bool CanBuildSnowman(int x) => Bottom.Height(x) >= Bottom.Cap * 0.4;

        /// <summary>Fill the piles by hand: the film's and the tests' way to a given depth.</summary>
        public void FillBottom(double amount) => Bottom.Grow(amount);
        public void FillLedges(double amount) { foreach (var v in ledges.Values) v.Pile.Grow(amount); }

        // MARK: Drawing

        /// <summary>Everything, into <paramref name="frame"/> (cleared first): the piles, then what is falling.</summary>
        public void Draw(FXFrame frame)
        {
            frame.Clear();
            var p = new Painter(frame);
            p.Reset();
            DrawPile(Bottom, 0, H - 1, null, true, frame);
            foreach (var v in ledges.Values) DrawPile(v.Pile, v.Ledge.X, v.Ledge.Y - 1, v.Ledge.Open, false, frame);
            Particles.Draw(p, null);
        }

        static void Put(FXFrame f, int x, int y, FXColor c)
        {
            if (x < 0 || y < 0 || x >= f.W || y >= f.H) return;
            f.Color[y * f.W + x] = c;
        }

        static void DrawPile(Pile pile, int x0, int floor, bool[]? open, bool prints, FXFrame f)
        {
            if (pile.IsEmpty) return;
            for (int x = 0; x < pile.Width; x++)
            {
                if (open is not null && !open[x]) continue;
                var n = (int)Math.Floor(pile.Height(x));
                if (n <= 0) continue;
                var X = x0 + x;
                var dent = prints && x > 0 && x < pile.Width - 1 && pile.Height(x) + 0.6 < Math.Min(pile.Height(x - 1), pile.Height(x + 1));
                for (int k = 0; k < n; k++)
                {
                    var y = floor - k;
                    FXColor c;
                    if (k == n - 1) c = SnowOutline;
                    else if (k == n - 2) c = dent ? PrintShade : SnowLight;
                    else if (k == 0 && n > 3) c = SnowShade;
                    else c = SnowFill;
                    Put(f, X, y, c);
                }
            }
        }
    }
}
