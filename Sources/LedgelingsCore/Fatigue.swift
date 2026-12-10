import Foundation

/// The fatigue meter (§7.21): a daily check of a few minutes that compares the
/// owner with his own past, never with anyone else. A few questions (sleep,
/// caffeine, tags), how sleepy he feels on the Karolinska Sleepiness Scale, and
/// a reaction test after PVT-B (Basner et al. 2011): a counter appears at
/// random moments and a press stops it. Every reaction is kept, with the screen
/// and the input it was measured on, so the numbers can be read again later.
///
/// Nothing here is a medical judgement and nothing leaves the Mac: no model is
/// called, so there is nothing to price.
public enum Fatigue {
    // MARK: The test's rules

    /// The time between stimuli is uniform in this range, in seconds (PVT-B: 1–4 s).
    public static let interval: ClosedRange<Double> = 1...4
    /// A reaction faster than this is a false start: nobody reacts that fast to what they saw (ms).
    public static let falseStartBelow = 100.0
    /// A stimulus nobody answers for this long ends as a lapse, and the test goes on (ms).
    public static let timeout = 30_000.0
    /// How long the reaction time, or "too early", stays on screen (s).
    public static let feedbackSeconds = 1.0

    /// The test's length in minutes (PVT-B: 3).
    public static let defaultMinutes = 3
    public static let minutesRange = 1...10
    /// A reaction this slow or slower is a lapse (PVT-B: 355 ms).
    public static let defaultLapseMs = 355
    public static let lapseMsRange = 250...700
    /// Days with a valid check before any verdict: people get faster with practice at first.
    public static let defaultCalibrationDays = 5
    public static let calibrationDaysRange = 2...14
    /// How many recent valid sessions the baseline is drawn from.
    public static let defaultBaselineSessions = 14
    public static let baselineSessionsRange = 5...60
    /// The daily reminder's time, in minutes after midnight.
    public static let defaultReminderMinute = 9 * 60
    /// Sessions before the stats look for links between context and results.
    public static let linksAfter = 20
    /// The editable tags, ticked or not before each test.
    public static let defaultTags = ["alcohol last night", "hard workout", "sick", "stressed"]

    /// The Tools tile and the menu: a stopwatch, 11×11, `#` ink, `.` paper.
    public static let icon = ["....###....", ".....#.....", "...#####.#.", "..#.....##.", ".#...#...#.", ".#...#...#.",
                              ".#...##..#.", ".#.......#.", "..#.....#..", "...#####...", "..........."]

    /// At most this many tags, each at most `tagLength` characters.
    public static let tagLimit = 12
    public static let tagLength = 30

