import CoreGraphics
import Foundation

/// Weather on a quiet screen (SPEC §7.20): snow that piles up. This is the part with no screen in it: when the
/// screen counts as quiet, how likely snow is in each season, how a spell of it comes and eases off, and the
/// snow piles. The falling particles are `Weather.Sky`, drawn with the shared
/// `FXParticles`; the colony (`Colony+Weather`) puts it all on the screen.
public enum Weather {
    // MARK: The kinds

    /// The kinds of weather: only snow (rain, wind and storms were taken out in 0.75.0).
    public enum Kind: String, CaseIterable, Codable, Sendable {
        case snow

        /// Its English name, untranslated, for the printed steps (`weather snow starts`).
        public var name: String { rawValue }

        public var title: String { tr("Snow") }
        /// What it does, for its row and its menu item's tooltip.
        public var detail: String {
            tr("Flakes drift down and pile up on the bottom edge and the tops of windows; the creatures wade, shiver, build snowmen and throw snowballs")
        }
        public var snows: Bool { true }
    }

    /// How deep the snow lies.
    public enum Level: String, CaseIterable, Codable, Sendable {
        case low, medium, high
        public var title: String {
            switch self {
            case .low: tr("Low")
            case .medium: tr("Medium")
            case .high: tr("High")
            }
        }
        /// Times the medium amount.
        public var factor: Double {
            switch self {
            case .low: 0.5
            case .medium: 1
            case .high: 1.6
            }
        }
    }

    /// How often weather comes once the screen is quiet.
    public enum Frequency: String, CaseIterable, Codable, Sendable {
        case rarely, sometimes, often
        public var title: String {
            switch self {
            case .rarely: tr("Rarely")
            case .sometimes: tr("Sometimes")
            case .often: tr("Often")
            }
        }
        /// About how many quiet minutes go by between two spells.
        public var everyMinutes: Double {
            switch self {
            case .rarely: 60
            case .sometimes: 20
            case .often: 5
            }
        }
    }

    // MARK: The switches

    /// How big the snowflakes are.
    public enum FlakeSize: String, CaseIterable, Codable, Sendable {
        case small, medium, large
        public var title: String {
            switch self {
            case .small: tr("Small")
            case .medium: tr("Medium")
            case .large: tr("Large")
            }
        }
        /// The share of flakes drawn big (a cross of five pixels rather than one).
        public var bigShare: Double {
            switch self {
            case .small: 0
            case .medium: 0.25
            case .large: 0.7
            }
        }
    }

    /// Every weather setting at once, as the settings hold them.
    public struct Switches: Equatable, Sendable {
        /// Snow comes on a quiet screen (Settings › Snow, "Snow on a quiet screen").
        public var enabled = true
        public var quietMinutes = 5.0
        public var frequency: Frequency = .sometimes
        public var lastsMinutes = 3.0
        /// Flakes on a monitor at once (`referenceWidth` wide; a wider one gets more, a narrower fewer).
        public var snowCount = defaultSnowCount
        public var flakeSize: FlakeSize = .medium
        /// Times the ordinary falling speed.
        public var snowSpeed = 1.0
        /// Snow lies along the bottom (and on window tops): off, it falls and is gone.
        public var snowPiles = true
        public var snowDepth: Level = .medium
        public var followSeason = true
        public var windowTops = true
        /// Reduce motion as it stands now, the system's setting already read: half the flakes.
        public var reduceMotion = false
        public init() {}

        /// Whether `kind` may come on its own: switched on.
        public func allows(_ kind: Kind) -> Bool { enabled }
    }

    /// Very sparse by default: a couple of dozen flakes on a whole monitor at once.
    public static let defaultSnowCount = 24.0
    public static let snowCountRange = 2.0...300.0, speedRange = 0.5...2.0
    /// The monitor width the counts are for, in art pixels (a 1512-point laptop screen at two points a pixel).
    public static let referenceWidth = 756.0

    // MARK: When the screen is quiet

    /// What the Mac says about the screen now.
    public struct Screen: Equatable, Sendable {
        /// Seconds since a key was last pressed.
        public var keyIdle: Double
        /// Points the cursor travelled in the last `quietMinutes`.
        public var cursorTravel: Double
        /// An app fills a monitor, full screen (a film, a presentation).
        public var fullScreen = false
        /// An activity runs: a game, surfing, diving (`Activities`).
        public var activity = false
        /// A meeting: the calendar says one is on, or an app is using the microphone.
        public var meeting = false
        public init(keyIdle: Double, cursorTravel: Double, fullScreen: Bool = false, activity: Bool = false, meeting: Bool = false) {
            self.keyIdle = keyIdle
            self.cursorTravel = cursorTravel
            self.fullScreen = fullScreen
            self.activity = activity
            self.meeting = meeting
        }
    }

