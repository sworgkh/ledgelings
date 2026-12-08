using Ledgelings.Core;

namespace Ledgelings;

/// <summary>Snow on a quiet screen and the winter snow (SPEC §7.20, Settings › Snow), the Mac's keys, defaults and
/// ranges. Snow is the only weather since 0.75.0.</summary>
public sealed partial class AppSettings
{
    public const double WeatherQuietMin = 1, WeatherQuietMax = 60;
    public const double WeatherMinutesMin = 1, WeatherMinutesMax = 20;

    public const double SkyCountMin = 2, SkyCountMax = 100;
    /// <summary>A handful at once: very sparse.</summary>
    public const double SkyDefaultCount = 10;

    /// <summary>The keys of what went in 0.75.0 (rain, wind, storm, the season's leaves and petals, the fireflies, and
    /// snow's own switch, folded into <c>weatherEnabled</c>): deleted once on load.</summary>
    public static readonly IReadOnlyList<string> RemovedWeatherKeys = new[]
    {
        "weatherSnow", "weatherRain", "weatherWind", "weatherStorm", "weatherRainCount", "weatherRainSpeed",
        "weatherPuddles", "weatherUmbrellas", "weatherMenuBarUmbrella", "weatherShareDistance",
        "weatherWindStrength", "weatherGustSeconds", "weatherWindPushes",
        "skyAutumnLeaves", "skyAutumnCount", "skySpringPetals", "skySpringCount",
        "skyFireflies", "skyFirefliesCount", "skyFirefliesFrom",
    };

    private bool weatherEnabled, weatherFollowSeason, weatherWindowTops, weatherTalk, weatherSnowPiles;
    private double weatherQuietMinutes, weatherMinutes, weatherSnowCount, weatherSnowSpeed;
    private string weatherPausedDay = "";
    private bool skyWinterSnow;
    private double skyWinterCount;
    private Weather.Frequency weatherFrequency;
    private Weather.FlakeSize weatherFlakeSize;
    private Weather.Level weatherSnowDepth;
    private Effects.ReduceMotion weatherReduceMotion;

    private void LoadWeather()
    {
        // Snow: on, sometimes, after five quiet minutes, for three. Snow switched off on its own (`weatherSnow`, when
        // there were other weathers) is snow switched off now, and kept so before its old key goes.
        var snowWasOff = store.Get<bool?>("weatherSnow") == false;
        weatherEnabled = (store.Get<bool?>("weatherEnabled") ?? true) && !snowWasOff;
        if (snowWasOff) store.Set("weatherEnabled", false);
        weatherQuietMinutes = Math.Clamp(store.Get<double?>("weatherQuietMinutes") ?? 5, WeatherQuietMin, WeatherQuietMax);
        weatherFrequency = Weather.FrequencyNamed(store.Get<string>("weatherFrequency")) ?? Weather.Frequency.Sometimes;
        weatherMinutes = Math.Clamp(store.Get<double?>("weatherMinutes") ?? 3, WeatherMinutesMin, WeatherMinutesMax);
        weatherSnowDepth = Weather.LevelNamed(store.Get<string>("weatherSnowDepth")) ?? Weather.Level.Medium;
        // Very sparse: a couple of dozen flakes on a whole monitor (it was over a thousand).
        double Clamped(string key, double fallback, (double Min, double Max) range) => Math.Clamp(store.Get<double?>(key) ?? fallback, range.Min, range.Max);
        weatherSnowCount = Clamped("weatherSnowCount", Weather.DefaultSnowCount, Weather.SnowCountRange);
        weatherFlakeSize = Weather.FlakeSizeNamed(store.Get<string>("weatherFlakeSize")) ?? Weather.FlakeSize.Medium;
        weatherSnowSpeed = Clamped("weatherSnowSpeed", 1, Weather.SpeedRange);
        weatherSnowPiles = store.Get<bool?>("weatherSnowPiles") ?? true;
        weatherPausedDay = store.Get<string>("weatherPausedDay") ?? "";
        // The winter snow's switch was the Moments page's once: switched off there, it stays off here, and leaves
        // effectsOff (loaded just before), as do the moments that went (Night falls, Autumn, Spring).
        var winterKey = Effects.Moment.Winter.Key();
        var wasOff = effectsOff.Contains(winterKey);
        skyWinterSnow = store.Get<bool?>("skyWinterSnow") ?? !wasOff;
        if (wasOff) store.Set("skyWinterSnow", skyWinterSnow);
        // (The gone ones are already out of effectsOff, which keeps only known keys; the saved list loses them here.)
        var saved = store.Get<List<string>>("effectsOff") ?? new();
        var gone = new[] { winterKey, "effectMoment.night", "effectMoment.autumn", "effectMoment.spring" };
        if (saved.Any(gone.Contains))
        {
            effectsOff = effectsOff.Where(k => !gone.Contains(k)).ToList();
            store.Set("effectsOff", effectsOff.ToList());
        }
        skyWinterCount = Clamped("skyWinterCount", SkyDefaultCount, (SkyCountMin, SkyCountMax));
        weatherFollowSeason = store.Get<bool?>("weatherFollowSeason") ?? true;
        weatherWindowTops = store.Get<bool?>("weatherWindowTops") ?? true;
        weatherReduceMotion = Effects.ReduceMotionNamed(store.Get<string>("weatherReduceMotion")) ?? Effects.ReduceMotion.System;
        weatherTalk = store.Get<bool?>("weatherTalk") ?? true;
        foreach (var key in RemovedWeatherKeys) store.Remove(key);
    }

