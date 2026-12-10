import AppKit
import Carbon.HIToolbox
import Combine
import LedgelingsCore
import QuartzCore
import SwiftUI

/// The fatigue check (§7.21): a full, dark window over one screen, a sheet of
/// pixel paper in its middle for the questions and the result, and during the
/// reaction test nothing but a counter in a fixed spot. Ledgelings comes to the
/// front for it, so the keys and clicks land here; the creatures are hushed
/// (`Colony.hush`) for as long as it is up.
///
/// The test's times come from the display and the input themselves: the counter
/// starts on a display-link frame and its onset is that frame's presentation time
/// (`targetTimestamp`); a press's time is its `NSEvent.timestamp`, taken on
/// key-down or mouse-down. Both are the Mac's media clock (`CACurrentMediaTime`).
@MainActor
final class FatigueController: NSObject {
    static let paperSize = CGSize(width: 760, height: 470)
    /// The dark around the paper and behind the counter.
    static let dark = NSColor(calibratedRed: 0.06, green: 0.06, blue: 0.08, alpha: 1)
    /// The counter, in Blocky's orange.
    static let counterColour = NSColor(calibratedRed: 1, green: 138 / 255, blue: 61 / 255, alpha: 1)
    static let counterSize: CGFloat = 72

    private let settings: AppSettings
    let book: FatigueBook
    private let colony: () -> Colony?
    let model = FatigueCheckModel()
    private var window: FatigueWindow?
    private var monitor: Any?
    private var shortcut: GlobalShortcut?
    private var link: CADisplayLink?
    private var run: Fatigue.Run?
    private var started = Date()
    private var watching: [(NotificationCenter, NSObjectProtocol)] = []
    private let counter = CATextLayer()
    var openStats: () -> Void = {}
    var trace: ((String) -> Void)?
    /// Test length in seconds instead of the setting's minutes (`--fatigue --seconds 20`).
    var secondsOverride: Double?

    init(settings: AppSettings, book: FatigueBook, colony: @escaping () -> Colony?) {
        self.settings = settings
        self.book = book
        self.colony = colony
        super.init()
        model.act = { [weak self] in self?.act($0) }
    }

    var isUp: Bool { window != nil }
    var isTesting: Bool { run != nil }

    func takeShortcut(pressed: @escaping () -> Void = {}) {
        let enabled = settings.$fatigueEnabled.combineLatest(settings.$fatigueShortcutEnabled).map { $0 && $1 }
        shortcut = GlobalShortcut(settings: settings, enabled: enabled, shortcut: settings.$fatigueShortcut,
                                  problem: { [weak settings] in if settings?.fatigueShortcutProblem != $0 { settings?.fatigueShortcutProblem = $0 } },
                                  pressed: { [weak self] in pressed(); self?.toggle() })
    }

    func toggle() { if isUp { if !isTesting { close() } } else { show() } }

    // MARK: Opening and closing

