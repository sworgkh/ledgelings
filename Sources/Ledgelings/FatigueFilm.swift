import AppKit
import LedgelingsCore
import QuartzCore
import SwiftUI

/// The fatigue check, filmed offscreen with scripted presses on a pretend clock:
/// the one-time note, the questions (hours stepped down, a quality, caffeine, a
/// tag), the sleepiness scale, the instructions, a short reaction test at 120 Hz
/// with a false start and a lapse among the presses, and the result against 24
/// days of made-up past checks; then the stats window's four pages. Each step is
/// printed with its time, and a still of each written beside the film
/// (`-note.png`, `-context.png`, `-kss.png`, `-ready.png`, `-counter.png`,
/// `-too-early.png`, `-result.png`, `-stopped.png`, `-stats-trend.png`,
/// `-stats-sessions.png`, `-stats-week.png`, `-stats-how.png`). Exit 1 if a step
/// never happened. Nothing touches the owner's checks or settings.
///
///     Ledgelings --fatigue-film build/fatigue.mp4
@MainActor
enum FatigueFilm {
    static let screen = CGSize(width: 1440, height: 900)
    static let fps = 30
    /// The film's test is short: the same rules, fewer stimuli.
    static let testSeconds = 24.0
    /// The scripted reaction times, in order; nil is a false start pressed while waiting.
    static let reactions: [Double?] = [262, 241, nil, 298, 233, 391, 255, 247, 63, 270, 252, 281, 239]

    struct Trouble: Error, CustomStringConvertible { let description: String }

