using System.Globalization;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace Ledgelings.Core;

/// <summary>
/// Hanukkah and Christmas (SPEC §7.22), the Mac's <c>Holidays.swift</c>: the creatures carry out a hanukkiah and light
/// it at local sunset on each night of Hanukkah, and put up a Christmas tree whose lights twinkle in the evening. Both
/// stay where they are until the owner puts them away. Everything here is pure: the date, the place and the clock come
/// in. A moment is a <see cref="DateTimeOffset"/>; the place's time zone decides what "today" is.
/// </summary>
public static partial class Holidays
{
    /// <summary>The two props.</summary>
    public enum Prop { Hanukkiah, Tree }

    public static readonly IReadOnlyList<Prop> Props = new[] { Prop.Hanukkiah, Prop.Tree };

    /// <summary>The Mac's name for it (<c>hanukkiah</c>, <c>tree</c>), for the trace.</summary>
    public static string Code(this Prop prop) => prop == Prop.Hanukkiah ? "hanukkiah" : "tree";

    // MARK: Places

    /// <summary>A city to take the sunset from: its latitude (north positive), longitude (east positive) and the IANA
    /// time zone it keeps, which is how the computer's own zone guesses it.</summary>
    public sealed record City(string Id, string Name, double Latitude, double Longitude, string TimeZone)
    {
        /// <summary>Its name in the app's language.</summary>
        public string Title => L10n.Tr(Name);
    }

    /// <summary>The city picker's "Other": latitude and longitude typed by hand.</summary>
    public const string CustomCity = "custom";

    /// <summary>The picker's cities, in the order they are listed. The first with a time zone is that zone's guess
    /// (Tel Aviv before Jerusalem for Asia/Jerusalem).</summary>
    public static readonly IReadOnlyList<City> Cities = new City[]
    {
        new("tel-aviv", "Tel Aviv", 32.0853, 34.7818, "Asia/Jerusalem"),
        new("jerusalem", "Jerusalem", 31.7683, 35.2137, "Asia/Jerusalem"),
        new("haifa", "Haifa", 32.7940, 34.9896, "Asia/Jerusalem"),
        new("eilat", "Eilat", 29.5577, 34.9519, "Asia/Jerusalem"),
        new("moscow", "Moscow", 55.7558, 37.6173, "Europe/Moscow"),
        new("saint-petersburg", "Saint Petersburg", 59.9311, 30.3609, "Europe/Moscow"),
        new("kyiv", "Kyiv", 50.4501, 30.5234, "Europe/Kyiv"),
        new("minsk", "Minsk", 53.9006, 27.5590, "Europe/Minsk"),
        new("london", "London", 51.5072, -0.1276, "Europe/London"),
        new("paris", "Paris", 48.8566, 2.3522, "Europe/Paris"),
        new("berlin", "Berlin", 52.5200, 13.4050, "Europe/Berlin"),
        new("amsterdam", "Amsterdam", 52.3676, 4.9041, "Europe/Amsterdam"),
        new("rome", "Rome", 41.9028, 12.4964, "Europe/Rome"),
        new("madrid", "Madrid", 40.4168, -3.7038, "Europe/Madrid"),
        new("warsaw", "Warsaw", 52.2297, 21.0122, "Europe/Warsaw"),
        new("prague", "Prague", 50.0755, 14.4378, "Europe/Prague"),
        new("vienna", "Vienna", 48.2082, 16.3738, "Europe/Vienna"),
        new("reykjavik", "Reykjavik", 64.1466, -21.9426, "Atlantic/Reykjavik"),
        new("istanbul", "Istanbul", 41.0082, 28.9784, "Europe/Istanbul"),
        new("tbilisi", "Tbilisi", 41.7151, 44.8271, "Asia/Tbilisi"),
        new("almaty", "Almaty", 43.2220, 76.8512, "Asia/Almaty"),
        new("dubai", "Dubai", 25.2048, 55.2708, "Asia/Dubai"),
        new("mumbai", "Mumbai", 19.0760, 72.8777, "Asia/Kolkata"),
        new("singapore", "Singapore", 1.3521, 103.8198, "Asia/Singapore"),
        new("tokyo", "Tokyo", 35.6762, 139.6503, "Asia/Tokyo"),
        new("sydney", "Sydney", -33.8688, 151.2093, "Australia/Sydney"),
        new("melbourne", "Melbourne", -37.8136, 144.9631, "Australia/Melbourne"),
        new("johannesburg", "Johannesburg", -26.2041, 28.0473, "Africa/Johannesburg"),
        new("new-york", "New York", 40.7128, -74.0060, "America/New_York"),
        new("toronto", "Toronto", 43.6532, -79.3832, "America/Toronto"),
        new("miami", "Miami", 25.7617, -80.1918, "America/New_York"),
        new("chicago", "Chicago", 41.8781, -87.6298, "America/Chicago"),
        new("denver", "Denver", 39.7392, -104.9903, "America/Denver"),
        new("los-angeles", "Los Angeles", 34.0522, -118.2437, "America/Los_Angeles"),
        new("mexico-city", "Mexico City", 19.4326, -99.1332, "America/Mexico_City"),
        new("sao-paulo", "São Paulo", -23.5505, -46.6333, "America/Sao_Paulo"),
        new("buenos-aires", "Buenos Aires", -34.6037, -58.3816, "America/Argentina/Buenos_Aires"),
    };

