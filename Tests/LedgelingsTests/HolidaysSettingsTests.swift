import AppKit
import Foundation
import LedgelingsCore
import Testing
@testable import Ledgelings

/// Hanukkah and Christmas (SPEC §7.22): the settings' defaults and a change surviving a relaunch, and the colony on
/// a fake clock in Tel Aviv: carried out, lit at sunset, lit at once on a launch mid-evening, a preview that never
/// counts, dragged, put away, and the hidden state surviving a relaunch.
@MainActor
@Suite(.serialized) struct HolidaysSettingsTests {
    static let suite = "ledgelings-holiday-tests"
    static let zone = TimeZone(identifier: "Asia/Jerusalem")!

    func fresh() -> (UserDefaults, AppSettings) {
        let defaults = UserDefaults(suiteName: Self.suite)!
        defaults.removePersistentDomain(forName: Self.suite)
        return (defaults, AppSettings(defaults: defaults, keychain: SettingsTests.SpyStore()))
    }

    /// A colony keeping its book in `dir`, its wall clock at `clock()`, in Tel Aviv.
    func colony(_ settings: AppSettings, dir: URL, clock: @escaping () -> Date) throws -> Colony {
        settings.creatureCount = 3
        settings.brain = .script
        settings.planesEnabled = false
        settings.teaPartiesEnabled = false
        settings.playEnabled = false
        settings.weatherEnabled = false
        settings.nightMinutes = 0
        settings.holidayCity = "tel-aviv"
        let c = try Colony(settings: settings, history: ChatHistory(directory: dir.appendingPathComponent("chats")),
                           library: SpriteLibrary(directory: dir.appendingPathComponent("sprites")),
                           spend: SpendLedger(directory: dir.appendingPathComponent("spend")), bonds: BondBook(directory: dir),
                           holidays: HolidayBook(directory: dir),
                           stage: Display(frame: CGRect(x: 0, y: 0, width: 1200, height: 800), scale: 1))
        c.meetings = Meetings(gap: -1e6)
        c.holiday.timeZone = Self.zone
        c.holiday.automatic = true
        c.now = clock
        return c
    }

    func run(_ c: Colony, seconds: Double) {
        for _ in 0..<Int(seconds * 30) { c.advance(dt: 1.0 / 30, cursor: CGPoint(x: -500, y: -500), shift: false) }
    }

