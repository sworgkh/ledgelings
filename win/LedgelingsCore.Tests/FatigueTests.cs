using F = Ledgelings.Core.Fatigue;

namespace Ledgelings.Core.Tests;

/// <summary>SPEC §7.21, the Mac's <c>FatigueTests.swift</c>, test for test: the test's timing and rules, the numbers,
/// the baseline, the verdicts, calibration, invalid sessions, the stats and the files. Seeded <c>Random</c> differs from
/// the Mac's generator, so counts of stimuli are checked in the same ranges, not to the same values.</summary>
public class FatigueTests
{
    private static readonly TimeZoneInfo Utc = TimeZoneInfo.Utc;
    private static readonly DateTimeOffset Day0 = DateTimeOffset.FromUnixTimeSeconds(1_800_000_000);   // 15 Jan 2027, 08:00 UTC
    private static readonly F.Device Screen = new("Built-in Retina Display", 120, F.Input.Keyboard);

    private static F.Run RunTest(double seconds, int seed = 1, Func<int, double?>? react = null)
    {
        react ??= _ => 250;
        var r = new F.Run(seconds, 100, new Random(seed));
        double t = 100;
        var n = 0;
        double? pressAt = null;
        while (!r.IsDone && t < 100 + seconds + 60)
        {
            r.Frame(t);
            if (r.Now.Kind == F.Run.PhaseKind.Stimulus && r.Now.Onset is { } onset && pressAt is null)
            {
                pressAt = react(n) is { } ms ? onset + ms / 1000 : null;
                n++;
            }
            if (pressAt is { } p && p <= t + 1.0 / 120) { r.Press(p, F.Input.Keyboard); pressAt = null; }
            if (r.Now.Kind != F.Run.PhaseKind.Stimulus) pressAt = null;
            t += 1.0 / 120;
        }
        return r;
    }

    [Fact]
    public void IntervalsAreUniformFromOneToFourSeconds()
    {
        var rng = new Random(7);
        var xs = Enumerable.Range(0, 2000).Select(_ => F.NextInterval(rng)).ToList();
        Assert.All(xs, x => Assert.InRange(x, 1, 4));
        Assert.True(xs.Min() < 1.05 && xs.Max() > 3.95);
        Assert.InRange(xs.Average(), 2.44, 2.56);
    }

    [Fact]
    public void TheStimulusStartsOnTheFirstFrameAtOrAfterItsTime()
    {
        var r = new F.Run(180, 0, new Random(3));
        var due = r.Now.Due;
        Assert.InRange(due, 1, 4);
        r.Frame(due - 0.001);
        Assert.Equal(F.Run.ShownKind.Blank, r.ShownAt(due - 0.001).Kind);
        r.Frame(due + 0.006);
        Assert.Equal(due + 0.006, r.Now.Onset);
        Assert.Equal(new F.Run.Shown(F.Run.ShownKind.Counter, 100), r.ShownAt(due + 0.106));
        var trial = r.Press(due + 0.006 + 0.287, F.Input.Keyboard)!;
        Assert.InRange(trial.Rt!.Value, 286.999, 287.001);
        Assert.Equal(due + 0.006, trial.At);
        Assert.Equal(new F.Run.Shown(F.Run.ShownKind.Result, 287), r.ShownAt(due + 0.4));
    }

    [Fact]
    public void ThePressStaysOnScreenForAboutASecondThenTheNextWaitIsOneToFourSeconds()
    {
        var r = new F.Run(180, 0, new Random(5));
        var due = r.Now.Due;
        r.Frame(due);
        r.Press(due + 0.3, F.Input.Keyboard);
        Assert.Equal(F.Run.PhaseKind.Feedback, r.Now.Kind);
        Assert.NotNull(r.Now.Rt);
        Assert.True(r.Now.Until <= due + 0.3 + 1.0001);
        Assert.InRange(r.Now.Due - (due + 0.3), 1, 4);
    }

    [Fact]
    public void APressBeforeTheStimulusIsAFalseStartAndTheWaitStartsOver()
    {
        var r = new F.Run(180, 0, new Random(9));
        r.Frame(0.5);
        var trial = r.Press(0.6, F.Input.Mouse)!;
        Assert.True(trial.Rt is null && trial.IsFalseStart);
        Assert.Equal(F.Run.ShownKind.TooEarly, r.ShownAt(0.7).Kind);
        Assert.InRange(r.Now.Due, 1.6, 4.6);
    }