    public bool WeatherEnabled { get => weatherEnabled; set => Put(ref weatherEnabled, value, "weatherEnabled"); }
    /// <summary>Minutes with no typing and the cursor barely moving before weather may come.</summary>
    public double WeatherQuietMinutes { get => weatherQuietMinutes; set => Put(ref weatherQuietMinutes, Math.Clamp(value, WeatherQuietMin, WeatherQuietMax), "weatherQuietMinutes"); }
    /// <summary>Minutes a spell lasts before it eases off.</summary>
    public double WeatherMinutes { get => weatherMinutes; set => Put(ref weatherMinutes, Math.Clamp(value, WeatherMinutesMin, WeatherMinutesMax), "weatherMinutes"); }
    public bool WeatherFollowSeason { get => weatherFollowSeason; set => Put(ref weatherFollowSeason, value, "weatherFollowSeason"); }
    public bool WeatherWindowTops { get => weatherWindowTops; set => Put(ref weatherWindowTops, value, "weatherWindowTops"); }
    /// <summary>The creatures say a line about it now and then.</summary>
    public bool WeatherTalk { get => weatherTalk; set => Put(ref weatherTalk, value, "weatherTalk"); }

    public Weather.Frequency WeatherFrequency
    {
        get => weatherFrequency;
        set { if (weatherFrequency == value) return; weatherFrequency = value; store.Set("weatherFrequency", value.Code()); Raise(nameof(WeatherFrequency)); Raise(nameof(WeatherFrequencyIndex)); }
    }
    public Weather.Level WeatherSnowDepth
    {
        get => weatherSnowDepth;
        set { if (weatherSnowDepth == value) return; weatherSnowDepth = value; store.Set("weatherSnowDepth", value.Code()); Raise(nameof(WeatherSnowDepth)); Raise(nameof(WeatherSnowDepthIndex)); }
    }
    public Weather.FlakeSize WeatherFlakeSize
    {
        get => weatherFlakeSize;
        set { if (weatherFlakeSize == value) return; weatherFlakeSize = value; store.Set("weatherFlakeSize", value.Code()); Raise(nameof(WeatherFlakeSize)); Raise(nameof(WeatherFlakeSizeIndex)); }
    }

