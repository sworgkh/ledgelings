using Ledgelings.Core;

namespace Ledgelings;

/// <summary>The clipboard manager (SPEC §7.11): the history of copies, the snippets, their pickers and
/// the creature who brings them. The Mac's keys and defaults, with Ctrl-based shortcuts. Protected snippets
/// are kept in Credential Manager, masked, and unlocked by one Windows Hello check that lasts <see cref="ClipUnlockFor"/>.</summary>
public sealed partial class AppSettings
{
    public const int ClipHistoryLimitMin = 10, ClipHistoryLimitMax = 2000;
    public const int ClipKeepDaysMin = 0, ClipKeepDaysMax = 365;
    public const double ClipAnimationSpeedMin = 0.5, ClipAnimationSpeedMax = 3;
    public const int ClipLargestImageMin = 1, ClipLargestImageMax = 100;
    /// <summary>How long one Windows Hello check unlocks protected snippets, in seconds; 0 asks every time.</summary>
    public static readonly int[] ClipUnlockForChoices = [0, 5 * 60, 60 * 60, 86_400, 7 * 86_400, 30 * 86_400, 90 * 86_400];
    public const int ClipUnlockForMin = 0, ClipUnlockForMax = 90 * 86_400;
    /// <summary>A month: the owner asked to be checked rarely, not stopped at every paste.</summary>
    public const int ClipUnlockForDefault = 30 * 86_400;
    private int clipUnlockFor;
    private bool clipLockOnSleep;
    private double? clipUnlockedAt;

    private bool clipboardEnabled, clipHistoryEnabled, clipKeepFormatting, clipKeepFiles, clipKeepImages, clipAutoPaste, clipPlainText;
    private bool clipHistoryShortcutEnabled, clipSnippetsShortcutEnabled, clipSnippetShortcutsEnabled;
    private bool clipAnimate, clipHelperEnabled, clipHelperTalks;
    private int clipHistoryLimit, clipKeepDays, clipLargestImageMB;
    private double clipAnimationSpeed;
    private IReadOnlyList<string> clipExcludedApps = Array.Empty<string>();
    private Shortcut clipHistoryShortcut, clipSnippetsShortcut;
    private string clipHelper = "", clipShortcutProblem = "";
    private bool clipMultiSelect, clipClearTicks;
    private Clipboard.JoinWith clipJoinWith;
    private string clipJoinCustom = " | ";

    // Suggested snippets (SPEC §7.11.2)
    public const int SnippetSuggestDaysMin = 1, SnippetSuggestDaysMax = 365;
    public const int SnippetSuggestMinCountMin = 2, SnippetSuggestMinCountMax = 30;
    public const int SnippetSuggestMinLengthMin = 4, SnippetSuggestMinLengthMax = 100;
    private bool snippetSuggestEnabled, snippetSuggestDaily;
    private int snippetSuggestDays, snippetSuggestMinCount, snippetSuggestMinLength;
    private SnippetSuggest.Model snippetSuggestModel;

