import Foundation

/// Hanukkah and Christmas (SPEC §7.22): the creatures carry out a hanukkiah and light it at local sunset on each
/// night of Hanukkah, and put up a Christmas tree whose lights twinkle in the evening. Both stay where they are
/// until the owner puts them away. Everything here is pure: the date, the place and the clock come in.
public enum Holidays {
    /// The two props.
    public enum Prop: String, CaseIterable, Codable, Sendable {
        case hanukkiah, tree
    }

    // MARK: Places

    /// A city to take the sunset from: its latitude (north positive), longitude (east positive) and the time
    /// zone it keeps, which is how the Mac's own zone guesses it.
    public struct City: Equatable, Sendable, Identifiable {
        public let id: String
        public let name: String
        public let latitude: Double
        public let longitude: Double
        public let timeZone: String
        public init(_ id: String, _ name: String, _ latitude: Double, _ longitude: Double, _ timeZone: String) {
            self.id = id; self.name = name; self.latitude = latitude; self.longitude = longitude; self.timeZone = timeZone
        }
        /// Its name in the app's language.
        public var title: String { tr(name) }
    }

    /// The city picker's "Other": latitude and longitude typed by hand.
    public static let customCity = "custom"

    /// The picker's cities, in the order they are listed. The first with a time zone is that zone's guess
    /// (Tel Aviv before Jerusalem for Asia/Jerusalem).
    public static let cities: [City] = [
        City("tel-aviv", "Tel Aviv", 32.0853, 34.7818, "Asia/Jerusalem"),
        City("jerusalem", "Jerusalem", 31.7683, 35.2137, "Asia/Jerusalem"),
        City("haifa", "Haifa", 32.7940, 34.9896, "Asia/Jerusalem"),
        City("eilat", "Eilat", 29.5577, 34.9519, "Asia/Jerusalem"),
        City("moscow", "Moscow", 55.7558, 37.6173, "Europe/Moscow"),
        City("saint-petersburg", "Saint Petersburg", 59.9311, 30.3609, "Europe/Moscow"),
        City("kyiv", "Kyiv", 50.4501, 30.5234, "Europe/Kyiv"),
        City("minsk", "Minsk", 53.9006, 27.5590, "Europe/Minsk"),
        City("london", "London", 51.5072, -0.1276, "Europe/London"),
        City("paris", "Paris", 48.8566, 2.3522, "Europe/Paris"),
        City("berlin", "Berlin", 52.5200, 13.4050, "Europe/Berlin"),
        City("amsterdam", "Amsterdam", 52.3676, 4.9041, "Europe/Amsterdam"),
        City("rome", "Rome", 41.9028, 12.4964, "Europe/Rome"),
        City("madrid", "Madrid", 40.4168, -3.7038, "Europe/Madrid"),
        City("warsaw", "Warsaw", 52.2297, 21.0122, "Europe/Warsaw"),
        City("prague", "Prague", 50.0755, 14.4378, "Europe/Prague"),
        City("vienna", "Vienna", 48.2082, 16.3738, "Europe/Vienna"),
        City("reykjavik", "Reykjavik", 64.1466, -21.9426, "Atlantic/Reykjavik"),
        City("istanbul", "Istanbul", 41.0082, 28.9784, "Europe/Istanbul"),
        City("tbilisi", "Tbilisi", 41.7151, 44.8271, "Asia/Tbilisi"),
        City("almaty", "Almaty", 43.2220, 76.8512, "Asia/Almaty"),
        City("dubai", "Dubai", 25.2048, 55.2708, "Asia/Dubai"),
        City("mumbai", "Mumbai", 19.0760, 72.8777, "Asia/Kolkata"),
        City("singapore", "Singapore", 1.3521, 103.8198, "Asia/Singapore"),
        City("tokyo", "Tokyo", 35.6762, 139.6503, "Asia/Tokyo"),
        City("sydney", "Sydney", -33.8688, 151.2093, "Australia/Sydney"),
        City("melbourne", "Melbourne", -37.8136, 144.9631, "Australia/Melbourne"),
        City("johannesburg", "Johannesburg", -26.2041, 28.0473, "Africa/Johannesburg"),
        City("new-york", "New York", 40.7128, -74.0060, "America/New_York"),
        City("toronto", "Toronto", 43.6532, -79.3832, "America/Toronto"),
        City("miami", "Miami", 25.7617, -80.1918, "America/New_York"),
        City("chicago", "Chicago", 41.8781, -87.6298, "America/Chicago"),
        City("denver", "Denver", 39.7392, -104.9903, "America/Denver"),
        City("los-angeles", "Los Angeles", 34.0522, -118.2437, "America/Los_Angeles"),
        City("mexico-city", "Mexico City", 19.4326, -99.1332, "America/Mexico_City"),
        City("sao-paulo", "São Paulo", -23.5505, -46.6333, "America/Sao_Paulo"),
        City("buenos-aires", "Buenos Aires", -34.6037, -58.3816, "America/Argentina/Buenos_Aires"),
    ]

