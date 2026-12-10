using System.Text.Json;
using Ledgelings.Core;

namespace Ledgelings.Core.Tests;

/// <summary>Hanukkah and Christmas (SPEC §7.22), the Mac's HolidaysTests: the right days 2025–2030 from the Hebrew
/// calendar, sunset within two minutes of the published tables, Friday and Saturday, how long the candles burn, the
/// seasons, what is kept, the pictures and the words.</summary>
public class HolidaysTests
{
    private static Holidays.Place TelAviv => Place("tel-aviv");

    private static Holidays.Place Place(string id)
    {
        var c = Holidays.CityNamed(id)!;
        return new Holidays.Place(c.Latitude, c.Longitude, Holidays.Zone(c.TimeZone)!);
    }

    /// <summary>Local wall-clock time of a moment, as "HH:mm".</summary>
    private static string Clock(DateTimeOffset date, Holidays.Place p) => p.Local(date).ToString("HH:mm");

    private static int Minutes(DateTimeOffset date, Holidays.Place p)
    {
        var l = p.Local(date);
        return l.Hour * 60 + l.Minute + (l.Second >= 30 ? 1 : 0);
    }

    private static string Ymd(DateTimeOffset date, Holidays.Place p) => p.Local(date).ToString("yyyy-MM-dd");

    // MARK: The right days

    /// <summary>The evening of the first candle, as every Jewish calendar prints it.</summary>
    [Fact]
    public void FirstCandleEveningsFrom2025To2030()
    {
        var known = new Dictionary<int, string>
        {
            [2025] = "2025-12-14", [2026] = "2026-12-04", [2027] = "2027-12-24", [2028] = "2028-12-12", [2029] = "2029-12-01", [2030] = "2030-12-20",
        };
        foreach (var (year, evening) in known) Assert.Equal(evening, Ymd(Holidays.Hanukkah.FirstEvening(year, TelAviv), TelAviv));
    }

    /// <summary>Kislev is month 3 of .NET's Hebrew calendar in a leap year (5787, with Adar I and II) and a common one (5786).</summary>
    [Fact]
    public void KislevIsMonthThreeInLeapAndCommonYears()
    {
        var hebrew = new System.Globalization.HebrewCalendar();
        Assert.True(hebrew.IsLeapYear(5787));
        Assert.False(hebrew.IsLeapYear(5786));
        Assert.Equal(new DateTime(2026, 12, 5), hebrew.ToDateTime(5787, 3, 25, 0, 0, 0, 0));
        Assert.Equal(new DateTime(2025, 12, 15), hebrew.ToDateTime(5786, 3, 25, 0, 0, 0, 0));
    }

    [Fact]
    public void TheLastNightOf2026IsThe11thAndItIsOverOnThe13th()
    {
        var p = TelAviv;
        var nights = Holidays.Hanukkah.Nights(2026, p, new Holidays.CandleRules());
        Assert.Equal(8, nights.Count);
        Assert.Equal("2026-12-10", Ymd(nights[6].LightAt, p));      // the owner's 10 December is the 7th
        Assert.Equal("2026-12-11", Ymd(nights[7].LightAt, p));
        Assert.Equal("5787-7", nights[6].Key);
        var window = Holidays.Hanukkah.SetUpWindow(2026, p);
        Assert.Equal("2026-12-04", Ymd(window.From, p));
        Assert.Equal("2026-12-13", Ymd(window.Until, p));
    }

    [Fact]
    public void EachNightLightsItsOwnNumberAndTheShamash()
    {
        for (int n = 1; n <= 8; n++)
        {
            var f = Holidays.Flames.Night(n);
            Assert.True(f.Lit.Count == n && f.Shamash);
            Assert.Equal(n, Holidays.Hanukkah.LightingOrder(n).Count);
        }
        Assert.False(Holidays.Flames.Night(0).Shamash);
    }

