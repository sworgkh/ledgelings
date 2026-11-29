using Clip = Ledgelings.Core.Clipboard.Clip;
using Snippet = Ledgelings.Core.Clipboard.Snippet;

namespace Ledgelings.Core.Tests;

/// <summary>Ticking several rows of the clipboard picker and pasting them as one (SPEC §7.11), as the Mac's ClipboardTicksTests.</summary>
public class ClipTicksTests
{
    private static readonly DateTimeOffset T0 = DateTimeOffset.FromUnixTimeSeconds(1_800_000_000);

    [Fact]
    public void TicksKeepTheirOrderAndUntickingRenumbersTheRest()
    {
        Guid a = Guid.NewGuid(), b = Guid.NewGuid(), c = Guid.NewGuid(), d = Guid.NewGuid();
        var ticks = new Clipboard.Ticks();
        foreach (var id in new[] { c, a, d, b }) ticks.Toggle(id);
        Assert.Equal(new[] { c, a, d, b }, ticks.Order);
        Assert.Equal(new int?[] { 1, 2, 3, 4 }, new[] { c, a, d, b }.Select(ticks.Number));
        ticks.Toggle(a);
        Assert.Null(ticks.Number(a));
        Assert.Equal(new int?[] { 1, 2, 3 }, new[] { c, d, b }.Select(ticks.Number));     // the ones after it move up
        ticks.Toggle(a);
        Assert.Equal(4, ticks.Number(a));                                                   // ticked again, the last in turn
        ticks.Keep(new HashSet<Guid> { a, b, c });
        Assert.Equal(new[] { c, b, a }, ticks.Order);                                       // a tick on a row gone goes
        ticks.Clear();
        Assert.True(ticks.IsEmpty && ticks.Count == 0);
    }

    [Fact]
    public void EverySeparatorJoins()
    {
        var words = new[] { "one", "two", "three" };
        var expected = new Dictionary<Clipboard.JoinWith, string>
        {
            [Clipboard.JoinWith.NewLine] = "one\r\ntwo\r\nthree", [Clipboard.JoinWith.Space] = "one two three",
            [Clipboard.JoinWith.Comma] = "one, two, three", [Clipboard.JoinWith.Nothing] = "onetwothree",
            [Clipboard.JoinWith.Custom] = "one | two | three",
        };
        foreach (var way in Clipboard.JoinWays) Assert.Equal(expected[way], string.Join(way.Separator(" | "), words));
        Assert.Equal("\r\n--\r\n", Clipboard.JoinWith.Custom.Separator("\\n--\\n"));      // \n in my own is a new line
        Assert.Equal("\t", Clipboard.JoinWith.Custom.Separator("\\t"));
        Assert.Equal(Clipboard.JoinWith.Comma, Clipboard.JoinWithNamed("comma"));
        Assert.Equal(Clipboard.JoinWith.NewLine, Clipboard.JoinWithNamed("sideways"));
        Assert.Equal(Clipboard.JoinWays, Clipboard.JoinWays.Select(w => Clipboard.JoinWithNamed(w.SavedName())));   // the Mac's saved names
    }