    public static func city(_ id: String) -> City? { cities.first { $0.id == id } }

    /// The city a Mac in this time zone most likely sits in: the first listed with the same zone, else the
    /// first with the same offset from UTC today, else London.
    public static func guessCity(timeZone: TimeZone, at date: Date = Date()) -> City {
        let aliases = ["Europe/Kiev": "Europe/Kyiv", "Asia/Tel_Aviv": "Asia/Jerusalem", "Asia/Calcutta": "Asia/Kolkata"]
        let id = aliases[timeZone.identifier] ?? timeZone.identifier
        if let same = cities.first(where: { $0.timeZone == id }) { return same }
        let offset = timeZone.secondsFromGMT(for: date)
        if let near = cities.first(where: { TimeZone(identifier: $0.timeZone)?.secondsFromGMT(for: date) == offset }) { return near }
        return city("london")!
    }

    // MARK: The sun

    /// Sunrise and sunset by the NOAA solar formula (the one in NOAA's solar calculator spreadsheet), with no
    /// network: good to about a minute away from the poles.
    public enum Sun {
        /// Sunset on this civil day (year, month, day as the place's own calendar has them) at this place, as a
        /// moment. Nil where the sun does not set or rise that day (inside the polar circles).
        public static func sunset(year: Int, month: Int, day: Int, latitude: Double, longitude: Double) -> Date? {
            event(year: year, month: month, day: day, latitude: latitude, longitude: longitude, rising: false)
        }

        public static func sunrise(year: Int, month: Int, day: Int, latitude: Double, longitude: Double) -> Date? {
            event(year: year, month: month, day: day, latitude: latitude, longitude: longitude, rising: true)
        }

        static func event(year: Int, month: Int, day: Int, latitude: Double, longitude: Double, rising: Bool) -> Date? {
            let midnight = julianDay(year: year, month: month, day: day)        // 0h UTC of that date
            // Start at the place's solar noon, then refine at the event itself twice.
            var minutes = 720 - 4 * longitude
            for _ in 0..<3 {
                let t = (midnight + minutes / 1440 - 2451545) / 36525
                let (decl, eqTime) = solar(t)
                let lat = latitude * .pi / 180
                let cosHA = cos(90.833 * .pi / 180) / (cos(lat) * cos(decl)) - tan(lat) * tan(decl)
                guard (-1...1).contains(cosHA) else { return nil }
                let ha = acos(cosHA) * 180 / .pi
                minutes = 720 - 4 * longitude - eqTime + (rising ? -4 * ha : 4 * ha)
            }
            // Julian day 2440587.5 is 1970-01-01 0h UTC.
            return Date(timeIntervalSince1970: (midnight - 2440587.5) * 86400 + minutes * 60)
        }