    /// The tags as saved: trimmed, none empty, each once (whatever its case), cut to length, at most `tagLimit`.
    public static func cleanTags(_ tags: [String]) -> [String] {
        var seen = Set<String>(), out: [String] = []
        for tag in tags {
            let t = String(tag.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ";", with: ",").prefix(tagLength))
            guard !t.isEmpty, seen.insert(t.lowercased()).inserted else { continue }
            out.append(t)
        }
        return Array(out.prefix(tagLimit))
    }

    /// The next time between stimuli.
    public static func nextInterval(using rng: inout some RandomNumberGenerator) -> Double {
        Double.random(in: interval, using: &rng)
    }

    // MARK: Context and sleepiness

    /// What the owner says before the test: how he slept, coffee, and anything else worth a tag.
    public struct Context: Codable, Equatable, Sendable {
        public var hoursSlept: Double?
        /// 1 (poor) to 5 (very good).
        public var sleepQuality: Int?
        /// Caffeine in the last four hours.
        public var caffeine: Bool?
        public var tags: [String]

        public init(hoursSlept: Double? = nil, sleepQuality: Int? = nil, caffeine: Bool? = nil, tags: [String] = []) {
            self.hoursSlept = hoursSlept; self.sleepQuality = sleepQuality; self.caffeine = caffeine; self.tags = tags
        }

        public static let hoursRange: ClosedRange<Double> = 0...14
        public static let hoursStep = 0.5
        public static let qualityRange = 1...5
    }

    /// The Karolinska Sleepiness Scale (Åkerstedt & Gillberg 1990): 1 to 9, the
    /// odd steps carrying the scale's own words and the even ones between them.
    public enum KSS {
        public static let range = 1...9

        /// The verbal anchor of an odd step; nil for an even one.
        public static func anchor(_ value: Int) -> String? {
            switch value {
            case 1: tr("Extremely alert")
            case 3: tr("Alert")
            case 5: tr("Neither alert nor sleepy")
            case 7: tr("Sleepy, but no difficulty staying awake")
            case 9: tr("Extremely sleepy, fighting sleep")
            default: nil
            }
        }
    }

    // MARK: What a session holds

    /// What a press was made with. Mouse and trackpad are told apart by the event's
    /// own subtype, which a tap on a trackpad marks as touch; a click on a trackpad
    /// that is pressed down may read as a mouse (a limit, said on How this works).
    public enum Input: String, Codable, CaseIterable, Sendable {
        case keyboard, mouse, trackpad

        public var title: String {
            switch self {
            case .keyboard: tr("keyboard")
            case .mouse: tr("mouse")
            case .trackpad: tr("trackpad")
            }
        }
    }

    /// The screen and the input a session was measured on: reaction times are
    /// only comparable on the same ones.
    public struct Device: Codable, Equatable, Sendable {
        public var monitor: String
        /// The refresh rate measured from the frames during the test (60, 120…).
        public var refreshHz: Int
        public var input: Input?

        public init(monitor: String, refreshHz: Int, input: Input?) {
            self.monitor = monitor; self.refreshHz = refreshHz; self.input = input
        }

        public var title: String {
            [monitor, "\(refreshHz) Hz", input?.title].compactMap { $0 }.joined(separator: ", ")
        }

        /// The same screen, rate and input.
        public func comparable(to other: Device) -> Bool {
            monitor == other.monitor && refreshHz == other.refreshHz && (input == nil || other.input == nil || input == other.input)
        }
    }

    /// One stimulus, or one press with none.
    public struct Trial: Codable, Equatable, Sendable {
        /// Seconds from the session's start: the stimulus's onset, or the early press.
        public var at: Double
        /// The reaction time in ms; nil for a press with no stimulus on screen.
        public var rt: Double?
        public var input: Input?
        /// Nobody pressed within `Fatigue.timeout`: `rt` is the timeout.
        public var timedOut: Bool

        public init(at: Double, rt: Double?, input: Input? = nil, timedOut: Bool = false) {
            self.at = at; self.rt = rt; self.input = input; self.timedOut = timedOut
        }

        /// A press before the stimulus, or a reaction too fast to be one.
        public var isFalseStart: Bool { rt.map { $0 < Fatigue.falseStartBelow } ?? true }

        enum CodingKeys: String, CodingKey { case at, rt, input, timedOut }

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            at = try c.decode(Double.self, forKey: .at)
            rt = try c.decodeIfPresent(Double.self, forKey: .rt)
            input = try c.decodeIfPresent(Input.self, forKey: .input)
            timedOut = try c.decodeIfPresent(Bool.self, forKey: .timedOut) ?? false
        }
    }

    /// Why a session does not count. It is kept all the same.
    public enum Invalid: String, Codable, CaseIterable, Sendable {
        case focusLost, otherApp, screenLocked, asleep, stoppedEarly

        public var title: String {
            switch self {
            case .focusLost: tr("the window lost focus")
            case .otherApp: tr("another app came to the front")
            case .screenLocked: tr("the screen locked")
            case .asleep: tr("the screen or the Mac went to sleep")
            case .stoppedEarly: tr("it was stopped before the end")
            }
        }
    }

    /// One check: the context, the sleepiness, every reaction and where it was measured.
    public struct Session: Codable, Equatable, Identifiable, Sendable {
        public var id: UUID
        public var started: Date
        /// The test's planned length in seconds.
        public var seconds: Double
        public var context: Context
        public var kss: Int?
        public var trials: [Trial]
        public var device: Device
        /// Nil: valid. Otherwise why it does not count.
        public var invalid: Invalid?

        public init(id: UUID = UUID(), started: Date, seconds: Double, context: Context = Context(), kss: Int? = nil,
                    trials: [Trial] = [], device: Device, invalid: Invalid? = nil) {
            self.id = id; self.started = started; self.seconds = seconds; self.context = context; self.kss = kss
            self.trials = trials; self.device = device; self.invalid = invalid
        }

        public var isValid: Bool { invalid == nil }

        /// Its numbers, lapses counted at `lapseMs`. Counted again from the raw times
        /// every time, so a changed threshold changes the past consistently.
        public func metrics(lapseMs: Double) -> Metrics { Metrics(trials, lapseMs: lapseMs) }
    }

    // MARK: The numbers

    /// What a session's reactions come to.
    public struct Metrics: Equatable, Sendable {
        /// Reactions to a stimulus (100 ms or slower), lapses and timeouts included.
        public let responses: Int
        public let medianRT: Double?
        /// The mean of 1/RT, in reactions per second: higher is faster. It weighs slow
        /// reactions less than a mean of times would, which is why PVT studies use it.
        public let speed: Double?
        public let lapses: Int
        public let falseStarts: Int
        /// The mean of the slowest tenth of reactions, ms.
        public let slowest10: Double?

        public var lapsesAndFalseStarts: Int { lapses + falseStarts }

        public init(_ trials: [Trial], lapseMs: Double) {
            let rts = trials.filter { !$0.isFalseStart }.compactMap(\.rt)
            responses = rts.count
            medianRT = Fatigue.median(rts)
            speed = rts.isEmpty ? nil : rts.map { 1000 / $0 }.reduce(0, +) / Double(rts.count)
            lapses = rts.filter { $0 >= lapseMs }.count
            falseStarts = trials.filter(\.isFalseStart).count
            let slow = rts.sorted(by: >).prefix(max(1, Int((Double(rts.count) / 10).rounded(.up))))
            slowest10 = rts.isEmpty ? nil : slow.reduce(0, +) / Double(slow.count)
        }
    }

    public static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let s = values.sorted(), n = s.count
        return n % 2 == 1 ? s[n / 2] : (s[n / 2 - 1] + s[n / 2]) / 2
    }

    /// The median absolute deviation: the typical distance from the median, robust to one odd day.
    public static func mad(_ values: [Double]) -> Double? {
        guard let m = median(values) else { return nil }
        return median(values.map { abs($0 - m) })
    }

    // MARK: Baseline and verdict

    /// The rules the owner tunes in Settings › Tools › Fatigue meter.
    public struct Rules: Equatable, Sendable {
        public var lapseMs: Double
        public var calibrationDays: Int
        public var baselineSessions: Int

        public init(lapseMs: Double = Double(Fatigue.defaultLapseMs), calibrationDays: Int = Fatigue.defaultCalibrationDays,
                    baselineSessions: Int = Fatigue.defaultBaselineSessions) {
            self.lapseMs = lapseMs; self.calibrationDays = calibrationDays; self.baselineSessions = baselineSessions
        }
    }

    /// A middle and a spread.
    public struct Spread: Equatable, Sendable {
        public let median: Double
        public let mad: Double

        /// How many robust standard deviations `value` lies above the middle; the
        /// spread never counts as smaller than `floor`, so a run of identical days
        /// does not make one extra lapse look dramatic.
        public func z(_ value: Double, floor: Double) -> Double { (value - median) / (1.4826 * max(mad, floor)) }

        init?(_ values: [Double]) {
            guard let m = Fatigue.median(values), let d = Fatigue.mad(values) else { return nil }
            median = m; mad = d
        }
    }

    /// The owner's usual: the middle and spread of his recent valid sessions.
    public struct Baseline: Equatable, Sendable {
        public let lapses: Spread
        public let speed: Spread
        public let medianRT: Spread
        public let kss: Spread?
        public let sessions: Int
        /// The screen, rate and input most of them were measured on.
        public let device: Device?

        /// Floors for the spreads: one lapse, a tenth of a reaction per second, one step of KSS.
        public static let lapseFloor = 1.0
        public static let speedFloor = 0.1
        public static let kssFloor = 1.0
    }

    /// The four verdicts, best first.
    public enum Level: Int, Codable, CaseIterable, Comparable, Sendable {
        case sharp, normal, below, impaired

        public var title: String {
            switch self {
            case .sharp: tr("Sharp")
            case .normal: tr("Normal for you")
            case .below: tr("Below your usual")
            case .impaired: tr("Significantly impaired")
            }
        }

        public static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }

        /// From the combined score: at or under -1 sharp, under 1 normal, under 2 below, else impaired.
        public init(score: Double) {
            self = score <= -1 ? .sharp : score < 1 ? .normal : score < 2 ? .below : .impaired
        }
    }

    /// Today against the baseline.
    public struct Verdict: Equatable, Sendable {
        public let level: Level
        /// Lapses above the usual, in robust standard deviations (worse is higher).
        public let zLapses: Double
        /// Speed below the usual, the same way (worse is higher).
        public let zSpeed: Double
        /// Sleepiness above the usual; nil without a KSS.
        public let zKSS: Double?
        /// The test's part: the mean of the two.
        public var performance: Double { (zLapses + zSpeed) / 2 }
        /// What the level is drawn from: mostly the test, a fifth how sleepy he feels.
        public let score: Double
        /// When the feeling and the test disagree, the sentence that says so.
        public let mismatch: String?
    }

    /// Where a session stands: still calibrating, or scored.
    public enum Standing: Equatable, Sendable {
        /// Day `day` of `of`: no verdict yet.
        case calibrating(day: Int, of: Int)
        case scored(Verdict, Baseline)
        /// An invalid session gets no verdict.
        case invalid(Invalid)
    }

    /// The calendar day a date falls on.
    static func day(_ date: Date, _ calendar: Calendar) -> Date { calendar.startOfDay(for: date) }

    /// The baseline from `sessions` before `date`: the last `rules.baselineSessions` valid ones,
    /// of `seconds` long when given: lapses are counts, so a 3-minute test is only
    /// compared with 3-minute tests.
    public static func baseline(_ sessions: [Session], before date: Date, rules: Rules, seconds: Double? = nil) -> Baseline? {
        let pool = sessions.filter { s in s.isValid && s.started < date && (seconds.map { abs($0 - s.seconds) < 1 } ?? true) }.sorted { $0.started < $1.started }.suffix(rules.baselineSessions)
        let metrics = pool.map { $0.metrics(lapseMs: rules.lapseMs) }
        guard let lapses = Spread(metrics.map { Double($0.lapses) }),
              let speed = Spread(metrics.compactMap(\.speed)),
              let rt = Spread(metrics.compactMap(\.medianRT)) else { return nil }
        let devices = pool.map(\.device)
        let common = devices.max { a, b in devices.filter { $0 == a }.count < devices.filter { $0 == b }.count }
        return Baseline(lapses: lapses, speed: speed, medianRT: rt, kss: Spread(pool.compactMap { $0.kss.map(Double.init) }),
                        sessions: pool.count, device: common)
    }

    /// Where `session` stands among `sessions` (it may be among them).
    public static func standing(of session: Session, among sessions: [Session], rules: Rules, calendar: Calendar = .current) -> Standing {
        if let why = session.invalid { return .invalid(why) }
        // A test of another length is another measure: it calibrates and keeps its baseline apart.
        let valid = sessions.filter { $0.isValid && $0.id != session.id && abs($0.seconds - session.seconds) < 1 } + [session]
        let days = Set(valid.filter { $0.started <= session.started }.map { day($0.started, calendar) })
        if days.count <= rules.calibrationDays { return .calibrating(day: days.count, of: rules.calibrationDays) }
        guard let base = baseline(sessions.filter { $0.id != session.id }, before: session.started, rules: rules, seconds: session.seconds) else {
            return .calibrating(day: days.count, of: rules.calibrationDays)
        }
        return .scored(verdict(session.metrics(lapseMs: rules.lapseMs), kss: session.kss, against: base), base)
    }

    /// Today's numbers against the baseline.
    public static func verdict(_ m: Metrics, kss: Int?, against base: Baseline) -> Verdict {
        let zLapses = base.lapses.z(Double(m.lapses), floor: Baseline.lapseFloor)
        // Slower is worse: the sign turned so that worse is higher, as for lapses.
        let zSpeed = m.speed.map { -base.speed.z($0, floor: Baseline.speedFloor) } ?? 3
        let zKSS = kss.flatMap { k in base.kss.map { $0.z(Double(k), floor: Baseline.kssFloor) } }
        let performance = (zLapses + zSpeed) / 2
        let score = zKSS.map { 0.8 * performance + 0.2 * $0 } ?? performance
        return Verdict(level: Level(score: score), zLapses: zLapses, zSpeed: zSpeed, zKSS: zKSS, score: score,
                       mismatch: mismatch(kss: kss, performance: performance))
    }

    /// When how he feels and how he did point different ways: a line that says so.
    public static func mismatch(kss: Int?, performance: Double) -> String? {
        guard let kss else { return nil }
        if kss <= 5 && performance >= 1.5 { return tr("You feel fine, but your vigilance is down.") }
        if kss >= 7 && performance <= 0 { return tr("You feel sleepy, but your reactions are as good as usual for you.") }
        return nil
    }

    /// The one line under the verdict while calibrating.
    public static func calibrationLine(day: Int, of: Int) -> String {
        tr("Day %d of %d: learning your usual. No verdict yet: people get faster with practice over the first days, so early numbers would mislead.", day, of)
    }

    // MARK: Over many days

    /// Each day's last valid session, scored as it would have been that day, newest last.
    public static func dailyLevels(_ sessions: [Session], rules: Rules, calendar: Calendar = .current) -> [(day: Date, level: Level?)] {
        let valid = sessions.filter(\.isValid).sorted { $0.started < $1.started }
        var lastOfDay: [Date: Session] = [:]
        for s in valid { lastOfDay[day(s.started, calendar)] = s }
        return lastOfDay.keys.sorted().map { d in
            if case .scored(let v, _) = standing(of: lastOfDay[d]!, among: sessions, rules: rules, calendar: calendar) { return (d, v.level) }
            return (d, nil)
        }
    }

    /// Whether 7 or more of the last 10 days with a verdict were significantly impaired.
    public static func suggestsDoctor(_ sessions: [Session], rules: Rules, calendar: Calendar = .current) -> Bool {
        let scored = dailyLevels(sessions, rules: rules, calendar: calendar).compactMap(\.level).suffix(10)
        return scored.filter { $0 == .impaired }.count >= 7
    }

    /// The calm line when the days keep saying impaired. Never a diagnosis.
    public static var doctorLine: String { tr("Most of your recent checks were well below your usual. If you have felt this tired for a while, it may be worth talking to a doctor about lasting fatigue.") }

    /// Days in a row with a valid check, up to today (or up to yesterday, until today's is done).
    public static func streak(_ sessions: [Session], now: Date, calendar: Calendar = .current) -> Int {
        let days = Set(sessions.filter(\.isValid).map { day($0.started, calendar) })
        var at = day(now, calendar)
        if !days.contains(at) { at = calendar.date(byAdding: .day, value: -1, to: at)! }
        var n = 0
        while days.contains(at) {
            n += 1
            at = calendar.date(byAdding: .day, value: -1, to: at)!
        }
        return n
    }

    /// Whether a valid check was done today.
    public static func doneToday(_ sessions: [Session], now: Date, calendar: Calendar = .current) -> Bool {
        sessions.contains { $0.isValid && calendar.isDate($0.started, inSameDayAs: now) }
    }

    /// The warning when today's screen, refresh rate or input is not the baseline's.
    public static func deviceWarning(_ device: Device, baseline: Device?) -> String? {
        guard let baseline, !device.comparable(to: baseline) else { return nil }
        return tr("Measured on %@; most of your baseline is on %@. Reaction times are not comparable across screens and inputs.", device.title, baseline.title)
    }

    /// The day as the reminder remembers it: "2026-12-10" in `calendar`'s zone.
    public static func dayKey(_ date: Date, calendar: Calendar = .current) -> String {
        let d = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", d.year ?? 0, d.month ?? 0, d.day ?? 0)
    }

    /// Whether the daily reminder is due at `now`: past its minute of the day,
    /// not thrown today already, and no valid check today.
    public static func reminderDue(now: Date, minute: Int, lastDay: String, sessions: [Session], calendar: Calendar = .current) -> Bool {
        let parts = calendar.dateComponents([.hour, .minute], from: now)
        let at = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        return at >= minute && lastDay != dayKey(now, calendar: calendar) && !doneToday(sessions, now: now, calendar: calendar)
    }

    /// The one-time note before the first check.
    public static var notMedical: String { tr("This is not a medical device. It does not diagnose anything, and it makes no judgement about driving, work or safety. It compares you with yourself, nothing more.") }
}
