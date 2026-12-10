using System.Windows.Threading;
using Ledgelings.Core;
using Ledgelings.UI;

namespace Ledgelings;

/// <summary>
/// The fatigue meter (SPEC §7.21): the check from the tray's Fatigue Check…, its tile on the Tools screen and Ctrl+Alt+F
/// (off until switched on); the stats from Fatigue Stats…; a daily reminder carried by a paper plane. No model is called.
/// </summary>
public sealed partial class App
{
    private FatigueBook? fatigueBook;
    private FatigueController? fatigue;
    private FatigueStatsController? fatigueStats;
    private GlobalHotkey? fatigueKey;
    private DispatcherTimer? fatigueReminder;

    private void StartFatigue()
    {
        if (settings is null) return;
        fatigueBook = new FatigueBook();
        fatigueStats = new FatigueStatsController(settings, fatigueBook);
        fatigue = new FatigueController(settings, fatigueBook, () => colony) { OpenStats = () => fatigueStats?.Show() };
        settings.PropertyChanged += (_, e) =>
        {
            if (e.PropertyName is nameof(AppSettings.FatigueEnabled) or nameof(AppSettings.FatigueShortcutEnabled) or nameof(AppSettings.FatigueShortcut)
                or nameof(AppSettings.RecordingShortcut))
                HoldFatigueKey();
        };
        HoldFatigueKey();
        fatigueReminder = new DispatcherTimer { Interval = TimeSpan.FromSeconds(30) };
        fatigueReminder.Tick += (_, _) => RemindOfFatigue();
        fatigueReminder.Start();
    }

    private void HoldFatigueKey()
    {
        if (settings is null) return;
        fatigueKey?.Dispose();
        fatigueKey = null;
        var problem = "";
        if (settings.FatigueEnabled && settings.FatigueShortcutEnabled && !settings.RecordingShortcut)
        {
            var shortcut = settings.FatigueShortcut;
            GlobalHotkey? key = null;
            try { key = new GlobalHotkey(ShortcutKeys.Win32Modifiers(shortcut.Modifiers), (uint)shortcut.KeyCode, () => { if (settings.FatigueEnabled) fatigue?.Toggle(); }); }
            catch (InvalidOperationException e) { Console.Error.WriteLine("Ledgelings hotkey: " + e.Message); }
            if (key is { IsRegistered: true }) fatigueKey = key;
            else
            {
                key?.Dispose();
                problem = L10n.Tr("Windows would not take %@: another app holds it. Record another.", ShortcutKeys.Label(shortcut));
            }
        }
        settings.FatigueShortcutProblem = problem;
    }

    internal void ShowFatigue()
    {
        if (settings is not { FatigueEnabled: true } || fatigue is null || fatigue.IsUp) return;
        fatigue.Show();
    }

    internal void ShowFatigueStats() => fatigueStats?.Show();

    /// <summary>Once a day at the chosen time, while there is no check yet today, a paper plane says so.</summary>
    private void RemindOfFatigue()
    {
        if (settings is not { FatigueEnabled: true, FatigueReminderEnabled: true } || colony is null || fatigueBook is null || fatigue is { IsUp: true }) return;
        var now = DateTimeOffset.Now;
        if (!Fatigue.ReminderDue(now, settings.FatigueReminderMinute, settings.FatigueReminderDay, fatigueBook.Sessions)) return;
        settings.FatigueReminderDay = Fatigue.DayKey(now);
        colony.DeliverNow(new Reminders.Reminder(L10n.Tr("Time for your fatigue check: Fatigue Check… in the menu"), now));
    }

    /// <summary>The tray's Fatigue Check… (with its shortcut) and Fatigue Stats….</summary>
    private void AddFatigueItems(List<TrayIcon.Item> items)
    {
        if (settings is not { FatigueEnabled: true }) return;
        var keys = settings.FatigueShortcutEnabled ? "\t" + ShortcutKeys.Label(settings.FatigueShortcut) : "";
        items.Add(new TrayIcon.Item(L10n.Tr("Fatigue Check…") + keys, ShowFatigue));
    }

    private void AddFatigueStatsItem(List<TrayIcon.Item> items)
    {
        if (settings is not { FatigueEnabled: true }) return;
        items.Add(new TrayIcon.Item(L10n.Tr("Fatigue Stats…"), ShowFatigueStats));
    }
}