    private void LoadClipboard()
    {
        clipboardEnabled = store.Get<bool?>("clipboardEnabled") ?? true;
        clipHistoryEnabled = store.Get<bool?>("clipHistoryEnabled") ?? true;
        // 200 copies and a month: a working week's worth to search through, small enough to load at once.
        clipHistoryLimit = Math.Clamp(store.Get<int?>("clipHistoryLimit") ?? 200, ClipHistoryLimitMin, ClipHistoryLimitMax);
        clipKeepDays = Math.Clamp(store.Get<int?>("clipKeepDays") ?? 30, ClipKeepDaysMin, ClipKeepDaysMax);
        clipExcludedApps = store.Get<List<string>>("clipExcludedApps") ?? Clipboard.DefaultExcludedWindowsApps.ToList();
        clipKeepFormatting = store.Get<bool?>("clipKeepFormatting") ?? true;
        clipKeepFiles = store.Get<bool?>("clipKeepFiles") ?? true;
        clipKeepImages = store.Get<bool?>("clipKeepImages") ?? true;
        // 20 MB: a full-screen 4K screenshot as PNG, with room; a bigger copy is rarely one to paste again.
        clipLargestImageMB = Math.Clamp(store.Get<int?>("clipLargestImageMB") ?? 20, ClipLargestImageMin, ClipLargestImageMax);
        clipAutoPaste = store.Get<bool?>("clipAutoPaste") ?? true;
        clipPlainText = store.Get<bool?>("clipPlainText") ?? false;
        clipHistoryShortcutEnabled = store.Get<bool?>("clipHistoryShortcutEnabled") ?? true;
        clipHistoryShortcut = Shortcut.Saved(store.Get<int?>("clipHistoryShortcutKeyCode"), store.Get<int?>("clipHistoryShortcutModifiers"), Shortcut.ClipHistory);
        clipSnippetsShortcutEnabled = store.Get<bool?>("clipSnippetsShortcutEnabled") ?? true;
        clipSnippetsShortcut = Shortcut.Saved(store.Get<int?>("clipSnippetsShortcutKeyCode"), store.Get<int?>("clipSnippetsShortcutModifiers"), Shortcut.ClipSnippets);
        clipSnippetShortcutsEnabled = store.Get<bool?>("clipSnippetShortcutsEnabled") ?? true;
        clipAnimate = store.Get<bool?>("clipAnimate") ?? true;
        clipAnimationSpeed = Math.Clamp(store.Get<double?>("clipAnimationSpeed") ?? 1, ClipAnimationSpeedMin, ClipAnimationSpeedMax);
        clipHelperEnabled = store.Get<bool?>("clipHelperEnabled") ?? true;
        clipHelper = store.Get<string>("clipHelper") ?? "";
        clipHelperTalks = store.Get<bool?>("clipHelperTalks") ?? true;
        clipUnlockFor = Math.Clamp(store.Get<int?>("clipUnlockFor") ?? ClipUnlockForDefault, ClipUnlockForMin, ClipUnlockForMax);
        clipLockOnSleep = store.Get<bool?>("clipLockOnSleep") ?? false;
        clipUnlockedAt = store.Get<double?>("clipUnlockedAt");
        clipMultiSelect = store.Get<bool?>("clipMultiSelect") ?? true;
        clipJoinWith = Clipboard.JoinWithNamed(store.Get<string>("clipJoinWith"));
        clipJoinCustom = store.Get<string>("clipJoinCustom") ?? " | ";
        clipClearTicks = store.Get<bool?>("clipClearTicks") ?? true;
        snippetSuggestEnabled = store.Get<bool?>("snippetSuggestEnabled") ?? true;
        snippetSuggestDaily = store.Get<bool?>("snippetSuggestDaily") ?? true;
        // The Mac's: a month, three times is a habit, and ten characters is where picking beats typing.
        snippetSuggestDays = Math.Clamp(store.Get<int?>("snippetSuggestDays") ?? 30, SnippetSuggestDaysMin, SnippetSuggestDaysMax);
        snippetSuggestMinCount = Math.Clamp(store.Get<int?>("snippetSuggestMinCount") ?? 3, SnippetSuggestMinCountMin, SnippetSuggestMinCountMax);
        snippetSuggestMinLength = Math.Clamp(store.Get<int?>("snippetSuggestMinLength") ?? 10, SnippetSuggestMinLengthMin, SnippetSuggestMinLengthMax);
        // Windows has no model of its own to call: LM Studio when it is here, else counting alone.
        snippetSuggestModel = SnippetSuggest.Named(store.Get<string>("snippetSuggestModel")) == SnippetSuggest.Model.Off ? SnippetSuggest.Model.Off : SnippetSuggest.Model.LmStudio;
    }