    /// Up over the screen the pointer is on, at its first step.
    func show(on given: NSScreen? = nil) {
        guard window == nil else { window?.makeKeyAndOrderFront(nil); return }
        let screen = given ?? NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main ?? NSScreen.screens[0]
        prepare(screen: screen)
        let made = FatigueWindow(frame: screen.frame)
        made.backgroundColor = Self.dark
        let hosting = NSHostingView(rootView: FatigueCheckView(model: model))
        hosting.frame = CGRect(origin: .zero, size: screen.frame.size)
        hosting.wantsLayer = true
        made.contentView = hosting
        counter.isHidden = true
        hosting.layer?.addSublayer(counter)
        window = made
        colony()?.hush(true)
        NSApp.activate()
        made.makeKeyAndOrderFront(nil)
        trace?("fatigue open on \(screen.localizedName) at \(screen.maximumFramesPerSecond) Hz, step \(model.step)")
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown]) { [weak self] event in
            let press = Press(event)
            let taken = MainActor.assumeIsolated { self?.handle(press) ?? false }
            return taken ? nil : event
        }
    }

    /// The model at its first step, with today's defaults.
    func prepare(screen: NSScreen?) {
        let last = book.sessions.last
        model.step = !settings.fatigueNoteSeen ? .note : settings.fatigueContext ? .context : .kss
        model.context = Fatigue.Context(hoursSlept: last?.context.hoursSlept ?? 7.5, sleepQuality: last?.context.sleepQuality ?? 3, caffeine: false, tags: [])
        model.tags = settings.fatigueTags
        model.kss = nil
        model.minutes = secondsOverride.map { $0 / 60 } ?? Double(settings.fatigueMinutes)
        model.lapseMs = settings.fatigueLapseMs
        model.outcome = nil
        model.stopped = nil
        model.shown = .blank
        if let screen {
            model.paper = CGRect(x: (screen.frame.width - Self.paperSize.width) / 2, y: (screen.frame.height - Self.paperSize.height) / 2,
                                 width: Self.paperSize.width, height: Self.paperSize.height).integral
            model.device = Fatigue.Device(monitor: screen.localizedName, refreshHz: screen.maximumFramesPerSecond, input: nil)
        }
        let base = Fatigue.baseline(book.sessions, before: Date(), rules: settings.fatigueRules, seconds: secondsOverride ?? Double(settings.fatigueMinutes) * 60)
        model.deviceWarning = model.device.flatMap { Fatigue.deviceWarning($0, baseline: base?.device) }
    }

    func close() {
        guard let window else { return }
        stopTest()
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        window.orderOut(nil)
        self.window = nil
        colony()?.hush(false)
        trace?("fatigue close")
    }

    // MARK: Keys and presses

    /// What the window needs of a key or click: its kind, key, time and what made it.
    struct Press: Sendable {
        let isKey: Bool
        let keyCode: Int
        let isRepeat: Bool
        /// The event's own time, on the media clock.
        let timestamp: Double
        let input: Fatigue.Input

        init(isKey: Bool, keyCode: Int = 0, isRepeat: Bool = false, timestamp: Double, input: Fatigue.Input) {
            self.isKey = isKey; self.keyCode = keyCode; self.isRepeat = isRepeat; self.timestamp = timestamp; self.input = input
        }

        init(_ event: NSEvent) {
            let key = event.type == .keyDown
            // A tap or a click on a trackpad comes marked as touch; a mouse's click does not.
            self.init(isKey: key, keyCode: key ? Int(event.keyCode) : 0, isRepeat: key && event.isARepeat, timestamp: event.timestamp,
                      input: key ? .keyboard : event.subtype == .touch ? .trackpad : .mouse)
        }
    }

    /// A key or click in the window; true when it was taken.
    func handle(_ event: Press) -> Bool {
        if run != nil {
            if event.isKey && event.keyCode == kVK_Escape {
                invalidate(.stoppedEarly)
            } else if !event.isKey || (event.keyCode == kVK_Space && !event.isRepeat) {
                press(at: event.timestamp, input: event.input)
            }
            return true
        }
        guard event.isKey else { return false }
        return key(event.keyCode)
    }

    /// A key on a paper step: ⏎ goes on, ⎋ goes, digits answer, arrows step the hours.
    func key(_ code: Int) -> Bool {
        switch code {
        case kVK_Escape: act(.close)
        case kVK_Space where model.step == .ready: act(.next)
        case kVK_Return, kVK_ANSI_KeypadEnter: act(.next)
        case kVK_LeftArrow where model.step == .context: act(.hours(-Fatigue.Context.hoursStep))
        case kVK_RightArrow where model.step == .context: act(.hours(Fatigue.Context.hoursStep))
        default:
            guard let n = Self.digits.firstIndex(of: code).map({ $0 + 1 }) else { return false }
            switch model.step {
            case .kss: act(.kss(n))
            case .context where Fatigue.Context.qualityRange.contains(n): act(.quality(n))
            default: return false
            }
        }
        return true
    }

    private static let digits = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5, kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9]

    func act(_ action: FatigueCheckModel.Action) {
        switch action {
        case .close: close()
        case .next: model.advance(contextOn: settings.fatigueContext)
            if model.step == .kss || model.step == .context { settings.fatigueNoteSeen = true }
        case .back: model.back(contextOn: settings.fatigueContext)
        case .start: startTest()
        case .again: prepare(screen: window?.screen); model.step = .ready
        case .stats: close(); openStats()
        case .hours(let by): model.stepHours(by)
        case .quality(let q): model.context.sleepQuality = q
        case .caffeine(let yes): model.context.caffeine = yes
        case .tag(let tag): model.toggle(tag)
        case .kss(let k): model.kss = k; model.step = .ready
        }
        if case .next = action { if model.step == .test { startTest() } }
    }

    // MARK: The test

    func startTest() {
        guard let window, let view = window.contentView, run == nil else { return }
        model.step = .test
        started = Date()
        let seconds = secondsOverride ?? Double(settings.fatigueMinutes) * 60
        run = Fatigue.Run(seconds: seconds, start: CACurrentMediaTime() + 0.5)
        let size = view.bounds.size
        counter.contentsScale = window.backingScaleFactor
        counter.font = NSFont.monospacedSystemFont(ofSize: Self.counterSize, weight: .heavy)
        counter.fontSize = Self.counterSize
        counter.foregroundColor = Self.counterColour.cgColor
        counter.alignmentMode = .center
        counter.frame = CGRect(x: 0, y: size.height / 2 - Self.counterSize * 0.6, width: size.width, height: Self.counterSize * 1.3).integral
        counter.string = ""
        counter.isHidden = false
        NSCursor.hide()
        watch()
        let made = view.displayLink(target: self, selector: #selector(frame(_:)))
        let top = Float(window.screen?.maximumFramesPerSecond ?? 60)
        made.preferredFrameRateRange = CAFrameRateRange(minimum: top, maximum: top, preferred: top)
        made.add(to: .main, forMode: .common)
        link = made
        trace?("fatigue test starts: \(Int(seconds)) s")
    }

    @objc private func frame(_ link: CADisplayLink) {
        guard var run else { return }
        // What is drawn now reaches the screen at the next frame's presentation time.
        let at = link.targetTimestamp
        let was = run.phase
        run.frame(at: at)
        self.run = run
        if case .stimulus = run.phase, case .stimulus = was {} else if case .stimulus(_, let onset?) = run.phase {
            trace?(String(format: "fatigue stimulus at %.3f s", onset - run.start))
        }
        draw(run.shown(at: at))
        if run.isDone { finish() }
    }

    private func draw(_ shown: Fatigue.Run.Shown) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        switch shown {
        case .blank, .done: counter.string = ""
        case .counter(let ms), .result(let ms): counter.string = String(format: "%03d", ms)
        case .tooEarly: counter.string = tr("TOO EARLY")
        }
        CATransaction.commit()
        model.shown = shown
    }

    func press(at t: Double, input: Fatigue.Input) {
        guard var run else { return }
        let trial = run.press(at: t, input: input)
        self.run = run
        if let trial { trace?(trial.rt.map { String(format: "fatigue press %@ %.0f ms%@", input.rawValue, $0, trial.isFalseStart ? " (false start)" : "") } ?? "fatigue press \(input.rawValue): too early") }
        draw(run.shown(at: CACurrentMediaTime()))
    }

    private func stopTest() {
        link?.invalidate()
        link = nil
        if run != nil { NSCursor.unhide() }
        run = nil
        counter.isHidden = true
        for (centre, token) in watching { centre.removeObserver(token) }
        watching = []
    }

    /// The test ran to its end: kept, scored and shown.
    private func finish() {
        guard let run else { return }
        let session = makeSession(run, invalid: nil)
        stopTest()
        book.add(session)
        model.outcome = FatigueOutcome(session, book: book.sessions, settings: settings)
        model.step = .result
        trace?("fatigue done: \(model.outcome?.headline ?? "")")
    }

    /// The test cannot count: kept, marked, and the reason shown.
    func invalidate(_ why: Fatigue.Invalid) {
        guard let run else { return }
        let session = makeSession(run, invalid: why)
        stopTest()
        book.add(session)
        model.stopped = why
        model.step = .stopped
        trace?("fatigue invalid: \(why.rawValue), \(session.trials.count) trials kept")
    }

    private func makeSession(_ run: Fatigue.Run, invalid: Fatigue.Invalid?) -> Fatigue.Session {
        let device = Fatigue.Device(monitor: window?.screen?.localizedName ?? model.device?.monitor ?? "",
                                    refreshHz: run.refreshHz ?? window?.screen?.maximumFramesPerSecond ?? 60, input: run.input)
        return Fatigue.Session(started: started, seconds: run.seconds, context: settings.fatigueContext ? model.context : Fatigue.Context(),
                               kss: model.kss, trials: run.trials, device: device, invalid: invalid)
    }

    /// Anything that takes the eyes or the keys away ends the test as invalid.
    private func watch() {
        let workspace = NSWorkspace.shared.notificationCenter, centre = NotificationCenter.default
        func on(_ c: NotificationCenter, _ name: Notification.Name, object: Any? = nil, _ why: @escaping @Sendable (Notification) -> Fatigue.Invalid?) {
            watching.append((c, c.addObserver(forName: name, object: object, queue: .main) { [weak self] note in
                let reason = why(note)
                MainActor.assumeIsolated { if let reason { self?.invalidate(reason) } }
            }))
        }
        on(workspace, NSWorkspace.didActivateApplicationNotification) { note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            return app?.processIdentifier == ProcessInfo.processInfo.processIdentifier ? nil : .otherApp
        }
        on(centre, NSWindow.didResignKeyNotification, object: window) { _ in .focusLost }
        on(centre, NSApplication.didResignActiveNotification) { _ in .otherApp }
        on(workspace, NSWorkspace.screensDidSleepNotification) { _ in .asleep }
        on(workspace, NSWorkspace.willSleepNotification) { _ in .asleep }
        on(workspace, NSWorkspace.sessionDidResignActiveNotification) { _ in .screenLocked }
        on(DistributedNotificationCenter.default(), Notification.Name("com.apple.screenIsLocked")) { _ in .screenLocked }
    }
}

