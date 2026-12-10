using Ledgelings.Core;
using Ledgelings.Native;

namespace Ledgelings.Tests;

/// <summary>Settings › Holidays (SPEC §7.22): the defaults, a change surviving a relaunch, clamping on load, the rules
/// as the colony reads them, the clock the page writes and the book kept on disk. The Mac's HolidaysSettingsTests; the
/// colony on a fake clock is the Mac's alone (a Windows colony opens real overlays on real monitors), and the rules are
/// the core's HolidaysTests.</summary>
public class HolidaysSettingsTests
{
    [Fact]
    public void TheDefaultsAreChosen()
    {
        var s = new AppSettings(new MemorySettingsStore(), new MemorySecretStore());
        Assert.True(s.HanukkahEnabled && s.ChristmasEnabled && s.HolidayTalk && s.ChristmasPresents);
        var guess = Holidays.GuessCity(TimeZoneInfo.Local);
        Assert.True(s.HolidayCity == guess.Id && s.HolidayLatitude == guess.Latitude && s.HolidayLongitude == guess.Longitude);
        Assert.True(s.HanukkahBurn == Holidays.Burn.UntilHour && s.HanukkahUntilHour == 23 && s.HanukkahMinutes == 60);
        Assert.Equal("", s.HanukkahLighter);
        Assert.True(s.ChristmasUpMonth == 12 && s.ChristmasUpDay == 1);
        Assert.True(!s.ChristmasComesDown && s.ChristmasDownMonth == 1 && s.ChristmasDownDay == 7);
        Assert.Equal(23, s.ChristmasLightsUntilHour);
    }

    [Fact]
    public void AChangeSurvivesARelaunch()
    {
        var store = new MemorySettingsStore();
        var secrets = new MemorySecretStore();
        var s = new AppSettings(store, secrets);
        s.HanukkahEnabled = false;
        s.HolidayCity = "london";
        s.HanukkahBurn = Holidays.Burn.ForMinutes;
        s.HanukkahMinutes = 90;
        s.HanukkahUntilHour = 25;
        s.HanukkahLighter = "Blocky";
        s.HolidayTalk = false;
        s.ChristmasEnabled = false;
        s.ChristmasUpMonth = 11; s.ChristmasUpDay = 28;
        s.ChristmasComesDown = true; s.ChristmasDownMonth = 1; s.ChristmasDownDay = 6;
        s.ChristmasPresents = false;
        s.ChristmasLightsUntilHour = 21;
        var again = new AppSettings(store, secrets);
        Assert.True(!again.HanukkahEnabled && again.HolidayCity == "london");
        Assert.Equal(Holidays.CityNamed("london")!.Latitude, again.HolidayLatitude);
        Assert.True(again.HanukkahBurn == Holidays.Burn.ForMinutes && again.HanukkahMinutes == 90 && again.HanukkahUntilHour == 25);
        Assert.True(again.HanukkahLighter == "Blocky" && !again.HolidayTalk);
        Assert.True(!again.ChristmasEnabled && again.ChristmasUpMonth == 11 && again.ChristmasUpDay == 28);
        Assert.True(again.ChristmasComesDown && again.ChristmasDownMonth == 1 && again.ChristmasDownDay == 6);
        Assert.True(!again.ChristmasPresents && again.ChristmasLightsUntilHour == 21);
        // The Mac's code on disk, so one settings file reads the same on both.
        Assert.Equal("forMinutes", store.Get<string>("hanukkahBurn"));
        // A place typed by hand stays as typed.
        again.HolidayCity = Holidays.CustomCity;
        again.HolidayLatitude = 10.5; again.HolidayLongitude = -20.25;
        Assert.True(again.HolidayCustomPlace);
        var third = new AppSettings(store, secrets);
        Assert.True(third.HolidayCity == Holidays.CustomCity && third.HolidayLatitude == 10.5 && third.HolidayLongitude == -20.25);
    }

