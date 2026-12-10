using System.Globalization;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace Ledgelings.Core;

public static partial class Fatigue
{
    // The week.

    /// <summary>The last seven days: best day, worst day, and the median reaction against the week before (relative).</summary>
    public sealed record Week(int Sessions, (DateTime Day, double MedianRt)? Best, (DateTime Day, double MedianRt)? Worst, double? Change)
    {
        /// <summary>A change under 5 % either way is steady.</summary>
        public string Direction => Change is not { } c ? L10n.Tr("not enough days to tell yet")
            : c <= -0.05 ? L10n.Tr("faster than the week before") : c >= 0.05 ? L10n.Tr("slower than the week before") : L10n.Tr("steady against the week before");
    }

    public static Week WeekOf(IEnumerable<Session> sessions, DateTimeOffset now, double lapseMs, TimeZoneInfo? zone = null)
    {
        zone ??= TimeZoneInfo.Local;
        var today = DayOf(now, zone);
        var valid = sessions.Where(s => s.IsValid).ToList();
        List<(DateTime Day, double Rt)> Rts(DateTime from, DateTime to) => valid
            .Where(s => DayOf(s.Started, zone) >= from && DayOf(s.Started, zone) < to && s.MetricsAt(lapseMs).MedianRt.HasValue)
            .Select(s => (DayOf(s.Started, zone), s.MetricsAt(lapseMs).MedianRt!.Value)).ToList();
        var thisWeek = Rts(today.AddDays(-6), today.AddDays(1));
        var lastWeek = Rts(today.AddDays(-13), today.AddDays(-6));
        double? change = null;
        if (thisWeek.Count >= 2 && lastWeek.Count >= 2 && Median(lastWeek.Select(r => r.Rt).ToList()) is { } b and > 0)
            change = Median(thisWeek.Select(r => r.Rt).ToList())!.Value / b - 1;
        (DateTime, double)? best = thisWeek.Count == 0 ? null : thisWeek.MinBy(r => r.Rt);
        (DateTime, double)? worst = thisWeek.Count == 0 ? null : thisWeek.MaxBy(r => r.Rt);
        return new Week(thisWeek.Count, best, worst, change);
    }

    // Links.

    /// <summary>One plain-language link with its sample size.</summary>
    public sealed record Link(string Text, int N);

    /// <summary>With <see cref="LinksAfter"/> valid sessions or more: sleep against lapses, caffeine against reaction
    /// time, each tag against lapses; only groups of 3 or more, each line with its counts.</summary>
    public static IReadOnlyList<Link> Links(IEnumerable<Session> sessions, double lapseMs, IEnumerable<string> tags)
    {
        var valid = sessions.Where(s => s.IsValid).ToList();
        if (valid.Count < LinksAfter) return Array.Empty<Link>();
        var numbers = valid.Select(s => (S: s, M: s.MetricsAt(lapseMs))).ToList();
        static string One(double v) => v.ToString("0.0", CultureInfo.InvariantCulture);
        static double MeanLapses(IEnumerable<(Session S, Metrics M)> xs) => xs.Select(x => (double)x.M.Lapses).DefaultIfEmpty().Average();
        var output = new List<Link>();
        var shortNights = numbers.Where(x => (x.S.Context.HoursSlept ?? 99) < 7).ToList();
        var longNights = numbers.Where(x => (x.S.Context.HoursSlept ?? -1) >= 7).ToList();
        if (shortNights.Count >= 3 && longNights.Count >= 3)
            output.Add(new Link(L10n.Tr("After under 7 hours of sleep: %@ lapses on average (%d checks). After 7 hours or more: %@ (%d checks).",
                One(MeanLapses(shortNights)), shortNights.Count, One(MeanLapses(longNights)), longNights.Count), shortNights.Count + longNights.Count));
        var coffee = numbers.Where(x => x.S.Context.Caffeine == true).ToList();
        var none = numbers.Where(x => x.S.Context.Caffeine == false).ToList();
        if (coffee.Count >= 3 && none.Count >= 3
            && Median(coffee.Where(x => x.M.MedianRt.HasValue).Select(x => x.M.MedianRt!.Value).ToList()) is { } a
            && Median(none.Where(x => x.M.MedianRt.HasValue).Select(x => x.M.MedianRt!.Value).ToList()) is { } b)
            output.Add(new Link(L10n.Tr("With caffeine in the last 4 hours: a median reaction of %d ms (%d checks). Without: %d ms (%d checks).",
                (int)Math.Round(a), coffee.Count, (int)Math.Round(b), none.Count), coffee.Count + none.Count));
        foreach (var tag in tags)
        {
            var with = numbers.Where(x => x.S.Context.Tags.Contains(tag)).ToList();
            var without = numbers.Where(x => !x.S.Context.Tags.Contains(tag)).ToList();
            if (with.Count < 3 || without.Count < 3) continue;
            output.Add(new Link(L10n.Tr("Tagged \"%@\": %@ lapses on average (%d checks). Not tagged: %@ (%d checks).",
                L10n.Tr(tag), One(MeanLapses(with)), with.Count, One(MeanLapses(without)), without.Count), with.Count + without.Count));
        }
        return output;
    }