    static var place: Holidays.Place { Holidays.Place(latitude: 32.0853, longitude: 34.7818, timeZone: zone) }
    static func dir() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("ledgelings-hol-\(UUID().uuidString)") }

    // MARK: Settings

    @Test func theDefaultsAreChosen() {
        let (_, s) = fresh()
        #expect(s.hanukkahEnabled && s.christmasEnabled && s.holidayTalk && s.christmasPresents)
        let guess = Holidays.guessCity(timeZone: .current)
        #expect(s.holidayCity == guess.id && s.holidayLatitude == guess.latitude && s.holidayLongitude == guess.longitude)
        #expect(s.hanukkahBurn == .untilHour && s.hanukkahUntilHour == 23 && s.hanukkahMinutes == 60)
        #expect(s.hanukkahLighter.isEmpty)
        #expect(s.christmasUpMonth == 12 && s.christmasUpDay == 1)
        #expect(!s.christmasComesDown && s.christmasDownMonth == 1 && s.christmasDownDay == 7)
        #expect(s.christmasLightsUntilHour == 23)
    }

    @Test func aChangeSurvivesARelaunch() {
        let (defaults, s) = fresh()
        s.hanukkahEnabled = false
        s.holidayCity = "london"
        s.hanukkahBurn = .forMinutes
        s.hanukkahMinutes = 90
        s.hanukkahUntilHour = 25
        s.hanukkahLighter = "Blocky"
        s.holidayTalk = false
        s.christmasEnabled = false
        s.christmasUpMonth = 11; s.christmasUpDay = 28
        s.christmasComesDown = true; s.christmasDownMonth = 1; s.christmasDownDay = 6
        s.christmasPresents = false
        s.christmasLightsUntilHour = 21
        let again = AppSettings(defaults: defaults, keychain: SettingsTests.SpyStore())
        #expect(!again.hanukkahEnabled && again.holidayCity == "london")
        #expect(again.holidayLatitude == Holidays.city("london")!.latitude)
        #expect(again.hanukkahBurn == .forMinutes && again.hanukkahMinutes == 90 && again.hanukkahUntilHour == 25)
        #expect(again.hanukkahLighter == "Blocky" && !again.holidayTalk)
        #expect(!again.christmasEnabled && again.christmasUpMonth == 11 && again.christmasUpDay == 28)
        #expect(again.christmasComesDown && again.christmasDownMonth == 1 && again.christmasDownDay == 6)
        #expect(!again.christmasPresents && again.christmasLightsUntilHour == 21)
        // A place typed by hand stays as typed.
        again.holidayCity = Holidays.customCity
        again.holidayLatitude = 10.5; again.holidayLongitude = -20.25
        let third = AppSettings(defaults: defaults, keychain: SettingsTests.SpyStore())
        #expect(third.holidayCity == Holidays.customCity && third.holidayLatitude == 10.5 && third.holidayLongitude == -20.25)
    }

    @Test func numbersAreClampedOnLoad() {
        let (defaults, _) = fresh()
        defaults.set(99.0, forKey: "hanukkahUntilHour")
        defaults.set(1.0, forKey: "hanukkahMinutes")
        defaults.set(200.0, forKey: "holidayLatitude")
        defaults.set("atlantis", forKey: "holidayCity")
        let s = AppSettings(defaults: defaults, keychain: SettingsTests.SpyStore())
        #expect(s.hanukkahUntilHour == AppSettings.hanukkahUntilRange.upperBound)
        #expect(s.hanukkahMinutes == AppSettings.hanukkahMinutesRange.lowerBound)
        #expect(s.holidayCity == Holidays.guessCity(timeZone: .current).id)
        #expect(AppSettings.latitudeRange.contains(s.holidayLatitude))
    }

    // MARK: The colony on a fake clock

    @Test func carriedOutOnTheFirstDayAndLitAtSunset() throws {
        let (_, s) = fresh()
        let p = Self.place
        var clock = p.at(hour: 12, of: p.day(2026, 12, 10))
        let dir = Self.dir()
        let c = try colony(s, dir: dir, clock: { clock })
        s.christmasEnabled = false
        run(c, seconds: 45)
        #expect(c.holidays.book.hanukkiah.isOut(season: 5787))
        #expect(c.holidays.book.litNight == nil)
        // Sunset comes while it runs: someone walks up and lights night 7.
        let seven = Holidays.Hanukkah.night(7, gregorianYear: 2026, place: p, rules: s.candleRules)
        clock = seven.lightAt.addingTimeInterval(1)
        run(c, seconds: 50)
        #expect(c.holidays.book.litNight == "5787-7")
        #expect(c.hanukkiahFlames().candles.count == 7 && c.hanukkiahFlames().shamash)
        // Burnt out: dark, and still standing.
        clock = seven.outAt.addingTimeInterval(1)
        run(c, seconds: 2)
        #expect(c.hanukkiahFlames().candles.isEmpty && !c.hanukkiahFlames().shamash)
        #expect(c.propShown(.hanukkiah))
    }

    @Test func aLaunchMidEveningLightsAtOnce() throws {
        let (_, s) = fresh()
        let p = Self.place
        let dir = Self.dir()
        // Set up earlier (as by a previous run), then the app opens at 19:30 on night 7.
        let book = HolidayBook(directory: dir)
        book.change { $0.hanukkiah.outSeason = 5787 }
        let c = try colony(s, dir: dir, clock: { p.at(hour: 19.5, of: p.day(2026, 12, 10)) })
        run(c, seconds: 0.2)
        #expect(c.holidays.book.litNight == "5787-7")
        #expect(c.holiday.lighting == nil)
        #expect(c.hanukkiahFlames().candles.count == 7)
    }

    @Test func aPreviewNeverCounts() throws {
        let (_, s) = fresh()
        let p = Self.place
        let dir = Self.dir()
        HolidayBook(directory: dir).change { $0.hanukkiah.outSeason = 5787 }
        let c = try colony(s, dir: dir, clock: { p.at(hour: 12, of: p.day(2026, 12, 10)) })
        run(c, seconds: 0.2)
        c.previewCandles()
        run(c, seconds: 50)
        #expect(c.holidays.book.litNight == nil)
        #expect(c.hanukkiahFlames().candles.count == 8)
        run(c, seconds: Colony.previewSeconds)
        #expect(c.hanukkiahFlames().candles.isEmpty)
    }

    @Test func putAwayStaysAwayAfterARelaunchAndComesBackNextYear() throws {
        let (_, s) = fresh()
        let p = Self.place
        let dir = Self.dir()
        var clock = p.at(hour: 12, of: p.day(2026, 12, 10))
        let c = try colony(s, dir: dir, clock: { clock })
        run(c, seconds: 45)
        #expect(c.propShown(.hanukkiah) && c.propShown(.tree))
        c.putAway(.hanukkiah)
        c.putAway(.tree)
        #expect(!c.propShown(.hanukkiah) && !c.propShown(.tree))
        // Relaunched the same evening: still away, nobody carries them out again.
        let again = try colony(s, dir: dir, clock: { clock })
        run(again, seconds: 10)
        #expect(!again.propShown(.hanukkiah) && !again.propShown(.tree))
        #expect(again.holiday.carrying.isEmpty)
        // A year on, they come out again.
        clock = p.at(hour: 12, of: p.day(2027, 12, 25))
        let nextYear = try colony(s, dir: dir, clock: { clock })
        run(nextYear, seconds: 45)
        #expect(nextYear.holidays.book.hanukkiah.isOut(season: 5788))
        #expect(nextYear.holidays.book.tree.isOut(season: 2027))
    }

    @Test func leftOutAfterHanukkahItStaysUntilPutAway() throws {
        let (_, s) = fresh()
        let p = Self.place
        let dir = Self.dir()
        HolidayBook(directory: dir).change { $0.hanukkiah.outSeason = 5787 }
        let c = try colony(s, dir: dir, clock: { p.at(hour: 12, of: p.day(2027, 2, 1)) })
        run(c, seconds: 2)
        #expect(c.propShown(.hanukkiah))
        #expect(c.hanukkiahFlames().candles.isEmpty)
    }

    @Test func draggedItLandsOnTheFloorAndStaysThere() throws {
        let (_, s) = fresh()
        let p = Self.place
        let dir = Self.dir()
        HolidayBook(directory: dir).change { $0.tree.outSeason = 2026 }
        s.hanukkahEnabled = false
        let c = try colony(s, dir: dir, clock: { p.at(hour: 12, of: p.day(2026, 12, 10)) })
        run(c, seconds: 0.2)
        let foot = c.propFoot(.tree)
        let grab = CGPoint(x: foot.x, y: foot.y + 20)
        #expect(c.takesClick(at: grab, shift: false))
        c.hand(.down(grab, shift: false))
        c.hand(.dragged(CGPoint(x: 200, y: 400)))
        c.hand(.up(CGPoint(x: 200, y: 400)))
        let moved = c.propFoot(.tree)
        #expect(abs(moved.x - 200) < 1 && moved.y == 0)
        #expect(HolidayBook(directory: dir).book.tree.x == Double(moved.x))
        // A right-click puts it away.
        c.hand(.secondaryDown(CGPoint(x: moved.x, y: moved.y + 20)))
        #expect(!c.propShown(.tree))
    }
}
