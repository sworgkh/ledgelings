using Ledgelings.Core.PixelFX;

namespace Ledgelings.Core.Tests;

/// <summary>Snow on a quiet screen (SPEC §7.20), the only weather since 0.75.0: the quiet rule, the seasons, a spell
/// easing off, the snow piles, the switches, the props and the lines. The Mac's WeatherTests.</summary>
public class WeatherTests
{
    static readonly Weather.Screen Quiet = new(600, 20);

    // MARK: Quiet

    [Fact]
    public void QuietNeedsEveryConditionAtOnce()
    {
        Assert.True(Weather.IsQuiet(Quiet, 5));
        Assert.False(Weather.IsQuiet(Quiet with { KeyIdle = 200 }, 5));
        Assert.False(Weather.IsQuiet(Quiet with { CursorTravel = 400 }, 5));
        Assert.True(Weather.IsQuiet(Quiet with { CursorTravel = Weather.CursorAllowance }, 5));
        Assert.False(Weather.IsQuiet(Quiet with { FullScreen = true }, 5));
        Assert.False(Weather.IsQuiet(Quiet with { Activity = true }, 5));
        Assert.False(Weather.IsQuiet(Quiet with { Meeting = true }, 5));
        Assert.False(Weather.IsQuiet(Quiet, 15));
    }

    [Fact]
    public void ComingBackIsAKeyOrMoreThanANudge()
    {
        Assert.True(Weather.IsBack(0.5, 0));
        Assert.True(Weather.IsBack(100, 200));
        Assert.False(Weather.IsBack(100, 10));
    }

    [Fact]
    public void TheCursorTrailAddsUpWhereItWent()
    {
        var trail = new Weather.CursorTrail();
        trail.Add(new Pt(0, 0), 0, 60);
        trail.Add(new Pt(30, 40), 1, 60);
        trail.Add(new Pt(30, 40), 2, 60);
        Assert.Equal(50, trail.Travel(0));
        Assert.Equal(0, trail.Travel(1.5));
        trail.Add(new Pt(0, 0), 100, 60);
        Assert.Equal(0, trail.Span);
    }

    // MARK: Seasons

    [Fact]
    public void TheSeasonSaysHowLikelySnowIs()
    {
        var s = new Weather.Switches();
        Assert.Equal(1, Weather.SeasonShare(Effects.Season.Winter, true));                   // snow is a winter thing
        Assert.Equal(0, Weather.SeasonShare(Effects.Season.Summer, true));                   // never in summer
        Assert.True(Weather.SeasonShare(Effects.Season.Autumn, true) < 0.2 && Weather.SeasonShare(Effects.Season.Spring, true) > 0);
        Assert.Equal(Weather.Kind.Snow, Weather.Pick(Effects.Season.Winter, s, 0.9));
        Assert.Null(Weather.Pick(Effects.Season.Summer, s, 0));
        Assert.True(Weather.Pick(Effects.Season.Autumn, s, 0.5) is null && Weather.Pick(Effects.Season.Autumn, s, 0.01) == Weather.Kind.Snow);
        // Not following the season, snow comes in summer too.
        Assert.Equal(Weather.Kind.Snow, Weather.Pick(Effects.Season.Summer, s with { FollowSeason = false }, 0.9));
        Assert.Equal(new[] { Weather.Kind.Snow }, Weather.Kinds);
    }

    [Fact]
    public void SnowSwitchedOffNeverComes()
    {
        Assert.Null(Weather.Pick(Effects.Season.Winter, new Weather.Switches { Enabled = false }, 0.3));
        Assert.False(new Weather.Switches { Enabled = false }.Allows(Weather.Kind.Snow));
        Assert.True(Weather.Chance(10, Weather.Frequency.Often) > Weather.Chance(10, Weather.Frequency.Rarely));
    }

    // MARK: A spell

    [Fact]
    public void ASpellComesInStaysAndEasesOffSlowly()
    {
        var spell = new Weather.Spell(Weather.Kind.Snow, 60);
        spell.Update(3);
        Assert.InRange(spell.Intensity, 0.4, 0.6);
        spell.Update(10);
        Assert.True(spell.Intensity == 1 && !spell.IsEasing);
        spell.Ease();
        spell.Update(0.1);
        Assert.True(spell.Intensity > 0.9 && spell.IsEasing && !spell.IsOver);
        spell.Update(Weather.Spell.EaseOff / 2);
        Assert.InRange(spell.Intensity, 0.3, 0.7);
        spell.Update(Weather.Spell.EaseOff);
        Assert.True(spell.IsOver);
        var timed = new Weather.Spell(Weather.Kind.Snow, 30);
        timed.Update(31);
        Assert.True(timed.IsEasing);
    }

