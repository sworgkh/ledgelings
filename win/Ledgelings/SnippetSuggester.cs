using System.Windows.Threading;
using Ledgelings.Core;
using Clipboard = Ledgelings.Core.Clipboard;

namespace Ledgelings;

/// <summary>
/// Looks through the clipboard history for texts copied again and again and suggests them as snippets, in the picker and on
/// the Clipboard tab (SPEC §7.11.2). It runs when asked and, with the daily run on, once a day while nobody is at the PC; the
/// owner coming back stops it, and it starts over at the next quiet moment. What it found, and fingerprints of what was
/// dismissed, are in <c>snippet-suggestions.json</c>. Lives on the UI thread, as the book does.
/// </summary>
public sealed class SnippetSuggester : IDisposable
{
    private readonly AppSettings settings;
    private readonly ClipBook book;
    private readonly SpendLedger? spend;
    private DispatcherTimer? timer;

    public string FilePath { get; }
    public SnippetSuggest.Memory Memory { get; private set; }
    public bool IsLooking { get; private set; }
    /// <summary>The suggestions, or whether it is looking, changed.</summary>
    public event Action? Changed;

    /// <summary>Seconds since the last key or mouse move, in any app.</summary>
    public Func<double> Idle { get; set; } = Desktop.IdleSeconds;
    /// <summary>The model to ask, or <see cref="SnippetSuggest.NoModelException"/>. The tests hand in their own.</summary>
    public Func<CancellationToken, Task<LocalNamer>> Namer { get; set; }

    public SnippetSuggester(AppSettings settings, ClipBook book, SpendLedger? spend)
    {
        this.settings = settings; this.book = book; this.spend = spend;
        FilePath = Path.Combine(book.Store.Directory, "snippet-suggestions.json");
        Memory = Load() ?? new();
        Namer = cancel =>
        {
            var name = settings.TalkModel.Trim();
            return LocalNamer.LmStudio(settings.TalkServerUri, name, usage => spend?.Record(ChatClient.Provider.LmStudio, name, usage, Spend.Purpose.Snippets), cancel);
        };
        // A copy forgotten, a snippet added or protected: a suggestion may have to go, from the file too.
        book.Changed += DropStale;
    }

    /// <summary>What to show now: nothing while the feature or the clipboard manager is off.</summary>
    public IReadOnlyList<SnippetSuggest.Suggestion> Suggestions =>
        settings.SnippetSuggestEnabled && settings.ClipboardEnabled ? Memory.Standing(book.History, book.Snippets) : new List<SnippetSuggest.Suggestion>();

    /// <summary>Finds them now. False when it is off, looking already, or was stopped.</summary>
    public async Task<bool> Find(DateTimeOffset? at = null, CancellationToken cancel = default)
    {
        if (IsLooking || !settings.SnippetSuggestEnabled || !settings.ClipboardEnabled) return false;
        var now = at ?? DateTimeOffset.Now;
        IsLooking = true;
        Changed?.Invoke();
        try
        {
            var limits = new SnippetSuggest.Limits(settings.SnippetSuggestDays, settings.SnippetSuggestMinCount, settings.SnippetSuggestMinLength);
            var counted = SnippetSuggest.Count(book.History, book.Snippets, limits, now, Memory.Knows);
            LocalNamer? namer = null;
            string? trouble = null;
            if (counted.Candidates.Count > 0 && settings.SnippetSuggestModel != SnippetSuggest.Model.Off)
            {
                try { namer = await Namer(cancel); }
                catch (SnippetSuggest.NoModelException e) { trouble = e.Message; }
            }
            var made = await SnippetSuggest.Suggest(counted.Candidates, Memory.Fingerprint, namer is null ? null : q => namer.Ask(q, cancel));
            // Dismissed or accepted while it looked: those stay gone.
            var settled = Memory.Dismissed.Concat(Memory.Accepted).ToHashSet();
            Memory.Suggestions = made.Suggestions.Where(s => !s.Keys.Any(settled.Contains)).ToList();
            Memory.RanWith = made.Named > 0 ? SnippetSuggest.Model.LmStudio : SnippetSuggest.Model.Off;
            Memory.Trouble = made.Trouble ?? (made.Named > 0 ? null : trouble);
            Memory.LastRun = now;
            Save();
            return true;
        }
        catch (OperationCanceledException) { return false; }
        finally
        {
            IsLooking = false;
            Changed?.Invoke();
        }
    }

    // MARK: Once a day

    /// <summary>Looks every minute whether today's search may start.</summary>
    public void Watch()
    {
        timer = new DispatcherTimer { Interval = TimeSpan.FromMinutes(1) };
        timer.Tick += (_, _) => _ = LookIfQuiet();
        timer.Start();
    }

    /// <summary>Starts today's search if it is due and nobody is at the PC; a key or the mouse stops it.</summary>
    internal async Task<bool> LookIfQuiet()
    {
        if (!settings.SnippetSuggestEnabled || !settings.SnippetSuggestDaily || !settings.ClipboardEnabled || IsLooking
            || !SnippetSuggest.IsDue(Memory.LastRun, DateTimeOffset.Now, Idle())) return false;
        using var stop = new CancellationTokenSource();
        var search = Find(cancel: stop.Token);
        while (!search.IsCompleted)
        {
            if (Idle() < 1) stop.Cancel();
            await Task.WhenAny(search, Task.Delay(250));
        }
        return await search;
    }

    // MARK: The owner's answer

    /// <summary>Into the snippets, at the end of the first folder. The new snippet, or null when it is gone.</summary>
    public Guid? Accept(Guid id)
    {
        if (Memory.Suggestions.FirstOrDefault(s => s.Id == id) is not { } s) return null;
        Memory.Accept(id);
        Save();
        var made = book.AddSnippet(s.Title, s.Text);
        Changed?.Invoke();
        return made;
    }

    /// <summary>Gone, and never suggested again.</summary>
    public void Dismiss(Guid id)
    {
        Memory.Dismiss(id);
        Save();
        Changed?.Invoke();
    }

    public void ForgetDismissed()
    {
        Memory.Dismissed.Clear();
        Save();
        Changed?.Invoke();
    }

    /// <summary>Who named the last ones and when, or that it has not looked yet.</summary>
    public string Status
    {
        get
        {
            if (Memory.LastRun is not { } last) return L10n.Tr("Not looked yet.");
            var when = last.ToLocalTime().ToString("g", Languages.Current.Culture());
            var how = Memory.RanWith == SnippetSuggest.Model.LmStudio ? L10n.Tr("Counted, then named by LM Studio on this PC, %@.", when) : L10n.Tr("Counted only, %@.", when);
            return string.IsNullOrEmpty(Memory.Trouble) ? how : how + " " + L10n.Tr("No model: %@.", Memory.Trouble);
        }
    }

    // MARK: File

    private void DropStale()
    {
        var standing = Memory.Standing(book.History, book.Snippets);
        if (standing.Count == Memory.Suggestions.Count) return;
        Memory.Suggestions = standing;
        Save();
        Changed?.Invoke();
    }

    private SnippetSuggest.Memory? Load()
    {
        try { return File.Exists(FilePath) ? SnippetSuggest.Memory.FromJson(File.ReadAllText(FilePath)) : null; }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { return null; }
    }

    private void Save()
    {
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(FilePath)!);
            File.WriteAllText(FilePath, Memory.ToJson());
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { Console.Error.WriteLine("Ledgelings snippet suggestions: " + e.Message); }
    }

    public void Dispose()
    {
        timer?.Stop();
        book.Changed -= DropStale;
    }
}