    [Fact]
    public void AReactionUnder100msIsAFalseStartAndShowsTooEarly()
    {
        var r = new F.Run(180, 0, new Random(11));
        var due = r.Now.Due;
        r.Frame(due);
        var trial = r.Press(due + 0.08, F.Input.Keyboard)!;
        Assert.True(trial.IsFalseStart && trial.Rt < 100);
        Assert.Equal(F.Run.ShownKind.TooEarly, r.ShownAt(due + 0.1).Kind);
    }

    [Fact]
    public void AStimulusLeftAloneTimesOutAsALapse()
    {
        var r = new F.Run(180, 0, new Random(13));
        var t = r.Now.Due;
        while (r.Trials.Count == 0) { r.Frame(t); t += 1.0 / 60; }
        Assert.True(r.Trials[0].TimedOut && r.Trials[0].Rt == F.Timeout);
    }

    [Fact]
    public void TheTestEndsAfterItsTimeAndNotDuringAStimulus()
    {
        var r = RunTest(30);
        Assert.True(r.IsDone);
        Assert.InRange(r.Trials.Count, 6, 17);
        Assert.All(r.Trials, t => Assert.True(!t.IsFalseStart && Math.Abs(t.Rt!.Value - 250) < 9));
        Assert.Equal(120, r.RefreshHz);
        Assert.Equal(F.Input.Keyboard, r.Input);
    }

    [Fact]
    public void ThreeMinutesIsAbout70Stimuli() => Assert.InRange(RunTest(180, 21).Trials.Count, 55, 85);

    [Fact]
    public void MetricsFollowPvtB()
    {
        var trials = new[] { new F.Trial(1, 200), new F.Trial(2, 300), new F.Trial(3, 400), new F.Trial(4, 500), new F.Trial(5, null), new F.Trial(6, 90), new F.Trial(7, 355) };
        var m = new F.Metrics(trials, 355);
        Assert.Equal(5, m.Responses);
        Assert.Equal(355, m.MedianRt);
        Assert.Equal(3, m.Lapses);
        Assert.Equal(2, m.FalseStarts);
        Assert.Equal(5, m.LapsesAndFalseStarts);
        Assert.Equal(500, m.Slowest10);
        Assert.Equal(new[] { 200.0, 300, 400, 500, 355 }.Sum(r => 1000 / r) / 5, m.Speed!.Value, 9);
        Assert.Equal(1, new F.Metrics(trials, 450).Lapses);
    }

    [Fact]
    public void MedianAndMad()
    {
        Assert.Equal(2, F.Median(new double[] { 3, 1, 2 }));
        Assert.Equal(2.5, F.Median(new double[] { 4, 1, 2, 3 }));
        Assert.Null(F.Median(Array.Empty<double>()));
        Assert.Equal(1, F.Mad(new double[] { 1, 1, 2, 2, 4, 6, 9 }));
    }

    private static F.Session Session(int day, double rt = 260, int lapses = 1, int kss = 4, bool valid = true, double? hours = 7.5,
        bool? caffeine = null, string[]? tags = null, F.Device? device = null, double hour = 0)
    {
        var trials = Enumerable.Range(0, 60).Select(i => new F.Trial(i * 3, rt + i % 5 - 2)).ToList();
        for (var i = 0; i < lapses; i++) trials[i] = trials[i] with { Rt = 420 };
        return new F.Session
        {
            Started = Day0.AddDays(day).AddHours(hour), Seconds = 180,
            Context = new F.Context { HoursSlept = hours, SleepQuality = 4, Caffeine = caffeine, Tags = tags ?? Array.Empty<string>() },
            Kss = kss, Trials = trials, Device = device ?? Screen, Invalid = valid ? null : F.Invalid.FocusLost,
        };
    }