    /// <summary>The clipboard manager. Off: nothing is watched, no clipboard shortcut is taken.</summary>
    public bool ClipboardEnabled { get => clipboardEnabled; set => Put(ref clipboardEnabled, value, "clipboardEnabled"); }
    /// <summary>Every copy goes into the history. Off: only the snippets.</summary>
    public bool ClipHistoryEnabled { get => clipHistoryEnabled; set => Put(ref clipHistoryEnabled, value, "clipHistoryEnabled"); }
    public int ClipHistoryLimit { get => clipHistoryLimit; set => Put(ref clipHistoryLimit, Math.Clamp(value, ClipHistoryLimitMin, ClipHistoryLimitMax), "clipHistoryLimit"); }
    /// <summary>Days a copy is kept; 0 keeps it until the limit pushes it out.</summary>
    public int ClipKeepDays { get => clipKeepDays; set => Put(ref clipKeepDays, Math.Clamp(value, ClipKeepDaysMin, ClipKeepDaysMax), "clipKeepDays"); }
    /// <summary>Apps, by process name, whose copies are never kept: password managers to begin with.</summary>
    public IReadOnlyList<string> ClipExcludedApps { get => clipExcludedApps; set => Put(ref clipExcludedApps, value.ToList(), "clipExcludedApps"); }
    /// <summary>A copy's formatting (RTF) is kept beside its words.</summary>
    public bool ClipKeepFormatting { get => clipKeepFormatting; set => Put(ref clipKeepFormatting, value, "clipKeepFormatting"); }
    /// <summary>Files copied in Explorer are kept, as their paths, and paste back as files.</summary>
    public bool ClipKeepFiles { get => clipKeepFiles; set => Put(ref clipKeepFiles, value, "clipKeepFiles"); }
    /// <summary>Copied pictures (screenshots, images from a browser) are kept and paste back as pictures.</summary>
    public bool ClipKeepImages { get => clipKeepImages; set => Put(ref clipKeepImages, value, "clipKeepImages"); }
    /// <summary>The largest picture kept, in MB, all its formats together; a bigger one is left out.</summary>
    public int ClipLargestImageMB
    {
        get => clipLargestImageMB;
        set => Put(ref clipLargestImageMB, Math.Clamp(value, ClipLargestImageMin, ClipLargestImageMax), "clipLargestImageMB");
    }
    /// <summary>Choosing an item pastes it into the app you were in (Ctrl+V pressed for you). Off: it is only copied.</summary>
    public bool ClipAutoPaste { get => clipAutoPaste; set => Put(ref clipAutoPaste, value, "clipAutoPaste"); }
    /// <summary>Paste the words without their formatting; Alt+Enter in the picker does the other one.</summary>
    public bool ClipPlainText { get => clipPlainText; set => Put(ref clipPlainText, value, "clipPlainText"); }
    public bool ClipHistoryShortcutEnabled { get => clipHistoryShortcutEnabled; set => Put(ref clipHistoryShortcutEnabled, value, "clipHistoryShortcutEnabled"); }
    public Shortcut ClipHistoryShortcut { get => clipHistoryShortcut; set => PutShortcut(ref clipHistoryShortcut, value, "clipHistoryShortcut"); }
    public bool ClipSnippetsShortcutEnabled { get => clipSnippetsShortcutEnabled; set => Put(ref clipSnippetsShortcutEnabled, value, "clipSnippetsShortcutEnabled"); }
    public Shortcut ClipSnippetsShortcut { get => clipSnippetsShortcut; set => PutShortcut(ref clipSnippetsShortcut, value, "clipSnippetsShortcut"); }
    /// <summary>A snippet given its own shortcut pastes at once when it is pressed.</summary>
    public bool ClipSnippetShortcutsEnabled { get => clipSnippetShortcutsEnabled; set => Put(ref clipSnippetShortcutsEnabled, value, "clipSnippetShortcutsEnabled"); }
    /// <summary>The picker unfolds and collapses into where the words go. Off: it simply appears and goes.</summary>
    public bool ClipAnimate { get => clipAnimate; set => Put(ref clipAnimate, value, "clipAnimate"); }
    /// <summary>How fast it unfolds and collapses: 2 is twice as fast. The paste itself never waits for it.</summary>
    public double ClipAnimationSpeed
    {
        get => clipAnimationSpeed;
        set => Put(ref clipAnimationSpeed, Math.Clamp(value, ClipAnimationSpeedMin, ClipAnimationSpeedMax), "clipAnimationSpeed");
    }
    /// <summary>A creature leaps to the middle of the screen with the picker and holds it by a corner.</summary>
    public bool ClipHelperEnabled { get => clipHelperEnabled; set => Put(ref clipHelperEnabled, value, "clipHelperEnabled"); }
    /// <summary>Which character brings it, by name; empty: whoever is nearest the middle of the screen.</summary>
    public string ClipHelper { get => clipHelper; set => Put(ref clipHelper, value, "clipHelper"); }
    /// <summary>It says a short line of its own as the sheet unfolds (with talk on).</summary>
    public bool ClipHelperTalks { get => clipHelperTalks; set => Put(ref clipHelperTalks, value, "clipHelperTalks"); }

