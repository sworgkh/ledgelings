using Ledgelings.Core;

namespace Ledgelings;

/// <summary>Hanukkah and Christmas (SPEC §7.22, Settings › Holidays), the Mac's keys, defaults and ranges.</summary>
public sealed partial class AppSettings
{
    /// <summary>Hour of the night the candles go out (<see cref="Holidays.CandleRules.UntilHour"/>); past 24 is after midnight.</summary>
    public const double HanukkahUntilMin = 18, HanukkahUntilMax = 26;
    /// <summary>How long the candles burn, in minutes, when they burn for a while; never under the custom's half hour.</summary>
    public const double HanukkahMinutesMin = 30, HanukkahMinutesMax = 360;
    public const double LatitudeMin = -90, LatitudeMax = 90;
    public const double LongitudeMin = -180, LongitudeMax = 180;
    /// <summary>Hour of the night the tree's lights go out.</summary>
    public const double ChristmasLightsMin = 18, ChristmasLightsMax = 26;

    private bool hanukkahEnabled, holidayTalk, christmasEnabled, christmasComesDown, christmasPresents;
    private string holidayCity = "", hanukkahLighter = "";
    private double holidayLatitude, holidayLongitude, hanukkahUntilHour, hanukkahMinutes, christmasLightsUntilHour;
    private Holidays.Burn hanukkahBurn;
    private int christmasUpMonth, christmasUpDay, christmasDownMonth, christmasDownDay;

    private void LoadHolidays()
    {
        hanukkahEnabled = store.Get<bool?>("hanukkahEnabled") ?? true;
        // The computer's own time zone guesses the city (Israel Standard Time → Tel Aviv); the owner sees it and can change it.
        var guess = Holidays.GuessCity(TimeZoneInfo.Local);
        var cityId = store.Get<string>("holidayCity") ?? guess.Id;
        holidayCity = cityId == Holidays.CustomCity || Holidays.CityNamed(cityId) is not null ? cityId : guess.Id;
        var known = Holidays.CityNamed(holidayCity);
        holidayLatitude = Math.Clamp(known?.Latitude ?? store.Get<double?>("holidayLatitude") ?? guess.Latitude, LatitudeMin, LatitudeMax);
        holidayLongitude = Math.Clamp(known?.Longitude ?? store.Get<double?>("holidayLongitude") ?? guess.Longitude, LongitudeMin, LongitudeMax);
        hanukkahBurn = Holidays.BurnNamed(store.Get<string>("hanukkahBurn")) ?? Holidays.Burn.UntilHour;
        // 23:00: a whole evening of light, out before bed.
        hanukkahUntilHour = Math.Clamp(store.Get<double?>("hanukkahUntilHour") ?? 23, HanukkahUntilMin, HanukkahUntilMax);
        // An hour, when they burn for a while: twice the custom's half hour.
        hanukkahMinutes = Math.Clamp(store.Get<double?>("hanukkahMinutes") ?? 60, HanukkahMinutesMin, HanukkahMinutesMax);
        hanukkahLighter = store.Get<string>("hanukkahLighter") ?? "";
        holidayTalk = store.Get<bool?>("holidayTalk") ?? true;
        christmasEnabled = store.Get<bool?>("christmasEnabled") ?? true;
        christmasUpMonth = Math.Clamp(store.Get<int?>("christmasUpMonth") ?? 12, 1, 12);
        christmasUpDay = Math.Clamp(store.Get<int?>("christmasUpDay") ?? 1, 1, 31);
        christmasComesDown = store.Get<bool?>("christmasComesDown") ?? false;
        // 7 January, the day after Epiphany, when it is offered.
        christmasDownMonth = Math.Clamp(store.Get<int?>("christmasDownMonth") ?? 1, 1, 12);
        christmasDownDay = Math.Clamp(store.Get<int?>("christmasDownDay") ?? 7, 1, 31);
        christmasPresents = store.Get<bool?>("christmasPresents") ?? true;
        christmasLightsUntilHour = Math.Clamp(store.Get<double?>("christmasLightsUntilHour") ?? 23, ChristmasLightsMin, ChristmasLightsMax);
    }

    /// <summary>The creatures carry out a hanukkiah and light it at sunset on each night of Hanukkah.</summary>
    public bool HanukkahEnabled { get => hanukkahEnabled; set => Put(ref hanukkahEnabled, value, "hanukkahEnabled"); }

