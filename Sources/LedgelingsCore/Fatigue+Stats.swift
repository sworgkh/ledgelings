import Foundation

extension Fatigue {
    // MARK: The week

    /// The last seven days in a few words: best day, worst day, which way it goes.
    public struct Week: Equatable, Sendable {
        public let sessions: Int
        public let best: (day: Date, medianRT: Double)?
        public let worst: (day: Date, medianRT: Double)?
        /// Median reaction time this week against the week before, relative: negative is faster.
        public let change: Double?

        public static func == (a: Week, b: Week) -> Bool {
            a.sessions == b.sessions && a.best?.day == b.best?.day && a.worst?.day == b.worst?.day && a.change == b.change
        }

        /// "Faster", "slower" or "steady": a change under 5 % either way is steady.
        public var direction: String {
            guard let change else { return tr("not enough days to tell yet") }
            return change <= -0.05 ? tr("faster than the week before") : change >= 0.05 ? tr("slower than the week before") : tr("steady against the week before")
        }
    }

    public static func week(_ sessions: [Session], now: Date, lapseMs: Double, calendar: Calendar = .current) -> Week {
        let today = day(now, calendar)
        let from = calendar.date(byAdding: .day, value: -6, to: today)!
        let before = calendar.date(byAdding: .day, value: -13, to: today)!
        let valid = sessions.filter(\.isValid)
        func rts(_ range: Range<Date>) -> [(Date, Double)] {
            valid.filter { range.contains(day($0.started, calendar)) }.compactMap { s in s.metrics(lapseMs: lapseMs).medianRT.map { (day(s.started, calendar), $0) } }
        }
        let end = calendar.date(byAdding: .day, value: 1, to: today)!
        let this = rts(from..<end), last = rts(before..<from)
        let best = this.min { $0.1 < $1.1 }, worst = this.max { $0.1 < $1.1 }
        var change: Double?
        if let a = median(this.map(\.1)), let b = median(last.map(\.1)), b > 0, this.count >= 2, last.count >= 2 { change = a / b - 1 }
        return Week(sessions: this.count, best: best.map { ($0.0, $0.1) }, worst: worst.map { ($0.0, $0.1) }, change: change)
    }

    // MARK: Links

    /// One plain-language link between the context and the results, with its sample sizes.
    public struct Link: Equatable, Sendable {
        public let text: String
        public let n: Int
    }

    /// With `linksAfter` valid sessions or more: sleep against lapses, caffeine
    /// against reaction time, each tag against lapses. Only groups of 3 or more
    /// are compared; every line says how many sessions it rests on and that it
    /// shows things going together, not one causing the other.
    public static func links(_ sessions: [Session], lapseMs: Double, tags: [String]) -> [Link] {
        let valid = sessions.filter(\.isValid)
        guard valid.count >= linksAfter else { return [] }
        let numbers = valid.map { ($0, $0.metrics(lapseMs: lapseMs)) }
        func mean(_ xs: [Double]) -> Double { xs.reduce(0, +) / Double(max(xs.count, 1)) }
        func one(_ v: Double) -> String { String(format: "%.1f", v) }
        var out: [Link] = []

        let short = numbers.filter { ($0.0.context.hoursSlept ?? 99) < 7 }, long = numbers.filter { ($0.0.context.hoursSlept ?? -1) >= 7 }
        if short.count >= 3, long.count >= 3 {
            out.append(Link(text: tr("After under 7 hours of sleep: %@ lapses on average (%d checks). After 7 hours or more: %@ (%d checks).",
                                     one(mean(short.map { Double($0.1.lapses) })), short.count, one(mean(long.map { Double($0.1.lapses) })), long.count),
                            n: short.count + long.count))
        }
        let coffee = numbers.filter { $0.0.context.caffeine == true }, none = numbers.filter { $0.0.context.caffeine == false }
        let coffeeRT = median(coffee.compactMap(\.1.medianRT)), noneRT = median(none.compactMap(\.1.medianRT))
        if coffee.count >= 3, none.count >= 3, let a = coffeeRT, let b = noneRT {
            out.append(Link(text: tr("With caffeine in the last 4 hours: a median reaction of %d ms (%d checks). Without: %d ms (%d checks).",
                                     Int(a.rounded()), coffee.count, Int(b.rounded()), none.count),
                            n: coffee.count + none.count))
        }
        for tag in tags {
            let with = numbers.filter { $0.0.context.tags.contains(tag) }, without = numbers.filter { !$0.0.context.tags.contains(tag) }
            guard with.count >= 3, without.count >= 3 else { continue }
            out.append(Link(text: tr("Tagged \"%@\": %@ lapses on average (%d checks). Not tagged: %@ (%d checks).",
                                     tr(tag), one(mean(with.map { Double($0.1.lapses) })), with.count, one(mean(without.map { Double($0.1.lapses) })), without.count),
                            n: with.count + without.count))
        }
        return out
    }