        /// The Julian day at 0h UTC of a Gregorian date.
        static func julianDay(year: Int, month: Int, day: Int) -> Double {
            var y = year, m = month
            if m <= 2 { y -= 1; m += 12 }
            let a = y / 100, b = 2 - a + a / 4
            return Double(Int(365.25 * Double(y + 4716))) + Double(Int(30.6001 * Double(m + 1))) + Double(day) + Double(b) - 1524.5
        }

        /// The sun's declination (radians) and the equation of time (minutes), `t` Julian centuries from J2000.
        static func solar(_ t: Double) -> (Double, Double) {
            let rad = Double.pi / 180
            let l0 = (280.46646 + t * (36000.76983 + t * 0.0003032)).truncatingRemainder(dividingBy: 360)
            let m = 357.52911 + t * (35999.05029 - 0.0001537 * t)
            let e = 0.016708634 - t * (0.000042037 + 0.0000001267 * t)
            let c = sin(m * rad) * (1.914602 - t * (0.004817 + 0.000014 * t)) + sin(2 * m * rad) * (0.019993 - 0.000101 * t)
                + sin(3 * m * rad) * 0.000289
            let omega = 125.04 - 1934.136 * t
            let lambda = l0 + c - 0.00569 - 0.00478 * sin(omega * rad)
            let eps0 = 23 + (26 + (21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) / 60) / 60
            let eps = eps0 + 0.00256 * cos(omega * rad)
            let decl = asin(sin(eps * rad) * sin(lambda * rad))
            let y = pow(tan(eps * rad / 2), 2)
            let eq = y * sin(2 * l0 * rad) - 2 * e * sin(m * rad) + 4 * e * y * sin(m * rad) * cos(2 * l0 * rad)
                - 0.5 * y * y * sin(4 * l0 * rad) - 1.25 * e * e * sin(2 * m * rad)
            return (decl, 4 * eq / rad)
        }
    }

    // MARK: Where and when

    /// Everything the timing needs to know about the owner's world: where they are, their calendar (its time
    /// zone decides what "today" is), and the candle and tree settings.
    public struct Place: Sendable {
        public var latitude: Double
        public var longitude: Double
        public var calendar: Calendar
        public init(latitude: Double, longitude: Double, timeZone: TimeZone) {
            self.latitude = latitude
            self.longitude = longitude
            var c = Calendar(identifier: .gregorian)
            c.timeZone = timeZone
            calendar = c
        }

        /// Sunset on the civil day holding `date`; where the sun never sets or rises, 17:00.
        public func sunset(on date: Date) -> Date {
            let d = calendar.dateComponents([.year, .month, .day], from: date)
            return Sun.sunset(year: d.year!, month: d.month!, day: d.day!, latitude: latitude, longitude: longitude)
                ?? calendar.date(bySettingHour: 17, minute: 0, second: 0, of: date)!
        }

        public func sunrise(on date: Date) -> Date {
            let d = calendar.dateComponents([.year, .month, .day], from: date)
            return Sun.sunrise(year: d.year!, month: d.month!, day: d.day!, latitude: latitude, longitude: longitude)
                ?? calendar.date(bySettingHour: 8, minute: 0, second: 0, of: date)!
        }

        /// The start of a civil day.
        public func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
            calendar.date(from: DateComponents(year: year, month: month, day: day))!
        }

        public func startOfDay(_ date: Date) -> Date { calendar.startOfDay(for: date) }

