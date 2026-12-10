using System.Text.Json.Serialization;

namespace Ledgelings.Core;

/// <summary>
/// The fatigue meter (SPEC §7.21), the Mac's <c>Fatigue.swift</c>: a daily check of a few minutes that compares the
/// owner with his own past, never with anyone else. The test's rules, a session's numbers, the baseline and the
/// verdict. Nothing here is a medical judgement and nothing leaves the computer: no model is called.
/// </summary>
public static partial class Fatigue
{
    // The test's rules.

    /// <summary>The time between stimuli is uniform in this range, in seconds (PVT-B: 1–4 s).</summary>
    public const double IntervalMin = 1, IntervalMax = 4;
    /// <summary>A reaction faster than this is a false start (ms).</summary>
    public const double FalseStartBelow = 100;
    /// <summary>A stimulus nobody answers for this long ends as a lapse, and the test goes on (ms).</summary>
    public const double Timeout = 30_000;
    /// <summary>How long the reaction time, or "too early", stays on screen (s).</summary>
    public const double FeedbackSeconds = 1;

    public const int DefaultMinutes = 3, MinutesMin = 1, MinutesMax = 10;
    public const int DefaultLapseMs = 355, LapseMsMin = 250, LapseMsMax = 700;
    public const int DefaultCalibrationDays = 5, CalibrationDaysMin = 2, CalibrationDaysMax = 14;
    public const int DefaultBaselineSessions = 14, BaselineSessionsMin = 5, BaselineSessionsMax = 60;
    public const int DefaultReminderMinute = 9 * 60;
    /// <summary>Sessions before the stats look for links between context and results.</summary>
    public const int LinksAfter = 20;
    public static readonly IReadOnlyList<string> DefaultTags = new[] { "alcohol last night", "hard workout", "sick", "stressed" };
    public const int TagLimit = 12, TagLength = 30;

    /// <summary>The Tools tile and the tray: a stopwatch, the Mac's picture.</summary>
    public static readonly IReadOnlyList<string> Icon = new[] { "....###....", ".....#.....", "...#####.#.", "..#.....##.", ".#...#...#.", ".#...#...#.",
                                                                 ".#...##..#.", ".#.......#.", "..#.....#..", "...#####...", "..........." };

    /// <summary>The tags as saved: trimmed, none empty, each once (whatever its case), cut to length, at most <see cref="TagLimit"/>.</summary>
    public static IReadOnlyList<string> CleanTags(IEnumerable<string> tags)
    {
        var seen = new HashSet<string>();
        var output = new List<string>();
        foreach (var tag in tags)
        {
            var t = tag.Trim().Replace(';', ',');
            if (t.Length > TagLength) t = t[..TagLength];
            if (t.Length == 0 || !seen.Add(t.ToLowerInvariant())) continue;
            output.Add(t);
        }
        return output.Take(TagLimit).ToList();
    }

    public static double NextInterval(Random rng) => rng.Range(IntervalMin, IntervalMax);

    // Context and sleepiness.

    /// <summary>What the owner says before the test.</summary>
    public sealed record Context
    {
        public double? HoursSlept { get; init; }
        /// <summary>1 (poor) to 5 (very good).</summary>
        public int? SleepQuality { get; init; }
        /// <summary>Caffeine in the last four hours.</summary>
        public bool? Caffeine { get; init; }
        public IReadOnlyList<string> Tags { get; init; } = Array.Empty<string>();

        public bool Equals(Context? other) => other is not null && HoursSlept == other.HoursSlept && SleepQuality == other.SleepQuality
            && Caffeine == other.Caffeine && Tags.SequenceEqual(other.Tags);
        public override int GetHashCode() => HashCode.Combine(HoursSlept, SleepQuality, Caffeine, Tags.Count);

        public const double HoursMin = 0, HoursMax = 14, HoursStep = 0.5;
    }

