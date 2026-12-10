import Foundation
import Testing
@testable import LedgelingsCore

@Suite struct HolidaysTests {
    static let telAviv = Holidays.Place(latitude: 32.0853, longitude: 34.7818, timeZone: TimeZone(identifier: "Asia/Jerusalem")!)

    static func place(_ id: String) -> Holidays.Place {
        let c = Holidays.city(id)!
        return Holidays.Place(latitude: c.latitude, longitude: c.longitude, timeZone: TimeZone(identifier: c.timeZone)!)
    }

    /// Local wall-clock time of a moment, as "HH:mm".
    static func clock(_ date: Date, _ place: Holidays.Place) -> String {
        let c = place.calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", c.hour!, c.minute!)
    }

    static func minutes(_ date: Date, _ place: Holidays.Place) -> Int {
        let c = place.calendar.dateComponents([.hour, .minute, .second], from: date)
        return c.hour! * 60 + c.minute! + (c.second! >= 30 ? 1 : 0)
    }

    static func ymd(_ date: Date, _ place: Holidays.Place) -> String {
        let c = place.calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    // MARK: The right days

    /// The evening of the first candle, as every Jewish calendar prints it.
    @Test func firstCandleEveningsFrom2025To2030() {
        let known = [2025: "2025-12-14", 2026: "2026-12-04", 2027: "2027-12-24", 2028: "2028-12-12", 2029: "2029-12-01", 2030: "2030-12-20"]
        for (year, evening) in known {
            #expect(Self.ymd(Holidays.Hanukkah.firstEvening(gregorianYear: year, place: Self.telAviv), Self.telAviv) == evening, "\(year)")
        }
    }

    @Test func theLastNightOf2026IsThe11thAndItIsOverOnThe13th() {
        let p = Self.telAviv
        let nights = Holidays.Hanukkah.nights(gregorianYear: 2026, place: p, rules: .init())
        #expect(nights.count == 8)
        #expect(Self.ymd(nights[6].lightAt, p) == "2026-12-10")      // tonight, the owner's 10 December, is the 7th
        #expect(Self.ymd(nights[7].lightAt, p) == "2026-12-11")
        #expect(nights[6].key == "5787-7")
        let window = Holidays.Hanukkah.setUpWindow(gregorianYear: 2026, place: p)
        #expect(Self.ymd(window.lowerBound, p) == "2026-12-04")
        #expect(Self.ymd(window.upperBound, p) == "2026-12-13")
    }

    @Test func eachNightLightsItsOwnNumberAndTheShamash() {
        for n in 1...8 {
            let f = Holidays.Flames.night(n)
            #expect(f.candles.count == n && f.shamash)
            #expect(Holidays.Hanukkah.lightingOrder(night: n).count == n)
        }
        #expect(!Holidays.Flames.night(0).shamash)
    }

    /// Candles are added from the right, and the newest (leftmost lit) is lit first.
    @Test func candlesAreAddedFromTheRightAndLitNewestFirst() {
        #expect(Holidays.Hanukkah.lightingOrder(night: 3) == [2, 1, 0])
        // Candle 0 is the rightmost on the picture.
        #expect(Holidays.candleColumns[0] > Holidays.candleColumns[1])
        #expect(Holidays.candleColumns.allSatisfy { $0 != Holidays.shamashColumn })
    }

    // MARK: Sunset

    /// timeanddate.com's 2026 tables, to the minute; the formula is within two.
    @Test func sunsetMatchesPublishedTables() {
        let cases: [(String, Int, Int, Int, String)] = [
            ("tel-aviv", 2026, 12, 10, "16:36"), ("jerusalem", 2026, 12, 4, "16:34"), ("new-york", 2026, 6, 21, "20:30"),
            ("london", 2026, 12, 21, "15:53"), ("sydney", 2026, 12, 21, "20:05"), ("moscow", 2026, 12, 10, "15:56"),
        ]
        for (id, y, m, d, published) in cases {
            let p = Self.place(id)
            let sunset = p.sunset(on: p.day(y, m, d))
            let parts = published.split(separator: ":").map { Int($0)! }
            let off = Self.minutes(sunset, p) - (parts[0] * 60 + parts[1])
            #expect(abs(off) <= 2, "\(id): \(Self.clock(sunset, p)) against \(published)")
        }
    }

    @Test func sunsetIsNilInsideThePolarNight() {
        #expect(Holidays.Sun.sunset(year: 2026, month: 12, day: 21, latitude: 78.2, longitude: 15.6) == nil)
        // The place still gives an hour to light at.
        let svalbard = Holidays.Place(latitude: 78.2, longitude: 15.6, timeZone: TimeZone(identifier: "Europe/Oslo")!)
        #expect(Self.clock(svalbard.sunset(on: svalbard.day(2026, 12, 21)), svalbard) == "17:00")
    }

    @Test func fridayIsEarlierAndSaturdayAfterDark() {
        let p = Self.telAviv
        // 2026: night 1 is Friday 4 December, night 2 Saturday 5 December.
        let friday = Holidays.Hanukkah.lightingTime(night: 1, gregorianYear: 2026, place: p)
        let saturday = Holidays.Hanukkah.lightingTime(night: 2, gregorianYear: 2026, place: p)
        #expect(p.calendar.component(.weekday, from: friday) == 6)
        #expect(abs(friday.timeIntervalSince(p.sunset(on: friday)) + Holidays.Hanukkah.fridayEarly) < 1)
        #expect(abs(saturday.timeIntervalSince(p.sunset(on: saturday)) - Holidays.Hanukkah.saturdayLate) < 1)
        let thursday = Holidays.Hanukkah.lightingTime(night: 7, gregorianYear: 2026, place: p)
        #expect(abs(thursday.timeIntervalSince(p.sunset(on: thursday))) < 1)
    }

    // MARK: Burning

    @Test func candlesBurnUntilTheHourOrForAWhileButAtLeastHalfAnHour() {
        let p = Self.telAviv
        let until = Holidays.Hanukkah.night(7, gregorianYear: 2026, place: p, rules: .init(burn: .untilHour, untilHour: 23))
        #expect(Self.clock(until.outAt, p) == "23:00")
        let late = Holidays.Hanukkah.night(7, gregorianYear: 2026, place: p, rules: .init(burn: .untilHour, untilHour: 25))
        #expect(Self.ymd(late.outAt, p) == "2026-12-11" && Self.clock(late.outAt, p) == "01:00")
        let short = Holidays.Hanukkah.night(7, gregorianYear: 2026, place: p, rules: .init(burn: .untilHour, untilHour: 16.75))
        #expect(short.outAt.timeIntervalSince(short.lightAt) == Holidays.CandleRules.shortest)
        let forAWhile = Holidays.Hanukkah.night(7, gregorianYear: 2026, place: p, rules: .init(burn: .forMinutes, minutes: 90))
        #expect(forAWhile.outAt.timeIntervalSince(forAWhile.lightAt) == 90 * 60)
    }

    /// A launch in the middle of the evening finds tonight's candles burning; before sunset and after they go out, none.
    @Test func burningAtAMomentFindsTheRightNight() {
        let p = Self.telAviv, rules = Holidays.CandleRules()
        let seven = p.at(hour: 19.5, of: p.day(2026, 12, 10))
        #expect(Holidays.Hanukkah.burning(at: seven, place: p, rules: rules)?.number == 7)
        #expect(Holidays.Hanukkah.burning(at: p.at(hour: 15, of: p.day(2026, 12, 10)), place: p, rules: rules) == nil)
        #expect(Holidays.Hanukkah.burning(at: p.at(hour: 23.5, of: p.day(2026, 12, 10)), place: p, rules: rules) == nil)
        #expect(Holidays.Hanukkah.burning(at: p.at(hour: 19, of: p.day(2026, 12, 12)), place: p, rules: rules) == nil)
        // 2027 runs over New Year: night 8 is on 31 December, lit in 2027's season.
        let eight = Holidays.Hanukkah.burning(at: p.at(hour: 19, of: p.day(2027, 12, 31)), place: p, rules: rules)
        #expect(eight?.number == 8 && eight?.hebrewYear == 5788)
        #expect(Holidays.Hanukkah.next(after: p.at(hour: 12, of: p.day(2026, 12, 10)), place: p, rules: rules).number == 7)
        #expect(Holidays.Hanukkah.next(after: p.at(hour: 12, of: p.day(2026, 12, 20)), place: p, rules: rules).key == "5788-1")
    }

    @Test func theSeasonTurnsAtTheFirstEvening() {
        let p = Self.telAviv
        #expect(Holidays.Hanukkah.season(of: p.day(2026, 12, 3), place: p) == 5786)
        #expect(Holidays.Hanukkah.season(of: p.day(2026, 12, 4), place: p) == 5787)
        #expect(Holidays.Hanukkah.season(of: p.day(2027, 6, 1), place: p) == 5787)
        #expect(Holidays.Hanukkah.isSetUpTime(p.day(2026, 12, 10), place: p))
        #expect(!Holidays.Hanukkah.isSetUpTime(p.day(2026, 12, 14), place: p))
        #expect(!Holidays.Hanukkah.isSetUpTime(p.day(2027, 6, 1), place: p))
    }

    // MARK: Christmas

    @Test func theTreeGoesUpOnItsDayAndComesDownOnlyWhenAsked() {
        let p = Self.place("london"), rules = Holidays.TreeRules()
        #expect(!Holidays.Christmas.isSetUpTime(p.day(2026, 11, 30), rules: rules, place: p))
        #expect(Holidays.Christmas.isSetUpTime(p.day(2026, 12, 1), rules: rules, place: p))
        #expect(Holidays.Christmas.isSetUpTime(p.day(2027, 1, 6), rules: rules, place: p))
        #expect(!Holidays.Christmas.isSetUpTime(p.day(2027, 1, 7), rules: rules, place: p))
        #expect(Holidays.Christmas.season(of: p.day(2027, 1, 3), rules: rules, place: p) == 2026)
        #expect(!Holidays.Christmas.isTakenDown(p.day(2027, 3, 1), rules: rules, place: p))
        let down = Holidays.TreeRules(comesDown: true, downMonth: 1, downDay: 7)
        #expect(!Holidays.Christmas.isTakenDown(p.day(2027, 1, 6), rules: down, place: p))
        #expect(Holidays.Christmas.isTakenDown(p.day(2027, 1, 7), rules: down, place: p))
        #expect(Holidays.Christmas.isPresentsDay(p.day(2026, 12, 24), place: p) && Holidays.Christmas.isPresentsDay(p.day(2026, 12, 25), place: p))
        #expect(!Holidays.Christmas.isPresentsDay(p.day(2026, 12, 26), place: p))
    }

    @Test func treeLightsTwinkleFromSunsetUntilTheirHour() {
        let p = Self.place("london")
        #expect(!Holidays.Christmas.lightsOn(p.at(hour: 12, of: p.day(2026, 12, 10)), untilHour: 23, place: p))
        #expect(Holidays.Christmas.lightsOn(p.at(hour: 18, of: p.day(2026, 12, 10)), untilHour: 23, place: p))
        #expect(!Holidays.Christmas.lightsOn(p.at(hour: 23.5, of: p.day(2026, 12, 10)), untilHour: 23, place: p))
        #expect(Holidays.Christmas.lightsOn(p.at(hour: 0.5, of: p.day(2026, 12, 11)), untilHour: 25, place: p))
    }

    // MARK: Kept

    @Test func aPutAwayPropStaysAwayThisSeasonAndComesBackNext() {
        var kept = Holidays.Kept()
        #expect(!kept.isShown)
        kept.outSeason = 5787
        #expect(kept.isShown && kept.isOut(season: 5787))
        kept.hiddenSeason = 5787
        #expect(!kept.isShown && !kept.isOut(season: 5787))
        kept.outSeason = 5788
        #expect(kept.isShown)
        var book = Holidays.Book()
        book[.tree].x = 12
        #expect(book.tree.x == 12)
        let data = try! JSONEncoder().encode(book)
        #expect(try! JSONDecoder().decode(Holidays.Book.self, from: data) == book)
    }

    @Test func theMacsTimeZoneGuessesTheCity() {
        #expect(Holidays.guessCity(timeZone: TimeZone(identifier: "Asia/Jerusalem")!).id == "tel-aviv")
        #expect(Holidays.guessCity(timeZone: TimeZone(identifier: "Europe/Moscow")!).id == "moscow")
        #expect(Holidays.guessCity(timeZone: TimeZone(identifier: "America/Los_Angeles")!).id == "los-angeles")
        #expect(Holidays.guessCity(timeZone: TimeZone(identifier: "Europe/Kiev")!).id == "kyiv")
    }

    // MARK: Pictures and words

    @Test func picturesAreDrawnInBlockysWay() {
        let dark = Holidays.hanukkiah(), lit = Holidays.hanukkiah(.night(8))
        #expect(dark.w == Holidays.hanukkiahSize.w && dark.h == Holidays.hanukkiahSize.h)
        #expect(dark != lit)
        // Flickering changes the flames' pixels, not the metal.
        #expect(Holidays.hanukkiah(.night(3, step: 0)) != Holidays.hanukkiah(.night(3, step: 1)))
        let bare = Holidays.tree(.init(stage: 0)), dressed = Holidays.tree(.init(stage: 2, lightsOn: true))
        #expect(bare != dressed)
        #expect(Holidays.tree(.init(lightsOn: true, step: 0)) != Holidays.tree(.init(lightsOn: true, step: 1)))
        #expect(Holidays.tree(.init(presents: true)) != Holidays.tree(.init(presents: false)))
    }

    @Test func everyCharacterHasItsOwnHolidayLinesInBothLanguages() {
        for table in [Holidays.englishLines, Holidays.russianLines] {
            #expect(table.count >= 39)
            for (name, lines) in table {
                for kind in ["hanukkiah", "light", "tree", "presents"] { #expect(!(lines[kind] ?? []).isEmpty, "\(name) \(kind)") }
            }
        }
        #expect(Set(Holidays.englishLines.keys) == Set(Holidays.russianLines.keys))
        var rng = SystemRandomNumberGenerator()
        #expect(!Holidays.line(by: "Blocky", "light", using: &rng).isEmpty)
        #expect(!Holidays.line(by: "Someone New", "gather", using: &rng).isEmpty)
    }
}
