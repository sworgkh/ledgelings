using System.IO;
using System.Windows;
using System.Windows.Controls;
using Ledgelings.Core;
using Microsoft.Win32;
using Clipboard = Ledgelings.Core.Clipboard;

namespace Ledgelings.UI;

/// <summary>Productivity tools › Clipboard (SPEC §7.11): the history's limits, how a pick is pasted and who
/// brings the sheet, the shortcuts, the snippets, and the programs whose copies are never kept.</summary>
public sealed partial class SettingsWindow
{
    private sealed record HelperChoice(string Name, string Title);
    private sealed record UnlockChoice(int Seconds, string Title);
    private sealed record JoinChoice(Clipboard.JoinWith Way, string Title);
    /// <summary>The helper menu's entry for no creature at all: not a name anyone can have.</summary>
    private const string NobodyBrings = "\u0001nobody";

    private ClipBook? clipBook;
    private Action? editSnippets;
    private bool showingClipHelper;

    /// <summary>Hand the tool its book and the way to the snippet editor. Called by the app, once per window.</summary>
    public void AttachClipboard(ClipBook book, Action edit, SnippetSuggester? suggestions = null)
    {
        if (ReferenceEquals(clipBook, book)) return;
        clipBook = book;
        editSnippets = edit;
        suggester = suggestions;
        if (suggestions is not null) suggestions.Changed += () => Dispatcher.BeginInvoke(ShowSuggestions);
        settings.PropertyChanged += (_, e) =>
        {
            if (e.PropertyName?.StartsWith("SnippetSuggest", StringComparison.Ordinal) == true) ShowSuggestions();
        };
        book.Changed += () => Dispatcher.BeginInvoke(ShowClipboard);
        book.Owner.Changed += () => Dispatcher.BeginInvoke(ShowClipboard);
        settings.PropertyChanged += (_, e) =>
        {
            if (e.PropertyName is nameof(AppSettings.ClipKeepDays) or nameof(AppSettings.ClipLargestImageMB) or nameof(AppSettings.ClipExcludedApps) or nameof(AppSettings.ClipHistoryShortcut)
                or nameof(AppSettings.ClipSnippetsShortcut) or nameof(AppSettings.RecordingShortcut) or nameof(AppSettings.ClipShortcutProblem)
                or nameof(AppSettings.ClipHelper) or nameof(AppSettings.ClipHelperEnabled) or nameof(AppSettings.Language)
                or nameof(AppSettings.ClipUnlockFor) or nameof(AppSettings.ClipUnlockedAt) or nameof(AppSettings.ClipJoinWith))
                ShowClipboard();
        };
        IsVisibleChanged += (_, _) => { if (IsVisible) ShowClipboard(); };
        ShowClipboard();
    }

