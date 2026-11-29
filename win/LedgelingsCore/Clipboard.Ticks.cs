namespace Ledgelings.Core;

/// <summary>
/// Pasting several at once (SPEC §7.11), the Mac's <c>Clipboard+Ticks.swift</c>: rows of the picker are ticked, each
/// wearing the number of its turn (1, 2, 3…), and one paste puts them all down joined into one text, in the order they
/// were ticked. Only words are joined: a picture has no box, and one ticked anyway is left out and counted. Files join
/// as their paths. A protected snippet joins with its own words from the secret store, never shown in the picker; the
/// joined text is then pasted concealed and taken off the clipboard again.
/// </summary>
public static partial class Clipboard
{
    /// <summary>What goes between two ticked entries. Saved by the Mac's names: newLine, space, comma, nothing, custom.</summary>
    public enum JoinWith { NewLine, Space, Comma, Nothing, Custom }

    public static IReadOnlyList<JoinWith> JoinWays { get; } = Enum.GetValues<JoinWith>();

    public static string Title(this JoinWith way) => way switch
    {
        JoinWith.NewLine => L10n.Tr("New line"),
        JoinWith.Space => L10n.Tr("Space"),
        JoinWith.Comma => L10n.Tr("Comma and space"),
        JoinWith.Nothing => L10n.Tr("Nothing"),
        _ => L10n.Tr("My own"),
    };

    /// <summary>The separator itself; Custom is the owner's own, with \n and \t in it a new line and a tab.
    /// Windows pastes text with \r\n line ends, so a new line here is \r\n.</summary>
    public static string Separator(this JoinWith way, string custom) => way switch
    {
        JoinWith.NewLine => "\r\n",
        JoinWith.Space => " ",
        JoinWith.Comma => ", ",
        JoinWith.Nothing => "",
        _ => custom.Replace("\\n", "\r\n").Replace("\\t", "\t"),
    };

    /// <summary>The saved name, as on the Mac.</summary>
    public static string SavedName(this JoinWith way) => way switch
    {
        JoinWith.NewLine => "newLine",
        JoinWith.Space => "space",
        JoinWith.Comma => "comma",
        JoinWith.Nothing => "nothing",
        _ => "custom",
    };

    /// <summary>A saved name, or a new line for one not known.</summary>
    public static JoinWith JoinWithNamed(string? name) => JoinWays.FirstOrDefault(w => w.SavedName() == name, JoinWith.NewLine);

    /// <summary>The rows ticked, in the order they were ticked.</summary>
    public sealed class Ticks
    {
        private readonly List<Guid> order = new();

        public Ticks(IEnumerable<Guid>? order = null) { if (order is not null) this.order.AddRange(order); }

        public IReadOnlyList<Guid> Order => order;
        public int Count => order.Count;
        public bool IsEmpty => order.Count == 0;

        /// <summary>Ticks <paramref name="id"/> as the last in turn, or unticks it, and the ones after it move up a place.</summary>
        public void Toggle(Guid id) { if (!order.Remove(id)) order.Add(id); }

        /// <summary>Its turn, from 1; null when it is not ticked.</summary>
        public int? Number(Guid id) => order.IndexOf(id) is var at and >= 0 ? at + 1 : null;

        /// <summary>Ticks on rows that no longer exist go; the others keep their turn.</summary>
        public void Keep(ISet<Guid> existing) => order.RemoveAll(id => !existing.Contains(id));

        public void Clear() => order.Clear();
    }

    /// <summary>The ticked entries as one text: how many went in, how many pictures were left out, and whether it holds
    /// a protected snippet's words (pasted concealed, taken off the clipboard after).</summary>
    public sealed record Gathered(string Text, int Joined, int PicturesLeftOut, bool Secret);

    /// <summary>Joins the entries <paramref name="ticks"/> names, in their order, with <paramref name="separator"/>. A
    /// protected snippet's words come from <paramref name="secretWords"/>; a copy of them in the history makes the whole
    /// text secret too. Ticks on entries gone are skipped.</summary>
    public static Gathered Gather(Ticks ticks, History history, SnippetBook snippets, string separator, Func<Snippet, string> secretWords)
    {
        var parts = new List<string>();
        int pictures = 0;
        var secret = false;
        foreach (var id in ticks.Order)
        {
            if (history.Clips.FirstOrDefault(c => c.Id == id) is { } clip)
            {
                if (clip.Kind == Kind.Image) { pictures++; continue; }
                if (snippets.MaskFor(clip) is not null) secret = true;
                parts.Add(clip.Text);
            }
            else if (snippets.Find(id) is { } snippet)
            {
                if (snippet.Protected) { secret = true; parts.Add(secretWords(snippet)); }
                else parts.Add(snippet.Text);
            }
        }
        return new Gathered(string.Join(separator, parts), parts.Count, pictures, secret);
    }

    /// <summary>The tick box on every row and the button that pastes the ticked ones.</summary>
    public enum Button { Tick, PasteTicked }

    public static IReadOnlyList<Button> Buttons { get; } = Enum.GetValues<Button>();

    /// <summary>The key, spelled out as Windows names it, the same in every language.</summary>
    public static string Key(this Button button) => button == Button.Tick ? "Ctrl + K" : "Ctrl + Enter";

    public static string Tooltip(this Button button) => button == Button.Tick
        ? L10n.Tr("Tick to paste together, in turn (%@)", button.Key())
        : L10n.Tr("Paste the ticked ones as one (%@)", button.Key());

    /// <summary>A pixel picture, 11×11, # ink and . paper: the Mac's.</summary>
    public static IReadOnlyList<string> Icon(this Button button) => button == Button.Tick
        ? new[] { "...........", ".#########.", ".#.......#.", ".#.......#.", ".#.......#.", ".#.......#.", ".#.......#.", ".#.......#.", ".#.......#.", ".#########.", "..........." }
        : new[] { "###..#.....", ".....#.....", "###..#..#..", ".....#..##.", "###..######", ".....#..##.", "###..#..#..", ".....#.....", "###..#.....", "...........", "..........." };
}
