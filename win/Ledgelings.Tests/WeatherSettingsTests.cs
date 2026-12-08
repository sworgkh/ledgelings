using Ledgelings.Core;
using Ledgelings.Native;
using Ledgelings.UI;

namespace Ledgelings.Tests;

/// <summary>Settings › Snow (SPEC §7.20): the defaults, a change surviving a relaunch, clamping, the switches as the snow
/// reads them and the keys of what went in 0.75.0; the Snow page of Creature Actions and the window tops. The Mac's WeatherSettingsTests;
/// the rules are the core's WeatherTests.</summary>
public class WeatherSettingsTests
{
    [Fact]
    public void TheDefaultsAndAChangeSurviveARelaunch()
    {
        var store = new MemorySettingsStore();
        var secrets = new MemorySecretStore();
        var s = new AppSettings(store, secrets);
        Assert.True(s.WeatherEnabled);
        Assert.True(s.WeatherQuietMinutes == 5 && s.WeatherMinutes == 3);
        Assert.Equal(Weather.Frequency.Sometimes, s.WeatherFrequency);
        Assert.Equal(Weather.Level.Medium, s.WeatherSnowDepth);
        // Very sparse: two dozen flakes on a whole monitor at once.
        Assert.Equal(24, s.WeatherSnowCount);
        Assert.True(s.WeatherFlakeSize == Weather.FlakeSize.Medium && s.WeatherSnowSpeed == 1 && s.WeatherSnowPiles);
        Assert.True(s.WeatherPausedDay.Length == 0 && !s.WeatherPausedToday);
        Assert.True(s.SkyWinterSnow && s.SkyWinterCount == 10);
        Assert.True(s.WeatherFollowSeason && s.WeatherWindowTops && s.WeatherTalk);
        Assert.Equal(Effects.ReduceMotion.System, s.WeatherReduceMotion);

        s.WeatherEnabled = false;
        s.WeatherQuietMinutes = 12; s.WeatherMinutes = 7;
        s.WeatherFrequency = Weather.Frequency.Often;
        s.WeatherSnowDepth = Weather.Level.High;
        s.WeatherSnowCount = 80; s.WeatherFlakeSize = Weather.FlakeSize.Large; s.WeatherSnowSpeed = 1.5; s.WeatherSnowPiles = false;
        s.SkyWinterSnow = false; s.SkyWinterCount = 30;
        s.PauseWeather(true, DateTime.Now);
        s.WeatherFollowSeason = false; s.WeatherWindowTops = false; s.WeatherTalk = false;
        s.WeatherReduceMotion = Effects.ReduceMotion.On;
        var again = new AppSettings(store, secrets);
        Assert.False(again.WeatherEnabled);
        Assert.True(again.WeatherQuietMinutes == 12 && again.WeatherMinutes == 7);
        Assert.Equal(Weather.Frequency.Often, again.WeatherFrequency);
        Assert.Equal(Weather.Level.High, again.WeatherSnowDepth);
        Assert.True(again.WeatherSnowCount == 80 && again.WeatherFlakeSize == Weather.FlakeSize.Large && again.WeatherSnowSpeed == 1.5 && !again.WeatherSnowPiles);
        Assert.True(!again.SkyWinterSnow && again.SkyWinterCount == 30);
        Assert.True(again.WeatherPausedToday, "paused for today, still today");
        Assert.Equal("large", store.Get<string>("weatherFlakeSize"));
        Assert.False(again.WeatherFollowSeason || again.WeatherWindowTops || again.WeatherTalk);
        Assert.Equal(Effects.ReduceMotion.On, again.WeatherReduceMotion);
        // The Mac's codes on disk, so one settings file reads the same on both.
        Assert.Equal("often", store.Get<string>("weatherFrequency"));
        Assert.Equal("high", store.Get<string>("weatherSnowDepth"));
        Assert.Equal("on", store.Get<string>("weatherReduceMotion"));
    }

    [Fact]
    public void OutOfRangeIsClampedOnLoadAndAnUnknownCodeFallsBack()
    {
        var store = new MemorySettingsStore();
        store.Set("weatherQuietMinutes", 500.0);
        store.Set("weatherMinutes", 0.0);
        store.Set("weatherFrequency", "hourly");
        store.Set("weatherSnowDepth", "enormous");
        store.Set("weatherSnowCount", 5000.0);
        store.Set("weatherSnowSpeed", 0.0);
        store.Set("skyWinterCount", 1000.0);
        var s = new AppSettings(store, new MemorySecretStore());
        Assert.Equal(AppSettings.WeatherQuietMax, s.WeatherQuietMinutes);
        Assert.Equal(AppSettings.WeatherMinutesMin, s.WeatherMinutes);
        Assert.Equal(Weather.Frequency.Sometimes, s.WeatherFrequency);
        Assert.Equal(Weather.Level.Medium, s.WeatherSnowDepth);
        Assert.Equal(Weather.SnowCountRange.Max, s.WeatherSnowCount);
        Assert.Equal(Weather.SpeedRange.Min, s.WeatherSnowSpeed);
        Assert.Equal(AppSettings.SkyCountMax, s.SkyWinterCount);
        s.WeatherMinutes = 99;
        Assert.Equal(AppSettings.WeatherMinutesMax, s.WeatherMinutes);
    }