    [Fact]
    public void GatheringJoinsInTurnLeavesPicturesOutAndTakesProtectedWordsFromTheSecretStore()
    {
        var history = new Clipboard.History();
        history.Add(new Clip { Text = "first copy", CopiedAt = T0 });
        history.Add(new Clip { Text = "second copy", CopiedAt = T0.AddSeconds(1) });
        history.Add(Clip.FromPicture(new Clipboard.Picture { Width = 4, Height = 4, Digest = "d", Types = { "PNG" } }, T0.AddSeconds(2)));
        var book = new Clipboard.SnippetBook();
        var sig = Snippet.Make("Sig", "Best regards");
        var wifi = Snippet.Make("Wi-Fi", isProtected: true).Sealed("pixel-perfect-42");
        book.Add(sig);
        book.Add(wifi);
        Guid first = history.Clips.First(c => c.Text == "first copy").Id, second = history.Clips.First(c => c.Text == "second copy").Id;
        var picture = history.Clips.First(c => c.Kind == Clipboard.Kind.Image).Id;

        var asked = new List<string>();
        string SecretWords(Snippet s) { asked.Add(s.Title); return s.Protected ? "pixel-perfect-42" : s.Text; }
        var gathered = Clipboard.Gather(new Clipboard.Ticks(new[] { second, wifi.Id, picture, sig.Id, first }), history, book, "\n", SecretWords);
        Assert.Equal("second copy\npixel-perfect-42\nBest regards\nfirst copy", gathered.Text);    // in the order ticked
        Assert.True(gathered.Joined == 4 && gathered.PicturesLeftOut == 1 && gathered.Secret);
        Assert.Equal(new[] { "Wi-Fi" }, asked);                                                   // only the protected one is read
        Assert.Equal(Clipboard.Mask, wifi.Preview());                                            // the picker still shows its dots

        var plain = Clipboard.Gather(new Clipboard.Ticks(new[] { first, sig.Id, Guid.NewGuid() }), history, book, ", ", _ => "");
        Assert.True(plain.Text == "first copy, Best regards" && !plain.Secret && plain.Joined == 2);   // a tick on something gone is skipped

        history.Add(new Clip { Text = "pixel-perfect-42", CopiedAt = T0.AddSeconds(3) });
        Assert.True(Clipboard.Gather(new Clipboard.Ticks(new[] { history.Clips[0].Id }), history, book, "", _ => "").Secret);   // a copy of protected words
    }

    [Fact]
    public void ThePickerTicksInTurnAndAPictureHasNoBox()
    {
        var history = new Clipboard.History();
        for (int i = 0; i < 3; i++) history.Add(new Clip { Text = $"copy {i}", CopiedAt = T0.AddSeconds(i) });
        history.Add(Clip.FromPicture(new Clipboard.Picture { Width = 2, Height = 2, Digest = "x", Types = { "PNG" } }, T0.AddSeconds(5)));
        var book = new Clipboard.SnippetBook();
        book.Add(Snippet.Make("Wi-Fi", isProtected: true));
        var p = new ClipPicker(() => (history, book)) { MultiOn = true };
        p.Refresh(selectFirst: true);
        Assert.False(p.SelectedRow!.Tickable);                                                   // the picture is newest
        Assert.False(p.Tick(p.SelectedRow!));
        var copy1 = p.Rows.First(r => r.Text == "copy 1");
        var wifi = p.Rows.First(r => r.Title == "Wi-Fi");
        var copy2 = p.Rows.First(r => r.Text == "copy 2");
        Assert.True(p.Tick(copy1) && p.Tick(wifi) && p.Tick(copy2));
        Assert.Equal(new[] { copy1.Id, wifi.Id, copy2.Id }, p.Ticks.Order);
        Assert.Equal(Clipboard.Mask, p.Rows.First(r => r.Id == wifi.Id).Text);                  // ticked, still dots
        p.Tick(wifi);
        Assert.Equal(2, p.Ticks.Number(copy2.Id));                                              // unticking moves the rest up
        history.Remove(copy1.Id);
        p.Refresh();
        Assert.Equal(new[] { copy2.Id }, p.Ticks.Order);                                         // a forgotten copy loses its tick
        p.Search("nothing like it");
        Assert.Equal(1, p.Ticks.Count);                                                         // a search hiding it keeps it
        p.MultiOn = false;
        Assert.False(p.Tick(copy2));
    }

    /// <summary>AGENTS rule 4: the tick box and the paste button are pictures, their tags naming their keys in words.</summary>
    [Fact]
    public void EveryControlHasItsPictureAndATooltipNamingItsKey()
    {
        foreach (var button in Clipboard.Buttons)
        {
            var icon = button.Icon();
            Assert.True(icon.Count == 11 && icon.All(r => r.Length == 11 && r.All(ch => ch is '.' or '#')), button.ToString());
            Assert.Contains("Ctrl + ", button.Key());
            Assert.Contains($"({button.Key()})", Languages.With(Language.English, () => button.Tooltip()));
            Assert.Contains($"({button.Key()})", Languages.With(Language.Russian, () => button.Tooltip()));
            Assert.NotEqual(Languages.With(Language.English, () => button.Tooltip()), Languages.With(Language.Russian, () => button.Tooltip()));
        }
        Assert.Equal(2, Clipboard.Buttons.Select(b => string.Join("", b.Icon())).Distinct().Count());
    }
}