    public static City? CityNamed(string id) => Cities.FirstOrDefault(c => c.Id == id);

    /// <summary>A zone by its IANA id (or a Windows id), or null when this computer does not know it.</summary>
    public static TimeZoneInfo? Zone(string id)
    {
        try { return TimeZoneInfo.FindSystemTimeZoneById(id); }
        catch (Exception e) when (e is TimeZoneNotFoundException or InvalidTimeZoneException) { return null; }
    }

    /// <summary>The zone's IANA id: Windows names its zones its own way ("Israel Standard Time").</summary>
    public static string IanaId(TimeZoneInfo zone)
    {
        if (zone.HasIanaId) return zone.Id;
        return TimeZoneInfo.TryConvertWindowsIdToIanaId(zone.Id, out var iana) ? iana : zone.Id;
    }

    /// <summary>The city a computer in this time zone most likely sits in: the first listed with the same zone, else the
    /// first with the same offset from UTC at <paramref name="at"/>, else London.</summary>
    public static City GuessCity(TimeZoneInfo zone, DateTimeOffset? at = null)
    {
        var aliases = new Dictionary<string, string> { ["Europe/Kiev"] = "Europe/Kyiv", ["Asia/Tel_Aviv"] = "Asia/Jerusalem", ["Asia/Calcutta"] = "Asia/Kolkata" };
        var iana = IanaId(zone);
        var id = aliases.GetValueOrDefault(iana, iana);
        if (Cities.FirstOrDefault(c => c.TimeZone == id) is { } same) return same;
        var when = at ?? DateTimeOffset.UtcNow;
        var offset = zone.GetUtcOffset(when);
        if (Cities.FirstOrDefault(c => Zone(c.TimeZone) is { } z && z.GetUtcOffset(when) == offset) is { } near) return near;
        return CityNamed("london")!;
    }

    // MARK: The sun

    /// <summary>Sunrise and sunset by the NOAA solar formula (the one in NOAA's solar calculator spreadsheet), with no
    /// network: good to about a minute away from the poles.</summary>
    public static class Sun
    {
        /// <summary>Sunset on this civil day at this place, as a moment. Null where the sun does not set or rise that day
        /// (inside the polar circles).</summary>
        public static DateTimeOffset? Sunset(int year, int month, int day, double latitude, double longitude) =>
            Event(year, month, day, latitude, longitude, rising: false);

        public static DateTimeOffset? Sunrise(int year, int month, int day, double latitude, double longitude) =>
            Event(year, month, day, latitude, longitude, rising: true);