    /// Under the links, always.
    public static var linksCaveat: String { tr("These show what tends to go together in your own checks. They do not show that one causes the other: a busy week can bring both short nights and slow reactions.") }

    // MARK: The distribution

    /// A session's reaction times in bins of `width` ms from 100 up to the lapse
    /// threshold and a little past it; the last bin holds everything slower.
    public static func histogram(_ trials: [Trial], width: Double = 25, upTo top: Double = 600) -> [(from: Double, count: Int)] {
        let rts = trials.filter { !$0.isFalseStart }.compactMap(\.rt)
        let bins = Int(((top - falseStartBelow) / width).rounded(.up))
        var counts = Array(repeating: 0, count: bins + 1)
        for rt in rts { counts[min(bins, max(0, Int((rt - falseStartBelow) / width)))] += 1 }
        return counts.enumerated().map { (falseStartBelow + Double($0.offset) * width, $0.element) }
    }
}

// MARK: - Keeping, exporting, importing

extension Fatigue {
    /// Every session, oldest first.
    public struct Book: Codable, Equatable, Sendable {
        public var sessions: [Session]
        public init(sessions: [Session] = []) { self.sessions = sessions.sorted { $0.started < $1.started } }

        public mutating func add(_ session: Session) {
            sessions.removeAll { $0.id == session.id }
            sessions.append(session)
            sessions.sort { $0.started < $1.started }
        }

        public mutating func remove(_ id: UUID) { sessions.removeAll { $0.id == id } }

        /// Sessions from elsewhere, added where their id is new; the number added.
        @discardableResult
        public mutating func merge(_ other: [Session]) -> Int {
            let known = Set(sessions.map(\.id))
            let new = other.filter { !known.contains($0.id) }
            sessions += new
            sessions.sort { $0.started < $1.started }
            return new.count
        }

        public var valid: [Session] { sessions.filter(\.isValid) }
    }

    /// `fatigue.json` beside the chat log, saved on every change. Nothing leaves the Mac.
    public struct Store: Sendable {
        public let directory: URL
        public init(directory: URL) { self.directory = directory }
        public var file: URL { directory.appendingPathComponent("fatigue.json") }

        public func load() -> Book {
            guard let data = try? Data(contentsOf: file) else { return Book() }
            return (try? Fatigue.decode(data)) ?? Book()
        }

        public func save(_ book: Book) throws {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try Fatigue.encode(book).write(to: file, options: .atomic)
        }
    }