    /// <summary>Flakes on a monitor at once, how fast, whether they pile up.</summary>
    public double WeatherSnowCount { get => weatherSnowCount; set => Put(ref weatherSnowCount, Math.Clamp(value, Weather.SnowCountRange.Min, Weather.SnowCountRange.Max), "weatherSnowCount"); }
    public double WeatherSnowSpeed { get => weatherSnowSpeed; set => Put(ref weatherSnowSpeed, Math.Clamp(value, Weather.SpeedRange.Min, Weather.SpeedRange.Max), "weatherSnowSpeed"); }
    public bool WeatherSnowPiles { get => weatherSnowPiles; set => Put(ref weatherSnowPiles, value, "weatherSnowPiles"); }
    /// <summary>The day (yyyy-MM-dd) snow was paused for; empty when not paused.</summary>
    public string WeatherPausedDay
    {
        get => weatherPausedDay;
        set { if (Put(ref weatherPausedDay, value, "weatherPausedDay")) Raise(nameof(WeatherPausedToday)); }
    }
    /// <summary>Paused for today: no snow comes on its own and the winter snow stays in until tomorrow.</summary>
    public bool WeatherPaused(DateTime date) => weatherPausedDay == date.ToString("yyyy-MM-dd");
    public void PauseWeather(bool on, DateTime date) => WeatherPausedDay = on ? date.ToString("yyyy-MM-dd") : "";
    public bool WeatherPausedToday => WeatherPaused(DateTime.Now);

    // The winter snow (once the Moments page's Winter): on or off, and how many flakes on a monitor at once.
    public bool SkyWinterSnow { get => skyWinterSnow; set => Put(ref skyWinterSnow, value, "skyWinterSnow"); }
    public double SkyWinterCount { get => skyWinterCount; set => Put(ref skyWinterCount, Math.Clamp(value, SkyCountMin, SkyCountMax), "skyWinterCount"); }
    /// <summary>Reduce motion: half the flakes. As the system says, or always, or never.</summary>
    public Effects.ReduceMotion WeatherReduceMotion
    {
        get => weatherReduceMotion;
        set { if (weatherReduceMotion == value) return; weatherReduceMotion = value; store.Set("weatherReduceMotion", value.Code()); Raise(nameof(WeatherReduceMotion)); Raise(nameof(WeatherReduceMotionIndex)); }
    }

    /// <summary>The choices as the page's lists have them, in order.</summary>
    public int WeatherFrequencyIndex { get => (int)weatherFrequency; set => WeatherFrequency = (Weather.Frequency)Math.Clamp(value, 0, 2); }
    public int WeatherSnowDepthIndex { get => (int)weatherSnowDepth; set => WeatherSnowDepth = (Weather.Level)Math.Clamp(value, 0, 2); }
    public int WeatherFlakeSizeIndex { get => (int)weatherFlakeSize; set => WeatherFlakeSize = (Weather.FlakeSize)Math.Clamp(value, 0, 2); }
    public int WeatherReduceMotionIndex { get => (int)weatherReduceMotion; set => WeatherReduceMotion = (Effects.ReduceMotion)Math.Clamp(value, 0, 2); }

    /// <summary>Every weather setting at once, Reduce motion read from the system when it follows it.</summary>
    public Weather.Switches WeatherSwitches(bool systemReduceMotion) => new()
    {
        Enabled = weatherEnabled,
        QuietMinutes = weatherQuietMinutes,
        Frequency = weatherFrequency,
        LastsMinutes = weatherMinutes,
        SnowDepth = weatherSnowDepth,
        SnowCount = weatherSnowCount,
        FlakeSize = weatherFlakeSize,
        SnowSpeed = weatherSnowSpeed,
        SnowPiles = weatherSnowPiles,
        FollowSeason = weatherFollowSeason,
        WindowTops = weatherWindowTops,
        ReduceMotion = weatherReduceMotion.IsOn(systemReduceMotion),
    };
}