        internal static DateTimeOffset? Event(int year, int month, int day, double latitude, double longitude, bool rising)
        {
            var midnight = JulianDay(year, month, day);        // 0h UTC of that date
            // Start at the place's solar noon, then refine at the event itself twice.
            var minutes = 720 - 4 * longitude;
            for (int k = 0; k < 3; k++)
            {
                var t = (midnight + minutes / 1440 - 2451545) / 36525;
                var (decl, eqTime) = Solar(t);
                var lat = latitude * Math.PI / 180;
                var cosHA = Math.Cos(90.833 * Math.PI / 180) / (Math.Cos(lat) * Math.Cos(decl)) - Math.Tan(lat) * Math.Tan(decl);
                if (cosHA < -1 || cosHA > 1) return null;
                var ha = Math.Acos(cosHA) * 180 / Math.PI;
                minutes = 720 - 4 * longitude - eqTime + (rising ? -4 * ha : 4 * ha);
            }
            // Julian day 2440587.5 is 1970-01-01 0h UTC.
            var seconds = (midnight - 2440587.5) * 86400 + minutes * 60;
            return DateTimeOffset.UnixEpoch.AddTicks((long)Math.Round(seconds * TimeSpan.TicksPerSecond));
        }

        /// <summary>The Julian day at 0h UTC of a Gregorian date.</summary>
        internal static double JulianDay(int year, int month, int day)
        {
            int y = year, m = month;
            if (m <= 2) { y -= 1; m += 12; }
            int a = y / 100, b = 2 - a + a / 4;
            return (int)(365.25 * (y + 4716)) + (int)(30.6001 * (m + 1)) + day + b - 1524.5;
        }

        /// <summary>The sun's declination (radians) and the equation of time (minutes), <paramref name="t"/> Julian
        /// centuries from J2000.</summary>
        internal static (double Declination, double EquationOfTime) Solar(double t)
        {
            var rad = Math.PI / 180;
            var l0 = (280.46646 + t * (36000.76983 + t * 0.0003032)) % 360;
            var m = 357.52911 + t * (35999.05029 - 0.0001537 * t);
            var e = 0.016708634 - t * (0.000042037 + 0.0000001267 * t);
            var c = Math.Sin(m * rad) * (1.914602 - t * (0.004817 + 0.000014 * t)) + Math.Sin(2 * m * rad) * (0.019993 - 0.000101 * t)
                + Math.Sin(3 * m * rad) * 0.000289;
            var omega = 125.04 - 1934.136 * t;
            var lambda = l0 + c - 0.00569 - 0.00478 * Math.Sin(omega * rad);
            var eps0 = 23 + (26 + (21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) / 60) / 60;
            var eps = eps0 + 0.00256 * Math.Cos(omega * rad);
            var decl = Math.Asin(Math.Sin(eps * rad) * Math.Sin(lambda * rad));
            var y = Math.Pow(Math.Tan(eps * rad / 2), 2);
            var eq = y * Math.Sin(2 * l0 * rad) - 2 * e * Math.Sin(m * rad) + 4 * e * y * Math.Sin(m * rad) * Math.Cos(2 * l0 * rad)
                - 0.5 * y * y * Math.Sin(4 * l0 * rad) - 1.25 * e * e * Math.Sin(2 * m * rad);
            return (decl, 4 * eq / rad);
        }
    }

    // MARK: Where and when

    /// <summary>Everything the timing needs to know about the owner's world: where they are and their time zone (which
    /// decides what "today" is).</summary>
    public sealed class Place
    {
        public double Latitude { get; }
        public double Longitude { get; }
        public TimeZoneInfo Zone { get; }

        public Place(double latitude, double longitude, TimeZoneInfo zone)
        {
            Latitude = latitude;
            Longitude = longitude;
            Zone = zone;
        }

        /// <summary>The wall clock at <paramref name="moment"/> in this place.</summary>
        public DateTime Local(DateTimeOffset moment) => TimeZoneInfo.ConvertTime(moment, Zone).DateTime;

        /// <summary>The moment the wall clock here reads <paramref name="local"/>; a time skipped by a clock change is taken
        /// an hour later, as the Mac's calendar does.</summary>
        public DateTimeOffset Moment(DateTime local)
        {
            local = DateTime.SpecifyKind(local, DateTimeKind.Unspecified);
            if (Zone.IsInvalidTime(local)) local = local.AddHours(1);
            return new DateTimeOffset(local, Zone.GetUtcOffset(local));
        }