    /// <summary>The Karolinska Sleepiness Scale (Åkerstedt &amp; Gillberg 1990): 1 to 9, the odd steps in the scale's own words.</summary>
    public static string? KssAnchor(int value) => value switch
    {
        1 => L10n.Tr("Extremely alert"),
        3 => L10n.Tr("Alert"),
        5 => L10n.Tr("Neither alert nor sleepy"),
        7 => L10n.Tr("Sleepy, but no difficulty staying awake"),
        9 => L10n.Tr("Extremely sleepy, fighting sleep"),
        _ => null,
    };

    // What a session holds.

    /// <summary>What a press was made with. Windows tells a touchpad tap from a mouse click by the message's extra info
    /// (a pen or touch signature); a touchpad that sends ordinary mouse messages reads as a mouse.</summary>
    [JsonConverter(typeof(JsonStringEnumConverter<Input>))]
    public enum Input { [JsonStringEnumMemberName("keyboard")] Keyboard, [JsonStringEnumMemberName("mouse")] Mouse, [JsonStringEnumMemberName("trackpad")] Trackpad }

    public static string Title(this Input input) => L10n.Tr(input switch { Input.Keyboard => "keyboard", Input.Mouse => "mouse", _ => "trackpad" });

    /// <summary>The screen and the input a session was measured on.</summary>
    public sealed record Device(string Monitor, int RefreshHz, Input? Input)
    {
        public string Title => string.Join(", ", new[] { Monitor, $"{RefreshHz} Hz", Input?.Title() }.Where(s => s is not null));

        public bool Comparable(Device other) => Monitor == other.Monitor && RefreshHz == other.RefreshHz
            && (Input is null || other.Input is null || Input == other.Input);
    }

    /// <summary>One stimulus, or one press with none.</summary>
    public sealed record Trial(double At, double? Rt, Input? Input = null, bool TimedOut = false)
    {
        /// <summary>A press before the stimulus, or a reaction too fast to be one.</summary>
        [JsonIgnore] public bool IsFalseStart => Rt is not { } rt || rt < FalseStartBelow;
    }

    /// <summary>Why a session does not count. It is kept all the same.</summary>
    [JsonConverter(typeof(JsonStringEnumConverter<Invalid>))]
    public enum Invalid
    {
        [JsonStringEnumMemberName("focusLost")] FocusLost,
        [JsonStringEnumMemberName("otherApp")] OtherApp,
        [JsonStringEnumMemberName("screenLocked")] ScreenLocked,
        [JsonStringEnumMemberName("asleep")] Asleep,
        [JsonStringEnumMemberName("stoppedEarly")] StoppedEarly,
    }

    public static string Code(this Invalid why) => why switch
    {
        Invalid.FocusLost => "focusLost", Invalid.OtherApp => "otherApp", Invalid.ScreenLocked => "screenLocked",
        Invalid.Asleep => "asleep", _ => "stoppedEarly",
    };

    public static Invalid? InvalidNamed(string code) => Enum.GetValues<Invalid>().Cast<Invalid?>().FirstOrDefault(i => i!.Value.Code() == code);

    public static string Title(this Invalid why) => L10n.Tr(why switch
    {
        Invalid.FocusLost => "the window lost focus",
        Invalid.OtherApp => "another app came to the front",
        Invalid.ScreenLocked => "the screen locked",
        Invalid.Asleep => "the screen or the computer went to sleep",
        _ => "it was stopped before the end",
    });

    /// <summary>One check: the context, the sleepiness, every reaction and where it was measured.</summary>
    public sealed record Session
    {
        public Guid Id { get; init; } = Guid.NewGuid();
        public DateTimeOffset Started { get; init; }
        /// <summary>The test's planned length in seconds.</summary>
        public double Seconds { get; init; }
        public Context Context { get; init; } = new();
        public int? Kss { get; init; }
        public IReadOnlyList<Trial> Trials { get; init; } = Array.Empty<Trial>();
        public Device Device { get; init; } = new("", 60, null);
        public Invalid? Invalid { get; init; }

        [JsonIgnore] public bool IsValid => Invalid is null;

        /// <summary>Its numbers, lapses counted at <paramref name="lapseMs"/>, from the raw times every time.</summary>
        public Metrics MetricsAt(double lapseMs) => new(Trials, lapseMs);