    // MARK: Snow piles

    [Fact]
    public void ThePileGrowsToItsCapAndMelts()
    {
        var pile = new Weather.Pile(40, Weather.BottomCap(Weather.Level.Medium));
        for (int i = 0; i < 1000; i++) pile.Grow(0.1);
        Assert.Equal(Weather.BottomCap(Weather.Level.Medium), pile.Deepest);
        Assert.Equal(pile.Cap, pile.Average, 9);
        for (int x = 0; x < 40; x++) pile.Land(x, 3);
        Assert.True(pile.Deepest <= pile.Cap);
        pile.Melt(2);
        Assert.Equal(pile.Cap - 2, pile.Deepest, 9);
        pile.Melt(100);
        Assert.True(pile.IsEmpty);
        Assert.True(Weather.BottomCap(Weather.Level.Low) < Weather.BottomCap(Weather.Level.Medium) && Weather.BottomCap(Weather.Level.Medium) < Weather.BottomCap(Weather.Level.High));
        Assert.True(Weather.WindowCap(Weather.Level.Medium) < Weather.BottomCap(Weather.Level.Medium));
    }

    [Fact]
    public void FlakesHeapUpAndSlideOffASteepColumn()
    {
        var pile = new Weather.Pile(9, 20);
        for (int i = 0; i < 20; i++) pile.Land(4, 1);
        Assert.True(pile.Height(4) > pile.Height(0));
        for (int x = 1; x < 9; x++) Assert.True(Math.Abs(pile.Height(x) - pile.Height(x - 1)) <= 2.5);
    }

    [Fact]
    public void AFootprintIsADent()
    {
        var pile = new Weather.Pile(10, 8);
        pile.Grow(6);
        pile.Step(4);
        Assert.True(pile.Height(4) == 5 && pile.Height(5) == 5 && pile.Height(3) == 6);
    }

    [Fact]
    public void WadingInDeepSnowIsSlower()
    {
        Assert.Equal(1, Weather.Wading(0, 8));
        Assert.Equal(0.5, Weather.Wading(8, 8));
        Assert.Equal(0.75, Weather.Wading(4, 8));
    }

    static readonly Weather.Switches On = new();

    static void Step(Weather.Sky sky, double dt, Weather.Kind? kind, double intensity, Weather.Switches? s = null, bool windowTops = true, bool reduced = false) =>
        sky.Update(dt, kind, intensity, (s ?? On) with { WindowTops = windowTops, ReduceMotion = reduced });

    /// <summary>A monitor the size the counts are for: 1512 × 982 points at two points a pixel.</summary>
    static Weather.Sky Monitor(double seed = 3) => new((int)Weather.ReferenceWidth, 491, Weather.Level.Medium, seed);

    /// <summary><paramref name="seconds"/> of <paramref name="kind"/> (or the winter's <paramref name="light"/> snow) at full
    /// intensity, a frame at a time.</summary>
    static void Run(Weather.Sky sky, Weather.Kind? kind, double seconds, Weather.Switches? s = null, Weather.Light? light = null)
    {
        for (int i = 0; i < (int)(seconds * 30); i++) sky.Update(1.0 / 30, kind, kind is null ? 0 : 1, s ?? On, light);
    }

    static bool IsFalling(FXParticles.P p) => p.K is FXKind.Flake;

    // MARK: Falling from the top, sparse

    [Fact]
    public void EverythingIsBornAboveTheTopEdgeAndFallsTheWholeHeight()
    {
        var sky = Monitor();
        Run(sky, Weather.Kind.Snow, 40);
        Assert.True(sky.SpawnTop < 0, $"snow is born above the top edge, not part way down: row {sky.SpawnTop}");
        Assert.True(sky.Falling > 0);
        Assert.True(sky.Particles.List.Any(p => p.Y > 491 * 0.66 && IsFalling(p)), "snow reaches the bottom");
        var light = Monitor();
        Run(light, null, 60, light: new Weather.Light(10));
        Assert.True(light.SpawnTop < 0, "the winter snow too");
        Assert.True(light.Particles.List.Any(p => p.Y > 491 * 0.66), "the winter snow falls the whole height");
        Assert.True(light.Bottom.IsEmpty, "the light snow never piles up");
    }