    [Fact]
    public void TheFirstFiveValidDaysCalibrate()
    {
        var rules = new F.Rules();
        var all = new List<F.Session>();
        for (var d = 0; d < 5; d++)
        {
            var s = Session(d);
            all.Add(s);
            Assert.Equal(new F.Standing(d + 1, 5), F.StandingOf(s, all, rules, Utc));
        }
        var again = Session(4, hour: 5);
        all.Add(again);
        Assert.Equal(new F.Standing(5, 5), F.StandingOf(again, all, rules, Utc));
        var sixth = Session(5);
        var standing = F.StandingOf(sixth, all.Append(sixth).ToList(), rules, Utc);
        Assert.Equal(F.Level.Normal, standing.Verdict!.Level);
        Assert.Equal(6, standing.Baseline!.Sessions);
    }

    [Fact]
    public void InvalidSessionsAreKeptButNeverCount()
    {
        var rules = new F.Rules();
        var all = Enumerable.Range(0, 5).Select(d => Session(d)).ToList();
        var bad = Session(5, 900, 50, valid: false);
        all.Add(bad);
        Assert.Equal(F.Invalid.FocusLost, F.StandingOf(bad, all, rules, Utc).Invalid);
        var next = Session(6);
        Assert.False(F.StandingOf(next, all.Append(next).ToList(), rules, Utc).IsCalibrating);
        var b = F.BaselineOf(all, next.Started, rules)!;
        Assert.Equal(5, b.Sessions);
        Assert.Equal(1, b.Lapses.Median);
    }

    [Fact]
    public void TheBaselineIsTheLastFourteenValidSessions()
    {
        var all = Enumerable.Range(0, 10).Select(d => Session(d, 400)).Concat(Enumerable.Range(10, 14).Select(d => Session(d, 250))).ToList();
        var b = F.BaselineOf(all, Day0.AddDays(30), new F.Rules())!;
        Assert.Equal(14, b.Sessions);
        Assert.Equal(250, b.MedianRt.Median, 2);
        Assert.Equal(Screen, b.Device);
    }

    [Fact]
    public void ATestOfAnotherLengthHasItsOwnBaseline()
    {
        var rules = new F.Rules();
        var threeMinutes = Enumerable.Range(0, 10).Select(d => Session(d)).ToList();
        var shortOne = Session(11) with { Seconds = 60 };
        Assert.Null(F.BaselineOf(threeMinutes, shortOne.Started, rules, 60));
        Assert.Equal(10, F.BaselineOf(threeMinutes, shortOne.Started, rules, 180)!.Sessions);
        Assert.Null(F.StandingOf(shortOne, threeMinutes.Append(shortOne).ToList(), rules, Utc).Verdict);
    }

    [Fact]
    public void VerdictsFromSharpToImpaired()
    {
        var rules = new F.Rules();
        var days = Enumerable.Range(0, 14).Select(d => Session(d, 260 + d % 3 * 10, 1 + d % 3, 4)).ToList();
        F.Level? Level(F.Session s) => F.StandingOf(s, days.Append(s).ToList(), rules, Utc).Verdict?.Level;
        Assert.Equal(F.Level.Normal, Level(Session(20, 270, 2, 4)));
        Assert.Equal(F.Level.Sharp, Level(Session(20, 220, 0, 3)));
        Assert.Equal(F.Level.Below, Level(Session(20, 300, 3, 5)));
        Assert.Equal(F.Level.Impaired, Level(Session(20, 360, 12, 8)));
    }

    [Fact]
    public void LevelsFromTheScore()
    {
        Assert.Equal(F.Level.Sharp, F.LevelOf(-1.2));
        Assert.Equal(F.Level.Sharp, F.LevelOf(-1));
        Assert.Equal(F.Level.Normal, F.LevelOf(0.99));
        Assert.Equal(F.Level.Below, F.LevelOf(1));
        Assert.Equal(F.Level.Impaired, F.LevelOf(2));
    }

    [Fact]
    public void AMismatchIsSaid()
    {
        Languages.With(Language.English, () =>
        {
            Assert.Equal("You feel fine, but your vigilance is down.", F.Mismatch(3, 2.2));
            Assert.Equal("You feel sleepy, but your reactions are as good as usual for you.", F.Mismatch(8, -0.4));
            Assert.Null(F.Mismatch(5, 0.3));
            Assert.Null(F.Mismatch(null, 3));
        });
    }