        public bool Equals(Session? other) => other is not null && Id == other.Id && Started == other.Started && Seconds == other.Seconds
            && Context.Equals(other.Context) && Kss == other.Kss && Trials.SequenceEqual(other.Trials) && Device == other.Device && Invalid == other.Invalid;
        public override int GetHashCode() => Id.GetHashCode();
    }

    // The numbers.

    /// <summary>What a session's reactions come to.</summary>
    public sealed record Metrics
    {
        /// <summary>Reactions to a stimulus (100 ms or slower), lapses and timeouts included.</summary>
        public int Responses { get; }
        public double? MedianRt { get; }
        /// <summary>The mean of 1/RT, in reactions per second: higher is faster.</summary>
        public double? Speed { get; }
        public int Lapses { get; }
        public int FalseStarts { get; }
        /// <summary>The mean of the slowest tenth of reactions, ms.</summary>
        public double? Slowest10 { get; }
        public int LapsesAndFalseStarts => Lapses + FalseStarts;

        public Metrics(IReadOnlyList<Trial> trials, double lapseMs)
        {
            var rts = trials.Where(t => !t.IsFalseStart).Select(t => t.Rt!.Value).ToList();
            Responses = rts.Count;
            MedianRt = Median(rts);
            Speed = rts.Count == 0 ? null : rts.Sum(r => 1000 / r) / rts.Count;
            Lapses = rts.Count(r => r >= lapseMs);
            FalseStarts = trials.Count(t => t.IsFalseStart);
            var slow = rts.OrderByDescending(r => r).Take(Math.Max(1, (int)Math.Ceiling(rts.Count / 10.0))).ToList();
            Slowest10 = rts.Count == 0 ? null : slow.Average();
        }
    }

    public static double? Median(IReadOnlyList<double> values)
    {
        if (values.Count == 0) return null;
        var s = values.OrderBy(v => v).ToList();
        var n = s.Count;
        return n % 2 == 1 ? s[n / 2] : (s[n / 2 - 1] + s[n / 2]) / 2;
    }

    /// <summary>The median absolute deviation: the typical distance from the median.</summary>
    public static double? Mad(IReadOnlyList<double> values) =>
        Median(values) is { } m ? Median(values.Select(v => Math.Abs(v - m)).ToList()) : null;

    // Baseline and verdict.

    /// <summary>The rules the owner tunes in Settings › Tools › Fatigue meter.</summary>
    public sealed record Rules(double LapseMs = DefaultLapseMs, int CalibrationDays = DefaultCalibrationDays, int BaselineSessions = DefaultBaselineSessions);

    /// <summary>A middle and a spread.</summary>
    public sealed record Spread(double Median, double Mad)
    {
        /// <summary>How many robust standard deviations <paramref name="value"/> lies above the middle; the spread never
        /// counts as smaller than <paramref name="floor"/>.</summary>
        public double Z(double value, double floor) => (value - Median) / (1.4826 * Math.Max(Mad, floor));

        public static Spread? Of(IReadOnlyList<double> values) =>
            Fatigue.Median(values) is { } m && Fatigue.Mad(values) is { } d ? new Spread(m, d) : null;
    }

    /// <summary>The owner's usual: the middle and spread of his recent valid sessions.</summary>
    public sealed record Baseline(Spread Lapses, Spread Speed, Spread MedianRt, Spread? Kss, int Sessions, Device? Device)
    {
        public const double LapseFloor = 1, SpeedFloor = 0.1, KssFloor = 1;
    }

    /// <summary>The four verdicts, best first.</summary>
    public enum Level { Sharp, Normal, Below, Impaired }

    public static string Title(this Level level) => L10n.Tr(level switch
    {
        Level.Sharp => "Sharp", Level.Normal => "Normal for you", Level.Below => "Below your usual", _ => "Significantly impaired",
    });

    /// <summary>At or under -1 sharp, under 1 normal, under 2 below, else impaired.</summary>
    public static Level LevelOf(double score) => score <= -1 ? Level.Sharp : score < 1 ? Level.Normal : score < 2 ? Level.Below : Level.Impaired;