    /// The cursor may wander this many points in the quiet minutes and still count as left alone: a nudge of the
    /// mouse on the desk is not someone working.
    public static let cursorAllowance = 150.0

    /// Quiet: no key for `minutes`, the cursor barely moved in them, nothing full screen, no activity, no meeting.
    public static func isQuiet(_ s: Screen, minutes: Double) -> Bool {
        s.keyIdle >= minutes * 60 && s.cursorTravel <= cursorAllowance && !s.fullScreen && !s.activity && !s.meeting
    }

    /// Someone is back: a key in the last two seconds, or the cursor moved more than a nudge in them.
    public static func isBack(keyIdle: Double, recentTravel: Double) -> Bool { keyIdle < 2 || recentTravel > 60 }

    /// The cursor's path, sampled now and then: how far it went in a window of time.
    public struct CursorTrail: Sendable {
        var samples: [(at: Double, x: Double, y: Double)] = []
        public init() {}
        public mutating func add(_ p: CGPoint, at now: Double, keep seconds: Double) {
            samples.append((now, Double(p.x), Double(p.y)))
            samples.removeAll { now - $0.at > seconds }
        }
        /// Points travelled since `since`.
        public func travel(since: Double) -> Double {
            let recent = samples.filter { $0.at >= since }
            guard recent.count > 1 else { return 0 }
            return zip(recent, recent.dropFirst()).reduce(0) { $0 + hypot($1.1.x - $1.0.x, $1.1.y - $1.0.y) }
        }
        /// How long the trail goes back.
        public var span: Double { (samples.last?.at ?? 0) - (samples.first?.at ?? 0) }
        public mutating func reset() { samples.removeAll() }
    }

    // MARK: Which weather

    /// How likely snow is in `season`, as a share of the chance it has in winter: snow is a winter thing, a
    /// little in late autumn and early spring, never in summer. With the season not followed it is always 1.
    public static func seasonShare(_ season: Effects.Season, followSeason: Bool) -> Double {
        guard followSeason else { return 1 }
        switch season {
        case .winter: return 1
        case .spring, .autumn: return 0.05
        case .summer: return 0
        }
    }

    /// The weather that comes, with `roll` in 0..<1: snow, as likely as the season says, or nil.
    public static func pick(_ season: Effects.Season, switches: Switches, roll: Double) -> Kind? {
        guard switches.allows(.snow) else { return nil }
        return roll < seasonShare(season, followSeason: switches.followSeason) ? .snow : nil
    }

    /// The chance per check, every `step` seconds of quiet, that weather comes: about once every `everyMinutes`.
    public static func chance(step: Double, frequency: Frequency) -> Double { 1 - exp(-step / (frequency.everyMinutes * 60)) }

    // MARK: A spell of weather

    /// One weather from its start to its end: it comes in over a few seconds, stays its time, and eases off.
    public struct Spell: Equatable, Sendable {
        public enum Phase: Equatable, Sendable { case coming, full, easing(since: Double) }
        public let kind: Kind
        public let lasts: Double
        public private(set) var age = 0.0
        public private(set) var phase: Phase = .coming
        /// Started by hand (the menu, Play now): the owner coming back does not end it.
        public let byHand: Bool
        /// Seconds to come in, and to ease off.
        public static let comeIn = 6.0, easeOff = 8.0
        /// Seconds to go when stopped (Stop activity, Stop Weather): about one.
        public static let stopFade = 1.0

        public init(kind: Kind, lasts: Double, byHand: Bool = false) {
            self.kind = kind
            self.lasts = lasts
            self.byHand = byHand
        }

        public mutating func update(_ dt: Double) {
            age += dt
            if phase == .coming && age >= Self.comeIn { phase = .full }
            if case .easing = phase { return }
            if age >= lasts { ease() }
        }
        /// Ease off from now (time up, or someone came back): never all at once.
        public mutating func ease() {
            if case .easing = phase { return }
            phase = .easing(since: age)
        }
        public var isEasing: Bool { if case .easing = phase { true } else { false } }
        /// How much of it there is, 0...1: rising as it comes, falling as it eases.
        public var intensity: Double {
            let rise = Swift.min(1, age / Self.comeIn)
            if case .easing(let since) = phase { return rise * Swift.max(0, 1 - (age - since) / Self.easeOff) }
            return rise
        }
        /// Eased off all the way: no more falling (the snow on the ground melts on its own).
        public var isOver: Bool { isEasing && intensity <= 0 }
    }