    /// <summary>The defaults are a sparse few: about two dozen flakes on a whole monitor at once (they were 1169).</summary>
    [Fact]
    public void TheDefaultsAreVerySparse()
    {
        Assert.True(Weather.DefaultSnowCount == 24 && new Weather.Switches().SnowCount == 24);
        var sky = Monitor();
        // Long enough for snow (about 30 s top to bottom) to settle to its steady number.
        Run(sky, Weather.Kind.Snow, 70);
        Assert.True(sky.Falling is >= 12 and <= 40, $"snow: {sky.Falling} on screen at once");
        var light = Monitor();
        Run(light, null, 70, light: new Weather.Light(10));
        Assert.True(light.Falling is >= 4 and <= 18, $"the winter snow: {light.Falling}");
    }

    [Fact]
    public void MoreAtOnceAndFasterAreTheirSettings()
    {
        Weather.Sky a = Monitor(), b = Monitor();
        Run(a, Weather.Kind.Snow, 70);
        Run(b, Weather.Kind.Snow, 70, On with { SnowCount = 120 });
        Assert.True(b.Falling > a.Falling * 3);
        Assert.Equal(2 * Weather.Sky.SnowFall(On), Weather.Sky.SnowFall(On with { SnowSpeed = 2 }));
        var c = Monitor();
        Run(c, Weather.Kind.Snow, 40, On with { FlakeSize = Weather.FlakeSize.Large });
        var share = (double)c.Particles.List.Count(p => p.K == FXKind.Flake && p.Size > 1) / Math.Max(1, c.Falling);
        Assert.True(share > 0.4, "large flakes: most of them big");
        var d = Monitor();
        Run(d, Weather.Kind.Snow, 40, On with { FlakeSize = Weather.FlakeSize.Small });
        Assert.DoesNotContain(d.Particles.List, p => p.K == FXKind.Flake && p.Size > 1);
    }

    [Fact]
    public void EachSwitchTurnsItsPartOff()
    {
        var a = Monitor();
        a.SetLedges(new Dictionary<int, Weather.Ledge> { [1] = new(100, 200, Enumerable.Repeat(true, 200).ToArray()) }, Weather.Level.Medium);
        Run(a, Weather.Kind.Snow, 40, On with { SnowPiles = false });
        Assert.True(a.Bottom.IsEmpty && a.LedgePile(1)?.IsEmpty == true, "snow that does not pile up");
        Assert.True(On.Allows(Weather.Kind.Snow) && !(On with { Enabled = false }).Allows(Weather.Kind.Snow));
    }

    [Fact]
    public void ClearingTakesEverythingAtOnce()
    {
        var sky = Monitor();
        Run(sky, Weather.Kind.Snow, 30);
        sky.FillBottom(4);
        Assert.False(sky.IsEmpty);
        sky.ClearAll();
        Assert.True(sky.IsEmpty);
    }

    [Fact]
    public void AStopEndsTheAmbientPeriodNotTheNext()
    {
        // Out a minute in every ten: periods count from launch.
        Assert.Equal(0, Effects.AmbientPeriod(590, 60, 10));
        Assert.Equal(1, Effects.AmbientPeriod(610, 60, 10));
        Assert.Equal(2, Effects.AmbientPeriod(1210, 60, 10));
    }

    [Fact]
    public void TheSkyPilesSnowOnTheBottomAndOnWindowTopsAndDropsIt()
    {
        var sky = new Weather.Sky(120, 80, Weather.Level.Medium, 3);
        sky.SetLedges(new Dictionary<int, Weather.Ledge> { [7] = new(20, 40, Enumerable.Repeat(true, 60).ToArray()) }, Weather.Level.Medium);
        for (int i = 0; i < 30 * 120; i++) Step(sky, 1.0 / 30, Weather.Kind.Snow, 1);
        Assert.True(sky.Bottom.Average > 4);
        Assert.True((sky.LedgePile(7)?.Average ?? 0) > 2);
        Assert.True(sky.Bottom.Deepest <= Weather.BottomCap(Weather.Level.Medium));
        var flakes = 0;
        sky.OnShower = (_, n) => flakes = n;
        sky.SetLedges(new Dictionary<int, Weather.Ledge> { [7] = new(50, 40, Enumerable.Repeat(true, 60).ToArray()) }, Weather.Level.Medium);
        Assert.True(flakes > 20);
        Assert.Equal(0, sky.LedgePile(7)?.Average ?? 1);
        sky.FillLedges(3);
        Step(sky, 0.1, Weather.Kind.Snow, 1, windowTops: false);
        Assert.True(sky.LedgePile(7)?.IsEmpty);
        var before = sky.Bottom.Average;
        Step(sky, 10, null, 0);
        Assert.True(sky.Bottom.Average < before && sky.Bottom.Average > before - 1);
        for (int i = 0; i < 100; i++) Step(sky, 10, null, 0);
        Assert.True(sky.Bottom.IsEmpty);
    }