        /// <summary>Sunset on the civil day holding <paramref name="date"/>; where the sun never sets or rises, 17:00.</summary>
        public DateTimeOffset Sunset(DateTimeOffset date)
        {
            var d = Local(date);
            return Sun.Sunset(d.Year, d.Month, d.Day, Latitude, Longitude) ?? Moment(d.Date.AddHours(17));
        }

        public DateTimeOffset Sunrise(DateTimeOffset date)
        {
            var d = Local(date);
            return Sun.Sunrise(d.Year, d.Month, d.Day, Latitude, Longitude) ?? Moment(d.Date.AddHours(8));
        }

        /// <summary>The start of a civil day.</summary>
        public DateTimeOffset Day(int year, int month, int day) => Moment(new DateTime(year, month, day));

        public DateTimeOffset StartOfDay(DateTimeOffset date) => Moment(Local(date).Date);

        /// <summary>That day at this hour; an hour past 24 is early the next morning.</summary>
        public DateTimeOffset At(double hour, DateTimeOffset date) => StartOfDay(date).AddSeconds(hour * 3600);

        /// <summary><paramref name="days"/> civil days on, the same wall-clock time.</summary>
        public DateTimeOffset AddDays(DateTimeOffset date, int days) => Moment(Local(date).AddDays(days));

        public int Year(DateTimeOffset date) => Local(date).Year;
        public DayOfWeek Weekday(DateTimeOffset date) => Local(date).DayOfWeek;
    }

    // MARK: Hanukkah

    /// <summary>How long the candles burn: until an hour of the night, or for so many minutes. Either way at least half
    /// an hour, as the custom asks.</summary>
    public enum Burn { UntilHour, ForMinutes }

    public static readonly IReadOnlyList<Burn> Burns = new[] { Burn.UntilHour, Burn.ForMinutes };

    public static string Title(this Burn burn) => burn == Burn.UntilHour ? L10n.Tr("Until an hour") : L10n.Tr("For a while");
    /// <summary>The Mac's raw value, as the settings file stores it.</summary>
    public static string Code(this Burn burn) => burn == Burn.UntilHour ? "untilHour" : "forMinutes";
    public static Burn? BurnNamed(string? code) => code switch { "untilHour" => Burn.UntilHour, "forMinutes" => Burn.ForMinutes, _ => null };

    public sealed record CandleRules(Burn Burn = Burn.UntilHour, double UntilHour = 23, double Minutes = 60)
    {
        /// <summary>Half an hour, in seconds: the shortest the candles burn.</summary>
        public const double Shortest = 30 * 60;
    }

    /// <summary>One night of Hanukkah: which (1...8), of which Hebrew year, when its candles are lit and when they go out.</summary>
    public sealed record Night(int HebrewYear, int Number, DateTimeOffset LightAt, DateTimeOffset OutAt)
    {
        /// <summary>"5787-7": the night, for remembering it was lit.</summary>
        public string Key => $"{HebrewYear}-{Number}";
    }

    public static class Hanukkah
    {
        /// <summary>The Hebrew year whose Hanukkah falls at the end of this Gregorian year: Kislev is always in the autumn
        /// after Rosh Hashanah, so the year is the Gregorian one plus 3761.</summary>
        public static int HebrewYear(int gregorianYear) => gregorianYear + 3761;

        private static readonly HebrewCalendar hebrew = new();

        /// <summary>The civil day (in the place's own zone) whose evening is night 1: the day before 25 Kislev, since the
        /// Hebrew day starts at sunset and the first candle is lit as 25 Kislev begins.</summary>
        public static DateTimeOffset FirstEvening(int gregorianYear, Place place)
        {
            // Kislev is month 3 in .NET's Hebrew calendar in every year, leap or not (Adar I and II come after it).
            var kislev25 = hebrew.ToDateTime(HebrewYear(gregorianYear), 3, 25, 0, 0, 0, 0);
            return place.AddDays(place.Day(kislev25.Year, kislev25.Month, kislev25.Day), -1);
        }