    // MARK: Snow piles

    /// Snow lying along a surface (the bottom edge, a window's top): a height in art pixels per column, up to a cap.
    public struct Pile: Equatable, Sendable {
        public private(set) var heights: [Double]
        public var cap: Double
        public init(width: Int, cap: Double) {
            heights = Array(repeating: 0, count: Swift.max(0, width))
            self.cap = cap
        }
        public var width: Int { heights.count }
        public func height(at x: Int) -> Double { heights.indices.contains(x) ? heights[x] : 0 }
        public var deepest: Double { heights.max() ?? 0 }
        public var average: Double { heights.isEmpty ? 0 : heights.reduce(0, +) / Double(heights.count) }
        public var isEmpty: Bool { heights.allSatisfy { $0 <= 0.01 } }

        /// A flake landed at column `x`: a little more there, less either side, never past the cap; a column that
        /// stands too far above its neighbours slides onto them.
        public mutating func land(at x: Int, amount: Double = 0.5) {
            guard heights.indices.contains(x) else { return }
            add(x, amount)
            add(x - 1, amount / 2)
            add(x + 1, amount / 2)
            settle(around: x)
        }
        /// Snow everywhere at once, `amount` deep (a steady fall, the film's and the tests' way).
        public mutating func grow(by amount: Double) {
            for x in heights.indices { heights[x] = Swift.min(cap, heights[x] + amount) }
        }
        /// It melts: `amount` less everywhere, never below nothing.
        public mutating func melt(by amount: Double) {
            for x in heights.indices { heights[x] = Swift.max(0, heights[x] - amount) }
        }
        /// A foot stepped at `x`: a dent a pixel deep, two wide.
        public mutating func step(at x: Int) {
            for k in [x, x + 1] where heights.indices.contains(k) { heights[k] = Swift.max(0, heights[k] - 1) }
        }
        public mutating func clear() { for x in heights.indices { heights[x] = 0 } }

        private mutating func add(_ x: Int, _ a: Double) {
            guard heights.indices.contains(x) else { return }
            heights[x] = Swift.min(cap, heights[x] + a)
        }
        private mutating func settle(around x: Int) {
            // A few passes outward, so a heap slides down both sides rather than leaving a step further out.
            for _ in 0..<6 {
                var moved = false
                for k in Swift.max(0, x - 10)...Swift.min(heights.count - 1, x + 10) {
                    for n in [k - 1, k + 1] where heights.indices.contains(n) && heights[k] - heights[n] > 2 {
                        let slide = (heights[k] - heights[n] - 2) / 2 + 0.01
                        heights[k] -= slide
                        heights[n] += slide
                        moved = true
                    }
                }
                if !moved { break }
            }
        }
    }

    /// The tallest the bottom pile grows, in art pixels, and a window top's (half as tall: it is a narrow ledge).
    public static func bottomCap(_ depth: Level) -> Double { 8 * depth.factor }
    public static func windowCap(_ depth: Level) -> Double { 4 * depth.factor }
    /// Art pixels of snow a second, at full intensity, on top of what the flakes bring.
    public static func snowfall(_ depth: Level) -> Double { 0.05 * depth.factor }
    /// Art pixels melting a second once the snow has stopped: slowly.
    public static let meltRate = 0.03
    /// A creature in snow this deep (a share of the cap) walks this much slower: at most half its pace.
    public static func wading(depth: Double, cap: Double) -> Double {
        guard cap > 0 else { return 1 }
        return 1 - 0.5 * Swift.min(1, Swift.max(0, depth / cap))
    }
}

// MARK: Words

extension Weather {
    /// The kinds of line, as the tables name them.
    public static let lineKinds = ["snow", "cold", "snowman", "throw", "hit"]

    /// The line `name` says for `kind`; `friend` fills a snowball's `{friend}`.
    public static func line(by name: String, _ kind: String, friend: String = "", using rng: inout some RandomNumberGenerator) -> String {
        let pool = lineSets()[name]?[kind] ?? anyoneSets()[kind] ?? []
        let line = pool.randomElement(using: &rng) ?? ""
        return CursorMood.current.adjust(line.replacingOccurrences(of: "{friend}", with: friend))
    }

    public static let lineSets = Translated(english: englishLines, [.russian: russianLines])
    public static let anyoneSets = Translated(english: englishAnyone, [.russian: russianAnyone])
}
