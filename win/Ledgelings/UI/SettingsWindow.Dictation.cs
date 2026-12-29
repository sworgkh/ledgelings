using System.Windows;
using System.Windows.Controls;
using Ledgelings.Core;

namespace Ledgelings.UI;

/// <summary>Productivity tools › Dictation (SPEC §7.13): the tool, its shortcut and the microphone; the model that
/// listens, how it writes, and who holds the microphone. The Mac's <c>DictationSettingsView.swift</c>.</summary>
public sealed partial class SettingsWindow
{
    private sealed record ModelChoice(string Id, string Title);
    private sealed record SpokenChoice(Dictation.Spoken Language, string Title);
    private sealed record DictationEngineChoice(Dictation.Engine Engine, string Title, bool IsHere);
    private sealed record DeviceLanguageChoice(Dictation.DeviceLanguage Language, string Title);
    private readonly TinyAsrPacks packs = TinyAsrPacks.Shared;
    private List<Dictation.Model> dictationModels = new();
    private bool showingDictation;

    private void InitDictation()
    {
        settings.PropertyChanged += (_, e) =>
        {
            if (e.PropertyName is nameof(AppSettings.DictationShortcut) or nameof(AppSettings.DictationMaxSeconds) or nameof(AppSettings.RecordingShortcut)
                or nameof(AppSettings.DictationShortcutProblem) or nameof(AppSettings.DictationHelper) or nameof(AppSettings.DictationCreature)
                or nameof(AppSettings.DictationModel) or nameof(AppSettings.DictationLanguage) or nameof(AppSettings.Language)
                or nameof(AppSettings.DictationEngine) or nameof(AppSettings.DictationDeviceLanguage))
                ShowDictation();
        };
        packs.Changed += ShowDictationPacks;
        Closed += (_, _) => packs.Changed -= ShowDictationPacks;
        IsVisibleChanged += (_, _) => { if (IsVisible) { ShowDictation(); _ = LoadDictationModels(); } };
        ShowDictation();
    }

    private void ShowDictation()
    {
        showingDictation = true;
        DictationShortcutButton.Content = settings.RecordingShortcut && recordingButton == DictationShortcutButton
            ? L10n.Tr("Press the keys…") : ShortcutKeys.Label(settings.DictationShortcut);
        DictationMaxValue.Text = settings.DictationMaxSeconds + L10n.Tr(" s");
        DictationShortcutProblemText.Visibility = settings.DictationShortcutProblem.Length > 0 ? Visibility.Visible : Visibility.Collapsed;
        // Asked only of someone using OpenRouter already, as the Mac does.
        DictationKeyNote.Visibility = settings.OpenRouterConnected || settings.DictationEngine != Dictation.Engine.Cloud ? Visibility.Collapsed : Visibility.Visible;
        DictationMicrophoneName.Text = DictationRecorder.MicrophoneName ?? L10n.Tr("none found");

        DictationEngineBox.ItemsSource = Enum.GetValues<Dictation.Engine>().Select(e => e == Dictation.Engine.TinyAsr && !TinyAsr.IsHere
            ? new DictationEngineChoice(e, L10n.Tr("On device (TinyASR): not in this build"), false)
            : new DictationEngineChoice(e, e.Title(), true)).ToList();
        DictationEngineBox.SelectedValue = settings.DictationEngine;
        var onDevice = settings.DictationEngine == Dictation.Engine.TinyAsr;
        DictationCloudPanel.Visibility = onDevice ? Visibility.Collapsed : Visibility.Visible;
        DictationDevicePanel.Visibility = onDevice ? Visibility.Visible : Visibility.Collapsed;
        DictationNoEngine.Visibility = onDevice && !TinyAsr.IsHere ? Visibility.Visible : Visibility.Collapsed;
        DictationDeviceLanguageBox.ItemsSource = Enum.GetValues<Dictation.DeviceLanguage>().Select(l => new DeviceLanguageChoice(l, l.Title())).ToList();
        DictationDeviceLanguageBox.SelectedValue = settings.DictationDeviceLanguage;
        ShowDictationPacks();

        var models = dictationModels.Select(m => new ModelChoice(m.Id, $"{m.Name} — {m.PriceLabel}")).ToList();
        if (!models.Any(m => m.Id == settings.DictationModel)) models.Insert(0, new ModelChoice(settings.DictationModel, settings.DictationModel));
        DictationModelBox.ItemsSource = models;
        DictationModelBox.SelectedValue = settings.DictationModel;

        DictationLanguageBox.ItemsSource = Enum.GetValues<Dictation.Spoken>().Select(l => new SpokenChoice(l, l.Title())).ToList();
        DictationLanguageBox.SelectedValue = settings.DictationLanguage;

        var names = VoiceNames();
        if (settings.DictationHelper.Length > 0 && !names.Contains(settings.DictationHelper)) names.Add(settings.DictationHelper);
        var helpers = new List<HelperChoice> { new("", L10n.Tr("Anyone free, by chance")) };
        helpers.AddRange(names.Select(n => new HelperChoice(n, n)));
        helpers.Add(new HelperChoice(NobodyBrings, L10n.Tr("Nobody: a note says how it went")));
        DictationHelperBox.ItemsSource = helpers;
        DictationHelperBox.SelectedValue = settings.DictationCreature ? settings.DictationHelper : NobodyBrings;
        showingDictation = false;
    }