    private void ShowClipboard()
    {
        if (clipBook is null) return;
        ClipKeepDaysValue.Text = settings.ClipKeepDays == 0 ? L10n.Tr("always") : settings.ClipKeepDays + L10n.Tr(" d");
        ClipLargestImageValue.Text = settings.ClipLargestImageMB + L10n.Tr(" MB");
        string Label(Button button, Shortcut shortcut) =>
            settings.RecordingShortcut && recordingButton == button ? L10n.Tr("Press the keys…") : ShortcutKeys.Label(shortcut);
        ClipHistoryShortcutButton.Content = Label(ClipHistoryShortcutButton, settings.ClipHistoryShortcut);
        ClipSnippetsShortcutButton.Content = Label(ClipSnippetsShortcutButton, settings.ClipSnippetsShortcut);
        ClipShortcutProblemText.Visibility = settings.ClipShortcutProblem.Length > 0 ? Visibility.Visible : Visibility.Collapsed;
        var snippets = clipBook.Snippets.All.Count();
        ClipSnippetCount.Text = L10n.Tr("%d snippets", snippets);
        ClipExcludedList.ItemsSource = settings.ClipExcludedApps.ToList();
        ClipClearHistory.Content = L10n.Tr("Clear History (%d)", clipBook.History.Clips.Count(c => !c.Pinned));
        ShowClipHelpers();
        ShowSuggestions();
        var choices = AppSettings.ClipUnlockForChoices.Select(s => new UnlockChoice(s, Period(s))).ToList();
        if (ClipUnlockForBox.ItemsSource is not List<UnlockChoice> old || !old.SequenceEqual(choices)) ClipUnlockForBox.ItemsSource = choices;
        ClipUnlockForBox.SelectedValue = settings.ClipUnlockFor;
        var until = clipBook.Owner.UnlockedUntil;
        ClipUnlockState.Text = until is { } u ? L10n.Tr("Unlocked until %@", u.LocalDateTime.ToString("g")) : L10n.Tr("Locked");
        ClipLockNow.IsEnabled = until is not null;
        var ways = Clipboard.JoinWays.Select(w => new JoinChoice(w, w.Title())).ToList();
        if (ClipJoinWithBox.ItemsSource is not List<JoinChoice> oldWays || !oldWays.SequenceEqual(ways)) ClipJoinWithBox.ItemsSource = ways;
        ClipJoinWithBox.SelectedValue = settings.ClipJoinWith;
        // My own separator, only when it is the one chosen.
        ClipJoinCustomBox.Visibility = settings.ClipJoinWith == Clipboard.JoinWith.Custom ? Visibility.Visible : Visibility.Collapsed;
        ClipJoinCustomBox.ToolTip = L10n.Tr("My own separator: \\n is a new line, \\t a tab");
    }

    // MARK: Suggested snippets (SPEC §7.11.2)

    private SnippetSuggester? suggester;
    private sealed record NamedBy(SnippetSuggest.Model Model, string Title);
    /// <summary>One suggestion as its row reads.</summary>
    private sealed record SuggestedRow(Guid Id, string Title, string Why, string Words);

    private void ShowSuggestions()
    {
        SnippetSuggestDaysValue.Text = settings.SnippetSuggestDays + L10n.Tr(" d");
        var models = new[] { SnippetSuggest.Model.LmStudio, SnippetSuggest.Model.Off }.Select(m => new NamedBy(m, m.Title())).ToList();
        if (SnippetSuggestModelBox.ItemsSource is not List<NamedBy> old || !old.SequenceEqual(models)) SnippetSuggestModelBox.ItemsSource = models;
        SnippetSuggestModelBox.SelectedValue = settings.SnippetSuggestModel;
        if (suggester is null) return;
        var all = suggester.Suggestions;
        SnippetSuggestList.ItemsSource = all.Select(s => new SuggestedRow(s.Id, s.Title, s.Why, s.Text.Length <= 600 ? s.Text : s.Text[..600])).ToList();
        SnippetSuggestStatus.Text = suggester.IsLooking ? L10n.Tr("Looking…")
            : (all.Count == 0 && suggester.Memory.LastRun is not null ? L10n.Tr("Nothing copied often enough yet.") + " " : "") + suggester.Status;
        SnippetSuggestFind.IsEnabled = !suggester.IsLooking && settings.SnippetSuggestEnabled;
        SnippetSuggestForget.Content = L10n.Tr("Forget dismissed (%d)", suggester.Memory.Dismissed.Count);
        SnippetSuggestForget.IsEnabled = suggester.Memory.Dismissed.Count > 0;
    }

    private void SnippetSuggestModel_Changed(object sender, SelectionChangedEventArgs e)
    {
        if (SnippetSuggestModelBox.SelectedValue is SnippetSuggest.Model model) settings.SnippetSuggestModel = model;
    }

    private async void SnippetSuggestFind_Click(object sender, RoutedEventArgs e)
    {
        if (suggester is not null) await suggester.Find();
    }