        /// <summary>When the candles of night <paramref name="n"/> (1...8) are lit: at sunset; on Friday a little before it,
        /// as Shabbat is about to begin; on Saturday once Shabbat is out, after dark.</summary>
        public static DateTimeOffset LightingTime(int n, int gregorianYear, Place place)
        {
            var evening = place.AddDays(FirstEvening(gregorianYear, place), n - 1);
            var sunset = place.Sunset(evening);
            return place.Weekday(evening) switch
            {
                DayOfWeek.Friday => sunset.AddSeconds(-FridayEarly),
                DayOfWeek.Saturday => sunset.AddSeconds(SaturdayLate),
                _ => sunset,
            };
        }

        /// <summary>Friday's candles go in twenty minutes before sunset; Saturday's forty minutes after it (seconds).</summary>
        public const double FridayEarly = 20 * 60;
        public const double SaturdayLate = 40 * 60;

        public static Night NightOf(int n, int gregorianYear, Place place, CandleRules rules)
        {
            var light = LightingTime(n, gregorianYear, place);
            var @out = rules.Burn == Burn.UntilHour ? place.At(rules.UntilHour, place.StartOfDay(light)) : light.AddSeconds(rules.Minutes * 60);
            var shortest = light.AddSeconds(CandleRules.Shortest);
            if (@out < shortest) @out = shortest;
            return new Night(HebrewYear(gregorianYear), n, light, @out);
        }

        /// <summary>The eight nights of this Gregorian year's Hanukkah.</summary>
        public static IReadOnlyList<Night> Nights(int gregorianYear, Place place, CandleRules rules) =>
            Enumerable.Range(1, 8).Select(n => NightOf(n, gregorianYear, place, rules)).ToList();

        /// <summary>The night whose candles are burning at <paramref name="date"/>, if any. Hanukkah can run over New
        /// Year, so the previous year's is looked at too.</summary>
        public static Night? Burning(DateTimeOffset date, Place place, CandleRules rules)
        {
            var year = place.Year(date);
            foreach (var y in new[] { year, year - 1 })
                if (Nights(y, place, rules).FirstOrDefault(n => n.LightAt <= date && date < n.OutAt) is { } n) return n;
            return null;
        }

        /// <summary>The next night to be lit after <paramref name="date"/> (this year's or next year's).</summary>
        public static Night Next(DateTimeOffset date, Place place, CandleRules rules)
        {
            var year = place.Year(date);
            foreach (var y in new[] { year - 1, year, year + 1 })
                if (Nights(y, place, rules).FirstOrDefault(n => n.LightAt > date) is { } n) return n;
            return NightOf(1, year + 1, place, rules);
        }

        /// <summary>The days the creatures may carry the hanukkiah out: from the morning of the first evening until the
        /// day after the eighth night (2 or 3 Tevet), when Hanukkah is over. The end is not in it.</summary>
        public static (DateTimeOffset From, DateTimeOffset Until) SetUpWindow(int gregorianYear, Place place)
        {
            var first = FirstEvening(gregorianYear, place);
            return (first, place.AddDays(first, 9));
        }

        /// <summary>Which Hanukkah <paramref name="date"/> belongs to for putting things away: the latest one whose first
        /// morning has come. The hidden state is kept per season, so next year it comes out again.</summary>
        public static int Season(DateTimeOffset date, Place place)
        {
            var year = place.Year(date);
            return date >= FirstEvening(year, place) ? HebrewYear(year) : HebrewYear(year - 1);
        }

        /// <summary>Whether the creatures should be carrying the hanukkiah out now: inside a set-up window.</summary>
        public static bool IsSetUpTime(DateTimeOffset date, Place place)
        {
            var year = place.Year(date);
            return new[] { year, year - 1 }.Any(y => SetUpWindow(y, place) is var w && w.From <= date && date < w.Until);
        }

        /// <summary>Which candles are lit when night <paramref name="night"/>'s burn: candle 0 is the rightmost, and the
        /// count grows from the right. Lighting goes newest first, so from the leftmost lit one rightwards.</summary>
        public static IReadOnlyList<int> LightingOrder(int night)
        {
            var n = Math.Max(0, Math.Min(8, night));
            return Enumerable.Range(0, n).Reverse().ToList();
        }
    }

    // MARK: Christmas

    /// <summary>When the tree goes up and, optionally, comes down.</summary>
    public sealed record TreeRules(int UpMonth = 12, int UpDay = 1, bool ComesDown = false, int DownMonth = 1, int DownDay = 7);