    [Fact]
    public void NumbersAreClampedOnLoad()
    {
        var store = new MemorySettingsStore();
        store.Set("hanukkahUntilHour", 99.0);
        store.Set("hanukkahMinutes", 1.0);
        store.Set("holidayLatitude", 200.0);
        store.Set("holidayCity", "atlantis");
        store.Set("hanukkahBurn", "forever");
        store.Set("christmasUpMonth", 13);
        store.Set("christmasDownDay", 0);
        store.Set("christmasLightsUntilHour", 5.0);
        var s = new AppSettings(store, new MemorySecretStore());
        Assert.Equal(AppSettings.HanukkahUntilMax, s.HanukkahUntilHour);
        Assert.Equal(AppSettings.HanukkahMinutesMin, s.HanukkahMinutes);
        Assert.Equal(Holidays.GuessCity(TimeZoneInfo.Local).Id, s.HolidayCity);
        Assert.InRange(s.HolidayLatitude, AppSettings.LatitudeMin, AppSettings.LatitudeMax);
        Assert.Equal(Holidays.Burn.UntilHour, s.HanukkahBurn);
        Assert.True(s.ChristmasUpMonth == 12 && s.ChristmasDownDay == 1);
        Assert.Equal(AppSettings.ChristmasLightsMin, s.ChristmasLightsUntilHour);
        // And on a change.
        s.HanukkahMinutes = 9999;
        Assert.Equal(AppSettings.HanukkahMinutesMax, s.HanukkahMinutes);
        s.HolidayLongitude = -500;
        Assert.Equal(AppSettings.LongitudeMin, s.HolidayLongitude);
    }

    [Fact]
    public void PickingACitySetsThePlaceAndAnUnknownOneIsRefused()
    {
        var s = new AppSettings(new MemorySettingsStore(), new MemorySecretStore());
        s.HolidayCity = "sydney";
        Assert.True(s.HolidayLatitude == -33.8688 && s.HolidayLongitude == 151.2093 && !s.HolidayCustomPlace);
        s.HolidayCity = "atlantis";
        Assert.Equal("sydney", s.HolidayCity);
    }

    [Fact]
    public void TheRulesReachTheColony()
    {
        var s = new AppSettings(new MemorySettingsStore(), new MemorySecretStore());
        s.HanukkahBurn = Holidays.Burn.ForMinutes; s.HanukkahMinutes = 45; s.HanukkahUntilHour = 22;
        Assert.Equal(new Holidays.CandleRules(Holidays.Burn.ForMinutes, 22, 45), s.CandleRules);
        s.ChristmasUpMonth = 11; s.ChristmasUpDay = 30; s.ChristmasComesDown = true; s.ChristmasDownMonth = 2; s.ChristmasDownDay = 2;
        Assert.Equal(new Holidays.TreeRules(11, 30, true, 2, 2), s.TreeRules);
        Assert.Equal(1, s.HanukkahBurnIndex);
        s.HanukkahBurnIndex = 0;
        Assert.True(s.HanukkahBurnsUntilHour);
    }

    [Fact]
    public void HoursAreWrittenAsAClock()
    {
        Assert.Equal("23:00", AppSettings.HourClock(23));
        Assert.Equal("18:30", AppSettings.HourClock(18.5));
        Assert.Equal("01:30", AppSettings.HourClock(25.5));
        Assert.Equal("02:00", AppSettings.HourClock(26));
    }

    [Fact]
    public void ThePageAndTheTrayAreInPlace()
    {
        Assert.Equal(SettingsPage.Holidays, SettingsPages.Named("holidays"));
        Assert.Equal(SettingsGroup.CreaturesAndWorld, SettingsPage.Holidays.Group());
        Assert.Equal("Праздники", Languages.With(Language.Russian, () => SettingsPage.Holidays.Title()));
        Assert.Contains("hanukkiah", Colony.PropTip(Holidays.Prop.Hanukkiah));
        Assert.Contains("right-click", Colony.PropTip(Holidays.Prop.Tree));
    }

    [Fact]
    public void ThePutAwayStateIsKeptOnDisk()
    {
        var dir = Path.Combine(Path.GetTempPath(), "ledgelings-hol-" + Guid.NewGuid());
        try
        {
            var book = new HolidayBook(dir);
            var changes = 0;
            book.Changed += () => changes++;
            book.Change(b => { b.Hanukkiah.OutSeason = 5787; b.Hanukkiah.HiddenSeason = 5787; b.Tree.OutSeason = 2026; b.Tree.X = 840; b.Tree.Y = 0; });
            book.Change(b => b.Tree.X = 840);      // nothing changed: not saved again, not announced
            Assert.Equal(1, changes);
            var again = new HolidayBook(dir);
            Assert.False(again.Book.Hanukkiah.IsShown);
            Assert.True(again.Book.Tree.IsOut(2026) && again.Book.Tree.X == 840);
            Assert.Equal(Path.Combine(dir, "holidays.json"), again.File);
        }
        finally { if (Directory.Exists(dir)) Directory.Delete(dir, true); }
    }
}
