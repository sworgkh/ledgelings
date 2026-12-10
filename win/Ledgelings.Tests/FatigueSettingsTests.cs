using Ledgelings.Core;
using Ledgelings.Native;

namespace Ledgelings.Tests;

/// <summary>Tools › Fatigue meter: its settings and its book, the Mac's FatigueSettingsTests. The check's window is not
/// opened here: it covers a monitor; its logic is tested headless in LedgelingsCore.Tests.FatigueTests.</summary>
public sealed class FatigueSettingsTests
{
    [Fact]
    public void TheDefaultsAndAChangeSurviveARelaunch()
    {
        var store = new MemorySettingsStore();
        var secrets = new MemorySecretStore();
        var s = new AppSettings(store, secrets);
        Assert.True(s.FatigueEnabled && s.FatigueContext);
        Assert.False(s.FatigueShortcutEnabled || s.FatigueReminderEnabled || s.FatigueNoteSeen);
        Assert.Equal(Shortcut.Fatigue, s.FatigueShortcut);
        Assert.Equal("Ctrl+Alt+F", ShortcutKeys.Label(s.FatigueShortcut));
        Assert.Equal((3, 355, 9 * 60, 5, 14), (s.FatigueMinutes, s.FatigueLapseMs, s.FatigueReminderMinute, s.FatigueCalibrationDays, s.FatigueBaselineSessions));
        Assert.Equal(Fatigue.DefaultTags, s.FatigueTags);
        Assert.Equal("09:00", s.FatigueReminderTime);

        s.FatigueEnabled = false; s.FatigueShortcutEnabled = true; s.FatigueReminderEnabled = true; s.FatigueContext = false;
        s.FatigueMinutes = 5; s.FatigueLapseMs = 400; s.FatigueReminderTime = "07:30"; s.FatigueCalibrationDays = 7; s.FatigueBaselineSessions = 20;
        s.FatigueTagsText = "nap, late meal, Nap";
        s.FatigueShortcut = new Shortcut(0x46, ShortcutModifiers.Control | ShortcutModifiers.Shift);
        var again = new AppSettings(store, secrets);
        Assert.False(again.FatigueEnabled || again.FatigueContext);
        Assert.True(again.FatigueShortcutEnabled && again.FatigueReminderEnabled);
        Assert.Equal((5, 400, 7 * 60 + 30, 7, 20), (again.FatigueMinutes, again.FatigueLapseMs, again.FatigueReminderMinute, again.FatigueCalibrationDays, again.FatigueBaselineSessions));
        Assert.Equal(new[] { "nap", "late meal" }, again.FatigueTags);
        Assert.Equal(new Shortcut(0x46, ShortcutModifiers.Control | ShortcutModifiers.Shift), again.FatigueShortcut);
        Assert.Equal(new Fatigue.Rules(400, 7, 20), again.FatigueRules);
    }

    [Fact]
    public void NonsenseIsClampedOnLoad()
    {
        var store = new MemorySettingsStore();
        store.Set("fatigueMinutes", 99); store.Set("fatigueLapseMs", 10); store.Set("fatigueReminderMinute", 5000);
        store.Set("fatigueCalibrationDays", 0); store.Set("fatigueBaselineSessions", 1000);
        var s = new AppSettings(store, new MemorySecretStore());
        Assert.Equal((Fatigue.MinutesMax, Fatigue.LapseMsMin, 24 * 60 - 1, Fatigue.CalibrationDaysMin, Fatigue.BaselineSessionsMax),
                     (s.FatigueMinutes, s.FatigueLapseMs, s.FatigueReminderMinute, s.FatigueCalibrationDays, s.FatigueBaselineSessions));
        s.FatigueReminderTime = "25:99";
        Assert.Equal(24 * 60 - 1, s.FatigueReminderMinute);
    }

    [Fact]
    public void TheBookKeepsEveryCheckAndImportsOnce()
    {
        var dir = Path.Combine(Path.GetTempPath(), "fatigue-book-" + Guid.NewGuid());
        try
        {
            var book = new FatigueBook(dir);
            var session = new Fatigue.Session { Started = DateTimeOffset.Now, Seconds = 180, Device = new Fatigue.Device("Display", 60, Fatigue.Input.Keyboard),
                                                Trials = new[] { new Fatigue.Trial(2, 250, Fatigue.Input.Keyboard) } };
            book.Add(session);
            Assert.Single(new FatigueBook(dir).Sessions);
            var file = Path.Combine(dir, "out.csv");
            book.Export(file);
            Assert.Equal(0, book.Import(file));
            Assert.Single(book.Sessions);
        }
        finally { if (Directory.Exists(dir)) Directory.Delete(dir, true); }
    }
}