    public static class Christmas
    {
        /// <summary>The day the tree goes up in this year's season.</summary>
        internal static DateTimeOffset UpDay(int year, TreeRules rules, Place place) =>
            place.Day(year, rules.UpMonth, Math.Min(rules.UpDay, DateTime.DaysInMonth(year, rules.UpMonth)));

        /// <summary>The day it comes down: on or after the day it went up, so in January for a December tree.</summary>
        internal static DateTimeOffset DownDay(int season, TreeRules rules, Place place)
        {
            var up = UpDay(season, rules, place);
            var down = place.Day(season, rules.DownMonth, Math.Min(rules.DownDay, DateTime.DaysInMonth(season, rules.DownMonth)));
            if (down <= up) down = place.Moment(place.Local(down).AddYears(1));
            return down;
        }

        /// <summary>The season <paramref name="date"/> belongs to: the year of the latest going-up day that has come.</summary>
        public static int Season(DateTimeOffset date, TreeRules rules, Place place)
        {
            var year = place.Year(date);
            return date >= UpDay(year, rules, place) ? year : year - 1;
        }

        /// <summary>Whether the creatures should put the tree up now: from the day it goes up until the day it comes down,
        /// or, with no such day, until 7 January (they don't put a tree up in February).</summary>
        public static bool IsSetUpTime(DateTimeOffset date, TreeRules rules, Place place)
        {
            var s = Season(date, rules, place);
            var up = UpDay(s, rules, place);
            DateTimeOffset end;
            if (rules.ComesDown) end = DownDay(s, rules, place);
            else
            {
                var dayAfter = place.AddDays(up, 1);
                var seventh = place.Day(s + 1, 1, 7);
                end = dayAfter > seventh ? dayAfter : seventh;
            }
            return date >= up && date < end;
        }

        /// <summary>Whether the tree has come down for this season by its own end date.</summary>
        public static bool IsTakenDown(DateTimeOffset date, TreeRules rules, Place place) =>
            rules.ComesDown && date >= DownDay(Season(date, rules, place), rules, place);

        /// <summary>24 and 25 December: presents under the tree.</summary>
        public static bool IsPresentsDay(DateTimeOffset date, Place place)
        {
            var d = place.Local(date);
            return d.Month == 12 && (d.Day == 24 || d.Day == 25);
        }

        /// <summary>The tree's lights are on from sunset until <paramref name="untilHour"/> (past 24 is after midnight).</summary>
        public static bool LightsOn(DateTimeOffset date, double untilHour, Place place)
        {
            var today = place.StartOfDay(date);
            if (date >= place.Sunset(date) && date < place.At(untilHour, today)) return true;
            // After midnight, still last evening's lights.
            if (untilHour > 24) return date < place.At(untilHour - 24, today);
            return false;
        }
    }

    // MARK: What is kept

    /// <summary>Where a prop stands and whether it is out, kept on disk (<c>holidays.json</c>). <c>OutSeason</c> is the
    /// season the creatures set it up in (or the owner brought it out); <c>HiddenSeason</c> the one the owner put it away
    /// in. It shows while the two differ, so a hanukkiah left out after Hanukkah stays until the owner hides it, and next
    /// season it comes out again.</summary>
    public sealed class Kept
    {
        public int? OutSeason { get; set; }
        public int? HiddenSeason { get; set; }
        /// <summary>Its foot, in global screen points (y up): the middle of its base on the bottom edge.</summary>
        public double? X { get; set; }
        public double? Y { get; set; }

        public bool IsOut(int season) => OutSeason == season && HiddenSeason != season;
        /// <summary>Shown at all, whatever season: set up once and not put away since.</summary>
        [JsonIgnore] public bool IsShown => OutSeason is not null && OutSeason != HiddenSeason;

        public Kept Copy() => new() { OutSeason = OutSeason, HiddenSeason = HiddenSeason, X = X, Y = Y };
        public bool Same(Kept o) => OutSeason == o.OutSeason && HiddenSeason == o.HiddenSeason && X == o.X && Y == o.Y;
    }

