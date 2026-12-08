import CoreGraphics
import Foundation
import Testing
@testable import LedgelingsCore

/// Snow on a quiet screen (SPEC §7.20): the quiet rule, the seasons, a spell easing off, the snow piles, the
/// switches, the props and the lines.
@Suite struct WeatherTests {
    struct Seeded: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 { state = state &* 6364136223846793005 &+ 1442695040888963407; return state }
    }

    static let on = Weather.Switches()
    static var noTops: Weather.Switches { var s = on; s.windowTops = false; return s }
    static var reduced: Weather.Switches { var s = on; s.reduceMotion = true; return s }

    /// A monitor the size the counts are for: 1512 × 982 points at two points a pixel.
    static func monitor(seed: Double = 3) -> Weather.Sky { Weather.Sky(width: Int(Weather.referenceWidth), height: 491, depth: .medium, seed: seed) }

    /// `seconds` of `kind` (or the winter's `light` snow) at full intensity, a frame at a time.
    static func run(_ sky: Weather.Sky, _ kind: Weather.Kind?, seconds: Double, switches: Weather.Switches = on, light: Weather.Light? = nil) {
        for _ in 0..<Int(seconds * 30) { sky.update(1.0 / 30, kind: kind, intensity: kind == nil ? 0 : 1, switches: switches, light: light) }
    }

    // MARK: Falling from the top, sparse

    @Test func everythingIsBornAboveTheTopEdgeAndFallsTheWholeHeight() {
        let sky = Self.monitor()
        Self.run(sky, .snow, seconds: 40)
        #expect(sky.spawnTop < 0, "snow is born above the top edge, not part way down: row \(sky.spawnTop)")
        #expect(sky.falling > 0)
        // Something reached the bottom third: they fall all the way, not just along the bottom.
        #expect(sky.particles.list.contains { $0.y > 491 * 0.66 && $0.k == .flake }, "snow reaches the bottom")
        let light = Self.monitor()
        Self.run(light, nil, seconds: 60, light: Weather.Light(count: 10))
        #expect(light.spawnTop < 0, "the winter's light snow too")
        #expect(light.particles.list.contains { $0.y > 491 * 0.66 }, "it falls the whole height")
        #expect(light.bottom.isEmpty, "light snow never piles up")
    }

    /// Only snow is left: rain, wind and storms were taken out in 0.75.0.
    @Test func snowIsTheOnlyWeather() {
        #expect(Weather.Kind.allCases == [.snow])
        #expect(Weather.lineKinds == ["snow", "cold", "snowman", "throw", "hit"])
    }

    /// The defaults are a sparse few: about two dozen flakes on a whole monitor at once (it was 1169).
    @Test func theDefaultsAreVerySparse() {
        #expect(Weather.defaultSnowCount == 24 && Weather.Switches().snowCount == 24)
        let sky = Self.monitor()
        // Long enough for snow (about 30 s top to bottom) to settle to its steady number.
        Self.run(sky, .snow, seconds: 70)
        #expect((12...40).contains(sky.falling), "snow: \(sky.falling) on screen at once")
        let light = Self.monitor()
        Self.run(light, nil, seconds: 70, light: Weather.Light(count: 10))
        #expect((4...18).contains(light.falling), "the winter's snow: \(light.falling)")
    }

    @Test func moreAtOnceAndFasterAreTheirSettings() {
        var many = Weather.Switches(); many.snowCount = 120
        let a = Self.monitor(), b = Self.monitor()
        Self.run(a, .snow, seconds: 70)
        Self.run(b, .snow, seconds: 70, switches: many)
        #expect(b.falling > a.falling * 3)
        var fast = Weather.Switches(); fast.snowSpeed = 2
        #expect(Weather.Sky.snowFall(fast) == 2 * Weather.Sky.snowFall(Weather.Switches()))
        var big = Weather.Switches(); big.flakeSize = .large
        let c = Self.monitor()
        Self.run(c, .snow, seconds: 40, switches: big)
        let share = Double(c.particles.list.filter { $0.k == .flake && $0.size > 1 }.count) / Double(max(1, c.falling))
        #expect(share > 0.4, "large flakes: most of them big")
        var small = Weather.Switches(); small.flakeSize = .small
        let d = Self.monitor()
        Self.run(d, .snow, seconds: 40, switches: small)
        #expect(!d.particles.list.contains { $0.k == .flake && $0.size > 1 })
    }

    @Test func eachSwitchTurnsItsPartOff() {
        var noPiles = Weather.Switches(); noPiles.snowPiles = false
        let a = Self.monitor()
        a.setLedges([1: Weather.Ledge(x: 100, y: 200, open: Array(repeating: true, count: 200))], depth: .medium)
        Self.run(a, .snow, seconds: 40, switches: noPiles)
        #expect(a.bottom.isEmpty && a.ledgePile(1)?.isEmpty == true, "snow that does not pile up")
        var off = Weather.Switches()
        #expect(off.allows(.snow))
        off.enabled = false
        #expect(!off.allows(.snow), "the one switch")
    }

    @Test func clearingTakesEverythingAtOnce() {
        let sky = Self.monitor()
        Self.run(sky, .snow, seconds: 30)
        sky.fillBottom(by: 4)
        #expect(!sky.isEmpty)
        sky.clearAll()
        #expect(sky.isEmpty)
    }

    @Test func aStopEndsTheAmbientPeriodNotTheNext() {
        // Out a minute in every ten: periods count from launch.
        #expect(Effects.ambientPeriod(at: 590, seconds: 60, everyMinutes: 10) == 0)
        #expect(Effects.ambientPeriod(at: 610, seconds: 60, everyMinutes: 10) == 1)
        #expect(Effects.ambientPeriod(at: 1210, seconds: 60, everyMinutes: 10) == 2)
    }

    // MARK: Quiet

    static let quiet = Weather.Screen(keyIdle: 600, cursorTravel: 20)

    @Test func quietNeedsEveryConditionAtOnce() {
        #expect(Weather.isQuiet(Self.quiet, minutes: 5))
        var s = Self.quiet; s.keyIdle = 200
        #expect(!Weather.isQuiet(s, minutes: 5), "a key three minutes ago")
        s = Self.quiet; s.cursorTravel = 400
        #expect(!Weather.isQuiet(s, minutes: 5), "the cursor moved about")
        s = Self.quiet; s.cursorTravel = Weather.cursorAllowance
        #expect(Weather.isQuiet(s, minutes: 5), "a nudge of the mouse is still quiet")
        s = Self.quiet; s.fullScreen = true
        #expect(!Weather.isQuiet(s, minutes: 5), "a full-screen app")
        s = Self.quiet; s.activity = true
        #expect(!Weather.isQuiet(s, minutes: 5), "a game, a surf or a dive")
        s = Self.quiet; s.meeting = true
        #expect(!Weather.isQuiet(s, minutes: 5), "a meeting")
        #expect(!Weather.isQuiet(Self.quiet, minutes: 15), "ten minutes is not fifteen")
    }

    @Test func comingBackIsAKeyOrMoreThanANudge() {
        #expect(Weather.isBack(keyIdle: 0.5, recentTravel: 0))
        #expect(Weather.isBack(keyIdle: 100, recentTravel: 200))
        #expect(!Weather.isBack(keyIdle: 100, recentTravel: 10))
    }

    @Test func theCursorTrailAddsUpWhereItWent() {
        var trail = Weather.CursorTrail()
        trail.add(CGPoint(x: 0, y: 0), at: 0, keep: 60)
        trail.add(CGPoint(x: 30, y: 40), at: 1, keep: 60)
        trail.add(CGPoint(x: 30, y: 40), at: 2, keep: 60)
        #expect(trail.travel(since: 0) == 50)
        #expect(trail.travel(since: 1.5) == 0)
        trail.add(CGPoint(x: 0, y: 0), at: 100, keep: 60)
        #expect(trail.span == 0, "older than the window is dropped")
    }

    // MARK: Seasons

    @Test func theSeasonSaysHowLikelySnowIs() {
        let s = Weather.Switches()
        #expect(Weather.seasonShare(.winter, followSeason: true) == 1, "snow is a winter thing")
        #expect(Weather.seasonShare(.summer, followSeason: true) == 0, "never in summer")
        #expect(Weather.seasonShare(.autumn, followSeason: true) < 0.2 && Weather.seasonShare(.spring, followSeason: true) > 0, "a little either side")
        #expect(Weather.pick(.winter, switches: s, roll: 0.9) == .snow)
        #expect(Weather.pick(.summer, switches: s, roll: 0) == nil)
        #expect(Weather.pick(.autumn, switches: s, roll: 0.5) == nil && Weather.pick(.autumn, switches: s, roll: 0.01) == .snow)
        var off = s; off.followSeason = false
        #expect(Weather.pick(.summer, switches: off, roll: 0.9) == .snow, "not following the season, snow comes in summer too")
    }

    @Test func snowSwitchedOffNeverComes() {
        var s = Weather.Switches(); s.enabled = false
        #expect(Weather.pick(.winter, switches: s, roll: 0.3) == nil, "the main switch")
        #expect(Weather.chance(step: 10, frequency: .often) > Weather.chance(step: 10, frequency: .rarely))
    }

    // MARK: A spell

    @Test func aSpellComesInStaysAndEasesOffSlowly() {
        var spell = Weather.Spell(kind: .snow, lasts: 60)
        spell.update(3)
        #expect(spell.intensity > 0.4 && spell.intensity < 0.6, "coming in")
        spell.update(10)
        #expect(spell.intensity == 1 && !spell.isEasing)
        // Someone comes back: it does not stop at the first key, it eases off.
        spell.ease()
        spell.update(0.1)
        #expect(spell.intensity > 0.9 && spell.isEasing && !spell.isOver)
        spell.update(Weather.Spell.easeOff / 2)
        #expect(spell.intensity > 0.3 && spell.intensity < 0.7)
        spell.update(Weather.Spell.easeOff)
        #expect(spell.isOver)
        // Left alone, it eases off at its time.
        var timed = Weather.Spell(kind: .snow, lasts: 30)
        timed.update(31)
        #expect(timed.isEasing)
    }

    // MARK: Snow piles

    @Test func thePileGrowsToItsCapAndMelts() {
        var pile = Weather.Pile(width: 40, cap: Weather.bottomCap(.medium))
        for _ in 0..<1000 { pile.grow(by: 0.1) }
        #expect(pile.deepest == Weather.bottomCap(.medium) && pile.average == pile.cap, "never past the cap")
        for x in 0..<40 { pile.land(at: x, amount: 3) }
        #expect(pile.deepest <= pile.cap)
        pile.melt(by: 2)
        #expect(pile.deepest == pile.cap - 2)
        pile.melt(by: 100)
        #expect(pile.isEmpty)
        #expect(Weather.bottomCap(.low) < Weather.bottomCap(.medium) && Weather.bottomCap(.medium) < Weather.bottomCap(.high))
        #expect(Weather.windowCap(.medium) < Weather.bottomCap(.medium))
    }

    @Test func flakesHeapUpAndSlideOffASteepColumn() {
        var pile = Weather.Pile(width: 9, cap: 20)
        for _ in 0..<20 { pile.land(at: 4, amount: 1) }
        #expect(pile.height(at: 4) > pile.height(at: 0))
        for x in 1..<9 { #expect(abs(pile.height(at: x) - pile.height(at: x - 1)) <= 2.5, "no column stands far above its neighbour") }
    }

    @Test func aFootprintIsADent() {
        var pile = Weather.Pile(width: 10, cap: 8)
        pile.grow(by: 6)
        pile.step(at: 4)
        #expect(pile.height(at: 4) == 5 && pile.height(at: 5) == 5 && pile.height(at: 3) == 6)
    }

    @Test func wadingInDeepSnowIsSlower() {
        #expect(Weather.wading(depth: 0, cap: 8) == 1)
        #expect(Weather.wading(depth: 8, cap: 8) == 0.5)
        #expect(Weather.wading(depth: 4, cap: 8) == 0.75)
    }

    @Test func theSkyPilesSnowOnTheBottomAndOnWindowTopsAndDropsIt() {
        let sky = Weather.Sky(width: 120, height: 80, depth: .medium, seed: 3)
        sky.setLedges([7: Weather.Ledge(x: 20, y: 40, open: Array(repeating: true, count: 60))], depth: .medium)
        for _ in 0..<(30 * 120) {
            sky.update(1.0 / 30, kind: .snow, intensity: 1, switches: Self.on)
        }
        #expect(sky.bottom.average > 4, "the bottom pile grew")
        #expect((sky.ledgePile(7)?.average ?? 0) > 2, "so did the window's top")
        #expect(sky.bottom.deepest <= Weather.bottomCap(.medium))
        // The window moves: its snow falls off as a shower.
        var flakes = 0
        sky.onShower = { _, n in flakes = n }
        sky.setLedges([7: Weather.Ledge(x: 50, y: 40, open: Array(repeating: true, count: 60))], depth: .medium)
        #expect(flakes > 20)
        #expect((sky.ledgePile(7)?.average ?? 1) == 0, "it starts bare where it went")
        // Snow tops off: the window tops' snow goes, the bottom's stays.
        sky.fillLedges(by: 3)
        sky.update(0.1, kind: .snow, intensity: 1, switches: Self.noTops)
        #expect(sky.ledgePile(7)?.isEmpty == true)
        // It stops: slowly, all of it melts.
        let before = sky.bottom.average
        sky.update(10, kind: nil, intensity: 0, switches: Self.on)
        #expect(sky.bottom.average < before && sky.bottom.average > before - 1, "slowly")
        for _ in 0..<100 { sky.update(10, kind: nil, intensity: 0, switches: Self.on) }
        #expect(sky.bottom.isEmpty)
    }

    @Test func reduceMotionHalvesTheParticles() {
        func count(_ reduced: Bool) -> Int {
            var s = reduced ? Self.reduced : Self.on
            s.snowCount = 300
            let sky = Self.monitor(seed: 9)
            for _ in 0..<(30 * 20) { sky.update(1.0 / 30, kind: .snow, intensity: 1, switches: s) }
            return sky.particles.count
        }
        let full = count(false), half = count(true)
        #expect(half < full * 2 / 3 && half > full / 3)
    }

    // MARK: Props and lines

    @Test func thePropsAreDrawnInBlockysStyle() {
        for art in [Weather.snowman(), Weather.snowball(), Weather.sun()] {
            #expect(art.pixels.contains { $0 != 0 })
            // Square pixels with 1-bit alpha: every pixel is a colour or nothing.
            #expect(art.rgba.enumerated().allSatisfy { $0.offset % 4 != 3 || $0.element == 0 || $0.element == 255 })
        }
        #expect(Weather.icon(.snow) == Weather.snowman() && Weather.icon(nil) == Weather.sun())
    }

    static let cast = ["Blocky", "Pip", "Mortimer", "Zed", "Dot", "Ruth", "Whiskers", "Mittens", "Sir Pounce", "Hopper", "Mossy", "Croak",
                       "Boo", "Wisp", "Sheet", "Morel", "Puff", "Cap", "Unit 7", "Sprocket", "Glitch", "Goop", "Puddle", "Blorp",
                       "Spike", "Wedge", "Delta", "Prickles", "Saguaro", "Tumble", "Click", "Scarab", "Crumb", "Shard", "Quartz", "Prism",
                       "Sprout", "Fern", "Bud"]

    @Test func everyCharacterHasItsOwnWeatherLinesInEveryLanguage() {
        for (language, table, anyone) in [("en", Weather.englishLines, Weather.englishAnyone), ("ru", Weather.russianLines, Weather.russianAnyone)] {
            #expect(Set(table.keys) == Set(Self.cast), "\(language): every built-in character")
            for (name, lines) in table.merging(["anyone": anyone], uniquingKeysWith: { a, _ in a }) {
                for kind in Weather.lineKinds { #expect(!(lines[kind] ?? []).isEmpty, "\(language) \(name) has no \(kind) line") }
                #expect(Set(lines.keys).isSubset(of: Weather.lineKinds), "\(language) \(name): no line for a weather that is gone")
                for kind in ["throw", "hit"] {
                    for line in lines[kind] ?? [] { #expect(line.components(separatedBy: "{friend}").count == 2, "\(language) \(name): \(line)") }
                }
            }
        }
        var rng = Seeded(state: 4)
        let line = Weather.line(by: "Blocky", "throw", friend: "Boo", using: &rng)
        #expect(line.contains("Boo") && !line.contains("{friend}"))
        #expect(!Weather.line(by: "Someone New", "snow", using: &rng).isEmpty, "a character the user made says anyone's line")
        Language.$override.withValue(.russian) {
            var rng = Seeded(state: 4)
            #expect(Weather.line(by: "Unit 7", "snow", using: &rng).range(of: "[а-яА-Я]", options: .regularExpression) != nil)
        }
    }
}