    /// <summary>Candles are added from the right, and the newest (leftmost lit) is lit first.</summary>
    [Fact]
    public void CandlesAreAddedFromTheRightAndLitNewestFirst()
    {
        Assert.Equal(new[] { 2, 1, 0 }, Holidays.Hanukkah.LightingOrder(3));
        Assert.True(Holidays.CandleColumns[0] > Holidays.CandleColumns[1]);      // candle 0 is the rightmost on the picture
        Assert.All(Holidays.CandleColumns, c => Assert.NotEqual(Holidays.ShamashColumn, c));
    }

    // MARK: Sunset

    /// <summary>timeanddate.com's 2026 tables, to the minute; the formula is within two.</summary>
    [Theory]
    [InlineData("tel-aviv", 2026, 12, 10, "16:36")]
    [InlineData("jerusalem", 2026, 12, 4, "16:34")]
    [InlineData("new-york", 2026, 6, 21, "20:30")]
    [InlineData("london", 2026, 12, 21, "15:53")]
    [InlineData("sydney", 2026, 12, 21, "20:05")]
    [InlineData("moscow", 2026, 12, 10, "15:56")]
    public void SunsetMatchesPublishedTables(string id, int y, int m, int d, string published)
    {
        var p = Place(id);
        var sunset = p.Sunset(p.Day(y, m, d));
        var parts = published.Split(':').Select(int.Parse).ToArray();
        var off = Minutes(sunset, p) - (parts[0] * 60 + parts[1]);
        Assert.True(Math.Abs(off) <= 2, $"{id}: {Clock(sunset, p)} against {published}");
    }

    [Fact]
    public void SunsetIsNullInsideThePolarNight()
    {
        Assert.Null(Holidays.Sun.Sunset(2026, 12, 21, 78.2, 15.6));
        // The place still gives an hour to light at.
        var svalbard = new Holidays.Place(78.2, 15.6, Holidays.Zone("Europe/Oslo")!);
        Assert.Equal("17:00", Clock(svalbard.Sunset(svalbard.Day(2026, 12, 21)), svalbard));
    }

    [Fact]
    public void FridayIsEarlierAndSaturdayAfterDark()
    {
        var p = TelAviv;
        // 2026: night 1 is Friday 4 December, night 2 Saturday 5 December.
        var friday = Holidays.Hanukkah.LightingTime(1, 2026, p);
        var saturday = Holidays.Hanukkah.LightingTime(2, 2026, p);
        Assert.Equal(DayOfWeek.Friday, p.Weekday(friday));
        Assert.True(Math.Abs((friday - p.Sunset(friday)).TotalSeconds + Holidays.Hanukkah.FridayEarly) < 1);
        Assert.True(Math.Abs((saturday - p.Sunset(saturday)).TotalSeconds - Holidays.Hanukkah.SaturdayLate) < 1);
        var thursday = Holidays.Hanukkah.LightingTime(7, 2026, p);
        Assert.True(Math.Abs((thursday - p.Sunset(thursday)).TotalSeconds) < 1);
    }

    // MARK: Burning

    [Fact]
    public void CandlesBurnUntilTheHourOrForAWhileButAtLeastHalfAnHour()
    {
        var p = TelAviv;
        var until = Holidays.Hanukkah.NightOf(7, 2026, p, new Holidays.CandleRules(Holidays.Burn.UntilHour, 23));
        Assert.Equal("23:00", Clock(until.OutAt, p));
        var late = Holidays.Hanukkah.NightOf(7, 2026, p, new Holidays.CandleRules(Holidays.Burn.UntilHour, 25));
        Assert.True(Ymd(late.OutAt, p) == "2026-12-11" && Clock(late.OutAt, p) == "01:00");
        var shortOne = Holidays.Hanukkah.NightOf(7, 2026, p, new Holidays.CandleRules(Holidays.Burn.UntilHour, 16.75));
        Assert.Equal(Holidays.CandleRules.Shortest, (shortOne.OutAt - shortOne.LightAt).TotalSeconds, 3);
        var forAWhile = Holidays.Hanukkah.NightOf(7, 2026, p, new Holidays.CandleRules(Holidays.Burn.ForMinutes, Minutes: 90));
        Assert.Equal(90 * 60, (forAWhile.OutAt - forAWhile.LightAt).TotalSeconds, 3);
    }