        /// That day at this hour; an hour past 24 is early the next morning.
        public func at(hour: Double, of date: Date) -> Date {
            startOfDay(date).addingTimeInterval(hour * 3600)
        }
    }

    // MARK: Hanukkah

    /// How long the candles burn: until an hour of the night, or for so many minutes. Either way at least half an
    /// hour, as the custom asks.
    public enum Burn: String, CaseIterable, Sendable {
        case untilHour, forMinutes
        public var title: String {
            switch self {
            case .untilHour: tr("Until an hour")
            case .forMinutes: tr("For a while")
            }
        }
    }

    public struct CandleRules: Sendable {
        public var burn: Burn
        /// Hour of the night they go out, 18...26 (26 is 2 in the morning).
        public var untilHour: Double
        public var minutes: Double
        public init(burn: Burn = .untilHour, untilHour: Double = 23, minutes: Double = 60) {
            self.burn = burn; self.untilHour = untilHour; self.minutes = minutes
        }
        public static let shortest: Double = 30 * 60
    }

    /// One night of Hanukkah: which (1...8), of which Hebrew year, when its candles are lit and when they go out.
    public struct Night: Equatable, Sendable {
        public let hebrewYear: Int
        public let number: Int
        public let lightAt: Date
        public let outAt: Date
        /// "5787-7": the night, for remembering it was lit.
        public var key: String { "\(hebrewYear)-\(number)" }
    }

    public enum Hanukkah {
        /// The Hebrew year whose Hanukkah falls at the end of this Gregorian year: Kislev is always in the autumn
        /// after Rosh Hashanah, so the year is the Gregorian one plus 3761.
        public static func hebrewYear(forGregorian year: Int) -> Int { year + 3761 }

        /// The civil day (in the place's own zone) whose evening is night 1: the day before 25 Kislev, since the
        /// Hebrew day starts at sunset and the first candle is lit as 25 Kislev begins.
        public static func firstEvening(gregorianYear year: Int, place: Place) -> Date {
            var hebrew = Calendar(identifier: .hebrew)
            hebrew.timeZone = TimeZone(identifier: "UTC")!
            var gregorian = Calendar(identifier: .gregorian)
            gregorian.timeZone = hebrew.timeZone
            // Kislev is month 3 in Foundation's Hebrew calendar in every year, leap or not.
            let kislev25 = hebrew.date(from: DateComponents(year: hebrewYear(forGregorian: year), month: 3, day: 25))!
            let d = gregorian.dateComponents([.year, .month, .day], from: kislev25)
            return place.calendar.date(byAdding: .day, value: -1, to: place.day(d.year!, d.month!, d.day!))!
        }

        /// When the candles of night `n` (1...8) are lit: at sunset; on Friday a little before it, as Shabbat is
        /// about to begin; on Saturday once Shabbat is out, after dark.
        public static func lightingTime(night n: Int, gregorianYear year: Int, place: Place) -> Date {
            let evening = place.calendar.date(byAdding: .day, value: n - 1, to: firstEvening(gregorianYear: year, place: place))!
            let sunset = place.sunset(on: evening)
            switch place.calendar.component(.weekday, from: evening) {
            case 6: return sunset.addingTimeInterval(-fridayEarly)
            case 7: return sunset.addingTimeInterval(saturdayLate)
            default: return sunset
            }
        }

        /// Friday's candles go in twenty minutes before sunset; Saturday's forty minutes after it.
        public static let fridayEarly: TimeInterval = 20 * 60
        public static let saturdayLate: TimeInterval = 40 * 60

        public static func night(_ n: Int, gregorianYear year: Int, place: Place, rules: CandleRules) -> Night {
            let light = lightingTime(night: n, gregorianYear: year, place: place)
            var out: Date
            switch rules.burn {
            case .untilHour: out = place.at(hour: rules.untilHour, of: place.startOfDay(light))
            case .forMinutes: out = light.addingTimeInterval(rules.minutes * 60)
            }
            out = max(out, light.addingTimeInterval(CandleRules.shortest))
            return Night(hebrewYear: hebrewYear(forGregorian: year), number: n, lightAt: light, outAt: out)
        }

        /// The eight nights of this Gregorian year's Hanukkah.
        public static func nights(gregorianYear year: Int, place: Place, rules: CandleRules) -> [Night] {
            (1...8).map { night($0, gregorianYear: year, place: place, rules: rules) }
        }

        /// The night whose candles are burning at `date`, if any. Hanukkah can run over New Year, so the previous
        /// year's is looked at too.
        public static func burning(at date: Date, place: Place, rules: CandleRules) -> Night? {
            let year = place.calendar.component(.year, from: date)
            for y in [year, year - 1] {
                if let n = nights(gregorianYear: y, place: place, rules: rules).first(where: { $0.lightAt <= date && date < $0.outAt }) { return n }
            }
            return nil
        }

        /// The next night to be lit after `date` (this year's or next year's).
        public static func next(after date: Date, place: Place, rules: CandleRules) -> Night {
            let year = place.calendar.component(.year, from: date)
            for y in [year - 1, year, year + 1] {
                if let n = nights(gregorianYear: y, place: place, rules: rules).first(where: { $0.lightAt > date }) { return n }
            }
            return night(1, gregorianYear: year + 1, place: place, rules: rules)
        }

        /// The days the creatures may carry the hanukkiah out: from the morning of the first evening until the
        /// day after the eighth night (2 or 3 Tevet), when Hanukkah is over.
        public static func setUpWindow(gregorianYear year: Int, place: Place) -> Range<Date> {
            let first = firstEvening(gregorianYear: year, place: place)
            let over = place.calendar.date(byAdding: .day, value: 9, to: first)!
            return first..<over
        }

        /// Which Hanukkah `date` belongs to for putting things away: the latest one whose first morning has come.
        /// The hidden state is kept per season, so next year it comes out again.
        public static func season(of date: Date, place: Place) -> Int {
            let year = place.calendar.component(.year, from: date)
            return date >= firstEvening(gregorianYear: year, place: place) ? hebrewYear(forGregorian: year) : hebrewYear(forGregorian: year - 1)
        }

        /// Whether the creatures should be carrying the hanukkiah out now: inside a set-up window.
        public static func isSetUpTime(_ date: Date, place: Place) -> Bool {
            let year = place.calendar.component(.year, from: date)
            return [year, year - 1].contains { setUpWindow(gregorianYear: $0, place: place).contains(date) }
        }

        /// Which candles are lit when `count` of them burn on night `night`: candle 0 is the rightmost, and the
        /// count grows from the right. Lighting goes newest first, so from the leftmost lit one rightwards.
        public static func lightingOrder(night: Int) -> [Int] {
            let n = max(0, min(8, night))
            return (0..<n).reversed().map { $0 }
        }
    }

    // MARK: Christmas

    /// When the tree goes up and, optionally, comes down; and the presents.
    public struct TreeRules: Sendable {
        public var upMonth: Int
        public var upDay: Int
        public var comesDown: Bool
        public var downMonth: Int
        public var downDay: Int
        public init(upMonth: Int = 12, upDay: Int = 1, comesDown: Bool = false, downMonth: Int = 1, downDay: Int = 7) {
            self.upMonth = upMonth; self.upDay = upDay; self.comesDown = comesDown; self.downMonth = downMonth; self.downDay = downDay
        }
    }

    public enum Christmas {
        /// The day the tree goes up in this year's season.
        static func upDay(_ year: Int, _ rules: TreeRules, _ place: Place) -> Date {
            place.day(year, rules.upMonth, min(rules.upDay, days(in: rules.upMonth, year, place)))
        }

        /// The day it comes down: on or after the day it went up, so in January for a December tree.
        static func downDay(season: Int, _ rules: TreeRules, _ place: Place) -> Date {
            let up = upDay(season, rules, place)
            var down = place.day(season, rules.downMonth, min(rules.downDay, days(in: rules.downMonth, season, place)))
            if down <= up { down = place.calendar.date(byAdding: .year, value: 1, to: down)! }
            return down
        }

        static func days(in month: Int, _ year: Int, _ place: Place) -> Int {
            place.calendar.range(of: .day, in: .month, for: place.day(year, month, 1))?.count ?? 28
        }

        /// The season `date` belongs to: the year of the latest going-up day that has come.
        public static func season(of date: Date, rules: TreeRules, place: Place) -> Int {
            let year = place.calendar.component(.year, from: date)
            return date >= upDay(year, rules, place) ? year : year - 1
        }

        /// Whether the creatures should put the tree up now: from the day it goes up until the day it comes down,
        /// or, with no such day, until 7 January (they don't put a tree up in February).
        public static func isSetUpTime(_ date: Date, rules: TreeRules, place: Place) -> Bool {
            let s = season(of: date, rules: rules, place: place)
            let end = rules.comesDown ? downDay(season: s, rules, place)
                : max(place.calendar.date(byAdding: .day, value: 1, to: upDay(s, rules, place))!, place.day(s + 1, 1, 7))
            return date >= upDay(s, rules, place) && date < end
        }

        /// Whether the tree has come down for this season by its own end date.
        public static func isTakenDown(_ date: Date, rules: TreeRules, place: Place) -> Bool {
            guard rules.comesDown else { return false }
            return date >= downDay(season: season(of: date, rules: rules, place: place), rules, place)
        }

        /// 24 and 25 December: presents under the tree.
        public static func isPresentsDay(_ date: Date, place: Place) -> Bool {
            let d = place.calendar.dateComponents([.month, .day], from: date)
            return d.month == 12 && (d.day == 24 || d.day == 25)
        }

        /// The tree's lights are on from sunset until `untilHour` (past 24 is after midnight).
        public static func lightsOn(_ date: Date, untilHour: Double, place: Place) -> Bool {
            let today = place.startOfDay(date)
            if date >= place.sunset(on: date) && date < place.at(hour: untilHour, of: today) { return true }
            // After midnight, still last evening's lights.
            if untilHour > 24 { return date < place.at(hour: untilHour - 24, of: today) }
            return false
        }
    }

    // MARK: What is kept

    /// Where each prop stands and whether it is out, kept on disk (`holidays.json`). `outSeason` is the season
    /// the creatures set it up in (or the owner brought it out); `hiddenSeason` the one the owner put it away
    /// in. It shows while the two differ, so a hanukkiah left out after Hanukkah stays until the owner hides
    /// it, and next season it comes out again.
    public struct Kept: Codable, Equatable, Sendable {
        public var outSeason: Int?
        public var hiddenSeason: Int?
        /// Its foot, in global screen points: the middle of its base on the bottom edge.
        public var x: Double?
        public var y: Double?
        public init() {}

        public func isOut(season: Int) -> Bool { outSeason == season && hiddenSeason != season }
        /// Shown at all, whatever season: set up once and not put away since.
        public var isShown: Bool { outSeason != nil && outSeason != hiddenSeason }
    }

    public struct Book: Codable, Equatable, Sendable {
        public var hanukkiah = Kept()
        public var tree = Kept()
        /// The last night whose candles were lit ("5787-7"), so a night is lit once.
        public var litNight: String?
        public init() {}

        public subscript(prop: Prop) -> Kept {
            get { prop == .hanukkiah ? hanukkiah : tree }
            set { if prop == .hanukkiah { hanukkiah = newValue } else { tree = newValue } }
        }
    }
}

extension Holidays {
    /// A line for this situation (`hanukkiah`, `light`, `gather`, `tree`, `presents`) in `name`'s own voice; a
    /// character the owner made takes one of the lines anyone may say.
    public static func line(by name: String, _ kind: String, using rng: inout some RandomNumberGenerator) -> String {
        let pool = lineSets()[name]?[kind] ?? anyoneSets()[kind] ?? []
        return CursorMood.current.adjust(pool.randomElement(using: &rng) ?? "")
    }

    public static let lineSets = Translated(english: englishLines, [.russian: russianLines])
    public static let anyoneSets = Translated(english: englishAnyone, [.russian: russianAnyone])
}

extension Holidays {
    /// `holidays.json` beside the chats.
    public struct Store: Sendable {
        public let directory: URL
        public init(directory: URL) { self.directory = directory }
        public var file: URL { directory.appendingPathComponent("holidays.json") }

        public func load() -> Book {
            guard let data = try? Data(contentsOf: file) else { return Book() }
            return (try? JSONDecoder().decode(Book.self, from: data)) ?? Book()
        }

        public func save(_ book: Book) throws {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(book).write(to: file, options: .atomic)
        }
    }
}