    /// <summary>Rows of the picker can be ticked (Ctrl+K) and pasted together as one text (Ctrl+Enter).</summary>
    public bool ClipMultiSelect { get => clipMultiSelect; set => Put(ref clipMultiSelect, value, "clipMultiSelect"); }
    /// <summary>What goes between the ticked entries; saved by the Mac's names.</summary>
    public Clipboard.JoinWith ClipJoinWith
    {
        get => clipJoinWith;
        set { if (clipJoinWith == value) return; clipJoinWith = value; store.Set("clipJoinWith", value.SavedName()); Raise(nameof(ClipJoinWith)); }
    }
    /// <summary>The owner's own separator, for Custom; \n and \t in it are a new line and a tab.</summary>
    public string ClipJoinCustom { get => clipJoinCustom; set => Put(ref clipJoinCustom, value, "clipJoinCustom"); }
    /// <summary>The ticks go once the ticked ones are pasted; off, they stay for the next paste.</summary>
    public bool ClipClearTicks { get => clipClearTicks; set => Put(ref clipClearTicks, value, "clipClearTicks"); }

    /// <summary>Texts copied again and again are suggested as snippets, found on this PC only.</summary>
    public bool SnippetSuggestEnabled { get => snippetSuggestEnabled; set => Put(ref snippetSuggestEnabled, value, "snippetSuggestEnabled"); }
    /// <summary>Looks once a day by itself, while nobody is at the PC.</summary>
    public bool SnippetSuggestDaily { get => snippetSuggestDaily; set => Put(ref snippetSuggestDaily, value, "snippetSuggestDaily"); }
    /// <summary>How far back copies are counted.</summary>
    public int SnippetSuggestDays { get => snippetSuggestDays; set => Put(ref snippetSuggestDays, Math.Clamp(value, SnippetSuggestDaysMin, SnippetSuggestDaysMax), "snippetSuggestDays"); }
    /// <summary>How many times a text must have been copied in that time.</summary>
    public int SnippetSuggestMinCount { get => snippetSuggestMinCount; set => Put(ref snippetSuggestMinCount, Math.Clamp(value, SnippetSuggestMinCountMin, SnippetSuggestMinCountMax), "snippetSuggestMinCount"); }
    /// <summary>The shortest text suggested, in characters.</summary>
    public int SnippetSuggestMinLength { get => snippetSuggestMinLength; set => Put(ref snippetSuggestMinLength, Math.Clamp(value, SnippetSuggestMinLengthMin, SnippetSuggestMinLengthMax), "snippetSuggestMinLength"); }
    /// <summary>Which model on this PC names them; never one on the internet, whatever the brain is. Saved by the Mac's names.</summary>
    public SnippetSuggest.Model SnippetSuggestModel
    {
        get => snippetSuggestModel;
        set { if (snippetSuggestModel == value) return; snippetSuggestModel = value; store.Set("snippetSuggestModel", value.Raw()); Raise(nameof(SnippetSuggestModel)); }
    }

    /// <summary>Seconds one Windows Hello check unlocks protected snippets for; 0 asks before every one.</summary>
    public int ClipUnlockFor { get => clipUnlockFor; set => Put(ref clipUnlockFor, Math.Clamp(value, ClipUnlockForMin, ClipUnlockForMax), "clipUnlockFor"); }
    /// <summary>Lock protected snippets again when Windows locks or sleeps. Off: only the period and Lock Now do.</summary>
    public bool ClipLockOnSleep { get => clipLockOnSleep; set => Put(ref clipLockOnSleep, value, "clipLockOnSleep"); }
    /// <summary>When the owner was last checked, in Unix seconds; null when locked. Never the words.</summary>
    public double? ClipUnlockedAt
    {
        get => clipUnlockedAt;
        set
        {
            if (clipUnlockedAt == value) return;
            clipUnlockedAt = value;
            if (value is { } v) store.Set("clipUnlockedAt", v); else store.Remove("clipUnlockedAt");
            Raise(nameof(ClipUnlockedAt));
        }
    }

    /// <summary>Why a clipboard shortcut does nothing, when Windows refused it; empty while all is well. Not saved.</summary>
    public string ClipShortcutProblem
    {
        get => clipShortcutProblem;
        set { if (clipShortcutProblem == value) return; clipShortcutProblem = value; Raise(nameof(ClipShortcutProblem)); }
    }

    private void PutShortcut(ref Shortcut field, Shortcut value, string key, [System.Runtime.CompilerServices.CallerMemberName] string? property = null)
    {
        if (field == value) return;
        field = value;
        store.Set(key + "KeyCode", value.KeyCode);
        store.Set(key + "Modifiers", (int)value.Modifiers);
        Raise(property);
    }
}