    /// <summary>Each language pack: what it takes on disk with a Remove, or what it takes to fetch with a Download.</summary>
    private void ShowDictationPacks()
    {
        DictationPacks.Children.Clear();
        if (settings.DictationEngine != Dictation.Engine.TinyAsr) return;
        foreach (var pack in Enum.GetValues<Dictation.Pack>())
        {
            var state = packs.StateOf(pack);
            var row = new DockPanel { Margin = new Thickness(0, 4, 0, 4) };
            row.Children.Add(new TextBlock { Text = pack.Title(), Style = (Style)FindResource("RowLabel") });
            var button = new Button { VerticalAlignment = VerticalAlignment.Center };
            DockPanel.SetDock(button, Dock.Right);
            switch (state.Stage)
            {
                case TinyAsrPacks.Stage.Ready:
                    button.Content = L10n.Tr("Remove");
                    button.Click += (_, _) => packs.Remove(pack);
                    break;
                case TinyAsrPacks.Stage.Fetching:
                    button.Content = L10n.Tr("Stop");
                    button.Click += (_, _) => packs.Stop(pack);
                    break;
                default:
                    button.Content = L10n.Tr("Download %@", Dictation.Megabytes(packs.ToFetch(pack)));
                    button.Click += (_, _) => _ = GetPack(pack);
                    break;
            }
            row.Children.Add(button);
            row.Children.Add(state.Stage switch
            {
                TinyAsrPacks.Stage.Fetching => new ProgressBar { Maximum = 1, Value = state.Part, Height = 8, Margin = new Thickness(0, 0, 8, 0) },
                TinyAsrPacks.Stage.Ready => new TextBlock { Text = L10n.Tr("%@ on disk", Dictation.Megabytes(state.Bytes)), VerticalAlignment = VerticalAlignment.Center },
                _ => new TextBlock { Text = state.Why, Foreground = System.Windows.Media.Brushes.DarkOrange, TextWrapping = TextWrapping.Wrap, Margin = new Thickness(0, 0, 8, 0) },
            });
            DictationPacks.Children.Add(row);
        }
    }

    private async Task GetPack(Dictation.Pack pack)
    {
        // A failure is kept with the pack and shown in its row.
        try { await packs.Get(pack); } catch (Exception e) { Console.Error.WriteLine("Ledgelings TinyASR: " + e.Message); }
    }

    private async Task LoadDictationModels()
    {
        try
        {
            dictationModels = await ChatClient.ListeningModels();
            DictationModelsProblem.Text = "";
        }
        catch (ChatClient.Failure e) { DictationModelsProblem.Text = L10n.Tr("Could not load OpenRouter's models: %@", e.Message); }
        ShowDictation();
    }

    private void DictationShortcutButton_Click(object sender, RoutedEventArgs e)
    {
        Record(DictationShortcutButton, made => settings.DictationShortcut = made);
        ShowDictation();
    }

    private void DictationAllow_Click(object sender, RoutedEventArgs e) => DictationRecorder.OpenPrivacySettings();

    private void DictationEngine_Changed(object sender, SelectionChangedEventArgs e)
    {
        if (!showingDictation && DictationEngineBox.SelectedValue is Dictation.Engine engine) settings.DictationEngine = engine;
    }

    private void DictationDeviceLanguage_Changed(object sender, SelectionChangedEventArgs e)
    {
        if (!showingDictation && DictationDeviceLanguageBox.SelectedValue is Dictation.DeviceLanguage language) settings.DictationDeviceLanguage = language;
    }

    private void DictationModel_Changed(object sender, SelectionChangedEventArgs e)
    {
        if (!showingDictation && DictationModelBox.SelectedValue is string id) settings.DictationModel = id;
    }

    private void DictationLanguage_Changed(object sender, SelectionChangedEventArgs e)
    {
        if (!showingDictation && DictationLanguageBox.SelectedValue is Dictation.Spoken spoken) settings.DictationLanguage = spoken;
    }

    private void DictationHelper_Changed(object sender, SelectionChangedEventArgs e)
    {
        if (showingDictation || DictationHelperBox.SelectedValue is not string who) return;
        settings.DictationCreature = who != NobodyBrings;
        if (who != NobodyBrings) settings.DictationHelper = who;
    }
}
