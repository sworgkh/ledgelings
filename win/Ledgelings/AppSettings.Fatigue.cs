using Ledgelings.Core;

namespace Ledgelings;

/// <summary>The fatigue meter (SPEC §7.21): the Mac's keys and defaults; Ctrl+Alt+F, off until switched on.</summary>
public sealed partial class AppSettings
{
    private bool fatigueEnabled, fatigueShortcutEnabled, fatigueReminderEnabled, fatigueContext, fatigueNoteSeen;
    private Shortcut fatigueShortcut;
    private int fatigueMinutes, fatigueLapseMs, fatigueReminderMinute, fatigueCalibrationDays, fatigueBaselineSessions;
    private IReadOnlyList<string> fatigueTags = Fatigue.DefaultTags;
    private string fatigueReminderDay = "", fatigueShortcutProblem = "";

    private void LoadFatigue()
    {
        fatigueEnabled = store.Get<bool?>("fatigueEnabled") ?? true;
        fatigueShortcutEnabled = store.Get<bool?>("fatigueShortcutEnabled") ?? false;
        fatigueShortcut = Shortcut.Saved(store.Get<int?>("fatigueShortcutKeyCode"), store.Get<int?>("fatigueShortcutModifiers"), Shortcut.Fatigue);
        fatigueMinutes = Math.Clamp(store.Get<int?>("fatigueMinutes") ?? Fatigue.DefaultMinutes, Fatigue.MinutesMin, Fatigue.MinutesMax);
        fatigueLapseMs = Math.Clamp(store.Get<int?>("fatigueLapseMs") ?? Fatigue.DefaultLapseMs, Fatigue.LapseMsMin, Fatigue.LapseMsMax);
        fatigueReminderEnabled = store.Get<bool?>("fatigueReminderEnabled") ?? false;
        fatigueReminderMinute = Math.Clamp(store.Get<int?>("fatigueReminderMinute") ?? Fatigue.DefaultReminderMinute, 0, 24 * 60 - 1);
        fatigueCalibrationDays = Math.Clamp(store.Get<int?>("fatigueCalibrationDays") ?? Fatigue.DefaultCalibrationDays, Fatigue.CalibrationDaysMin, Fatigue.CalibrationDaysMax);
        fatigueBaselineSessions = Math.Clamp(store.Get<int?>("fatigueBaselineSessions") ?? Fatigue.DefaultBaselineSessions, Fatigue.BaselineSessionsMin, Fatigue.BaselineSessionsMax);
        fatigueContext = store.Get<bool?>("fatigueContext") ?? true;
        fatigueTags = Fatigue.CleanTags(store.Get<List<string>>("fatigueTags") ?? Fatigue.DefaultTags.ToList());
        fatigueNoteSeen = store.Get<bool?>("fatigueNoteSeen") ?? false;
        fatigueReminderDay = store.Get<string>("fatigueReminderDay") ?? "";
    }

    /// <summary>The fatigue meter. Off: no shortcut, no tray items, no reminder, the tile greyed.</summary>
    public bool FatigueEnabled { get => fatigueEnabled; set => Put(ref fatigueEnabled, value, "fatigueEnabled"); }
    public bool FatigueShortcutEnabled { get => fatigueShortcutEnabled; set => Put(ref fatigueShortcutEnabled, value, "fatigueShortcutEnabled"); }
    /// <summary>Starts the check from any app.</summary>
    public Shortcut FatigueShortcut { get => fatigueShortcut; set => PutShortcut(ref fatigueShortcut, value, "fatigueShortcut"); }
    /// <summary>The reaction test's length, in minutes.</summary>
    public int FatigueMinutes { get => fatigueMinutes; set => Put(ref fatigueMinutes, Math.Clamp(value, Fatigue.MinutesMin, Fatigue.MinutesMax), "fatigueMinutes"); }
    /// <summary>A reaction this slow or slower is a lapse, ms.</summary>
    public int FatigueLapseMs { get => fatigueLapseMs; set => Put(ref fatigueLapseMs, Math.Clamp(value, Fatigue.LapseMsMin, Fatigue.LapseMsMax), "fatigueLapseMs"); }
    public bool FatigueReminderEnabled { get => fatigueReminderEnabled; set => Put(ref fatigueReminderEnabled, value, "fatigueReminderEnabled"); }
    /// <summary>The reminder's time, in minutes after midnight.</summary>
    public int FatigueReminderMinute { get => fatigueReminderMinute; set => Put(ref fatigueReminderMinute, Math.Clamp(value, 0, 24 * 60 - 1), "fatigueReminderMinute"); }
    public int FatigueCalibrationDays { get => fatigueCalibrationDays; set => Put(ref fatigueCalibrationDays, Math.Clamp(value, Fatigue.CalibrationDaysMin, Fatigue.CalibrationDaysMax), "fatigueCalibrationDays"); }
    public int FatigueBaselineSessions { get => fatigueBaselineSessions; set => Put(ref fatigueBaselineSessions, Math.Clamp(value, Fatigue.BaselineSessionsMin, Fatigue.BaselineSessionsMax), "fatigueBaselineSessions"); }
    /// <summary>Sleep, caffeine and tags before the test.</summary>
    public bool FatigueContext { get => fatigueContext; set => Put(ref fatigueContext, value, "fatigueContext"); }
    public IReadOnlyList<string> FatigueTags
    {
        get => fatigueTags;
        set
        {
            var clean = Fatigue.CleanTags(value);
            if (clean.SequenceEqual(fatigueTags)) return;
            fatigueTags = clean;
            store.Set("fatigueTags", clean.ToList());
            Raise(nameof(FatigueTags));
        }
    }
    /// <summary>The tags as one line, as the settings page edits them.</summary>
    public string FatigueTagsText { get => string.Join(", ", fatigueTags); set => FatigueTags = value.Split(','); }
    /// <summary>The not-a-medical-device note was read: it shows once.</summary>
    public bool FatigueNoteSeen { get => fatigueNoteSeen; set => Put(ref fatigueNoteSeen, value, "fatigueNoteSeen"); }
    /// <summary>The day the last reminder was thrown, so a restart does not throw it again.</summary>
    public string FatigueReminderDay { get => fatigueReminderDay; set => Put(ref fatigueReminderDay, value, "fatigueReminderDay"); }
    /// <summary>The reminder's time as "09:00", as the settings page edits it.</summary>
    public string FatigueReminderTime
    {
        get => $"{fatigueReminderMinute / 60:00}:{fatigueReminderMinute % 60:00}";
        set { if (TimeSpan.TryParse(value, System.Globalization.CultureInfo.InvariantCulture, out var t) && t < TimeSpan.FromDays(1)) FatigueReminderMinute = (int)t.TotalMinutes; }
    }

    public Fatigue.Rules FatigueRules => new(fatigueLapseMs, fatigueCalibrationDays, fatigueBaselineSessions);

    /// <summary>Why the check's shortcut does nothing, when Windows refused it. Not saved.</summary>
    public string FatigueShortcutProblem
    {
        get => fatigueShortcutProblem;
        set { if (fatigueShortcutProblem == value) return; fatigueShortcutProblem = value; Raise(nameof(FatigueShortcutProblem)); }
    }
}
