namespace Ledgelings.Core.Tests;

/// <summary>Counting what is copied often, with made-up copies, and what a model on this PC may add: the Mac's cases.</summary>
public class SnippetSuggestTests
{
    private static readonly DateTimeOffset now = DateTimeOffset.FromUnixTimeSeconds(1_798_000_000);

    private static Clipboard.History History(params (string Text, double[] DaysAgo)[] copies)
    {
        var h = new Clipboard.History();
        foreach (var (text, at) in copies.SelectMany(c => c.DaysAgo.Select(d => (c.Text, d))).OrderByDescending(x => x.d))
            h.Add(new Clipboard.Clip { Text = text, CopiedAt = now.AddDays(-at) });
        return h;
    }

    private static List<SnippetSuggest.Candidate> Count(Clipboard.History h, Clipboard.SnippetBook? book = null, SnippetSuggest.Limits? limits = null, Func<string, bool>? known = null) =>
        SnippetSuggest.Count(h, book ?? new(), limits ?? new(), now, known).Candidates.ToList();

    [Fact]
    public void AClipRemembersItsEarlierCopiesInTheMacsFormat()
    {
        var h = History(("git fetch origin", new[] { 3.0, 2, 1 }));
        Assert.Equal(3, Assert.Single(h.Clips).CopyTimes.Count());
        for (var i = 0; i < 300; i++) h.Add(new Clipboard.Clip { Text = "git fetch origin", CopiedAt = now.AddSeconds(i) });
        Assert.Equal(Clipboard.CopiesCounted, h.Clips[0].Earlier!.Count);
        var folder = Path.Combine(Path.GetTempPath(), "suggest-" + Guid.NewGuid());
        try
        {
            var store = new Clipboard.Store(folder);
            store.Save(h);
            Assert.Contains("\"earlier\": [", File.ReadAllText(store.HistoryFile));
            Assert.Equal(Clipboard.CopiesCounted, store.LoadHistory().Clips[0].Earlier!.Count);
        }
        finally { Directory.Delete(folder, true); }
    }

    [Fact]
    public void WhatIsCopiedOftenIsFoundTheMostDailyFirst()
    {
        var found = Count(History(("git fetch origin && git rebase origin/main", new[] { 9.0, 8, 7, 6, 1 }),
            ("12 Herzl Street, Tel Aviv", new[] { 2.03, 2.02, 2.01, 2.005, 2.004, 2.003 }), ("a sentence copied only twice", new[] { 3.0, 1 })));
        Assert.Equal(new[] { "git fetch origin && git rebase origin/main", "12 Herzl Street, Tel Aviv" }, found.Select(c => c.Text));
        Assert.Equal((5, 8), (found[0].Times.Count, found[0].Days));
    }

    [Fact]
    public void NearlyTheSameWordsAreCountedTogetherAndCommandsAreNot()
    {
        var found = Assert.Single(Count(History(("Best regards, Dana Levi", new[] { 5.0, 4 }), ("best regards,\r\nDana Levi", new[] { 3.0 }), ("  Best regards, Dana Levi.  ", new[] { 2.0 }))));
        Assert.Equal(("Best regards, Dana Levi", 4, 3), (found.Text, found.Times.Count, found.Clips.Count));
        Assert.Empty(Count(History(("git branch -d old-work", new[] { 5.0, 4 }), ("git branch -D old-work", new[] { 3.0 }))));
        const double second = 1.0 / 86_400;
        Assert.Empty(Count(History(("the weekly report link", new[] { 2, 2 - second, 2 - 2 * second }))));
        Assert.Empty(Count(History(("internationalization", new[] { 3.0, 2, 1 }))));
        var old = History(("the weekly report link", new[] { 40.0, 35, 2 }));
        Assert.Empty(Count(old));
        Assert.Single(Count(old, limits: new(Days: 60)));
    }

