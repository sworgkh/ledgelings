using System.Net.Http;
using Ledgelings.Core;
using Ledgelings.Native;
using Clipboard = Ledgelings.Core.Clipboard;

namespace Ledgelings.Tests;

/// <summary>The snippet suggestions in the app: their settings, their file, and that nothing about them can leave this PC. Every
/// copy and every secret here is made up.</summary>
public class SnippetSuggesterTests
{
    private static (AppSettings Settings, ClipBook Book, SnippetSuggester Suggester, string Folder) World()
    {
        var settings = new AppSettings(new MemorySettingsStore(), new MemorySecretStore());
        var folder = Path.Combine(Path.GetTempPath(), "suggest-" + Guid.NewGuid());
        var book = new ClipBook(folder, new MemorySecretStore());
        foreach (var (text, n) in new[] { ("Best regards, Dana Levi", 4), ("hunter2hunter2", 9), ("4111 1111 1111 1111", 9) })
            for (var day = n - 1; day >= 0; day--) book.Add(new Clipboard.Clip { Text = text, CopiedAt = DateTimeOffset.Now.AddDays(-day).AddMinutes(-1) }, 500, 0);
        var suggester = new SnippetSuggester(settings, book, null) { Namer = _ => throw new SnippetSuggest.NoModelException("no model in a test") };
        return (settings, book, suggester, folder);
    }

    [Fact]
    public void TheDefaultsAndAChangeSurviveARelaunch()
    {
        var store = new MemorySettingsStore();
        var secrets = new MemorySecretStore();
        var s = new AppSettings(store, secrets);
        Assert.True(s.SnippetSuggestEnabled && s.SnippetSuggestDaily && s.SnippetSuggestDays == 30 && s.SnippetSuggestMinCount == 3 && s.SnippetSuggestMinLength == 10);
        Assert.Equal(SnippetSuggest.Model.LmStudio, s.SnippetSuggestModel);
        s.SnippetSuggestEnabled = false; s.SnippetSuggestDaily = false; s.SnippetSuggestDays = 14; s.SnippetSuggestMinCount = 5; s.SnippetSuggestMinLength = 20;
        s.SnippetSuggestModel = SnippetSuggest.Model.Off;
        var again = new AppSettings(store, secrets);
        Assert.True(!again.SnippetSuggestEnabled && !again.SnippetSuggestDaily && again.SnippetSuggestDays == 14 && again.SnippetSuggestMinCount == 5 && again.SnippetSuggestMinLength == 20);
        Assert.Equal(SnippetSuggest.Model.Off, again.SnippetSuggestModel);
        store.Set("snippetSuggestDays", 9999); store.Set("snippetSuggestMinCount", 0); store.Set("snippetSuggestModel", "openRouter");
        var clamped = new AppSettings(store, secrets);
        Assert.True(clamped.SnippetSuggestDays == 365 && clamped.SnippetSuggestMinCount == 2 && clamped.SnippetSuggestModel == SnippetSuggest.Model.LmStudio);
    }

    [Fact]
    public async Task FoundDismissedAndRemembered()
    {
        var w = World();
        try
        {
            Assert.True(await w.Suggester.Find());
            Assert.Equal("Best regards, Dana Levi", Assert.Single(w.Suggester.Suggestions).Text);
            w.Suggester.Dismiss(w.Suggester.Suggestions[0].Id);
            var again = new SnippetSuggester(w.Settings, w.Book, null) { Namer = w.Suggester.Namer };
            await again.Find();
            Assert.Empty(again.Suggestions);
            Assert.DoesNotContain("Dana", File.ReadAllText(again.FilePath));
            again.ForgetDismissed();
            await again.Find();
            var made = again.Accept(Assert.Single(again.Suggestions).Id);
            Assert.Equal("Best regards, Dana Levi", w.Book.Snippets.Find(made!.Value)?.Text);
        }
        finally { Directory.Delete(w.Folder, true); }
    }

    /// <summary>The cloud brain on, its key there: LM Studio at this PC's address is all that is ever asked, and no secret is in it.</summary>
    [Fact]
    public async Task WithACloudBrainOnlyThisPcIsAsked()
    {
        var w = World();
        try
        {
            w.Settings.Brain = BrainKind.OpenRouter;
            w.Settings.OpenRouterKey = "a-made-up-key";
            var asked = new List<string>();
            LocalNamer.Fetch fetch = async (request, _, _) =>
            {
                asked.Add(request.RequestUri + " " + (request.Content is null ? "" : await request.Content.ReadAsStringAsync()) + " " + request.Headers);
                return request.RequestUri!.AbsolutePath.EndsWith("models") ? """{"data":[{"id":"tiny"}]}"""
                    : """{"choices":[{"message":{"content":"Sign-off"}}],"usage":{"prompt_tokens":9,"completion_tokens":2}}""";
            };
            w.Suggester.Namer = cancel => LocalNamer.LmStudio(w.Settings.TalkServerUri, "tiny", _ => { }, cancel, fetch, _ => Task.FromResult(false));
            Assert.True(await w.Suggester.Find());
            Assert.Equal("Sign-off", Assert.Single(w.Suggester.Suggestions).Title);
            Assert.Equal(2, asked.Count);
            Assert.All(asked, a => Assert.StartsWith("http://localhost:1234/v1/", a));
            foreach (var secret in new[] { "hunter2", "4111", "a-made-up-key" }) Assert.DoesNotContain(asked, a => a.Contains(secret));
        }
        finally { Directory.Delete(w.Folder, true); }
    }

    [Fact]
    public async Task AnotherComputerIsRefusedBeforeItIsAsked()
    {
        var asked = 0;
        LocalNamer.Fetch fetch = (_, _, _) => { asked++; return Task.FromResult("""{"data":[{"id":"tiny"}]}"""); };
        foreach (var away in new[] { "https://openrouter.ai/api", "http://192.168.1.20:1234" })
            await Assert.ThrowsAsync<SnippetSuggest.NoModelException>(() => LocalNamer.LmStudio(new Uri(away), "tiny", _ => { }, default, fetch, _ => Task.FromResult(false)));
        Assert.Equal(0, asked);
        await Assert.ThrowsAsync<SnippetSuggest.NoModelException>(() => LocalNamer.LmStudio(new Uri("http://127.0.0.1:1234"), "tiny", _ => { }, default, fetch, _ => Task.FromResult(true)));
        await Assert.ThrowsAsync<InvalidOperationException>(() => LocalNamer.FetchHere(new HttpRequestMessage(HttpMethod.Get, "https://openrouter.ai/api/v1/models"), TimeSpan.FromSeconds(1), default));
        Assert.False(LocalNamer.Straight.UseProxy);
        Assert.False(LocalNamer.Straight.AllowAutoRedirect);
    }
}