    static func run(output: URL) async throws {
        let scratch = FileManager.default.temporaryDirectory.appendingPathComponent("ledgelings-fatigue-film-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: scratch) }
        let name = "ledgelings-fatigue-film"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = AppSettings(defaults: defaults, keychain: Keychain(service: name))
        let book = FatigueBook(directory: scratch)
        let device = Fatigue.Device(monitor: tr("Film screen"), refreshHz: 120, input: .keyboard)
        var rng = FatigueTestsRNG(seed: 42)
        let today = Date()
        for s in pastChecks(before: today, device: device, rng: &rng) { book.add(s) }
        var t = 0.0
        func log(_ line: String) { print(String(format: "film %6.2f  %@", t, line)) }
        log("seeded \(book.sessions.count) past checks over 24 days")

        // One hosting view, drawn again whenever what it shows changes.
        let model = FatigueCheckModel()
        model.drawsCounter = true
        model.paper = CGRect(x: (screen.width - FatigueController.paperSize.width) / 2, y: (screen.height - FatigueController.paperSize.height) / 2,
                             width: FatigueController.paperSize.width, height: FatigueController.paperSize.height)
        model.tags = settings.fatigueTags
        model.minutes = testSeconds / 60
        model.lapseMs = settings.fatigueLapseMs
        model.device = device
        model.context = Fatigue.Context(hoursSlept: 7.5, sleepQuality: 3, caffeine: false)
        model.step = .note
        let check = Renderer(FatigueCheckView(model: model), size: screen)

        let root = CALayer()
        root.bounds = CGRect(origin: .zero, size: screen)
        root.anchorPoint = .zero
        root.contentsGravity = .resize
        let recorder = try Promo.Recorder(url: output, layer: root, size: screen, fps: fps)
        var frame = 0
        var seen = Set<String>()
        func hold(_ seconds: Double, _ image: CGImage) async throws {
            let until = t + seconds
            while t < until {
                CATransaction.begin(); CATransaction.setDisableActions(true)
                root.contents = image
                CATransaction.commit()
                try await recorder.append(frame: frame, at: t)
                frame += 1
                t = Double(frame) / Double(fps)
            }
        }
        func step(_ still: String, _ line: String, seconds: Double) async throws {
            log(line)
            let image = try await check.draw()
            try write(image, to: output, still)
            seen.insert(still)
            try await hold(seconds, image)
        }

        // The questions.
        try await step("note", "the note, once: not a medical device", seconds: 2.5)
        model.step = .context
        try await step("context", "1 of 3: last night and today", seconds: 1)
        for _ in 0..<2 { model.stepHours(-Fatigue.Context.hoursStep); log("← hours slept \(model.context.hoursSlept ?? 0)"); try await hold(0.4, try await check.draw()) }
        model.context.sleepQuality = 4; log("4: sleep good")
        model.context.caffeine = true; log("caffeine: yes")
        model.toggle("stressed"); log("tag: stressed")
        try await step("context", "context done: \(model.context.hoursSlept ?? 0) h, quality 4, caffeine, stressed", seconds: 1.5)
        model.step = .kss
        try await step("kss", "2 of 3: how sleepy (KSS)", seconds: 1.2)
        model.kss = 6
        log("6: some signs of sleepiness")
        try await hold(0.6, try await check.draw())
        model.step = .ready
        try await step("ready", "3 of 3: the instructions, then Space", seconds: 2.5)

        // The test: frames at 120 Hz on a pretend clock, one in four filmed.
        model.step = .test
        let start = 1000.0
        var run = Fatigue.Run(seconds: testSeconds, start: start, rng: FatigueTestsRNG(seed: 7))
        var clock = start, next = 0, pressAt: Double?, earlyDone = Set<Int>()
        let filmStart = t
        log("test starts: \(Int(testSeconds)) s")
        while !run.isDone && clock < start + testSeconds + 40 {
            for _ in 0..<4 {
                clock += 1.0 / 120
                let was = run.phase
                run.frame(at: clock)
                if case .stimulus(_, let onset?) = run.phase, !(was.isStimulus) {
                    log(String(format: "stimulus at %.2f s", onset - start))
                    pressAt = onset + ((next < reactions.count ? reactions[next] : nil) ?? 260) / 1000
                    next += 1
                }
                if case .waiting(let due) = run.phase, next < reactions.count, reactions[next] == nil, !earlyDone.contains(next), due - clock > 0.6 {
                    earlyDone.insert(next)
                    run.press(at: clock, input: .keyboard)
                    log("press with nothing on screen: too early (false start)")
                    next += 1
                }
                if let p = pressAt, p <= clock {
                    if let trial = run.press(at: p, input: .keyboard), let rt = trial.rt {
                        log(String(format: "press %.0f ms%@", rt, trial.isFalseStart ? ": under 100 ms, a false start" : rt >= Double(settings.fatigueLapseMs) ? ": a lapse" : ""))
                    }
                    pressAt = nil
                }
            }
            model.shown = run.shown(at: clock)
            let image = try await check.draw()
            if case .counter(let ms) = model.shown, ms > 150, !seen.contains("counter") { try write(image, to: output, "counter"); seen.insert("counter") }
            if model.shown == .tooEarly, !seen.contains("too-early") { try write(image, to: output, "too-early"); seen.insert("too-early") }
            CATransaction.begin(); CATransaction.setDisableActions(true)
            root.contents = image
            CATransaction.commit()
            try await recorder.append(frame: frame, at: t)
            frame += 1
            t = filmStart + (clock - start)
        }
        let session = Fatigue.Session(started: today, seconds: testSeconds, context: model.context, kss: model.kss, trials: run.trials,
                                      device: Fatigue.Device(monitor: device.monitor, refreshHz: run.refreshHz ?? 0, input: run.input))
        book.add(session)
        let m = session.metrics(lapseMs: Double(settings.fatigueLapseMs))
        log("test over: \(m.responses) reactions, median \(Int(m.medianRT ?? 0)) ms, \(m.lapses) lapses, \(m.falseStarts) false starts, measured at \(run.refreshHz ?? 0) Hz")
        model.outcome = FatigueOutcome(session, book: book.sessions, settings: settings, now: today)
        model.step = .result
        try await step("result", "result: \(model.outcome?.headline ?? "?") · \(model.outcome?.lines.joined(separator: " / ") ?? "")", seconds: 4)

        // A check stopped by switching away: kept, marked, never counted.
        var stoppedRun = Fatigue.Run(seconds: testSeconds, start: 0, rng: FatigueTestsRNG(seed: 9))
        stoppedRun.frame(at: 3); stoppedRun.press(at: 3.3, input: .keyboard)
        book.add(Fatigue.Session(started: today.addingTimeInterval(600), seconds: testSeconds, kss: 6, trials: stoppedRun.trials, device: device, invalid: .otherApp))
        model.stopped = .otherApp
        model.step = .stopped
        try await step("stopped", "another app came to the front: stopped, kept as not counted", seconds: 2)

        // The stats window, page by page.
        let stats = FatigueStatsModel()
        stats.paper = CGRect(origin: .zero, size: FatigueStatsController.size)
        stats.load(book.sessions, settings: settings, now: today.addingTimeInterval(700))
        let statsView = Renderer(FatigueStatsView(model: stats), size: FatigueStatsController.size)
        for page in FatigueStatsModel.Page.allCases {
            stats.page = page
            let image = try await statsView.draw()
            try write(image, to: output, "stats-\(page.rawValue)")
            seen.insert("stats-\(page.rawValue)")
            log("stats: \(FatigueStatsView.title(page).lowercased())" + (page == .week ? ", \(stats.links.count) links" : page == .trend ? ", \(stats.valid.count) valid of \(stats.rows.count)" : ""))
            try await hold(2.5, try onScreen(image))
        }
        try await recorder.finish()
        print("fatigue film: \(frame) frames → \(output.path)")
        let wanted = ["note", "context", "kss", "ready", "counter", "too-early", "result", "stopped"] + FatigueStatsModel.Page.allCases.map { "stats-\($0.rawValue)" }
        let missing = wanted.filter { !seen.contains($0) }
        guard missing.isEmpty, case .scored = model.outcome?.standing else {
            throw Trouble(description: "steps that never happened: \(missing), result \(String(describing: model.outcome?.standing))")
        }
    }

    /// The stats paper in the middle of the dark screen, for the film.
    static func onScreen(_ paper: CGImage) throws -> CGImage {
        let w = Int(screen.width), h = Int(screen.height)
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { throw Trouble(description: "no context") }
        ctx.setFillColor(FatigueController.dark.cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        let pw = FatigueStatsController.size.width, ph = FatigueStatsController.size.height
        ctx.interpolationQuality = .none
        ctx.draw(paper, in: CGRect(x: (screen.width - pw) / 2, y: (screen.height - ph) / 2, width: pw, height: ph))
        guard let image = ctx.makeImage() else { throw Trouble(description: "no image") }
        return image
    }

    /// 24 days of made-up checks before `date`: faster over the first days (practice), a few short
    /// nights with more lapses, caffeine on some days, a tag now and then.
    static func pastChecks(before date: Date, device: Fatigue.Device, rng: inout FatigueTestsRNG) -> [Fatigue.Session] {
        (1...24).reversed().map { daysAgo in
            let short = daysAgo % 5 == 2
            let practice = Double(max(0, daysAgo - 19)) * 9
            let base = 252 + practice + (short ? 28 : 0) + Double.random(in: -8...8, using: &rng)
            var trials: [Fatigue.Trial] = []
            var at = 2.0
            while at < testSeconds - 1 {
                let tail = Double.random(in: 0...1, using: &rng)
                let rt = base + Double.random(in: -35...35, using: &rng) + (tail > (short ? 0.7 : 0.93) ? Double.random(in: 120...400, using: &rng) : 0)
                trials.append(Fatigue.Trial(at: at, rt: rt, input: .keyboard))
                at += rt / 1000 + Double.random(in: 1...4, using: &rng)
            }
            if daysAgo % 4 == 0 { trials.append(Fatigue.Trial(at: 10, rt: nil, input: .keyboard)) }
            let started = Calendar.current.date(byAdding: .day, value: -daysAgo, to: date)!.addingTimeInterval(Double.random(in: -1800...1800, using: &rng))
            let context = Fatigue.Context(hoursSlept: short ? 5.5 : [7, 7.5, 8][daysAgo % 3], sleepQuality: short ? 2 : 4,
                                          caffeine: daysAgo % 3 == 0, tags: short ? ["stressed"] : daysAgo % 6 == 1 ? ["hard workout"] : [])
            return Fatigue.Session(started: started, seconds: testSeconds, context: context, kss: short ? 7 : [3, 4, 4, 5][daysAgo % 4], trials: trials.sorted { $0.at < $1.at }, device: device)
        }
    }

    /// `out.mp4` → `out-<step>.png`.
    static func write(_ image: CGImage, to film: URL, _ step: String) throws {
        let base = film.deletingPathExtension().lastPathComponent
        let png = film.deletingLastPathComponent().appendingPathComponent("\(base)-\(step).png")
        try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?.write(to: png)
    }

    /// A SwiftUI view in a window that is never shown, drawn to a picture on demand.
    @MainActor final class Renderer {
        let window: NSWindow
        let hosting: NSView

        init(_ view: some View, size: CGSize) {
            window = NSWindow(contentRect: CGRect(origin: CGPoint(x: -20_000, y: -20_000), size: size), styleMask: [.borderless], backing: .buffered, defer: false)
            let hosting = NSHostingView(rootView: view)
            hosting.frame = CGRect(origin: .zero, size: size)
            window.contentView = hosting
            self.hosting = hosting
        }

        func draw() async throws -> CGImage {
            try? await Task.sleep(for: .milliseconds(4))
            hosting.layoutSubtreeIfNeeded()
            hosting.needsDisplay = true
            guard let rep = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) else { throw Trouble(description: "nothing drawn") }
            hosting.cacheDisplay(in: hosting.bounds, to: rep)
            guard let image = rep.cgImage else { throw Trouble(description: "nothing drawn") }
            return image
        }
    }
}

extension Fatigue.Run.Phase {
    var isStimulus: Bool { if case .stimulus = self { true } else { false } }
}

/// A seeded generator, so the film's made-up past and its stimuli come out the same each time.
struct FatigueTestsRNG: RandomNumberGenerator, Sendable {
    var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