    [Fact]
    public void ReduceMotionHalvesTheParticles()
    {
        int Count(bool reduced)
        {
            var sky = Monitor(9);
            for (int i = 0; i < 30 * 20; i++) Step(sky, 1.0 / 30, Weather.Kind.Snow, 1, On with { SnowCount = 300 }, reduced: reduced);
            return sky.Particles.Count;
        }
        int full = Count(false), half = Count(true);
        Assert.True(half < full * 2 / 3 && half > full / 3);
    }

    // MARK: Props and lines

    [Fact]
    public void ThePropsAreDrawnInBlockysStyle()
    {
        foreach (var art in new[] { Weather.Snowman(), Weather.Snowball(), Weather.Sun() })
        {
            Assert.Contains(art.Pixels, p => p != 0);
            var rgba = art.Rgba;
            for (int i = 3; i < rgba.Length; i += 4) Assert.True(rgba[i] == 0 || rgba[i] == 255);
        }
        Assert.Equal(Weather.Snowman().Pixels, Weather.Icon(Weather.Kind.Snow).Pixels);
        Assert.Equal(Weather.Sun().Pixels, Weather.Icon(null).Pixels);
    }

    static readonly string[] Cast = { "Blocky", "Pip", "Mortimer", "Zed", "Dot", "Ruth", "Whiskers", "Mittens", "Sir Pounce", "Hopper", "Mossy", "Croak",
                                      "Boo", "Wisp", "Sheet", "Morel", "Puff", "Cap", "Unit 7", "Sprocket", "Glitch", "Goop", "Puddle", "Blorp",
                                      "Spike", "Wedge", "Delta", "Prickles", "Saguaro", "Tumble", "Click", "Scarab", "Crumb", "Shard", "Quartz", "Prism",
                                      "Sprout", "Fern", "Bud" };

    [Fact]
    public void EveryCharacterHasItsOwnWeatherLinesInEveryLanguage()
    {
        foreach (var l in new[] { Language.English, Language.Russian })
        {
            var table = Weather.LinesIn(l);
            Assert.Equal(Cast.OrderBy(n => n), table.Keys.OrderBy(n => n));
            var all = table.Append(new KeyValuePair<string, IReadOnlyDictionary<string, IReadOnlyList<string>>>("anyone", Weather.AnyoneIn(l)));
            foreach (var (name, lines) in all)
            {
                foreach (var kind in Weather.LineKinds) Assert.True(lines.TryGetValue(kind, out var pool) && pool.Count > 0, $"{l} {name} has no {kind} line");
                foreach (var gone in new[] { "rain", "share", "soaked", "wind", "insideOut", "blown" }) Assert.False(lines.ContainsKey(gone), $"{l} {name} still has {gone} lines");
                foreach (var kind in new[] { "throw", "hit" })
                    foreach (var line in lines[kind]) Assert.Equal(2, line.Split("{friend}").Length);
            }
        }
        Assert.NotEqual(Weather.LinesIn(Language.English)["Zed"]["snow"], Weather.LinesIn(Language.Russian)["Zed"]["snow"]);    // from ru.json
        var rng = new Random(4);
        var line2 = Weather.Line("Blocky", "throw", "Boo", rng);
        Assert.True(line2.Contains("Boo") && !line2.Contains("{friend}"));
        Assert.NotEmpty(Weather.Line("Someone New", "cold", "", rng));
        Languages.With(Language.Russian, () =>
            Assert.Matches("[а-яА-Я]", Weather.Line("Unit 7", "snow", "", new Random(4))));
    }
}
