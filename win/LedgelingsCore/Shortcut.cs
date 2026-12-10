namespace Ledgelings.Core;

/// <summary>The modifier keys of a shortcut, in bits of our own (the Mac's too), so a saved
/// shortcut means the same whichever toolkit registers it. Command is the Windows key here, Option is Alt.</summary>
[Flags]
public enum ShortcutModifiers { None = 0, Command = 1, Shift = 2, Option = 4, Control = 8 }

/// <summary>
/// The system-wide keyboard shortcut (SPEC §11): a key and the modifier keys held with it.
/// It is how the owner reaches the creatures when the tray has no room for the icon. The
/// key is the platform's own key number: a virtual-key code here.
/// </summary>
public readonly record struct Shortcut(int KeyCode, ShortcutModifiers Modifiers)
{
    public const int MinKeyCode = 1, MaxKeyCode = 254;
    private const ShortcutModifiers All = ShortcutModifiers.Command | ShortcutModifiers.Shift | ShortcutModifiers.Option | ShortcutModifiers.Control;

    /// <summary>Ctrl+Alt+L, L for Ledgelings, beside Ctrl+Alt+R for a reminder: Windows itself uses neither.</summary>
    public static readonly Shortcut Standard = new(0x4C, ShortcutModifiers.Control | ShortcutModifiers.Option);
    /// <summary>The clipboard history picker: Ctrl+Alt+V. Not Ctrl+Shift+V, which Chrome, Slack and Word use to
    /// paste without formatting, nor Win+V, Windows' own clipboard history.</summary>
    public static readonly Shortcut ClipHistory = new(0x56, ShortcutModifiers.Control | ShortcutModifiers.Option);
    /// <summary>The snippets picker: Ctrl+Alt+B, beside V on the keyboard.</summary>
    public static readonly Shortcut ClipSnippets = new(0x42, ShortcutModifiers.Control | ShortcutModifiers.Option);
    /// <summary>Dictation: Ctrl+Alt+D, D for dictate, beside the others.</summary>
    public static readonly Shortcut Dictation = new(0x44, ShortcutModifiers.Control | ShortcutModifiers.Option);
    /// <summary>The Translate sheet: Ctrl+Alt+T, T for translate, as on the Mac.</summary>
    public static readonly Shortcut Translate = new(0x54, ShortcutModifiers.Control | ShortcutModifiers.Option);
    /// <summary>Translate the newest copy: Ctrl+Alt+Shift+T.</summary>
    public static readonly Shortcut TranslateClip = new(0x54, ShortcutModifiers.Control | ShortcutModifiers.Option | ShortcutModifiers.Shift);
    /// <summary>Read aloud: Ctrl+Alt+Shift+R, R for read. The Mac's is Ctrl+Option+R, but Windows' Ctrl+Alt+R is
    /// already Add a Reminder, so Shift is held too, as for translating the last copy.</summary>
    public static readonly Shortcut ReadAloud = new(0x52, ShortcutModifiers.Control | ShortcutModifiers.Option | ShortcutModifiers.Shift);
    /// <summary>Chat with the creatures: Ctrl+Alt+C, C for chat, as on the Mac. Windows itself holds no Ctrl+Alt+C.</summary>
    public static readonly Shortcut Chat = new(0x43, ShortcutModifiers.Control | ShortcutModifiers.Option);
    /// <summary>The fatigue check: Ctrl+Alt+F, as on the Mac; off until switched on. Windows itself holds no Ctrl+Alt+F.</summary>
    public static readonly Shortcut Fatigue = new(0x46, ShortcutModifiers.Control | ShortcutModifiers.Option);
    /// <summary>The Tools screen: Ctrl+Alt+K, as on the Mac.</summary>
    public static readonly Shortcut Tools = new(0x4B, ShortcutModifiers.Control | ShortcutModifiers.Option);
    /// <summary>Stop activity: Ctrl+Alt+Q, Q for quit, as on the Mac. Windows itself holds no Ctrl+Alt+Q.</summary>
    public static readonly Shortcut StopActivity = new(0x51, ShortcutModifiers.Control | ShortcutModifiers.Option);
    /// <summary>Stop activity's first key, Ctrl+Alt+Esc, which the owner could not work out how to press.</summary>
    public static readonly Shortcut StopActivityBefore = new(0x1B, ShortcutModifiers.Control | ShortcutModifiers.Option);

    /// <summary>Stop activity as it was saved: nothing saved, or the old Ctrl+Alt+Esc that was only ever the default, is
    /// the new default; a key the owner chose stays.</summary>
    public static Shortcut StopActivitySaved(int? keyCode, int? modifiers)
    {
        var saved = Saved(keyCode, modifiers, StopActivity);
        return saved == StopActivityBefore ? StopActivity : saved;
    }

    /// <summary>As it was saved, or the standard one when what was saved cannot be a shortcut.</summary>
    public static Shortcut Saved(int? keyCode, int? modifiers) => Saved(keyCode, modifiers, Standard);

    /// <summary>As it was saved, or <paramref name="standard"/> when what was saved cannot be a shortcut.</summary>
    public static Shortcut Saved(int? keyCode, int? modifiers, Shortcut standard)
    {
        var made = new Shortcut(keyCode ?? standard.KeyCode, (ShortcutModifiers)(modifiers ?? (int)standard.Modifiers) & All);
        return made.IsUsable ? made : standard;
    }

    /// <summary>A shortcut taken from every app must not be a key someone types: it needs
    /// Ctrl, Alt or the Windows key held. Shift alone is a capital letter.</summary>
    public bool IsUsable => KeyCode is >= MinKeyCode and <= MaxKeyCode
        && (Modifiers & (ShortcutModifiers.Command | ShortcutModifiers.Control | ShortcutModifiers.Option)) != 0;

    /// <summary>The modifiers as Windows writes them, in its order: "Ctrl+Alt+Shift+Win+".</summary>
    public string Names =>
        (Modifiers.HasFlag(ShortcutModifiers.Control) ? "Ctrl+" : "") + (Modifiers.HasFlag(ShortcutModifiers.Option) ? "Alt+" : "")
        + (Modifiers.HasFlag(ShortcutModifiers.Shift) ? "Shift+" : "") + (Modifiers.HasFlag(ShortcutModifiers.Command) ? "Win+" : "");

    /// <summary>The whole shortcut for a label, given the key's name: "Ctrl+Alt+L".</summary>
    public string Label(string key) => Names + key;

    /// <summary>The modifiers in words, in Windows' order: Ctrl, Alt, Shift, Win.</summary>
    public IReadOnlyList<string> ModifierWords
    {
        get
        {
            var held = Modifiers;
            return new[] { (ShortcutModifiers.Control, "Ctrl"), (ShortcutModifiers.Option, "Alt"), (ShortcutModifiers.Shift, "Shift"), (ShortcutModifiers.Command, "Win") }
                .Where(m => held.HasFlag(m.Item1)).Select(m => m.Item2).ToList();
        }
    }

    /// <summary>The whole shortcut in words, spaced, to read and press without guessing: "Ctrl + Alt + Q".</summary>
    public string Spoken(string key) => string.Join(" + ", ModifierWords.Append(key));
}