    public sealed class Book
    {
        public Kept Hanukkiah { get; set; } = new();
        public Kept Tree { get; set; } = new();
        /// <summary>The last night whose candles were lit ("5787-7"), so a night is lit once.</summary>
        public string? LitNight { get; set; }

        public Kept this[Prop prop]
        {
            get => prop == Prop.Hanukkiah ? Hanukkiah : Tree;
            set { if (prop == Prop.Hanukkiah) Hanukkiah = value; else Tree = value; }
        }

        public Book Copy() => new() { Hanukkiah = Hanukkiah.Copy(), Tree = Tree.Copy(), LitNight = LitNight };
        public bool Same(Book o) => Hanukkiah.Same(o.Hanukkiah) && Tree.Same(o.Tree) && LitNight == o.LitNight;
    }

    /// <summary><c>holidays.json</c> beside the chats, in the Mac's shape: <c>hanukkiah</c>, <c>tree</c> (each
    /// <c>outSeason</c>, <c>hiddenSeason</c>, <c>x</c>, <c>y</c>) and <c>litNight</c>, nothing written for what is unset.</summary>
    public sealed class Store
    {
        private static readonly JsonSerializerOptions Options = new(JsonLines.Options) { WriteIndented = true };

        public string Directory { get; }
        public Store(string directory) { Directory = directory; }
        public string File => Path.Combine(Directory, "holidays.json");

        public Book Load()
        {
            try
            {
                if (!System.IO.File.Exists(File)) return new Book();
                var book = JsonSerializer.Deserialize<Book>(System.IO.File.ReadAllText(File), Options) ?? new Book();
                book.Hanukkiah ??= new Kept();
                book.Tree ??= new Kept();
                return book;
            }
            catch (Exception e) when (e is JsonException or IOException or NotSupportedException) { return new Book(); }
        }

        public void Save(Book book)
        {
            System.IO.Directory.CreateDirectory(Directory);
            var temp = File + ".tmp";
            System.IO.File.WriteAllText(temp, JsonSerializer.Serialize(book, Options), new System.Text.UTF8Encoding(false));
            System.IO.File.Move(temp, File, true);
        }
    }

    // MARK: Words

    /// <summary>The kinds of line, as the tables name them.</summary>
    public static readonly string[] LineKinds = { "hanukkiah", "light", "gather", "tree", "presents" };

    /// <summary>A line for this situation (<c>hanukkiah</c>, <c>light</c>, <c>gather</c>, <c>tree</c>, <c>presents</c>) in
    /// <paramref name="name"/>'s own voice; a character the owner made takes one of the lines anyone may say.</summary>
    public static string Line(string name, string kind, Random rng)
    {
        var l = Languages.Current;
        var pool = LinesIn(l).TryGetValue(name, out var mine) && mine.TryGetValue(kind, out var own) ? own
            : AnyoneIn(l).TryGetValue(kind, out var anyone) ? anyone : Array.Empty<string>();
        var line = pool.Count == 0 ? "" : rng.Pick(pool);
        return CursorMoods.Current.Adjust(line);
    }

    /// <summary>Every character's lines in <paramref name="l"/>: the English, each with its own from <see cref="Shared"/>
    /// (<c>holidayLines.lines</c>) when it has some there.</summary>
    public static IReadOnlyDictionary<string, IReadOnlyDictionary<string, IReadOnlyList<string>>> LinesIn(Language l)
    {
        if (Shared.In(l) is not Shared s || s.HolidayLines.Count == 0) return EnglishLines;
        return EnglishLines.ToDictionary(kv => kv.Key, kv => s.HolidayLines.TryGetValue(kv.Key, out var t) && t.Count > 0
            ? (IReadOnlyDictionary<string, IReadOnlyList<string>>)t.ToDictionary(p => p.Key, p => (IReadOnlyList<string>)p.Value)
            : kv.Value);
    }

    /// <summary>Anyone's lines in <paramref name="l"/>, for a character the user made.</summary>
    public static IReadOnlyDictionary<string, IReadOnlyList<string>> AnyoneIn(Language l) =>
        Shared.In(l) is Shared s && s.HolidayAnyone.Count > 0
            ? s.HolidayAnyone.ToDictionary(p => p.Key, p => (IReadOnlyList<string>)p.Value)
            : EnglishAnyone;
}