    /// <summary>Today against the baseline: worse is higher in every score.</summary>
    public sealed record Verdict(Level Level, double ZLapses, double ZSpeed, double? ZKss, double Score, string? Mismatch)
    {
        public double Performance => (ZLapses + ZSpeed) / 2;
    }

    /// <summary>Where a session stands: still calibrating (<c>Day</c> of <c>Of</c>), scored, or invalid.</summary>
    public sealed record Standing(int Day = 0, int Of = 0, Verdict? Verdict = null, Baseline? Baseline = null, Invalid? Invalid = null)
    {
        public bool IsCalibrating => Verdict is null && Invalid is null;
    }

    private static DateTime DayOf(DateTimeOffset date, TimeZoneInfo zone) => TimeZoneInfo.ConvertTime(date, zone).Date;

    /// <summary>The baseline from <paramref name="sessions"/> before <paramref name="date"/>: the last valid ones, of
    /// <paramref name="seconds"/> long when given (lapses are counts, so a test is only compared with one as long).</summary>
    public static Baseline? BaselineOf(IEnumerable<Session> sessions, DateTimeOffset date, Rules rules, double? seconds = null)
    {
        var pool = sessions.Where(s => s.IsValid && s.Started < date && (seconds is not { } sec || Math.Abs(sec - s.Seconds) < 1))
            .OrderBy(s => s.Started).TakeLast(rules.BaselineSessions).ToList();
        var metrics = pool.Select(s => s.MetricsAt(rules.LapseMs)).ToList();
        var lapses = Spread.Of(metrics.Select(m => (double)m.Lapses).ToList());
        var speed = Spread.Of(metrics.Where(m => m.Speed.HasValue).Select(m => m.Speed!.Value).ToList());
        var rt = Spread.Of(metrics.Where(m => m.MedianRt.HasValue).Select(m => m.MedianRt!.Value).ToList());
        if (lapses is null || speed is null || rt is null) return null;
        var common = pool.GroupBy(s => s.Device).OrderByDescending(g => g.Count()).First().Key;
        return new Baseline(lapses, speed, rt, Spread.Of(pool.Where(s => s.Kss.HasValue).Select(s => (double)s.Kss!.Value).ToList()), pool.Count, common);
    }

    /// <summary>Where <paramref name="session"/> stands among <paramref name="sessions"/> (it may be among them).</summary>
    public static Standing StandingOf(Session session, IReadOnlyList<Session> sessions, Rules rules, TimeZoneInfo? zone = null)
    {
        zone ??= TimeZoneInfo.Local;
        if (session.Invalid is { } why) return new Standing(Invalid: why);
        // A test of another length is another measure: it calibrates and keeps its baseline apart.
        var valid = sessions.Where(s => s.IsValid && s.Id != session.Id && Math.Abs(s.Seconds - session.Seconds) < 1).Append(session);
        var days = valid.Where(s => s.Started <= session.Started).Select(s => DayOf(s.Started, zone)).Distinct().Count();
        if (days <= rules.CalibrationDays) return new Standing(days, rules.CalibrationDays);
        var base_ = BaselineOf(sessions.Where(s => s.Id != session.Id), session.Started, rules, session.Seconds);
        if (base_ is null) return new Standing(days, rules.CalibrationDays);
        return new Standing(Verdict: VerdictOf(session.MetricsAt(rules.LapseMs), session.Kss, base_), Baseline: base_);
    }

    public static Verdict VerdictOf(Metrics m, int? kss, Baseline b)
    {
        var zLapses = b.Lapses.Z(m.Lapses, Baseline.LapseFloor);
        var zSpeed = m.Speed is { } s ? -b.Speed.Z(s, Baseline.SpeedFloor) : 3;
        double? zKss = kss is { } k && b.Kss is { } ks ? ks.Z(k, Baseline.KssFloor) : null;
        var performance = (zLapses + zSpeed) / 2;
        var score = zKss is { } zk ? 0.8 * performance + 0.2 * zk : performance;
        return new Verdict(LevelOf(score), zLapses, zSpeed, zKss, score, Mismatch(kss, performance));
    }