    /// <summary>A launch in the middle of the evening finds tonight's candles burning; before sunset and after they go out, none.</summary>
    [Fact]
    public void BurningAtAMomentFindsTheRightNight()
    {
        var p = TelAviv;
        var rules = new Holidays.CandleRules();
        Assert.Equal(7, Holidays.Hanukkah.Burning(p.At(19.5, p.Day(2026, 12, 10)), p, rules)?.Number);
        Assert.Null(Holidays.Hanukkah.Burning(p.At(15, p.Day(2026, 12, 10)), p, rules));
        Assert.Null(Holidays.Hanukkah.Burning(p.At(23.5, p.Day(2026, 12, 10)), p, rules));
        Assert.Null(Holidays.Hanukkah.Burning(p.At(19, p.Day(2026, 12, 12)), p, rules));
        // 2027 runs over New Year: night 8 is on 31 December, lit in 2027's season.
        var eight = Holidays.Hanukkah.Burning(p.At(19, p.Day(2027, 12, 31)), p, rules);
        Assert.True(eight?.Number == 8 && eight.HebrewYear == 5788);
        Assert.Equal(7, Holidays.Hanukkah.Next(p.At(12, p.Day(2026, 12, 10)), p, rules).Number);
        Assert.Equal("5788-1", Holidays.Hanukkah.Next(p.At(12, p.Day(2026, 12, 20)), p, rules).Key);
    }

    [Fact]
    public void TheSeasonTurnsAtTheFirstEvening()
    {
        var p = TelAviv;
        Assert.Equal(5786, Holidays.Hanukkah.Season(p.Day(2026, 12, 3), p));
        Assert.Equal(5787, Holidays.Hanukkah.Season(p.Day(2026, 12, 4), p));
        Assert.Equal(5787, Holidays.Hanukkah.Season(p.Day(2027, 6, 1), p));
        Assert.True(Holidays.Hanukkah.IsSetUpTime(p.Day(2026, 12, 10), p));
        Assert.False(Holidays.Hanukkah.IsSetUpTime(p.Day(2026, 12, 14), p));
        Assert.False(Holidays.Hanukkah.IsSetUpTime(p.Day(2027, 6, 1), p));
    }

    // MARK: Christmas

    [Fact]
    public void TheTreeGoesUpOnItsDayAndComesDownOnlyWhenAsked()
    {
        var p = Place("london");
        var rules = new Holidays.TreeRules();
        Assert.False(Holidays.Christmas.IsSetUpTime(p.Day(2026, 11, 30), rules, p));
        Assert.True(Holidays.Christmas.IsSetUpTime(p.Day(2026, 12, 1), rules, p));
        Assert.True(Holidays.Christmas.IsSetUpTime(p.Day(2027, 1, 6), rules, p));
        Assert.False(Holidays.Christmas.IsSetUpTime(p.Day(2027, 1, 7), rules, p));
        Assert.Equal(2026, Holidays.Christmas.Season(p.Day(2027, 1, 3), rules, p));
        Assert.False(Holidays.Christmas.IsTakenDown(p.Day(2027, 3, 1), rules, p));
        var down = new Holidays.TreeRules(ComesDown: true, DownMonth: 1, DownDay: 7);
        Assert.False(Holidays.Christmas.IsTakenDown(p.Day(2027, 1, 6), down, p));
        Assert.True(Holidays.Christmas.IsTakenDown(p.Day(2027, 1, 7), down, p));
        Assert.True(Holidays.Christmas.IsPresentsDay(p.Day(2026, 12, 24), p) && Holidays.Christmas.IsPresentsDay(p.Day(2026, 12, 25), p));
        Assert.False(Holidays.Christmas.IsPresentsDay(p.Day(2026, 12, 26), p));
    }

