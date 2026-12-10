import Foundation
import Testing
@testable import LedgelingsCore

/// The fatigue meter (§7.21), headless with a fake clock: the test's timing and
/// rules, the numbers, the baseline, the verdicts, calibration, invalid sessions,
/// the stats and the files.
@Suite struct FatigueTests {
    struct Seeded: RandomNumberGenerator, Sendable {
        var state: UInt64
        init(_ seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    typealias F = Fatigue
    var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    let day0 = Date(timeIntervalSince1970: 1_800_000_000)   // 15 Jan 2027, 08:00 UTC
    let screen = F.Device(monitor: "Built-in Retina Display", refreshHz: 120, input: .keyboard)

    // MARK: The run

    /// Runs a test of `seconds` at 120 Hz, pressing `react` ms after each stimulus (nil: never).
    func run(seconds: Double, seed: UInt64 = 1, react: (Int) -> Double? = { _ in 250 }) -> F.Run {
        var r = F.Run(seconds: seconds, start: 100, rng: Seeded(seed))
        var t = 100.0, n = 0
        var pressAt: Double?
        while !r.isDone && t < 100 + seconds + 60 {
            r.frame(at: t)
            if case .stimulus(_, let onset?) = r.phase, pressAt == nil {
                pressAt = react(n).map { onset + $0 / 1000 }
                n += 1
            }
            if let p = pressAt, p <= t + 1.0 / 120 {
                r.press(at: p, input: .keyboard)
                pressAt = nil
            }
            if case .stimulus = r.phase {} else { pressAt = nil }
            t += 1.0 / 120
        }
        return r
    }

    @Test func intervalsAreUniformFromOneToFourSeconds() {
        var rng = Seeded(7)
        let xs = (0..<2000).map { _ in F.nextInterval(using: &rng) }
        #expect(xs.allSatisfy { (1...4).contains($0) })
        #expect(xs.min()! < 1.05 && xs.max()! > 3.95)
        let mean = xs.reduce(0, +) / Double(xs.count)
        #expect(abs(mean - 2.5) < 0.06)
    }

    @Test func theStimulusStartsOnTheFirstFrameAtOrAfterItsTime() {
        var r = F.Run(seconds: 180, start: 0, rng: Seeded(3))
        guard case .waiting(let due) = r.phase else { Issue.record("not waiting"); return }
        #expect((1...4).contains(due))
        r.frame(at: due - 0.001)
        #expect(r.shown(at: due - 0.001) == .blank)
        // The frame that shows it is presented a little after it was due: that frame's time is the onset.
        r.frame(at: due + 0.006)
        #expect(r.phase == .stimulus(due: due, onset: due + 0.006))
        #expect(r.shown(at: due + 0.106) == .counter(100))
        // The press's own time, minus the onset.
        let trial = r.press(at: due + 0.006 + 0.287, input: .keyboard)
        #expect(abs(trial!.rt! - 287) < 0.001)
        #expect(trial!.at == due + 0.006)
        #expect(r.shown(at: due + 0.4) == .result(287))
    }

    @Test func thePressStaysOnScreenForAboutASecondThenTheNextWaitIsOneToFourSeconds() {
        var r = F.Run(seconds: 180, start: 0, rng: Seeded(5))
        guard case .waiting(let due) = r.phase else { return }
        r.frame(at: due)
        r.press(at: due + 0.3, input: .keyboard)
        guard case .feedback(let rt, let until, let next) = r.phase else { Issue.record("no feedback"); return }
        #expect(rt != nil)
        #expect(until <= due + 0.3 + 1.0001)
        #expect((1...4).contains(next - (due + 0.3)))
    }

    @Test func aPressBeforeTheStimulusIsAFalseStartAndTheWaitStartsOver() {
        var r = F.Run(seconds: 180, start: 0, rng: Seeded(9))
        r.frame(at: 0.5)
        let trial = r.press(at: 0.6, input: .mouse)
        #expect(trial?.rt == nil && trial!.isFalseStart)
        #expect(r.shown(at: 0.7) == .tooEarly)
        guard case .feedback(_, _, let due) = r.phase else { return }
        #expect(due >= 1.6 && due <= 4.6)
    }

    @Test func aReactionUnder100msIsAFalseStartAndShowsTooEarly() {
        var r = F.Run(seconds: 180, start: 0, rng: Seeded(11))
        guard case .waiting(let due) = r.phase else { return }
        r.frame(at: due)
        let trial = r.press(at: due + 0.08, input: .keyboard)
        #expect(trial!.isFalseStart && trial!.rt! < 100)
        #expect(r.shown(at: due + 0.1) == .tooEarly)
    }

    @Test func aStimulusLeftAloneTimesOutAsALapse() {
        var r = F.Run(seconds: 180, start: 0, rng: Seeded(13))
        guard case .waiting(let due) = r.phase else { return }
        var t = due
        while r.trials.isEmpty { r.frame(at: t); t += 1.0 / 60 }
        #expect(r.trials[0].timedOut && r.trials[0].rt == F.timeout)
        #expect(r.trials[0].rt! >= 355)
    }

    @Test func theTestEndsAfterItsTimeAndNotDuringAStimulus() {
        let r = run(seconds: 30)
        #expect(r.isDone)
        // At 250 ms and a 1–4 s wait, 30 s holds roughly 7–16 stimuli.
        #expect((6...17).contains(r.trials.count))
        #expect(r.trials.allSatisfy { !$0.isFalseStart && abs($0.rt! - 250) < 9 })
        #expect(r.refreshHz == 120)
        #expect(r.input == .keyboard)
    }

    @Test func threeMinutesIsAbout70Stimuli() {
        let r = run(seconds: 180, seed: 21)
        #expect((55...85).contains(r.trials.count))
    }

    // MARK: The numbers

    @Test func metricsFollowPVTB() {
        let trials = [F.Trial(at: 1, rt: 200), F.Trial(at: 2, rt: 300), F.Trial(at: 3, rt: 400), F.Trial(at: 4, rt: 500),
                      F.Trial(at: 5, rt: nil), F.Trial(at: 6, rt: 90), F.Trial(at: 7, rt: 355)]
        let m = F.Metrics(trials, lapseMs: 355)
        #expect(m.responses == 5)
        #expect(m.medianRT == 355)
        #expect(m.lapses == 3)            // 355, 400, 500: 355 or more is a lapse
        #expect(m.falseStarts == 2)       // no stimulus, and under 100 ms
        #expect(m.lapsesAndFalseStarts == 5)
        #expect(m.slowest10 == 500)       // a tenth of 5, rounded up, is the one slowest
        let rts: [Double] = [200, 300, 400, 500, 355]
        let speed = rts.map { 1000 / $0 }.reduce(0, +) / 5
        #expect(abs(m.speed! - speed) < 1e-9)
        // A changed threshold recounts from the raw times.
        #expect(F.Metrics(trials, lapseMs: 450).lapses == 1)
    }

    @Test func medianAndMAD() {
        #expect(F.median([3, 1, 2]) == 2)
        #expect(F.median([4, 1, 2, 3]) == 2.5)
        #expect(F.median([]) == nil)
        #expect(F.mad([1, 1, 2, 2, 4, 6, 9]) == 1)
    }

    // MARK: Baseline and verdict

    func session(day: Int, rt: Double = 260, lapses: Int = 1, kss: Int = 4, valid: Bool = true, hours: Double? = 7.5,
                 caffeine: Bool? = nil, tags: [String] = [], device: F.Device? = nil, hour: Double = 0) -> F.Session {
        var trials = (0..<60).map { F.Trial(at: Double($0) * 3, rt: rt + Double($0 % 5) - 2) }
        for i in 0..<lapses { trials[i].rt = 420 }
        return F.Session(started: day0.addingTimeInterval(Double(day) * 86_400 + hour * 3600), seconds: 180,
                         context: F.Context(hoursSlept: hours, sleepQuality: 4, caffeine: caffeine, tags: tags), kss: kss,
                         trials: trials, device: device ?? screen, invalid: valid ? nil : .focusLost)
    }

    @Test func theFirstFiveValidDaysCalibrate() {
        let rules = F.Rules()
        var all: [F.Session] = []
        for d in 0..<5 {
            let s = session(day: d)
            all.append(s)
            #expect(F.standing(of: s, among: all, rules: rules, calendar: calendar) == .calibrating(day: d + 1, of: 5))
        }
        // A second check the same day is still that day.
        let again = session(day: 4, hour: 5)
        all.append(again)
        #expect(F.standing(of: again, among: all, rules: rules, calendar: calendar) == .calibrating(day: 5, of: 5))
        let sixth = session(day: 5)
        guard case .scored(let v, let base) = F.standing(of: sixth, among: all + [sixth], rules: rules, calendar: calendar) else {
            Issue.record("day 6 not scored"); return
        }
        #expect(v.level == .normal)
        #expect(base.sessions == 6)
    }

    @Test func invalidSessionsAreKeptButNeverCount() {
        let rules = F.Rules()
        var all = (0..<5).map { session(day: $0) }
        let bad = session(day: 5, rt: 900, lapses: 50, valid: false)
        all.append(bad)
        #expect(F.standing(of: bad, among: all, rules: rules, calendar: calendar) == .invalid(.focusLost))
        // The invalid day neither ends calibration nor enters the baseline.
        let next = session(day: 6)
        #expect(F.standing(of: next, among: all + [next], rules: rules, calendar: calendar) != .calibrating(day: 6, of: 5))
        let base = F.baseline(all, before: next.started, rules: rules)!
        #expect(base.sessions == 5)
        #expect(base.lapses.median == 1)
    }

    @Test func theBaselineIsTheLastFourteenValidSessions() {
        let rules = F.Rules()
        let old = (0..<10).map { session(day: $0, rt: 400) }
        let recent = (10..<24).map { session(day: $0, rt: 250) }
        let base = F.baseline(old + recent, before: day0.addingTimeInterval(30 * 86_400), rules: rules)!
        #expect(base.sessions == 14)
        #expect(abs(base.medianRT.median - 250) < 0.01)
        #expect(base.device == screen)
    }

    @Test func aTestOfAnotherLengthHasItsOwnBaseline() {
        let rules = F.Rules()
        let threeMinutes = (0..<10).map { session(day: $0) }
        var short = session(day: 11)
        short.seconds = 60
        #expect(F.baseline(threeMinutes, before: short.started, rules: rules, seconds: 60) == nil)
        #expect(F.baseline(threeMinutes, before: short.started, rules: rules, seconds: 180)?.sessions == 10)
        if case .scored = F.standing(of: short, among: threeMinutes + [short], rules: rules, calendar: calendar) { Issue.record("compared with 3-minute tests") }
    }

    @Test func verdictsFromSharpToImpaired() {
        let rules = F.Rules()
        var days = (0..<14).map { session(day: $0, rt: 260 + Double($0 % 3) * 10, lapses: 1 + $0 % 3, kss: 4) }
        days.append(contentsOf: [])
        func level(_ s: F.Session) -> F.Level? {
            if case .scored(let v, _) = F.standing(of: s, among: days + [s], rules: rules, calendar: calendar) { return v.level }
            return nil
        }
        #expect(level(session(day: 20, rt: 270, lapses: 2, kss: 4)) == .normal)
        #expect(level(session(day: 20, rt: 220, lapses: 0, kss: 3)) == .sharp)
        #expect(level(session(day: 20, rt: 300, lapses: 3, kss: 5)) == .below)
        #expect(level(session(day: 20, rt: 360, lapses: 12, kss: 8)) == .impaired)
    }

    @Test func levelsFromTheScore() {
        #expect(F.Level(score: -1.2) == .sharp)
        #expect(F.Level(score: -1) == .sharp)
        #expect(F.Level(score: 0.99) == .normal)
        #expect(F.Level(score: 1) == .below)
        #expect(F.Level(score: 2) == .impaired)
    }

    @Test func aMismatchIsSaid() {
        #expect(F.mismatch(kss: 3, performance: 2.2) == "You feel fine, but your vigilance is down.")
        #expect(F.mismatch(kss: 8, performance: -0.4) == "You feel sleepy, but your reactions are as good as usual for you.")
        #expect(F.mismatch(kss: 5, performance: 0.3) == nil)
        #expect(F.mismatch(kss: nil, performance: 3) == nil)
    }

    @Test func aDoctorIsSuggestedAfterSevenImpairedDaysOfTen() {
        let rules = F.Rules()
        var all = (0..<10).map { session(day: $0, rt: 260 + Double($0 % 3) * 10, lapses: 1 + $0 % 3) }
        for d in 10..<16 { all.append(session(day: d, rt: 400, lapses: 25, kss: 8)) }
        #expect(!F.suggestsDoctor(all, rules: rules, calendar: calendar))
        all.append(session(day: 16, rt: 400, lapses: 25, kss: 8))
        #expect(F.suggestsDoctor(all, rules: rules, calendar: calendar))
    }

    @Test func nothingSaysSafe() {
        let words = [F.notMedical, F.doctorLine, F.linksCaveat] + F.Level.allCases.map(\.title)
        #expect(words.allSatisfy { !$0.lowercased().contains("safe to") })
    }

    @Test func streakAndToday() {
        let all = [0, 1, 2, 4, 5].map { session(day: $0) } + [session(day: 6, valid: false)]
        let now = day0.addingTimeInterval(6 * 86_400 + 3600)
        // Day 6's only check is invalid: the streak runs to yesterday, 4 and 5.
        #expect(F.streak(all, now: now, calendar: calendar) == 2)
        #expect(!F.doneToday(all, now: now, calendar: calendar))
        #expect(F.doneToday(all, now: day0.addingTimeInterval(5 * 86_400), calendar: calendar))
    }

    @Test func aChangedDeviceIsWarnedAbout() {
        let trackpad = F.Device(monitor: "DELL U2415", refreshHz: 60, input: .trackpad)
        #expect(F.deviceWarning(screen, baseline: screen) == nil)
        let warning = F.deviceWarning(trackpad, baseline: screen)
        #expect(warning?.contains("DELL U2415, 60 Hz, trackpad") == true)
        #expect(warning?.contains("not comparable") == true)
    }

    @Test func theReminderComesOnceADayWhenNoCheckIsDone() {
        let nine = 9 * 60
        let morning = day0                                   // 08:00 UTC
        let later = day0.addingTimeInterval(2 * 3600)        // 10:00
        #expect(!F.reminderDue(now: morning, minute: nine, lastDay: "", sessions: [], calendar: calendar))
        #expect(F.reminderDue(now: later, minute: nine, lastDay: "", sessions: [], calendar: calendar))
        #expect(F.dayKey(later, calendar: calendar) == "2027-01-15")
        #expect(!F.reminderDue(now: later, minute: nine, lastDay: "2027-01-15", sessions: [], calendar: calendar))
        #expect(!F.reminderDue(now: later, minute: nine, lastDay: "", sessions: [session(day: 0)], calendar: calendar))
        #expect(F.reminderDue(now: later, minute: nine, lastDay: "", sessions: [session(day: 0, valid: false)], calendar: calendar))
    }

    // MARK: Stats

    @Test func theWeek() {
        let now = day0.addingTimeInterval(13 * 86_400)
        let all = (0..<7).map { session(day: $0, rt: 300) } + (7..<14).map { session(day: $0, rt: 250 + Double($0 - 7) * 2) }
        let week = F.week(all, now: now, lapseMs: 355, calendar: calendar)
        #expect(week.sessions == 7)
        #expect(week.best?.day == calendar.startOfDay(for: day0.addingTimeInterval(7 * 86_400)))
        #expect(week.worst?.day == calendar.startOfDay(for: now))
        #expect(week.change! < -0.05)
        #expect(week.direction == "faster than the week before")
    }

    @Test func linksNeedTwentySessionsAndSaySampleSizes() {
        var all = (0..<19).map { session(day: $0, lapses: $0 % 2 == 0 ? 4 : 0, hours: $0 % 2 == 0 ? 5.5 : 8, caffeine: $0 % 3 == 0, tags: $0 % 4 == 0 ? ["stressed"] : []) }
        #expect(F.links(all, lapseMs: 355, tags: F.defaultTags).isEmpty)
        all.append(session(day: 19, lapses: 0, hours: 8))
        let links = F.links(all, lapseMs: 355, tags: F.defaultTags)
        #expect(links.count == 3)
        #expect(links[0].text == "After under 7 hours of sleep: 4.0 lapses on average (10 checks). After 7 hours or more: 0.0 (10 checks).")
        #expect(links[0].n == 20)
        #expect(links.contains { $0.text.hasPrefix("With caffeine") })
        #expect(links.contains { $0.text.hasPrefix("Tagged \"stressed\"") })
    }

    @Test func theHistogramBinsReactions() {
        let bins = F.histogram([F.Trial(at: 0, rt: 110), F.Trial(at: 1, rt: 120), F.Trial(at: 2, rt: 900), F.Trial(at: 3, rt: nil)])
        #expect(bins.first?.count == 2)
        #expect(bins.last?.count == 1)
        #expect(bins.map(\.count).reduce(0, +) == 3)
    }

    // MARK: Files

    @Test func theBookSurvivesTheFile() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("fatigue-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = F.Store(directory: dir)
        var book = F.Book()
        book.add(session(day: 1))
        book.add(session(day: 0, valid: false))
        try store.save(book)
        let back = store.load()
        #expect(back == book)
        #expect(back.sessions.first?.invalid == .focusLost)
        #expect(store.file.lastPathComponent == "fatigue.json")
    }

    @Test func csvRoundTrips() throws {
        var s = session(day: 2, caffeine: true, tags: ["hard workout", "sick, a bit"])
        s.trials.append(F.Trial(at: 190, rt: nil, input: .trackpad))
        s.trials.append(F.Trial(at: 195, rt: 30_000, timedOut: true))
        let empty = F.Session(started: day0, seconds: 180, device: F.Device(monitor: "Odd \"name\"", refreshHz: 60, input: nil), invalid: .stoppedEarly)
        let text = F.csv([empty, s])
        #expect(text.hasPrefix(F.csvColumns.joined(separator: ",")))
        let back = try F.fromCSV(text)
        #expect(back.count == 2)
        #expect(back[0].trials.isEmpty && back[0].invalid == .stoppedEarly && back[0].device.monitor == "Odd \"name\"")
        #expect(back[1].context == s.context)
        #expect(back[1].trials.count == s.trials.count)
        #expect(back[1].trials.last?.timedOut == true)
        #expect(back[1].trials[back[1].trials.count - 2].rt == nil)
        #expect(back[1].metrics(lapseMs: 355) == s.metrics(lapseMs: 355))
        #expect(throws: F.ImportError.notFatigueCSV) { try F.fromCSV("a,b\n1,2\n") }
    }

    @Test func importMergesByID() throws {
        var book = F.Book(sessions: [session(day: 0)])
        let other = [book.sessions[0], session(day: 1)]
        #expect(book.merge(other) == 1)
        #expect(book.sessions.count == 2)
        let json = try F.encode(book)
        #expect(try F.decode(json) == book)
    }
}