/// A borderless window over the whole screen that takes the keys.
final class FatigueWindow: NSWindow {
    init(frame: CGRect) {
        super.init(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        isOpaque = true
        hasShadow = false
        isReleasedWhenClosed = false
        // Above the creatures' layer and the menu bar: nothing else is in sight.
        level = .screenSaver
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

// MARK: - The outcome

/// What the result step says about one session.
struct FatigueOutcome: Equatable {
    let session: Fatigue.Session
    let metrics: Fatigue.Metrics
    let standing: Fatigue.Standing
    let baseline: Fatigue.Baseline?
    /// The verdict, or what stands in for one.
    let headline: String
    /// Under it, each a sentence: why there is no verdict, a mismatch, a changed device, the doctor.
    let lines: [String]
    let streak: Int
    /// The threshold the lapses were counted at.
    let lapseMs: Int

    @MainActor
    init(_ session: Fatigue.Session, book: [Fatigue.Session], settings: AppSettings, now: Date = Date()) {
        let rules = settings.fatigueRules
        lapseMs = settings.fatigueLapseMs
        self.session = session
        metrics = session.metrics(lapseMs: rules.lapseMs)
        standing = Fatigue.standing(of: session, among: book, rules: rules)
        var lines: [String] = []
        switch standing {
        case .calibrating(let day, let of):
            headline = tr("DAY %d OF %d", day, of)
            lines.append(Fatigue.calibrationLine(day: day, of: of))
            baseline = nil
        case .scored(let v, let base):
            headline = v.level.title.uppercased()
            if let m = v.mismatch { lines.append(m) }
            baseline = base
        case .invalid(let why):
            headline = tr("NOT COUNTED")
            lines.append(tr("Stopped: %@. Kept and marked invalid; it never counts toward your baseline.", why.title))
            baseline = nil
        }
        let base = baseline ?? Fatigue.baseline(book.filter { $0.id != session.id }, before: session.started, rules: rules, seconds: session.seconds)
        if let warning = Fatigue.deviceWarning(session.device, baseline: base?.device) { lines.append(warning) }
        if Fatigue.suggestsDoctor(book, rules: rules) { lines.append(Fatigue.doctorLine) }
        self.lines = lines
        streak = Fatigue.streak(book, now: now)
    }

    /// The numbers, each with the usual beside it once there is a baseline.
    var rows: [(label: String, value: String, usual: String?)] {
        let m = metrics, b = baseline
        func ms(_ v: Double?) -> String { v.map { tr("%d ms", Int($0.rounded())) } ?? "—" }
        func speed(_ v: Double?) -> String { v.map { String(format: "%.2f", $0) + tr(" /s") } ?? "—" }
        return [
            (tr("MEDIAN REACTION"), ms(m.medianRT), b.map { ms($0.medianRT.median) }),
            (tr("SPEED (MEAN 1/RT)"), speed(m.speed), b.map { speed($0.speed.median) }),
            (tr("LAPSES (%d MS OR SLOWER)", lapseMs), "\(m.lapses)", b.map { String(format: "%g", $0.lapses.median) }),
            (tr("FALSE STARTS"), "\(m.falseStarts)", nil),
            (tr("LAPSES + FALSE STARTS"), "\(m.lapsesAndFalseStarts)", nil),
            (tr("SLOWEST 10 %"), ms(m.slowest10), nil),
            (tr("REACTIONS"), "\(m.responses)", nil),
            (tr("SLEEPINESS (KSS 1–9)"), session.kss.map(String.init) ?? "—", b?.kss.map { String(format: "%g", $0.median) }),
        ]
    }
}

// MARK: - The model and the view

@MainActor
final class FatigueCheckModel: ObservableObject {
    enum Step: Equatable { case note, context, kss, ready, test, result, stopped }
    enum Action: Equatable {
        case close, next, back, start, again, stats
        case hours(Double), quality(Int), caffeine(Bool), tag(String), kss(Int)
    }

    @Published var step = Step.context
    @Published var context = Fatigue.Context()
    @Published var tags: [String] = []
    @Published var kss: Int?
    @Published var minutes = 3.0
    @Published var lapseMs = Fatigue.defaultLapseMs
    @Published var device: Fatigue.Device?
    @Published var deviceWarning: String?
    @Published var outcome: FatigueOutcome?
    @Published var stopped: Fatigue.Invalid?
    /// What the counter shows: drawn by the view only where there is no live layer (the film).
    @Published var shown = Fatigue.Run.Shown.blank
    @Published var drawsCounter = false
    @Published var paper = CGRect(origin: .zero, size: FatigueController.paperSize)
    var act: (Action) -> Void = { _ in }

    func advance(contextOn: Bool) {
        switch step {
        case .note: step = contextOn ? .context : .kss
        case .context: step = .kss
        case .kss: if kss != nil { step = .ready }
        case .ready: step = .test
        case .result, .stopped: act(.close)
        case .test: break
        }
    }

    func back(contextOn: Bool) {
        switch step {
        case .kss: if contextOn { step = .context }
        case .ready: step = .kss
        default: break
        }
    }

    func stepHours(_ by: Double) {
        let r = Fatigue.Context.hoursRange
        context.hoursSlept = min(max((context.hoursSlept ?? 7.5) + by, r.lowerBound), r.upperBound)
    }

    func toggle(_ tag: String) {
        if context.tags.contains(tag) { context.tags.removeAll { $0 == tag } } else { context.tags.append(tag) }
    }
}

struct FatigueCheckView: View {
    @ObservedObject var model: FatigueCheckModel
    private static let orange = Color(nsColor: FatigueController.counterColour)
    static let arrowLeft = ["...........", "......#....", ".....##....", "....###....", "...####....", "..#####....", "...####....", "....###....", ".....##....", "......#....", "..........."]
    static let arrowRight = arrowLeft.map { String($0.reversed()) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color(nsColor: FatigueController.dark)
            if model.step == .test {
                if model.drawsCounter { counter.frame(maxWidth: .infinity, maxHeight: .infinity) }
            } else {
                sheet.frame(width: model.paper.width, height: model.paper.height)
                    .offset(x: model.paper.minX, y: model.paper.minY)
            }
        }
    }

    @ViewBuilder private var counter: some View {
        switch model.shown {
        case .counter(let ms), .result(let ms): Text(verbatim: String(format: "%03d", ms)).font(.system(size: FatigueController.counterSize, weight: .heavy, design: .monospaced)).foregroundStyle(Self.orange)
        case .tooEarly: Text(tr("TOO EARLY")).font(.system(size: FatigueController.counterSize, weight: .heavy, design: .monospaced)).foregroundStyle(Self.orange)
        case .blank, .done: EmptyView()
        }
    }

    private var sheet: some View {
        let size = model.paper.size
        return ZStack(alignment: .topLeading) {
            NotePaper(width: size.width, height: size.height)
            VStack(alignment: .leading, spacing: 0) {
                PaperTitle(title) { Text(stepCount).font(Pixel.Font.hint).foregroundStyle(Pixel.faintInk) }
                    .frame(height: 24, alignment: .topLeading)
                content.padding(.top, Look.Space.s)
                Spacer(minLength: 0)
                PaperHints(hints)
            }
            .padding(.horizontal, 33).padding(.top, 24).padding(.bottom, 20)
            .frame(width: size.width, height: size.height, alignment: .topLeading)
        }
    }

    private var title: String {
        switch model.step {
        case .note: tr("FATIGUE CHECK · BEFORE THE FIRST ONE")
        case .context: tr("FATIGUE CHECK · LAST NIGHT AND TODAY")
        case .kss: tr("FATIGUE CHECK · HOW SLEEPY YOU FEEL")
        case .ready: tr("FATIGUE CHECK · THE REACTION TEST")
        case .test: ""
        case .result: tr("FATIGUE CHECK · TODAY")
        case .stopped: tr("FATIGUE CHECK · STOPPED")
        }
    }

    private var stepCount: String {
        switch model.step {
        case .context: tr("1 OF 3")
        case .kss: tr("2 OF 3")
        case .ready: tr("3 OF 3")
        default: ""
        }
    }

    private var hints: String {
        switch model.step {
        case .note: tr("⏎ GO ON  ⎋ CLOSE")
        case .context: tr("←→ HOURS  1–5 QUALITY  ⏎ NEXT  ⎋ CLOSE")
        case .kss: tr("1–9 CHOOSE  ⎋ CLOSE")
        case .ready: tr("SPACE OR ⏎ START  ⎋ CLOSE")
        case .test: ""
        case .result: tr("⏎ DONE  ⎋ CLOSE")
        case .stopped: tr("⏎ OR ⎋ CLOSE")
        }
    }

    @ViewBuilder private var content: some View {
        switch model.step {
        case .note: note
        case .context: contextStep
        case .kss: kssStep
        case .ready: ready
        case .test: EmptyView()
        case .result: result
        case .stopped: stopped
        }
    }

    private func label(_ words: String) -> some View {
        Text(words).font(Pixel.Font.label).foregroundStyle(Pixel.softInk)
    }

    private func para(_ words: String) -> some View {
        Text(words).font(Pixel.Font.body).foregroundStyle(Pixel.ink).fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Steps

    private var note: some View {
        VStack(alignment: .leading, spacing: Look.Space.m) {
            para(Fatigue.notMedical)
            para(tr("Each day: a few questions, how sleepy you feel, then %@ of pressing as soon as a counter appears. The first days only learn your usual; after them, each check is compared with it.", Self.minutes(model.minutes)))
            para(tr("Nothing is sent anywhere. Every check stays on this Mac."))
            HStack { Spacer(); PixelButton(title: tr("I UNDERSTAND"), chosen: true) { model.act(.next) } }.padding(.top, Look.Space.s).padding(.trailing, 24)
        }
    }

    static func minutes(_ m: Double) -> String {
        m >= 1 && m == m.rounded() ? trCount(Int(m), "minute", "minutes") : trCount(Int((m * 60).rounded()), "second", "seconds")
    }

    private var contextStep: some View {
        VStack(alignment: .leading, spacing: Look.Space.m) {
            HStack(spacing: Look.Space.m) {
                label(tr("HOURS SLEPT")).frame(width: 150, alignment: .leading)
                picture(Self.arrowLeft, tag: tr("Half an hour less (←)")) { model.act(.hours(-Fatigue.Context.hoursStep)) }
                Text(verbatim: String(format: "%g", model.context.hoursSlept ?? 7.5) + tr(" h")).font(Pixel.Font.value).foregroundStyle(Pixel.ink)
                    .frame(width: 90, height: 30).background(PixelBox(style: .well))
                picture(Self.arrowRight, tag: tr("Half an hour more (→)")) { model.act(.hours(Fatigue.Context.hoursStep)) }
            }
            HStack(spacing: Look.Space.s) {
                label(tr("SLEEP QUALITY")).frame(width: 150, alignment: .leading)
                ForEach(Array(Self.qualities.enumerated()), id: \.offset) { i, word in
                    PixelButton(title: word, small: true, chosen: model.context.sleepQuality == i + 1) { model.act(.quality(i + 1)) }
                        .modifier(PixelTag(text: tr("%@ (%d)", word.lowercased(), i + 1)))
                }
            }
            HStack(spacing: Look.Space.s) {
                label(tr("CAFFEINE IN THE LAST 4 HOURS")).frame(width: 250, alignment: .leading)
                PixelButton(title: tr("YES"), small: true, chosen: model.context.caffeine == true) { model.act(.caffeine(true)) }
                PixelButton(title: tr("NO"), small: true, chosen: model.context.caffeine == false) { model.act(.caffeine(false)) }
            }
            if !model.tags.isEmpty {
                VStack(alignment: .leading, spacing: Look.Space.s) {
                    label(tr("ANYTHING ELSE"))
                    ForEach(Array(Self.rows(model.tags, width: 690).enumerated()), id: \.offset) { _, row in
                        HStack(spacing: Look.Space.s) {
                            ForEach(row, id: \.self) { tag in
                                PixelButton(title: tr(tag).uppercased(), small: true, chosen: model.context.tags.contains(tag)) { model.act(.tag(tag)) }
                            }
                        }
                    }
                }
            }
            HStack { Spacer(); PixelButton(title: tr("NEXT"), chosen: true) { model.act(.next) } }.padding(.trailing, 24)
        }
    }

    static var qualities: [String] { [tr("POOR"), tr("FAIR"), tr("AVERAGE"), tr("GOOD"), tr("VERY GOOD")] }

    /// The tags in rows that fit `width`.
    static func rows(_ tags: [String], width: CGFloat) -> [[String]] {
        var rows: [[String]] = [[]], used: CGFloat = 0
        for tag in tags {
            let w = Pixel.textWidth(tr(tag).uppercased(), size: 11) + 2 * PixelButtonStyle.inset(small: true) + 8
            if used + w > width, !rows[rows.count - 1].isEmpty { rows.append([]); used = 0 }
            rows[rows.count - 1].append(tag)
            used += w
        }
        return rows
    }

    private func picture(_ rows: [String], tag: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { PixelIcon(rows: rows) }
            .buttonStyle(PixelButtonStyle(small: true, chosen: false, square: true))
            .modifier(PixelTag(text: tag))
            .accessibilityLabel(tag)
    }

    private var kssStep: some View {
        VStack(alignment: .leading, spacing: 4) {
            label(tr("HOW SLEEPY DO YOU FEEL RIGHT NOW?")).padding(.bottom, Look.Space.xs)
            ForEach(Array(Fatigue.KSS.range), id: \.self) { k in
                Button { model.act(.kss(k)) } label: {
                    HStack(spacing: Look.Space.m) {
                        Text(verbatim: "\(k)").font(Pixel.Font.strong).frame(width: 18)
                        Text(Fatigue.KSS.anchor(k)?.uppercased() ?? "").font(Pixel.Font.smallButton)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 10)
                    .frame(width: 520, height: 28)
                }
                .buttonStyle(PixelTileStyle(chosen: model.kss == k))
                .foregroundStyle(PixelBox.rim)
            }
        }
    }

    private var ready: some View {
        VStack(alignment: .leading, spacing: Look.Space.m) {
            para(tr("A counter will start in the middle of the dark screen at random moments. Press Space, click or tap the moment you see it; never before. It goes on for %@.", Self.minutes(model.minutes)))
            para(tr("Everything else stays still: the creatures wait, and switching away stops the test (it is kept, marked invalid)."))
            if let device = model.device { label(tr("ON %@", device.title.uppercased())) }
            if let warning = model.deviceWarning {
                Text(warning).font(Pixel.Font.body).foregroundStyle(Self.orange).fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                PixelButton(title: tr("BACK"), small: true) { model.act(.back) }
                Spacer()
                PixelButton(title: tr("START"), chosen: true) { model.act(.start) }
            }.padding(.top, Look.Space.s).padding(.trailing, 24)
        }
    }

    private var result: some View {
        VStack(alignment: .leading, spacing: Look.Space.s) {
            if let o = model.outcome {
                HStack(alignment: .firstTextBaseline) {
                    Text(o.headline).font(Pixel.Font.field).foregroundStyle(Pixel.ink)
                    Spacer()
                    if o.streak > 1 { Text(tr("%d DAYS IN A ROW", o.streak)).font(Pixel.Font.hint).foregroundStyle(Pixel.softInk) }
                }
                Grid(alignment: .leading, horizontalSpacing: Look.Space.l, verticalSpacing: 3) {
                    GridRow {
                        Text(verbatim: "").gridColumnAlignment(.leading)
                        Text(tr("TODAY")).font(Pixel.Font.hint).foregroundStyle(Pixel.faintInk).gridColumnAlignment(.trailing)
                        Text(tr("YOUR USUAL")).font(Pixel.Font.hint).foregroundStyle(Pixel.faintInk).gridColumnAlignment(.trailing)
                    }
                    ForEach(Array(o.rows.enumerated()), id: \.offset) { _, row in
                        GridRow {
                            Text(row.label).font(Pixel.Font.label).foregroundStyle(Pixel.softInk)
                            Text(row.value).font(Pixel.Font.strong).foregroundStyle(Pixel.ink).monospacedDigit()
                            Text(row.usual ?? "").font(Pixel.Font.plain).foregroundStyle(Pixel.softInk).monospacedDigit()
                        }
                    }
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(PixelBox(style: .well))
                ForEach(o.lines, id: \.self) { line in
                    Text(line).font(Pixel.Font.body).foregroundStyle(Pixel.ink).fixedSize(horizontal: false, vertical: true)
                }
                HStack {
                    Spacer()
                    PixelButton(title: tr("STATS"), small: true) { model.act(.stats) }
                    PixelButton(title: tr("DONE"), chosen: true) { model.act(.close) }
                }.padding(.trailing, 24)
            }
        }
    }

    private var stopped: some View {
        VStack(alignment: .leading, spacing: Look.Space.m) {
            Text(tr("NOT COUNTED")).font(Pixel.Font.field).foregroundStyle(Pixel.ink)
            para(tr("Stopped: %@. Kept and marked invalid; it never counts toward your baseline.", model.stopped?.title ?? ""))
            HStack {
                Spacer()
                PixelButton(title: tr("CLOSE"), small: true) { model.act(.close) }
                PixelButton(title: tr("TRY AGAIN"), chosen: true) { model.act(.again) }
            }.padding(.top, Look.Space.s).padding(.trailing, 24)
        }
    }
}
