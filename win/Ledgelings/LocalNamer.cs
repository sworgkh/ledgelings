using System.Diagnostics;
using System.Net.Http;
using Ledgelings.Core;

namespace Ledgelings;

/// <summary>
/// The model that may name a snippet suggestion on Windows: LM Studio on this PC (SPEC §7.11.2). Nothing here can reach the
/// internet, whatever the settings say: it is asked only at an address of this computer, with no proxy and no redirect
/// followed, and not while LM Studio is linked to another machine that could answer in its place.
/// </summary>
public sealed class LocalNamer
{
    /// <summary>Puts one question to it; throws <see cref="SnippetSuggest.NoModelException"/> when there is nobody to ask.</summary>
    public required Func<SnippetSuggest.Question, CancellationToken, Task<string>> Ask { get; init; }

    /// <summary>A request to LM Studio, and its reply. The tests hand in their own.</summary>
    public delegate Task<string> Fetch(HttpRequestMessage request, TimeSpan timeout, CancellationToken cancel);

    /// <summary>LM Studio with <paramref name="name"/> installed; throws <see cref="SnippetSuggest.NoModelException"/> saying why not.</summary>
    public static async Task<LocalNamer> LmStudio(Uri? server, string name, Action<Spend.Usage> used, CancellationToken cancel,
                                                  Fetch? fetch = null, Func<CancellationToken, Task<bool>>? linked = null)
    {
        fetch ??= FetchHere;
        linked ??= LinkedElsewhere;
        if (server is null || !SnippetSuggest.IsThisComputer(server)) throw new SnippetSuggest.NoModelException(L10n.Tr("LM Studio is set to another computer"));
        var client = ChatClient.LmStudio(server, name);
        List<string> models;
        try { models = ChatClient.ParseModels(await fetch(new HttpRequestMessage(HttpMethod.Get, client.ModelsUrl), TimeSpan.FromSeconds(5), cancel)); }
        catch (Exception e) when (!cancel.IsCancellationRequested && e is not SnippetSuggest.NoModelException) { throw new SnippetSuggest.NoModelException(L10n.Tr("LM Studio is not running")); }
        // Asked for a model it does not have, LM Studio answers with any other.
        if (!models.Contains(name)) throw new SnippetSuggest.NoModelException(L10n.Tr("LM Studio does not have %@", name));
        if (await linked(cancel)) throw new SnippetSuggest.NoModelException(L10n.Tr("LM Studio is linked to another computer"));
        return new LocalNamer
        {
            Ask = async (question, stop) =>
            {
                string json;
                // Room for a thinking model to think before its few words.
                try { json = await fetch(client.Request(question.System, question.User, maxTokens: 800, temperature: 0), TimeSpan.FromSeconds(60), stop); }
                catch (Exception) when (!stop.IsCancellationRequested) { throw new SnippetSuggest.NoModelException(L10n.Tr("LM Studio is not running")); }
                var answer = ChatClient.ParseReply(json);
                used(answer.Usage ?? new Spend.Usage(0, 0, 0));
                return answer.Text;
            },
        };
    }

    /// <summary>No proxy (one could carry even a local address away) and no redirect: a server here may not send the question on.</summary>
    internal static readonly HttpClientHandler Straight = new() { UseProxy = false, AllowAutoRedirect = false };
    private static readonly HttpClient http = new(Straight) { Timeout = Timeout.InfiniteTimeSpan };

    /// <summary>The only way out of this file: to this computer, straight, or nowhere.</summary>
    internal static async Task<string> FetchHere(HttpRequestMessage request, TimeSpan timeout, CancellationToken cancel)
    {
        if (request.RequestUri is not { } url || !SnippetSuggest.IsThisComputer(url)) throw new InvalidOperationException("not this computer");
        using var limit = CancellationTokenSource.CreateLinkedTokenSource(cancel);
        limit.CancelAfter(timeout);
        using var response = await http.SendAsync(request, limit.Token);
        return await response.Content.ReadAsStringAsync(limit.Token);
    }

    /// <summary>LM Studio's <i>LM Link</i> lets another machine's model answer at this one's address, and its server does not say
    /// so. Its own <c>lms</c> tool does; without it, or without a clear answer, it counts as linked.</summary>
    internal static async Task<bool> LinkedElsewhere(CancellationToken cancel)
    {
        var lms = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), ".lmstudio", "bin", "lms.exe");
        if (!File.Exists(lms)) return true;
        try
        {
            using var process = Process.Start(new ProcessStartInfo(lms, "link status --json") { RedirectStandardOutput = true, UseShellExecute = false, CreateNoWindow = true });
            if (process is null) return true;
            using var limit = CancellationTokenSource.CreateLinkedTokenSource(cancel);
            limit.CancelAfter(TimeSpan.FromSeconds(15));
            try
            {
                var said = await process.StandardOutput.ReadToEndAsync(limit.Token);
                await process.WaitForExitAsync(limit.Token);
                return process.ExitCode != 0 || SnippetSuggest.IsLinkedElsewhere(said);
            }
            catch (OperationCanceledException)
            {
                try { process.Kill(); } catch (InvalidOperationException) { }
                cancel.ThrowIfCancellationRequested();
                return true;
            }
        }
        catch (Exception e) when (e is System.ComponentModel.Win32Exception or IOException or InvalidOperationException) { return true; }
    }
}
