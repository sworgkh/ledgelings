using Ledgelings.Core;

namespace Ledgelings;

/// <summary>TinyASR's language packs on this computer (SPEC §7.13), the Mac's <c>TinyASRPacks.swift</c>: fetched from
/// Telegram's page on Hugging Face when first wanted, checked against the hash they were published with, unpacked into
/// <c>%APPDATA%\Ledgelings\tinyasr</c>, and removed from Settings. Used from the UI thread.</summary>
public sealed class TinyAsrPacks
{
    public enum Stage { Missing, Fetching, Ready, Failed }
    /// <summary><paramref name="Part"/>: 0 to 1 while fetching; <paramref name="Bytes"/>: on disk once ready; <paramref name="Why"/>: after a failure.</summary>
    public sealed record State(Stage Stage, double Part = 0, long Bytes = 0, string Why = "");

    /// <summary>Gets one published file, telling how far it is: the network, or a stand-in in the tests.</summary>
    public delegate Task<byte[]> Fetch(Dictation.PackFile file, IProgress<double> progress, CancellationToken stop);

    public static TinyAsrPacks Shared { get; } = new(Path.Combine(JsonSettingsRoot, "tinyasr"), FromHuggingFace);
    private static string JsonSettingsRoot => Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "Ledgelings");
    private static readonly HttpClient web = new() { Timeout = Timeout.InfiniteTimeSpan };

    private readonly string directory;
    private readonly Fetch fetch;
    private readonly Dictionary<Dictation.Pack, double> fetching = new();
    private readonly Dictionary<Dictation.Pack, string> failures = new();
    private readonly Dictionary<Dictation.Pack, (Task Task, CancellationTokenSource Stop)> running = new();

    /// <summary>A pack came, went, or got further.</summary>
    public event Action? Changed;

    public TinyAsrPacks(string directory, Fetch fetch) { this.directory = directory; this.fetch = fetch; }

    public string PathOf(Dictation.PackFile file) => Path.Combine(directory, file.Name);
    private bool IsHere(Dictation.PackFile file) => new FileInfo(PathOf(file)) is { Exists: true } info && info.Length == file.UnpackedBytes;
    public bool IsReady(Dictation.Pack pack) => pack.Files().All(IsHere);

    /// <summary>What is still to come over the network.</summary>
    public long ToFetch(Dictation.Pack pack) => pack.Files().Where(f => !IsHere(f)).Sum(f => (long)f.Bytes);

    public State StateOf(Dictation.Pack pack) =>
        fetching.TryGetValue(pack, out var part) ? new(Stage.Fetching, Part: part)
        : IsReady(pack) ? new(Stage.Ready, Bytes: pack.Files().Sum(f => (long)f.UnpackedBytes))
        : failures.TryGetValue(pack, out var why) ? new(Stage.Failed, Why: why) : new(Stage.Missing);

    /// <summary>Fetches what is missing; a second call while it runs waits for the same fetch.</summary>
    public Task Get(Dictation.Pack pack)
    {
        if (running.TryGetValue(pack, out var now)) return now.Task;
        var stop = new CancellationTokenSource();
        fetching[pack] = 0;
        failures.Remove(pack);
        var task = Download(pack, stop.Token);
        if (!task.IsCompleted) running[pack] = (task, stop);
        Changed?.Invoke();
        return task;
    }

    public void Stop(Dictation.Pack pack) { if (running.TryGetValue(pack, out var now)) now.Stop.Cancel(); }

    private async Task Download(Dictation.Pack pack, CancellationToken stop)
    {
        try
        {
            Directory.CreateDirectory(directory);
            var wanted = pack.Files().Where(f => !IsHere(f)).ToList();
            double all = Math.Max(wanted.Sum(f => (long)f.Bytes), 1), before = 0;
            foreach (var file in wanted)
            {
                var start = before;
                var progress = new Progress<double>(part =>
                {
                    if (!fetching.TryGetValue(pack, out var was)) return;
                    fetching[pack] = Math.Max(was, (start + file.Bytes * part) / all);
                    Changed?.Invoke();
                });
                var packed = await fetch(file, progress, stop);
                stop.ThrowIfCancellationRequested();
                var target = PathOf(file);
                await Task.Run(() =>
                {
                    // Beside it first, so a file with this name is always a whole one.
                    File.WriteAllBytes(target + ".part", file.Unpack(packed));
                    File.Move(target + ".part", target, overwrite: true);
                }, stop);
                before += file.Bytes;
            }
        }
        catch (Exception e)
        {
            // Stopped by hand is not a failure to report.
            if (!stop.IsCancellationRequested) failures[pack] = e.Message;
            throw;
        }
        finally
        {
            fetching.Remove(pack);
            running.Remove(pack);
            Changed?.Invoke();
        }
    }

    /// <summary>Takes a pack off the disk; the voice detector goes with the last one.</summary>
    public void Remove(Dictation.Pack pack)
    {
        Stop(pack);
        failures.Remove(pack);
        try
        {
            File.Delete(PathOf(pack.ModelFile()));
            if (!Enum.GetValues<Dictation.Pack>().Any(p => File.Exists(PathOf(p.ModelFile())))) File.Delete(PathOf(Dictation.VoiceDetector));
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { Console.Error.WriteLine("Ledgelings TinyASR: " + e.Message); }
        Changed?.Invoke();
    }

    private static async Task<byte[]> FromHuggingFace(Dictation.PackFile file, IProgress<double> progress, CancellationToken stop)
    {
        using var response = await web.GetAsync(file.Url, HttpCompletionOption.ResponseHeadersRead, stop);
        if (!response.IsSuccessStatusCode) throw new HttpRequestException($"Hugging Face: {(int)response.StatusCode}");
        await using var from = await response.Content.ReadAsStreamAsync(stop);
        using var into = new MemoryStream(file.Bytes);
        var buffer = new byte[256 * 1024];
        for (int read; (read = await from.ReadAsync(buffer, stop)) > 0;)
        {
            into.Write(buffer, 0, read);
            progress.Report(Math.Min((double)into.Length / file.Bytes, 1));
        }
        return into.ToArray();
    }
}