    [Fact]
    public void TheSwitchesReachTheSnow()
    {
        var s = new AppSettings(new MemorySettingsStore(), new MemorySecretStore());
        var on = s.WeatherSwitches(systemReduceMotion: false);
        Assert.True(on.Allows(Weather.Kind.Snow));
        Assert.False(on.ReduceMotion);
        Assert.True(s.WeatherSwitches(systemReduceMotion: true).ReduceMotion);      // follows Windows' Show animations
        s.WeatherReduceMotion = Effects.ReduceMotion.Off;
        Assert.False(s.WeatherSwitches(systemReduceMotion: true).ReduceMotion);
        s.WeatherEnabled = false;
        Assert.False(s.WeatherSwitches(systemReduceMotion: false).Allows(Weather.Kind.Snow));
        // The winter snow has its own switch.
        Assert.True(s.EffectSwitches(systemReduceMotion: false).Allows(Effects.Moment.Winter));
        s.SkyWinterSnow = false;
        Assert.False(s.EffectSwitches(systemReduceMotion: false).Allows(Effects.Moment.Winter));
    }

    [Fact]
    public void SnowSwitchedOffOnItsOwnIsTheMainSwitchOffAndTheGoneKeysGo()
    {
        // As 0.74 saved them: snow off while rain and wind were on, and the settings of what went in 0.75.0.
        var store = new MemorySettingsStore();
        store.Set("weatherEnabled", true);
        store.Set("weatherSnow", false);
        store.Set("weatherRain", true);
        store.Set("weatherRainCount", 120.0);
        store.Set("weatherMenuBarUmbrella", false);
        store.Set("skyFireflies", false);
        store.Set("skyFirefliesFrom", 21);
        store.Set("skyAutumnCount", 5.0);
        var s = new AppSettings(store, new MemorySecretStore());
        Assert.False(s.WeatherEnabled);
        Assert.False(store.Get<bool?>("weatherEnabled"));                     // kept so
        Assert.All(AppSettings.RemovedWeatherKeys, k => Assert.Null(store.Get<object>(k)));
        Assert.False(new AppSettings(store, new MemorySecretStore()).WeatherEnabled);      // and stays off with its old key gone
        // Snow left on: nothing changes.
        var on = new MemorySettingsStore();
        on.Set("weatherSnow", true);
        Assert.True(new AppSettings(on, new MemorySecretStore()).WeatherEnabled);
        Assert.Null(on.Get<bool?>("weatherSnow"));
    }

    [Fact]
    public void TheWinterSwitchMovesFromTheMomentsAndTheGoneMomentsLeave()
    {
        // As an older version saved them: winter and the fireflies switched off on the Moments page, with a style.
        var store = new MemorySettingsStore();
        store.Set("effectsOff", new List<string> { "effectMoment.winter", "effectMoment.night", "effectMoment.autumn", "effectStyle.frost" });
        var s = new AppSettings(store, new MemorySecretStore());
        Assert.False(s.SkyWinterSnow);
        Assert.Equal(new[] { "effectStyle.frost" }, s.EffectsOff);       // the moved and the gone ones leave the Moments list
        Assert.False(store.Get<bool?>("skyWinterSnow"));
        var again = new AppSettings(store, new MemorySecretStore());
        Assert.False(again.SkyWinterSnow);                                // and stays off
        Assert.False(again.EffectSwitches(systemReduceMotion: false).Allows(Effects.Moment.Winter));
    }

    [Fact]
    public void PausedForTodayIsOnlyToday()
    {
        var s = new AppSettings(new MemorySettingsStore(), new MemorySecretStore());
        var today = new DateTime(2026, 11, 13, 15, 0, 0);
        s.PauseWeather(true, today);
        Assert.True(s.WeatherPaused(today));
        Assert.True(s.WeatherPaused(today.Date.AddHours(23.9)));
        Assert.False(s.WeatherPaused(today.AddDays(1)));
        s.PauseWeather(false, today);
        Assert.False(s.WeatherPaused(today));
    }

    [Fact]
    public void TheSnowPageHasItsKeyAndEveryRowItsPicture()
    {
        Assert.Contains("(W)", ActivitiesTips.Weather);
        Assert.All(Weather.Kinds, k => Assert.False(string.IsNullOrWhiteSpace(k.Detail())));
        Assert.All(Weather.Kinds.Select(k => (Weather.Kind?)k).Append(null), k => Assert.NotNull(ActionIcons.Weather(k)));
    }

    [Fact]
    public void AWindowInFrontHidesTheTopOfOneBehind()
    {
        // A 1000 × 600 monitor at the origin, y up; art pixels of 2 points.
        var display = new Rect(0, 0, 1000, 600);
        var front = new WeatherWatch.Window(1, new Rect(100, 200, 300, 300));      // top at 500
        var behind = new WeatherWatch.Window(2, new Rect(300, 100, 400, 300));     // top at 400, its left part under the front one
        var ledges = WeatherWatch.Ledges(new[] { front, behind }, display, 2, topInset: 0);
        Assert.Equal(50, ledges[1].X);
        Assert.Equal(50, ledges[1].Y);
        Assert.True(ledges[1].Open.All(o => o));
        Assert.Equal(150, ledges[2].X);
        Assert.Equal(100, ledges[2].Y);
        Assert.False(ledges[2].Open[0]);                  // under the front window
        Assert.True(ledges[2].Open[^1]);
        // A window covering the monitor is full screen; one an inch short is not.
        Assert.True(WeatherWatch.Covers(new Rect(0, 0, 1000, 600), display));
        Assert.False(WeatherWatch.Covers(new Rect(0, 0, 1000, 500), display));
        // A window whose top is under a taskbar along the top has no ledge.
        Assert.Empty(WeatherWatch.Ledges(new[] { new WeatherWatch.Window(3, new Rect(0, 100, 600, 480)) }, display, 2, topInset: 40));
    }
}