    [Fact]
    public void TreeLightsTwinkleFromSunsetUntilTheirHour()
    {
        var p = Place("london");
        Assert.False(Holidays.Christmas.LightsOn(p.At(12, p.Day(2026, 12, 10)), 23, p));
        Assert.True(Holidays.Christmas.LightsOn(p.At(18, p.Day(2026, 12, 10)), 23, p));
        Assert.False(Holidays.Christmas.LightsOn(p.At(23.5, p.Day(2026, 12, 10)), 23, p));
        Assert.True(Holidays.Christmas.LightsOn(p.At(0.5, p.Day(2026, 12, 11)), 25, p));
    }

    // MARK: Kept

    [Fact]
    public void APutAwayPropStaysAwayThisSeasonAndComesBackNext()
    {
        var kept = new Holidays.Kept();
        Assert.False(kept.IsShown);
        kept.OutSeason = 5787;
        Assert.True(kept.IsShown && kept.IsOut(5787));
        kept.HiddenSeason = 5787;
        Assert.True(!kept.IsShown && !kept.IsOut(5787));
        kept.OutSeason = 5788;
        Assert.True(kept.IsShown);
        var book = new Holidays.Book();
        book[Holidays.Prop.Tree].X = 12;
        Assert.Equal(12, book.Tree.X);
        var dir = Path.Combine(Path.GetTempPath(), "ledgelings-hol-" + Guid.NewGuid());
        try
        {
            var store = new Holidays.Store(dir);
            book.Hanukkiah = kept;
            book.LitNight = "5787-7";
            store.Save(book);
            Assert.True(store.Load().Same(book));
            // The Mac's shape: camelCase, nothing written for what is unset, so one file reads the same on both.
            using var json = JsonDocument.Parse(File.ReadAllText(store.File));
            var root = json.RootElement;
            Assert.Equal(5788, root.GetProperty("hanukkiah").GetProperty("outSeason").GetInt32());
            Assert.Equal(5787, root.GetProperty("hanukkiah").GetProperty("hiddenSeason").GetInt32());
            Assert.Equal("5787-7", root.GetProperty("litNight").GetString());
            Assert.False(root.GetProperty("tree").TryGetProperty("outSeason", out _));
            Assert.False(root.GetProperty("hanukkiah").TryGetProperty("isShown", out _));
            // As the Mac writes it.
            File.WriteAllText(store.File, "{\n  \"hanukkiah\" : {\n    \"outSeason\" : 5787,\n    \"x\" : 432,\n    \"y\" : 0\n  },\n  \"litNight\" : \"5787-3\",\n  \"tree\" : {\n\n  }\n}");
            var mac = store.Load();
            Assert.True(mac.Hanukkiah.IsOut(5787) && mac.Hanukkiah.X == 432 && mac.LitNight == "5787-3" && !mac.Tree.IsShown);
        }
        finally { if (Directory.Exists(dir)) Directory.Delete(dir, true); }
    }

    [Fact]
    public void TheTimeZoneGuessesTheCity()
    {
        Assert.Equal("tel-aviv", Holidays.GuessCity(Holidays.Zone("Asia/Jerusalem")!).Id);
        Assert.Equal("moscow", Holidays.GuessCity(Holidays.Zone("Europe/Moscow")!).Id);
        Assert.Equal("los-angeles", Holidays.GuessCity(Holidays.Zone("America/Los_Angeles")!).Id);
        Assert.Equal("kyiv", Holidays.GuessCity(Holidays.Zone("Europe/Kiev")!).Id);
        // Windows names its zones its own way.
        Assert.Equal("tel-aviv", Holidays.GuessCity(Holidays.Zone("Israel Standard Time")!).Id);
        Assert.Equal("london", Holidays.GuessCity(Holidays.Zone("GMT Standard Time")!).Id);
    }

    // MARK: Pictures and words

    private static bool Same(Weather.Art a, Weather.Art b) => a.W == b.W && a.H == b.H && a.Pixels.SequenceEqual(b.Pixels);

