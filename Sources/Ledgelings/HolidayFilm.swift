import AppKit
import QuartzCore
import LedgelingsCore

/// Hanukkah and Christmas filmed offscreen (SPEC §7.22), on a pretend clock in Tel Aviv: the hanukkiah carried out
/// on 4 December 2026, night 1 lit at its sunset, the candles burning out, night 7 lit on 10 December, the tree
/// carried out and dressed, its lights twinkling, presents on 24 December, the tree dragged along the floor, and
/// both put away. Every step is printed with its time (`holiday 12.40  candle 6 lit (1 of 7)`), and stills are
/// written beside the film (`…-setup.png`, `…-night1.png`, `…-burnout.png`, `…-night7.png`, `…-tree.png`,
/// `…-twinkle.png`, `…-presents.png`, `…-moved.png`, `…-hidden.png`). Exit 1 if a step never happened.
///
///     Ledgelings --holiday-film build/holidays.mp4
@MainActor
enum HolidayFilm {
    static func run(output: URL) async throws {
        let scratch = FileManager.default.temporaryDirectory.appendingPathComponent("ledgelings-holiday-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: scratch) }
        let name = "ledgelings-holiday-film"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = AppSettings(defaults: defaults, keychain: Keychain(service: name))
        settings.species = ["blocky", "ghost", "robot", "sprout"]
        settings.creatureCount = 4
        settings.minSize = 1.5; settings.maxSize = 2
        settings.brain = .script
        settings.talkEnabled = true
        settings.planesEnabled = false
        settings.teaPartiesEnabled = false
        settings.playEnabled = false
        settings.deedsEnabled = false
        settings.weatherEnabled = false
        settings.skyWinterSnow = false
        settings.dayMinutes = 600; settings.nightMinutes = 0
        settings.bubbleSeconds = 3
        settings.holidayCity = "tel-aviv"
        settings.hanukkahEnabled = true
        settings.christmasEnabled = false
        let colony = try Colony(settings: settings, history: ChatHistory(directory: scratch.appendingPathComponent("chats")),
                                library: SpriteLibrary(directory: scratch.appendingPathComponent("sprites")),
                                spend: SpendLedger(directory: scratch), bonds: BondBook(directory: scratch),
                                holidays: HolidayBook(directory: scratch),
                                stage: Display(frame: CGRect(origin: .zero, size: Promo.size), scale: Promo.scale))
        colony.meetings = Meetings(gap: -1e6)
        colony.nextPlayAt = .infinity
        colony.elapsed = 1e4
        let zone = TimeZone(identifier: "Asia/Jerusalem")!
        colony.holiday.timeZone = zone
        let place = colony.holidayPlace
        // The pretend wall clock: set by the film, then running at the film's pace.
        var clockBase = place.at(hour: 14, of: place.day(2026, 12, 4)), clockFrom = 0.0
        var t = 0.0
        colony.now = { clockBase.addingTimeInterval(t - clockFrom) }
        func setClock(_ date: Date) { clockBase = date; clockFrom = t; colony.holiday.nextLook = 0 }
        func log(_ line: String) { FileHandle.standardError.write(Data(String(format: "holiday %6.2f  %@\n", t, line).utf8)) }
        var seen: [String] = []
        colony.holiday.trace = { line in seen.append(line); log(line) }
        for i in colony.creatures.indices { colony.fx.metAt[i] = colony.elapsed + 1e5 }
        colony.fx.trace = { _ in }

        let stage = Promo.Stage()
        stage.root.addSublayer(colony.overlays[0].root)
        let recorder = try Promo.Recorder(url: output, layer: stage.canvas,
                                          size: CGSize(width: Promo.size.width * Promo.scale, height: Promo.size.height * Promo.scale), fps: Promo.fps)
        let dt = 1 / Double(Promo.fps), away = CGPoint(x: -500, y: -500)
        var failures: [String] = []
        var stills: [(name: String, at: Double)] = []
        var frame = 0
        let shot = CGRect(x: 0, y: 0, width: Promo.size.width, height: 260)
        func film(_ seconds: Double) async throws {
            let end = t + seconds
            while t < end {
                CATransaction.begin(); CATransaction.setDisableActions(true)
                colony.advance(dt: dt, cursor: away, shift: false)
                CATransaction.commit()
                try await recorder.append(frame: frame, at: t)
                if let k = stills.firstIndex(where: { $0.at <= t }), let whole = recorder.lastFrame() {
                    let s = stills.remove(at: k)
                    if let image = EffectsFilm.crop(whole, shot), let png = ShotRenderer.png(image) {
                        let url = output.deletingLastPathComponent().appendingPathComponent(output.deletingPathExtension().lastPathComponent + "-\(s.name).png")
                        try png.write(to: url)
                        log("still \(s.name) → \(url.lastPathComponent)")
                    }
                }
                frame += 1
                t = Double(frame) * dt
            }
        }
        func act(_ what: () -> Void) {
            CATransaction.begin(); CATransaction.setDisableActions(true)
            what()
            CATransaction.commit()
        }
        func expect(_ words: String) { if !seen.contains(where: { $0.contains(words) }) { failures.append("never: \(words)") } }
        func still(_ name: String, in seconds: Double = 0) { stills.append((name, t + seconds)) }
        func waitFor(_ words: String, upTo seconds: Double) async throws {
            let end = t + seconds
            while t < end, !seen.contains(where: { $0.contains(words) }) { try await film(0.5) }
        }
        let rules = settings.candleRules

        // 1. The first day: carried out and set down.
        log("clock: \(colony.clock(colony.now())) on 4 December 2026, Tel Aviv")
        try await waitFor("hanukkiah set down", upTo: 45)
        try await film(1.5)
        still("setup")
        try await film(1)
        expect("hanukkiah carried out by")
        expect("hanukkiah set down")

        // 2. Night 1: sunset (Friday, so a little before it), the walk up, the shamash and one candle.
        let one = Holidays.Hanukkah.night(1, gregorianYear: 2026, place: place, rules: rules)
        log("night 1 lights at \(colony.clock(one.lightAt)) (sunset \(colony.clock(place.sunset(on: one.lightAt))))")
        act { setClock(one.lightAt.addingTimeInterval(-3)) }
        try await waitFor("night 1 burning:", upTo: 45)
        try await film(1)
        still("night1")
        try await film(2)
        expect("lighting night 1")
        expect("lights the shamash")

        // 3. The burn-out: they go dark, the hanukkiah stays.
        act { setClock(one.outAt.addingTimeInterval(-2)) }
        try await waitFor("the candles go out", upTo: 6)
        try await film(1)
        still("burnout")
        try await film(1)
        expect("the candles go out")

        // 4. Night 7, on the owner's 10 December.
        let seven = Holidays.Hanukkah.night(7, gregorianYear: 2026, place: place, rules: rules)
        log("night 7 lights at \(colony.clock(seven.lightAt)) (sunset \(colony.clock(place.sunset(on: seven.lightAt))))")
        act { setClock(seven.lightAt.addingTimeInterval(-3)) }
        try await waitFor("night 7 burning:", upTo: 50)
        try await film(1.5)
        still("night7")
        try await film(4)
        expect("lighting night 7")
        expect("(7 of 7)")

        // 5. The tree: carried out, dressed, and the lights twinkling (it is after sunset).
        act { settings.christmasEnabled = true; colony.holiday.nextLook = 0 }
        try await waitFor("tree set down", upTo: 45)
        try await film(3)
        still("tree")
        try await film(1.2)
        still("twinkle", in: 0.6)
        try await film(1.5)
        expect("tree carried out by")
        expect("tree lights on")

        // 6. Presents on 24 December.
        act { setClock(place.at(hour: 18, of: place.day(2026, 12, 24))) }
        try await waitFor("presents under the tree", upTo: 5)
        try await film(2)
        still("presents")
        try await film(1)
        expect("presents under the tree")

        // 7. The owner drags the tree along the floor.
        let foot = colony.propFoot(.tree)
        let grab = CGPoint(x: foot.x, y: foot.y + 20)
        act { colony.hand(.down(grab, shift: false)) }
        for k in 1...30 {
            act { colony.hand(.dragged(CGPoint(x: grab.x - CGFloat(k) * 8, y: grab.y + CGFloat(k) * 3))) }
            try await film(dt)
        }
        act { colony.hand(.up(CGPoint(x: grab.x - 240, y: grab.y + 90))) }
        try await film(1.5)
        still("moved")
        try await film(1)
        expect("tree lifted")
        expect("tree moved to")

        // 8. Both put away; the hidden state is kept.
        act { colony.putAway(.hanukkiah); colony.putAway(.tree) }
        try await film(1.5)
        still("hidden")
        try await film(1)
        let reread = HolidayBook(directory: scratch)
        if reread.book.hanukkiah.isShown || reread.book.tree.isShown { failures.append("put away but still shown after a reread") }
        else { log("put away and kept: hanukkiah hidden \(reread.book.hanukkiah.hiddenSeason ?? 0), tree hidden \(reread.book.tree.hiddenSeason ?? 0)") }
        expect("hanukkiah put away")
        expect("tree put away")

        try await recorder.finish()
        if !failures.isEmpty { failures.forEach { log("FAILED: " + $0) }; exit(1) }
        print("holiday film → \(output.path)")
    }
}