    [Fact]
    public void ADoctorIsSuggestedAfterSevenImpairedDaysOfTen()
    {
        var rules = new F.Rules();
        var all = Enumerable.Range(0, 10).Select(d => Session(d, 260 + d % 3 * 10, 1 + d % 3)).ToList();
        for (var d = 10; d < 16; d++) all.Add(Session(d, 400, 25, 8));
        Assert.False(F.SuggestsDoctor(all, rules, Utc));
        all.Add(Session(16, 400, 25, 8));
        Assert.True(F.SuggestsDoctor(all, rules, Utc));
    }

    [Fact]
    public void NothingSaysSafe()
    {
        var words = new[] { F.NotMedical, F.DoctorLine, F.LinksCaveat }.Concat(Enum.GetValues<F.Level>().Select(l => l.Title()));
        Assert.All(words, w => Assert.DoesNotContain("safe to", w.ToLowerInvariant()));
    }

    [Fact]
    public void StreakAndToday()
    {
        var all = new[] { 0, 1, 2, 4, 5 }.Select(d => Session(d)).Append(Session(6, valid: false)).ToList();
        var now = Day0.AddDays(6).AddHours(1);
        Assert.Equal(2, F.Streak(all, now, Utc));
        Assert.False(F.DoneToday(all, now, Utc));
        Assert.True(F.DoneToday(all, Day0.AddDays(5), Utc));
    }

    [Fact]
    public void AChangedDeviceIsWarnedAbout()
    {
        Languages.With(Language.English, () =>
        {
            var trackpad = new F.Device("DELL U2415", 60, F.Input.Trackpad);
            Assert.Null(F.DeviceWarning(Screen, Screen));
            var warning = F.DeviceWarning(trackpad, Screen)!;
            Assert.Contains("DELL U2415, 60 Hz, trackpad", warning);
            Assert.Contains("not comparable", warning);
        });
    }

    [Fact]
    public void TheReminderComesOnceADayWhenNoCheckIsDone()
    {
        const int nine = 9 * 60;
        var later = Day0.AddHours(2);
        Assert.False(F.ReminderDue(Day0, nine, "", Array.Empty<F.Session>(), Utc));
        Assert.True(F.ReminderDue(later, nine, "", Array.Empty<F.Session>(), Utc));
        Assert.Equal("2027-01-15", F.DayKey(later, Utc));
        Assert.False(F.ReminderDue(later, nine, "2027-01-15", Array.Empty<F.Session>(), Utc));
        Assert.False(F.ReminderDue(later, nine, "", new[] { Session(0) }, Utc));
        Assert.True(F.ReminderDue(later, nine, "", new[] { Session(0, valid: false) }, Utc));
    }

    [Fact]
    public void TheWeek()
    {
        Languages.With(Language.English, () =>
        {
            var now = Day0.AddDays(13);
            var all = Enumerable.Range(0, 7).Select(d => Session(d, 300)).Concat(Enumerable.Range(7, 7).Select(d => Session(d, 250 + (d - 7) * 2))).ToList();
            var week = F.WeekOf(all, now, 355, Utc);
            Assert.Equal(7, week.Sessions);
            Assert.Equal(Day0.AddDays(7).UtcDateTime.Date, week.Best!.Value.Day);
            Assert.Equal(now.UtcDateTime.Date, week.Worst!.Value.Day);
            Assert.True(week.Change < -0.05);
            Assert.Equal("faster than the week before", week.Direction);
        });
    }

    [Fact]
    public void LinksNeedTwentySessionsAndSaySampleSizes()
    {
        Languages.With(Language.English, () =>
        {
            var all = Enumerable.Range(0, 19).Select(d => Session(d, lapses: d % 2 == 0 ? 4 : 0, hours: d % 2 == 0 ? 5.5 : 8, caffeine: d % 3 == 0,
                tags: d % 4 == 0 ? new[] { "stressed" } : null)).ToList();
            Assert.Empty(F.Links(all, 355, F.DefaultTags));
            all.Add(Session(19, lapses: 0, hours: 8));
            var links = F.Links(all, 355, F.DefaultTags);
            Assert.Equal(3, links.Count);
            Assert.Equal("After under 7 hours of sleep: 4.0 lapses on average (10 checks). After 7 hours or more: 0.0 (10 checks).", links[0].Text);
            Assert.Equal(20, links[0].N);
            Assert.Contains(links, l => l.Text.StartsWith("With caffeine"));
            Assert.Contains(links, l => l.Text.StartsWith("Tagged \"stressed\""));
        });
    }