    [Fact]
    public async Task ASecretCopiedAHundredTimesIsNeverCountedNorAskedAbout()
    {
        var days = Enumerable.Range(0, 20).Select(d => d + 0.5).ToArray();
        var copies = SecretFilterTests.Secrets.Select(s => (s.Text, days)).Append(("Thanks, I will have a look today", days)).ToArray();
        var found = Count(History(copies), limits: new(MinCount: 2, MinLength: 4));
        Assert.Equal("Thanks, I will have a look today", Assert.Single(found).Text);
        var asked = new List<string>();
        await SnippetSuggest.Suggest(found, k => k, q => { asked.Add(q.System + q.User); return Task.FromResult("Quick reply"); });
        Assert.All(SecretFilterTests.Secrets, s => Assert.DoesNotContain(s.Text, Assert.Single(asked)));
    }

    [Fact]
    public void WhatIsASnippetOrDismissedIsNotSuggestedAndTheFileKeepsNoWordsOfIt()
    {
        var h = History(("Best regards, Dana Levi", new[] { 3.0, 2, 1 }), ("see you at the usual place", new[] { 3.0, 2, 1 }));
        var book = new Clipboard.SnippetBook();
        book.Add(Clipboard.Snippet.Make("Sign", "best regards\nDana Levi"));
        var found = Assert.Single(Count(h, book));
        var memory = new SnippetSuggest.Memory { LastRun = now, RanWith = SnippetSuggest.Model.LmStudio };
        memory.Suggestions.Add(new() { Title = "Place", Text = found.Text, Keys = found.Keys.Select(memory.Fingerprint).ToList(), Clips = found.Clips.ToList(), Copies = 3, Days = 2 });
        Assert.Single(memory.Standing(h, book));
        Assert.Empty(memory.Standing(new(), book));                             // its copies forgotten, it goes
        memory.Dismiss(memory.Suggestions[0].Id);
        Assert.DoesNotContain("usual", memory.ToJson());
        Assert.Contains("\"ranWith\": \"lmStudio\"", memory.ToJson());         // the Mac's names
        var again = SnippetSuggest.Memory.FromJson(memory.ToJson())!;
        Assert.Empty(Count(History(("See you, at the usual place!", new[] { 3.0, 2, 1 })), book, known: again.Knows));
        Assert.Null(SnippetSuggest.Memory.FromJson("{ damaged"));
    }

    private static SnippetSuggest.Candidate Candidate(string text, int copies) =>
        new(text, new[] { SnippetSuggest.Normal(text) }, new[] { Guid.NewGuid() }, Enumerable.Range(0, copies).Select(i => now.AddDays(i).AddMinutes(text.Length)).ToList());

    [Fact]
    public async Task AModelNamesAndJoinsButNeverWritesTheWords()
    {
        var all = new[] { Candidate("Best regards, Dana Levi", 5), Candidate("Best regards, Dana Levi, Pixel", 3), Candidate("git push origin main", 4), Candidate("git push origin main --force", 3) };
        var made = await SnippetSuggest.Suggest(all, k => "#" + k, q => Task.FromResult(
            q.User.EndsWith("Same?") ? "Yes." : q.User.Contains("Best regards") ? "\"E-mail sign-off\"" : "Text:\nI pushed it for you"));
        Assert.Equal(new[] { "Best regards, Dana Levi", "git push origin main", "git push origin main --force" }, made.Suggestions.Select(s => s.Text));
        Assert.Equal(("E-mail sign-off", 8, 2), (made.Suggestions[0].Title, made.Suggestions[0].Copies, made.Suggestions[0].Keys.Count));
        Assert.Equal("git push origin main", made.Suggestions[1].Title);
    }

    [Fact]
    public async Task NoModelStillSuggestsAndAStopStops()
    {
        var all = new[] { Candidate("https://www.example.com/board/7?tab=all", 3), Candidate("Thanks, see you there", 3) };
        var calls = 0;
        var gone = await SnippetSuggest.Suggest(all, k => k, _ => { calls++; throw new SnippetSuggest.NoModelException("not running"); });
        Assert.Equal((new[] { "example.com/board/7", "Thanks, see you there" }, "not running", 1), (gone.Suggestions.Select(s => s.Title).ToArray(), gone.Trouble, calls), new TitlesEqual());
        await Assert.ThrowsAsync<OperationCanceledException>(() => SnippetSuggest.Suggest(all, k => k, _ => throw new OperationCanceledException()));
    }

