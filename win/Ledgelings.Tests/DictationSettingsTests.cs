using Ledgelings.Core;
using Ledgelings.Native;
using Ledgelings.UI;

namespace Ledgelings.Tests;

/// <summary>Productivity tools › Dictation: its settings, its place among the tools, and the microphone's picture.
/// The Mac's DictationSettingsTests.</summary>
public class DictationSettingsTests
{
    [Fact]
    public void TheDefaultsAndAChangeSurviveARelaunch()
    {
        var store = new MemorySettingsStore();
        var secrets = new MemorySecretStore();
        var s = new AppSettings(store, secrets);
        Assert.True(s.DictationEnabled && s.DictationShortcutEnabled && !s.DictationHoldToTalk);
        Assert.Equal(Shortcut.Dictation, s.DictationShortcut);                                         // Ctrl+Alt+D
        Assert.Equal(new Shortcut(0x44, ShortcutModifiers.Control | ShortcutModifiers.Option), Shortcut.Dictation);
        Assert.True(s.DictationModel == Dictation.DefaultModel && s.DictationLanguage == Dictation.Spoken.Auto && s.DictationCleanUp);
        Assert.True(s.DictationMaxSeconds == 120 && !s.DictationPaste && s.DictationCreature && s.DictationHelper == "");

        s.DictationEnabled = false; s.DictationShortcutEnabled = false; s.DictationHoldToTalk = true;
        s.DictationShortcut = new Shortcut(0x44, ShortcutModifiers.Control | ShortcutModifiers.Shift);
        s.DictationModel = "openai/gpt-audio-mini"; s.DictationLanguage = Dictation.Spoken.Russian; s.DictationCleanUp = false;
        s.DictationMaxSeconds = 300; s.DictationPaste = true; s.DictationCreature = false; s.DictationHelper = "Zed";
        var again = new AppSettings(store, secrets);
        Assert.True(!again.DictationEnabled && !again.DictationShortcutEnabled && again.DictationHoldToTalk);
        Assert.Equal(new Shortcut(0x44, ShortcutModifiers.Control | ShortcutModifiers.Shift), again.DictationShortcut);
        Assert.True(again.DictationModel == "openai/gpt-audio-mini" && again.DictationLanguage == Dictation.Spoken.Russian && !again.DictationCleanUp);
        Assert.True(again.DictationMaxSeconds == 300 && again.DictationPaste && !again.DictationCreature && again.DictationHelper == "Zed");
        Assert.Equal("russian", store.Get<string>("dictationLanguage"));

        store.Set("dictationMaxSeconds", 5000); store.Set("dictationLanguage", "klingon"); store.Set("dictationModel", " ");
        var clamped = new AppSettings(store, secrets);
        Assert.Equal(600, clamped.DictationMaxSeconds);
        Assert.Equal(Dictation.Spoken.Auto, clamped.DictationLanguage);
        Assert.Equal(Dictation.DefaultModel, clamped.DictationModel);
    }

    [Fact]
    public void DictationIsATool() => Assert.Equal(SettingsGroup.Tools, SettingsPage.Dictation.Group());

    [Fact]
    public void TheMicrophoneIsAPictureTurnedToFaceOut()
    {
        var grid = Dictation.Microphone(5);
        using var right = Colony.Picture(grid);
        using var left = Colony.Picture(grid, mirrored: true);
        Assert.Equal(18, right.Width);
        Assert.Equal(14, right.Height);
        Assert.Equal(right.GetPixel(1, 0), left.GetPixel(16, 0));
        Assert.Equal(7, Colony.MicrophoneInks.Count);
    }

    [Fact]
    public void WhoWritesItDownSurvivesARelaunch()
    {
        var store = new MemorySettingsStore();
        var secrets = new MemorySecretStore();
        var s = new AppSettings(store, secrets);
        Assert.True(s.DictationEngine == Dictation.Engine.Cloud && s.DictationDeviceLanguage == Dictation.DeviceLanguage.English);
        s.DictationEngine = Dictation.Engine.TinyAsr; s.DictationDeviceLanguage = Dictation.DeviceLanguage.Hebrew;
        var again = new AppSettings(store, secrets);
        Assert.True(again.DictationEngine == Dictation.Engine.TinyAsr && again.DictationDeviceLanguage == Dictation.DeviceLanguage.Hebrew);
        Assert.Equal("tinyasr", store.Get<string>("dictationEngine"));
        store.Set("dictationEngine", "whisper"); store.Set("dictationDeviceLanguage", "klingon");
        var odd = new AppSettings(store, secrets);
        Assert.True(odd.DictationEngine == Dictation.Engine.Cloud && odd.DictationDeviceLanguage == Dictation.DeviceLanguage.English);
    }

    [Fact]
    public async Task AWrongFileIsRefusedAndNothingIsKept()
    {
        var folder = Path.Combine(Path.GetTempPath(), "ledgelings-packs-" + Guid.NewGuid());
        try
        {
            var packs = new TinyAsrPacks(folder, (_, _, _) => Task.FromResult(new byte[] { 1, 2, 3 }));
            Assert.Equal(TinyAsrPacks.Stage.Missing, packs.StateOf(Dictation.Pack.Hebrew).Stage);
            await Assert.ThrowsAsync<InvalidDataException>(() => packs.Get(Dictation.Pack.Hebrew));
            Assert.Equal(TinyAsrPacks.Stage.Failed, packs.StateOf(Dictation.Pack.Hebrew).Stage);
            Assert.Empty(Directory.GetFiles(folder));
        }
        finally { if (Directory.Exists(folder)) Directory.Delete(folder, recursive: true); }
    }

    [Fact]
    public void AboutSaysGplOnlyWithTinyAsrInside()
    {
        Assert.True(AboutWindow.Words(withTinyAsr: true).Contains("GNU") && AboutWindow.Words(withTinyAsr: true).Contains("MIT"));
        Assert.True(!AboutWindow.Words(withTinyAsr: false).Contains("GNU") && AboutWindow.Words(withTinyAsr: false).Contains("MIT"));
    }
}