    private void SnippetSuggestForget_Click(object sender, RoutedEventArgs e) => suggester?.ForgetDismissed();
    private void SnippetSuggestAdd_Click(object sender, RoutedEventArgs e) { if (sender is Button { Tag: Guid id }) suggester?.Accept(id); }
    private void SnippetSuggestDismiss_Click(object sender, RoutedEventArgs e) { if (sender is Button { Tag: Guid id }) suggester?.Dismiss(id); }

    private void ClipJoinWith_Changed(object sender, SelectionChangedEventArgs e)
    {
        if (ClipJoinWithBox.SelectedValue is Clipboard.JoinWith way) settings.ClipJoinWith = way;
    }

    /// <summary>"Every time", "5 minutes", "1 hour", "30 days".</summary>
    private static string Period(int seconds) => seconds switch
    {
        0 => L10n.Tr("Every time"),
        < 3600 => L10n.TrCount(seconds / 60, "minute", "minutes"),
        < 86_400 => L10n.TrCount(seconds / 3600, "hour", "hours"),
        _ => L10n.TrCount(seconds / 86_400, "day", "days"),
    };

    private void ClipLockNow_Click(object sender, RoutedEventArgs e) => clipBook?.Owner.LockNow();

    /// <summary>Whoever is nearest, everyone on screen by name (a chosen one no longer there kept), or nobody.</summary>
    private void ShowClipHelpers()
    {
        var names = VoiceNames();
        if (settings.ClipHelper.Length > 0 && !names.Contains(settings.ClipHelper)) names.Add(settings.ClipHelper);
        var choices = new List<HelperChoice> { new("", L10n.Tr("Whoever is nearest the middle")) };
        choices.AddRange(names.Select(n => new HelperChoice(n, n)));
        choices.Add(new HelperChoice(NobodyBrings, L10n.Tr("Nobody: it unfolds by itself")));
        showingClipHelper = true;
        ClipHelperBox.ItemsSource = choices;
        ClipHelperBox.SelectedValue = settings.ClipHelperEnabled ? settings.ClipHelper : NobodyBrings;
        showingClipHelper = false;
    }

    private void ClipHelper_Changed(object sender, SelectionChangedEventArgs e)
    {
        if (showingClipHelper || ClipHelperBox.SelectedValue is not string who) return;
        settings.ClipHelperEnabled = who != NobodyBrings;
        if (who != NobodyBrings) settings.ClipHelper = who;
    }

    private void ClipShortcutButton_Click(object sender, RoutedEventArgs e)
    {
        if (sender == ClipHistoryShortcutButton) Record(ClipHistoryShortcutButton, made => settings.ClipHistoryShortcut = made);
        else Record(ClipSnippetsShortcutButton, made => settings.ClipSnippetsShortcut = made);
        ShowClipboard();
    }

    private void EditSnippets_Click(object sender, RoutedEventArgs e) => editSnippets?.Invoke();

    /// <summary>A program by its .exe: its copies are never kept.</summary>
    private void ClipAddApp_Click(object sender, RoutedEventArgs e)
    {
        var dialog = new OpenFileDialog
        {
            Filter = L10n.Tr("Programs") + " (*.exe)|*.exe",
            InitialDirectory = Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles),
        };
        if (dialog.ShowDialog(this) != true) return;
        var name = Path.GetFileName(dialog.FileName);
        if (settings.ClipExcludedApps.Contains(name, StringComparer.OrdinalIgnoreCase)) return;
        settings.ClipExcludedApps = settings.ClipExcludedApps.Append(name).ToList();
    }

    private void ClipRemoveApp_Click(object sender, RoutedEventArgs e)
    {
        if (ClipExcludedList.SelectedItem is not string app) return;
        settings.ClipExcludedApps = settings.ClipExcludedApps.Where(a => a != app).ToList();
    }

    private void ClipClearHistory_Click(object sender, RoutedEventArgs e) => clipBook?.ClearHistory();
}