    private sealed class TitlesEqual : IEqualityComparer<(string[], string?, int)>
    {
        public bool Equals((string[], string?, int) a, (string[], string?, int) b) => a.Item1.SequenceEqual(b.Item1) && a.Item2 == b.Item2 && a.Item3 == b.Item3;
        public int GetHashCode((string[], string?, int) x) => x.Item3;
    }

    [Fact]
    public void OnlyThisComputerPassesAndAnUnclearLinkIsAYes()
    {
        foreach (var here in new[] { "http://localhost:1234", "http://127.0.0.1:1234/v1/models", "http://[::1]:1234", "http://LOCALHOST:1" }) Assert.True(SnippetSuggest.IsThisComputer(new Uri(here)), here);
        foreach (var away in new[] { "https://openrouter.ai/api/v1", "http://192.168.1.20:1234", "http://my-pc.local:1234", "http://localhost.example.com", "http://localhost@example.com/", "http://0.0.0.0:1234", "ftp://localhost" })
            Assert.False(SnippetSuggest.IsThisComputer(new Uri(away)), away);
        Assert.False(SnippetSuggest.IsLinkedElsewhere("""{"status":"offline","peers":[]}"""));
        foreach (var yes in new[] { """{"status":"online","peers":[{"deviceName":"tower"}]}""", "", "LM Link not running", "{}", "[]" }) Assert.True(SnippetSuggest.IsLinkedElsewhere(yes), yes);
    }

    [Fact]
    public void OnceADayAndOnlyWhileNobodyIsThere()
    {
        Assert.True(SnippetSuggest.IsDue(null, now, 600));
        Assert.False(SnippetSuggest.IsDue(null, now, 5));
        Assert.False(SnippetSuggest.IsDue(now, now, 600));
        Assert.True(SnippetSuggest.IsDue(now.AddHours(-25), now, 600));
    }

    [Fact]
    public void ThePickerPutsThemAfterTheSnippetsAndTabGoesRound()
    {
        var h = History(("a copy", new[] { 1.0 }));
        var book = new Clipboard.SnippetBook();
        book.Add(Clipboard.Snippet.Make("Mine", "my own"));
        var offered = new SnippetSuggest.Suggestion { Title = "Address", Text = "12 Herzl Street", Copies = 14, Days = 9 };
        var picker = new ClipPicker(() => (h, book)) { First = ClipPicker.Group.Snippets, Suggested = () => new[] { offered }, MultiOn = true };
        picker.Refresh(selectFirst: true, now: now);
        Assert.Equal(new[] { ClipPicker.Group.Snippets, ClipPicker.Group.Suggested, ClipPicker.Group.Recent }, picker.Rows.Select(r => r.Group));
        Assert.Equal("copied 14 times in 9 days", picker.Rows[1].Detail);
        Assert.False(picker.Tick(picker.Rows[1]));
        var seen = Enumerable.Range(0, 3).Select(_ => { picker.JumpGroup(); return picker.SelectedRow!.Group; }).ToList();
        Assert.Equal(new[] { ClipPicker.Group.Suggested, ClipPicker.Group.Recent, ClipPicker.Group.Snippets }, seen);
        picker.Search("herzl");
        Assert.Equal(offered.Id, Assert.Single(picker.Rows).Id);
    }

    [Fact]
    public void TheButtonsArePicturesNamingTheirKeyAndTheCallsHaveTheirLineInCosts()
    {
        foreach (var b in SnippetSuggest.Buttons)
        {
            Assert.True(b.Icon().Count == 11 && b.Icon().All(r => r.Length == 11));
            Assert.Contains(b.Key(), b.Tooltip());
        }
        var record = new Spend.Record(now, "LM Studio", "m", new Spend.Usage(5, 2, 0), Spend.Purpose.Snippets);
        Assert.Equal("Snippet suggestions", Assert.Single(Spend.Summarise(new[] { record }, now).ByPurpose).Purpose);
        Assert.Equal("snippets", record.Purpose);
    }
}