    /// <summary>When how he feels and how he did point different ways: a line that says so.</summary>
    public static string? Mismatch(int? kss, double performance)
    {
        if (kss is not { } k) return null;
        if (k <= 5 && performance >= 1.5) return L10n.Tr("You feel fine, but your vigilance is down.");
        if (k >= 7 && performance <= 0) return L10n.Tr("You feel sleepy, but your reactions are as good as usual for you.");
        return null;
    }

    public static string CalibrationLine(int day, int of) =>
        L10n.Tr("Day %d of %d: learning your usual. No verdict yet: people get faster with practice over the first days, so early numbers would mislead.", day, of);

    /// <summary>Each day's last valid session, scored as it would have been that day.</summary>
    public static IReadOnlyList<(DateTime Day, Level? Level)> DailyLevels(IReadOnlyList<Session> sessions, Rules rules, TimeZoneInfo? zone = null)
    {
        zone ??= TimeZoneInfo.Local;
        var lastOfDay = new SortedDictionary<DateTime, Session>();
        foreach (var s in sessions.Where(s => s.IsValid).OrderBy(s => s.Started)) lastOfDay[DayOf(s.Started, zone)] = s;
        return lastOfDay.Select(p => (p.Key, StandingOf(p.Value, sessions, rules, zone).Verdict?.Level)).ToList();
    }

    /// <summary>Whether 7 or more of the last 10 days with a verdict were significantly impaired.</summary>
    public static bool SuggestsDoctor(IReadOnlyList<Session> sessions, Rules rules, TimeZoneInfo? zone = null) =>
        DailyLevels(sessions, rules, zone).Where(d => d.Level.HasValue).TakeLast(10).Count(d => d.Level == Level.Impaired) >= 7;

    public static string DoctorLine => L10n.Tr("Most of your recent checks were well below your usual. If you have felt this tired for a while, it may be worth talking to a doctor about lasting fatigue.");

    /// <summary>Days in a row with a valid check, up to today (or up to yesterday, until today's is done).</summary>
    public static int Streak(IEnumerable<Session> sessions, DateTimeOffset now, TimeZoneInfo? zone = null)
    {
        zone ??= TimeZoneInfo.Local;
        var days = sessions.Where(s => s.IsValid).Select(s => DayOf(s.Started, zone)).ToHashSet();
        var at = DayOf(now, zone);
        if (!days.Contains(at)) at = at.AddDays(-1);
        var n = 0;
        while (days.Contains(at)) { n++; at = at.AddDays(-1); }
        return n;
    }

    public static bool DoneToday(IEnumerable<Session> sessions, DateTimeOffset now, TimeZoneInfo? zone = null)
    {
        zone ??= TimeZoneInfo.Local;
        var today = DayOf(now, zone);
        return sessions.Any(s => s.IsValid && DayOf(s.Started, zone) == today);
    }

    public static string? DeviceWarning(Device device, Device? baseline) =>
        baseline is null || device.Comparable(baseline) ? null
            : L10n.Tr("Measured on %@; most of your baseline is on %@. Reaction times are not comparable across screens and inputs.", device.Title, baseline.Title);

    /// <summary>The day as the reminder remembers it: "2026-12-10".</summary>
    public static string DayKey(DateTimeOffset date, TimeZoneInfo? zone = null) =>
        DayOf(date, zone ?? TimeZoneInfo.Local).ToString("yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture);

    /// <summary>Whether the daily reminder is due: past its minute of the day, not thrown today, no valid check today.</summary>
    public static bool ReminderDue(DateTimeOffset now, int minute, string lastDay, IEnumerable<Session> sessions, TimeZoneInfo? zone = null)
    {
        zone ??= TimeZoneInfo.Local;
        var local = TimeZoneInfo.ConvertTime(now, zone);
        return local.Hour * 60 + local.Minute >= minute && lastDay != DayKey(now, zone) && !DoneToday(sessions, now, zone);
    }

    public static string NotMedical => L10n.Tr("This is not a medical device. It does not diagnose anything, and it makes no judgement about driving, work or safety. It compares you with yourself, nothing more.");
}