    [Fact]
    public void PicturesAreDrawnInBlockysWay()
    {
        var dark = Holidays.Hanukkiah();
        var lit = Holidays.Hanukkiah(Holidays.Flames.Night(8));
        Assert.True(dark.W == Holidays.HanukkiahSize.W && dark.H == Holidays.HanukkiahSize.H);
        Assert.False(Same(dark, lit));
        // Flickering changes the flames' pixels, not the metal.
        Assert.False(Same(Holidays.Hanukkiah(Holidays.Flames.Night(3, 0)), Holidays.Hanukkiah(Holidays.Flames.Night(3, 1))));
        var bare = Holidays.Tree(new Holidays.Dress(Stage: 0));
        var dressed = Holidays.Tree(new Holidays.Dress(Stage: 2, LightsOn: true));
        Assert.False(Same(bare, dressed));
        Assert.True(bare.W == Holidays.TreeSize.W && bare.H == Holidays.TreeSize.H);
        Assert.False(Same(Holidays.Tree(new Holidays.Dress(LightsOn: true, Step: 0)), Holidays.Tree(new Holidays.Dress(LightsOn: true, Step: 1))));
        Assert.False(Same(Holidays.Tree(new Holidays.Dress(Presents: true)), Holidays.Tree(new Holidays.Dress(Presents: false))));
        // Blocky's outline: the foot's corner is the gold's dark tint, its inside the gold.
        var gold = Ledgelings.Core.PixelFX.FX.Hex("#e0a72c");
        Assert.Equal(Ledgelings.Core.PixelFX.FX.Scale(gold, 0.45), dark.At(6, 25));
        Assert.Equal(0u, dark.At(0, 0));
    }

    [Fact]
    public void EveryCharacterHasItsOwnHolidayLinesInBothLanguages()
    {
        var english = Holidays.EnglishLines;
        var russian = Shared.In(Language.Russian)!.HolidayLines;
        Assert.True(english.Count >= 39);
        foreach (var (name, lines) in english)
            foreach (var kind in new[] { "hanukkiah", "light", "tree", "presents" })
                Assert.True(lines.TryGetValue(kind, out var l) && l.Count > 0, $"{name} {kind}");
        foreach (var (name, lines) in russian)
            foreach (var kind in new[] { "hanukkiah", "light", "tree", "presents" })
                Assert.True(lines.TryGetValue(kind, out var l) && l.Length > 0, $"ru {name} {kind}");
        Assert.Equal(english.Keys.OrderBy(k => k), russian.Keys.OrderBy(k => k));
        Assert.All(Holidays.LineKinds, k => Assert.True(Holidays.EnglishAnyone.ContainsKey(k) && Shared.In(Language.Russian)!.HolidayAnyone.ContainsKey(k), k));
        var rng = new Random(3);
        Assert.NotEqual("", Holidays.Line("Blocky", "light", rng));
        Assert.NotEqual("", Holidays.Line("Someone New", "gather", rng));
        Assert.NotEqual(Holidays.LinesIn(Language.English)["Zed"]["light"], Holidays.LinesIn(Language.Russian)["Zed"]["light"]);    // from ru.json
        var ru = Languages.With(Language.Russian, () => Holidays.Line("Blocky", "tree", rng));
        Assert.Contains(ru, Shared.In(Language.Russian)!.HolidayLines["Blocky"]["tree"].Select(l => CursorMoods.Current.Adjust(l)));
    }

    [Fact]
    public void TheCitiesAndTheBurnReadInRussian()
    {
        Languages.With(Language.Russian, () =>
        {
            Assert.Equal("Тель-Авив", Holidays.CityNamed("tel-aviv")!.Title);
            Assert.Equal("До часа", Holidays.Burn.UntilHour.Title());
            Assert.All(Holidays.Cities, c => Assert.NotEqual(c.Name, c.Title));
        });
        Assert.Equal(Holidays.Burn.ForMinutes, Holidays.BurnNamed("forMinutes"));
        Assert.Null(Holidays.BurnNamed("forever"));
        Assert.All(Holidays.Cities, c => Assert.NotNull(Holidays.Zone(c.TimeZone)));
    }
}