    public static string LinksCaveat => L10n.Tr("These show what tends to go together in your own checks. They do not show that one causes the other: a busy week can bring both short nights and slow reactions.");

    /// <summary>A session's reaction times in bins of <paramref name="width"/> ms from 100; the last bin holds everything slower.</summary>
    public static IReadOnlyList<(double From, int Count)> Histogram(IEnumerable<Trial> trials, double width = 25, double upTo = 600)
    {
        var bins = (int)Math.Ceiling((upTo - FalseStartBelow) / width);
        var counts = new int[bins + 1];
        foreach (var rt in trials.Where(t => !t.IsFalseStart).Select(t => t.Rt!.Value))
            counts[Math.Min(bins, Math.Max(0, (int)((rt - FalseStartBelow) / width)))]++;
        return counts.Select((c, i) => (FalseStartBelow + i * width, c)).ToList();
    }

    // Keeping, exporting, importing.

    /// <summary>Every session, oldest first: <c>fatigue.json</c>, the Mac's file.</summary>
    public sealed class Book
    {
        public List<Session> Sessions { get; set; } = new();

        public void Add(Session session)
        {
            Sessions.RemoveAll(s => s.Id == session.Id);
            Sessions.Add(session);
            Sessions.Sort((a, b) => a.Started.CompareTo(b.Started));
        }

        public void Remove(Guid id) => Sessions.RemoveAll(s => s.Id == id);

        /// <summary>Sessions from elsewhere, added where their id is new; the number added.</summary>
        public int Merge(IEnumerable<Session> other)
        {
            var known = Sessions.Select(s => s.Id).ToHashSet();
            var fresh = other.Where(s => !known.Contains(s.Id)).ToList();
            Sessions.AddRange(fresh);
            Sessions.Sort((a, b) => a.Started.CompareTo(b.Started));
            return fresh.Count;
        }
    }

    private static readonly JsonSerializerOptions FileOptions = new(JsonLines.Options) { WriteIndented = true };

    public static string Encode(Book book) => JsonSerializer.Serialize(book, FileOptions);

    public static Book Decode(string json) => JsonSerializer.Deserialize<Book>(json, FileOptions) ?? new Book();

    /// <summary>The book in <paramref name="directory"/>; an empty one when there is none, or it cannot be read.</summary>
    public static Book Load(string directory)
    {
        try { return Decode(File.ReadAllText(Path.Combine(directory, "fatigue.json"))); }
        catch (Exception e) when (e is IOException or JsonException or UnauthorizedAccessException) { return new Book(); }
    }

    public static void Save(Book book, string directory)
    {
        Directory.CreateDirectory(directory);
        var file = Path.Combine(directory, "fatigue.json");
        File.WriteAllText(file + ".tmp", Encode(book), new UTF8Encoding(false));
        File.Move(file + ".tmp", file, true);
    }

    // CSV, the Mac's columns.

    public static readonly IReadOnlyList<string> CsvColumns = new[] { "session", "started", "seconds", "valid", "invalid", "kss", "hours_slept", "sleep_quality",
        "caffeine", "tags", "monitor", "refresh_hz", "input", "trial", "at_s", "rt_ms", "press_input", "timed_out" };

    private static string InputCode(Input? i) => i switch { Input.Keyboard => "keyboard", Input.Mouse => "mouse", Input.Trackpad => "trackpad", _ => "" };
    private static Input? InputNamed(string s) => s switch { "keyboard" => Input.Keyboard, "mouse" => Input.Mouse, "trackpad" => Input.Trackpad, _ => null };

