using System.Windows;
using Ledgelings.Core;

namespace Ledgelings.UI;

/// <summary>Tools › Fatigue meter (SPEC §7.21): the check and its shortcut, the test, the baseline, the reminder and
/// the tags. The Mac's <c>FatigueSettingsView.swift</c>, one column.</summary>
public sealed partial class SettingsWindow
{
    /// <summary>Opens the check, and the stats window.</summary>
    public Action StartFatigue { get; set; } = () => { };
    public Action OpenFatigueStats { get; set; } = () => { };

    private void InitFatigue()
    {
        settings.PropertyChanged += (_, e) =>
        {
            if (e.PropertyName is nameof(AppSettings.FatigueShortcut) or nameof(AppSettings.RecordingShortcut)) ShowFatigue();
        };
        ShowFatigue();
    }

    private void ShowFatigue()
    {
        FatigueShortcutButton.Content = settings.RecordingShortcut && recordingButton == FatigueShortcutButton
            ? L10n.Tr("Press the keys…") : ShortcutKeys.Label(settings.FatigueShortcut);
    }

    private void FatigueShortcutButton_Click(object sender, RoutedEventArgs e)
    {
        Record(FatigueShortcutButton, made => settings.FatigueShortcut = made);
        ShowFatigue();
    }

    private void FatigueStart_Click(object sender, RoutedEventArgs e) => StartFatigue();
    private void FatigueStats_Click(object sender, RoutedEventArgs e) => OpenFatigueStats();
    private void FatigueResetTags_Click(object sender, RoutedEventArgs e) => settings.FatigueTags = Fatigue.DefaultTags;
}