    [Fact]
    public void TheHistogramBinsReactions()
    {
        var bins = F.Histogram(new[] { new F.Trial(0, 110), new F.Trial(1, 120), new F.Trial(2, 900), new F.Trial(3, null) });
        Assert.Equal(2, bins[0].Count);
        Assert.Equal(1, bins[^1].Count);
        Assert.Equal(3, bins.Sum(b => b.Count));
    }

    [Fact]
    public void TheBookSurvivesTheFile()
    {
        var dir = Path.Combine(Path.GetTempPath(), "fatigue-" + Guid.NewGuid());
        try
        {
            var book = new F.Book();
            book.Add(Session(1));
            book.Add(Session(0, valid: false));
            F.Save(book, dir);
            var back = F.Load(dir);
            Assert.Equal(book.Sessions, back.Sessions);
            Assert.Equal(F.Invalid.FocusLost, back.Sessions[0].Invalid);
            Assert.Contains("\"focusLost\"", File.ReadAllText(Path.Combine(dir, "fatigue.json")));
        }
        finally { if (Directory.Exists(dir)) Directory.Delete(dir, true); }
    }

    [Fact]
    public void AMacFileReads()
    {
        const string mac = """
            { "sessions" : [ { "context" : { "caffeine" : true, "hoursSlept" : 6.5, "sleepQuality" : 4, "tags" : [ "stressed" ] },
              "device" : { "input" : "keyboard", "monitor" : "DELL U2415", "refreshHz" : 60 }, "id" : "8A1F0C2E-6B7D-4C55-9E1A-3F2B4C5D6E7F",
              "kss" : 6, "seconds" : 180, "started" : "2026-12-10T08:30:00Z",
              "trials" : [ { "at" : 2.5, "input" : "keyboard", "rt" : 262.4, "timedOut" : false }, { "at" : 6, "input" : "mouse", "timedOut" : false } ] } ] }
            """;
        var s = F.Decode(mac).Sessions.Single();
        Assert.Equal(6.5, s.Context.HoursSlept);
        Assert.Equal(F.Input.Keyboard, s.Device.Input);
        Assert.Equal(2, s.Trials.Count);
        Assert.True(s.Trials[1].IsFalseStart);
        Assert.True(s.IsValid);
    }

    [Fact]
    public void CsvRoundTrips()
    {
        var s = Session(2, caffeine: true, tags: new[] { "hard workout", "sick, a bit" });
        s = s with { Trials = s.Trials.Append(new F.Trial(190, null, F.Input.Trackpad)).Append(new F.Trial(195, 30_000, null, true)).ToList() };
        var empty = new F.Session { Started = Day0, Seconds = 180, Device = new F.Device("Odd \"name\"", 60, null), Invalid = F.Invalid.StoppedEarly };
        var text = F.Csv(new[] { empty, s });
        Assert.StartsWith(string.Join(",", F.CsvColumns), text);
        var back = F.FromCsv(text);
        Assert.Equal(2, back.Count);
        Assert.True(back[0].Trials.Count == 0 && back[0].Invalid == F.Invalid.StoppedEarly && back[0].Device.Monitor == "Odd \"name\"");
        Assert.Equal(s.Context, back[1].Context);
        Assert.Equal(s.Trials.Count, back[1].Trials.Count);
        Assert.True(back[1].Trials[^1].TimedOut);
        Assert.Null(back[1].Trials[^2].Rt);
        Assert.Equal(s.MetricsAt(355), back[1].MetricsAt(355));
        Assert.Throws<F.ImportException>(() => F.FromCsv("a,b\n1,2\n"));
    }

    [Fact]
    public void ImportMergesById()
    {
        var book = new F.Book();
        book.Add(Session(0));
        Assert.Equal(1, book.Merge(new[] { book.Sessions[0], Session(1) }));
        Assert.Equal(2, book.Sessions.Count);
        Assert.Equal(book.Sessions, F.Decode(F.Encode(book)).Sessions);
    }

    [Fact]
    public void TagsAreCleaned() =>
        Assert.Equal(new[] { "sick", "a,b" }, F.CleanTags(new[] { "  sick ", "", "Sick", "a;b" }));
}