    /// <summary>One row per reaction, the session's fields repeated on each; a session with none has one row.</summary>
    public static string Csv(IEnumerable<Session> sessions)
    {
        static string Field(string s) => s.IndexOfAny(new[] { ',', '"', '\n' }) >= 0 ? "\"" + s.Replace("\"", "\"\"") + "\"" : s;
        static string Num(double? v) => v is not { } x ? "" : x == Math.Round(x) ? ((long)x).ToString(CultureInfo.InvariantCulture) : x.ToString("0.000", CultureInfo.InvariantCulture);
        var lines = new List<string> { string.Join(",", CsvColumns) };
        foreach (var s in sessions)
        {
            var head = new[] { s.Id.ToString().ToUpperInvariant(), s.Started.ToUniversalTime().ToString("yyyy-MM-dd'T'HH:mm:ss'Z'", CultureInfo.InvariantCulture),
                Num(s.Seconds), s.IsValid ? "1" : "0", s.Invalid?.Code() ?? "", s.Kss?.ToString(CultureInfo.InvariantCulture) ?? "",
                Num(s.Context.HoursSlept), s.Context.SleepQuality?.ToString(CultureInfo.InvariantCulture) ?? "",
                s.Context.Caffeine is { } c ? (c ? "1" : "0") : "", string.Join(";", s.Context.Tags), s.Device.Monitor,
                s.Device.RefreshHz.ToString(CultureInfo.InvariantCulture), InputCode(s.Device.Input) };
            if (s.Trials.Count == 0) lines.Add(string.Join(",", head.Concat(new[] { "", "", "", "", "" }).Select(Field)));
            for (var i = 0; i < s.Trials.Count; i++)
            {
                var t = s.Trials[i];
                lines.Add(string.Join(",", head.Concat(new[] { (i + 1).ToString(CultureInfo.InvariantCulture), Num(t.At), Num(t.Rt), InputCode(t.Input), t.TimedOut ? "1" : "0" }).Select(Field)));
            }
        }
        return string.Join("\n", lines) + "\n";
    }

    public sealed class ImportException(string message) : Exception(message);

    /// <summary>Sessions read back from <see cref="Csv"/>'s output.</summary>
    public static IReadOnlyList<Session> FromCsv(string text)
    {
        var rows = ParseCsv(text);
        if (rows.Count == 0 || !rows[0].SequenceEqual(CsvColumns)) throw new ImportException("not a fatigue CSV");
        var order = new List<Guid>();
        var found = new Dictionary<Guid, (Session Session, List<Trial> Trials)>();
        foreach (var row in rows.Skip(1).Where(r => r.Count == CsvColumns.Count))
        {
            string Col(string name) => row[CsvColumns.ToList().IndexOf(name)];
            if (!Guid.TryParse(Col("session"), out var id) || !DateTimeOffset.TryParse(Col("started"), CultureInfo.InvariantCulture, DateTimeStyles.RoundtripKind, out var started))
                throw new ImportException("unreadable row");
            static double? D(string s) => double.TryParse(s, NumberStyles.Float, CultureInfo.InvariantCulture, out var v) ? v : null;
            static int? I(string s) => int.TryParse(s, NumberStyles.Integer, CultureInfo.InvariantCulture, out var v) ? v : null;
            if (!found.ContainsKey(id))
            {
                order.Add(id);
                var context = new Context
                {
                    HoursSlept = D(Col("hours_slept")), SleepQuality = I(Col("sleep_quality")),
                    Caffeine = Col("caffeine").Length == 0 ? null : Col("caffeine") == "1",
                    Tags = Col("tags").Split(';', StringSplitOptions.RemoveEmptyEntries),
                };
                found[id] = (new Session
                {
                    Id = id, Started = started, Seconds = D(Col("seconds")) ?? 0, Context = context, Kss = I(Col("kss")),
                    Device = new Device(Col("monitor"), I(Col("refresh_hz")) ?? 0, InputNamed(Col("input"))),
                    Invalid = Col("valid") == "1" ? null : InvalidNamed(Col("invalid")) ?? Invalid.StoppedEarly,
                }, new List<Trial>());
            }
            if (D(Col("at_s")) is { } at) found[id].Trials.Add(new Trial(at, D(Col("rt_ms")), InputNamed(Col("press_input")), Col("timed_out") == "1"));
        }
        return order.Select(id => found[id].Session with { Trials = found[id].Trials }).ToList();
    }

    /// <summary>RFC 4180 rows: quoted fields may hold commas, quotes (doubled) and new lines.</summary>
    public static List<List<string>> ParseCsv(string text)
    {
        var rows = new List<List<string>>();
        var row = new List<string>();
        var field = new StringBuilder();
        var quoted = false;
        for (var i = 0; i < text.Length; i++)
        {
            var c = text[i];
            if (quoted)
            {
                if (c == '"') { if (i + 1 < text.Length && text[i + 1] == '"') { field.Append('"'); i++; } else quoted = false; }
                else field.Append(c);
                continue;
            }
            switch (c)
            {
                case '"': quoted = true; break;
                case ',': row.Add(field.ToString()); field.Clear(); break;
                case '\n': row.Add(field.ToString()); field.Clear(); rows.Add(row); row = new List<string>(); break;
                case '\r': break;
                default: field.Append(c); break;
            }
        }
        if (field.Length > 0 || row.Count > 0) { row.Add(field.ToString()); rows.Add(row); }
        return rows;
    }
}