    public static func encode(_ book: Book) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(book)
    }

    public static func decode(_ data: Data) throws -> Book {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(Book.self, from: data)
    }

    // MARK: CSV

    /// The CSV's columns: one row per reaction, the session's fields repeated on each.
    public static let csvColumns = ["session", "started", "seconds", "valid", "invalid", "kss", "hours_slept", "sleep_quality",
                                    "caffeine", "tags", "monitor", "refresh_hz", "input", "trial", "at_s", "rt_ms", "press_input", "timed_out"]

    /// Every session as CSV, readable by a spreadsheet and by `fromCSV`. A session
    /// with no reactions still has one row, its trial columns empty.
    public static func csv(_ sessions: [Session]) -> String {
        let iso = ISO8601DateFormatter()
        func field(_ s: String) -> String {
            s.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" }) ? "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\"" : s
        }
        func num(_ v: Double?) -> String { v.map { $0 == $0.rounded() ? String(Int($0)) : String(format: "%.3f", $0) } ?? "" }
        var lines = [csvColumns.joined(separator: ",")]
        for s in sessions {
            let head = [s.id.uuidString, iso.string(from: s.started), num(s.seconds), s.isValid ? "1" : "0", s.invalid?.rawValue ?? "",
                        s.kss.map(String.init) ?? "", num(s.context.hoursSlept), s.context.sleepQuality.map(String.init) ?? "",
                        s.context.caffeine.map { $0 ? "1" : "0" } ?? "", s.context.tags.joined(separator: ";"),
                        s.device.monitor, String(s.device.refreshHz), s.device.input?.rawValue ?? ""]
            let trials = s.trials.isEmpty ? [nil] : s.trials.map(Optional.some)
            for (i, t) in trials.enumerated() {
                let tail = t.map { [String(i + 1), num($0.at), num($0.rt), $0.input?.rawValue ?? "", $0.timedOut ? "1" : "0"] } ?? ["", "", "", "", ""]
                lines.append((head + tail).map(field).joined(separator: ","))
            }
        }
        return lines.joined(separator: "\n") + "\n"
    }

    public enum ImportError: Error, Equatable { case notFatigueCSV, unreadable }

    /// Sessions read back from `csv`'s output.
    public static func fromCSV(_ text: String) throws -> [Session] {
        let rows = parseCSV(text)
        guard let header = rows.first, header == csvColumns else { throw ImportError.notFatigueCSV }
        let iso = ISO8601DateFormatter()
        var order: [UUID] = [], found: [UUID: Session] = [:]
        for row in rows.dropFirst() where row.count == csvColumns.count {
            func col(_ name: String) -> String { row[csvColumns.firstIndex(of: name)!] }
            guard let id = UUID(uuidString: col("session")), let started = iso.date(from: col("started")) else { throw ImportError.unreadable }
            if found[id] == nil {
                order.append(id)
                let context = Context(hoursSlept: Double(col("hours_slept")), sleepQuality: Int(col("sleep_quality")),
                                      caffeine: col("caffeine").isEmpty ? nil : col("caffeine") == "1",
                                      tags: col("tags").split(separator: ";").map(String.init))
                found[id] = Session(id: id, started: started, seconds: Double(col("seconds")) ?? 0, context: context, kss: Int(col("kss")),
                                    device: Device(monitor: col("monitor"), refreshHz: Int(col("refresh_hz")) ?? 0, input: Input(rawValue: col("input"))),
                                    invalid: col("valid") == "1" ? nil : Invalid(rawValue: col("invalid")) ?? .stoppedEarly)
            }
            if let at = Double(col("at_s")) {
                found[id]!.trials.append(Trial(at: at, rt: Double(col("rt_ms")), input: Input(rawValue: col("press_input")), timedOut: col("timed_out") == "1"))
            }
        }
        return order.compactMap { found[$0] }
    }

    /// RFC 4180 rows: quoted fields may hold commas, quotes (doubled) and new lines.
    static func parseCSV(_ text: String) -> [[String]] {
        var rows: [[String]] = [], row: [String] = [], field = "", quoted = false
        var chars = Array(text).makeIterator()
        var pending: Swift.Character?
        while let c = pending ?? chars.next() {
            pending = nil
            if quoted {
                if c == "\"" {
                    if let n = chars.next() {
                        if n == "\"" { field.append("\"") } else { quoted = false; pending = n }
                    } else { quoted = false }
                } else { field.append(c) }
            } else {
                switch c {
                case "\"": quoted = true
                case ",": row.append(field); field = ""
                case "\n", "\r\n": row.append(field); field = ""; rows.append(row); row = []
                case "\r": break
                default: field.append(c)
                }
            }
        }
        if !field.isEmpty || !row.isEmpty { row.append(field); rows.append(row) }
        return rows
    }
}