    /// <summary>The city the sunset is taken from (<see cref="Holidays.Cities"/>), or <c>custom</c> for the latitude and
    /// longitude below. Picking a city sets them.</summary>
    public string HolidayCity
    {
        get => holidayCity;
        set
        {
            if (value != Holidays.CustomCity && Holidays.CityNamed(value) is null) return;
            if (!Put(ref holidayCity, value, "holidayCity")) return;
            Raise(nameof(HolidayCustomPlace));
            if (Holidays.CityNamed(value) is not { } city) return;
            HolidayLatitude = city.Latitude;
            HolidayLongitude = city.Longitude;
        }
    }

    /// <summary>Latitude and longitude are typed by hand (the city is Other).</summary>
    public bool HolidayCustomPlace => holidayCity == Holidays.CustomCity;

    public double HolidayLatitude { get => holidayLatitude; set => Put(ref holidayLatitude, Math.Clamp(value, LatitudeMin, LatitudeMax), "holidayLatitude"); }
    public double HolidayLongitude { get => holidayLongitude; set => Put(ref holidayLongitude, Math.Clamp(value, LongitudeMin, LongitudeMax), "holidayLongitude"); }

    public Holidays.Burn HanukkahBurn
    {
        get => hanukkahBurn;
        set
        {
            if (hanukkahBurn == value) return;
            hanukkahBurn = value;
            store.Set("hanukkahBurn", value.Code());
            Raise(nameof(HanukkahBurn)); Raise(nameof(HanukkahBurnIndex)); Raise(nameof(HanukkahBurnsUntilHour));
        }
    }
    /// <summary>The choice as the page's switch has it: 0 until an hour, 1 for a while.</summary>
    public int HanukkahBurnIndex { get => (int)hanukkahBurn; set => HanukkahBurn = (Holidays.Burn)Math.Clamp(value, 0, 1); }
    public bool HanukkahBurnsUntilHour => hanukkahBurn == Holidays.Burn.UntilHour;

    public double HanukkahUntilHour { get => hanukkahUntilHour; set => Put(ref hanukkahUntilHour, Math.Clamp(value, HanukkahUntilMin, HanukkahUntilMax), "hanukkahUntilHour"); }
    public double HanukkahMinutes { get => hanukkahMinutes; set => Put(ref hanukkahMinutes, Math.Clamp(value, HanukkahMinutesMin, HanukkahMinutesMax), "hanukkahMinutes"); }
    /// <summary>Who lights the candles: "" for anyone awake, else a character's name.</summary>
    public string HanukkahLighter { get => hanukkahLighter; set => Put(ref hanukkahLighter, value ?? "", "hanukkahLighter"); }
    /// <summary>The creatures say a line as they set things up and light the candles.</summary>
    public bool HolidayTalk { get => holidayTalk; set => Put(ref holidayTalk, value, "holidayTalk"); }

    /// <summary>The creatures put up a Christmas tree.</summary>
    public bool ChristmasEnabled { get => christmasEnabled; set => Put(ref christmasEnabled, value, "christmasEnabled"); }
    public int ChristmasUpMonth { get => christmasUpMonth; set => Put(ref christmasUpMonth, Math.Clamp(value, 1, 12), "christmasUpMonth"); }
    public int ChristmasUpDay { get => christmasUpDay; set => Put(ref christmasUpDay, Math.Clamp(value, 1, 31), "christmasUpDay"); }
    /// <summary>The tree comes down by itself on a date; off, it stays until put away.</summary>
    public bool ChristmasComesDown { get => christmasComesDown; set => Put(ref christmasComesDown, value, "christmasComesDown"); }
    public int ChristmasDownMonth { get => christmasDownMonth; set => Put(ref christmasDownMonth, Math.Clamp(value, 1, 12), "christmasDownMonth"); }
    public int ChristmasDownDay { get => christmasDownDay; set => Put(ref christmasDownDay, Math.Clamp(value, 1, 31), "christmasDownDay"); }
    public bool ChristmasPresents { get => christmasPresents; set => Put(ref christmasPresents, value, "christmasPresents"); }
    public double ChristmasLightsUntilHour { get => christmasLightsUntilHour; set => Put(ref christmasLightsUntilHour, Math.Clamp(value, ChristmasLightsMin, ChristmasLightsMax), "christmasLightsUntilHour"); }

    public Holidays.CandleRules CandleRules => new(hanukkahBurn, hanukkahUntilHour, hanukkahMinutes);

    public Holidays.TreeRules TreeRules => new(christmasUpMonth, christmasUpDay, christmasComesDown, christmasDownMonth, christmasDownDay);

    /// <summary>An hour of the evening as a clock: "23:00", "01:30" past midnight (the Mac's <c>HourRow.clock</c>).</summary>
    public static string HourClock(double hour)
    {
        var minutes = (int)Math.Round(hour * 60) % (24 * 60);
        return $"{minutes / 60:00}:{minutes % 60:00}";
    }
}
