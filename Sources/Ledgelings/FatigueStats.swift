import AppKit
import Carbon.HIToolbox
import LedgelingsCore
import SwiftUI
import UniformTypeIdentifiers

/// The fatigue stats (§7.21): a sheet of pixel paper with four pages: the
/// trend, every session, the week with its links, and how it all works. Export
/// and import (CSV or JSON) sit in its title line. Opened from the menu, the
/// result's Stats button and Settings.
@MainActor
final class FatigueStatsController {
    static let size = CGSize(width: 880, height: 580)

    private let settings: AppSettings
    let book: FatigueBook
    let model = FatigueStatsModel()
    private var panel: ClipPanel?
    private var monitor: Any?
    var trace: ((String) -> Void)?

    init(settings: AppSettings, book: FatigueBook) {
        self.settings = settings
        self.book = book
        model.act = { [weak self] in self?.act($0) }
    }

    var isUp: Bool { panel != nil }

    func toggle() { if isUp { close() } else { show() } }

    func show(page: FatigueStatsModel.Page? = nil, on given: NSScreen? = nil) {
        refresh()
        if let page { model.page = page }
        guard panel == nil else { return }
        let start = given ?? NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main ?? NSScreen.screens[0]
        let (screen, paper) = WindowPlacer.paper(.fatigueStats, size: Self.size, screen: start, settings: settings)
        let made = ClipPanel(frame: screen.visibleFrame)
        model.paper = paper
        model.room = screen.visibleFrame.size
        model.moved = { [settings] in WindowPlacer.paperMoved(.fatigueStats, paper: $0, room: screen.visibleFrame, settings: settings) }
        let hosting = NSHostingView(rootView: FatigueStatsView(model: model))
        hosting.frame = CGRect(origin: .zero, size: screen.visibleFrame.size)
        made.contentView = hosting
        panel = made
        made.makeKeyAndOrderFront(nil)
        trace?("stats open: \(book.sessions.count) sessions, page \(model.page)")
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let code = Int(event.keyCode), flags = event.modifierFlags
            let taken = MainActor.assumeIsolated { self?.key(code, flags) ?? false }
            return taken ? nil : event
        }
    }

    /// The numbers from the book and the settings, as of now.
    func refresh(now: Date = Date()) {
        model.load(book.sessions, settings: settings, now: now)
    }

    func close() {
        guard let panel else { return }
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        panel.orderOut(nil)
        self.panel = nil
    }

    func key(_ code: Int, _ flags: NSEvent.ModifierFlags) -> Bool {
        guard flags.intersection([.command, .option, .control]).isEmpty else { return false }
        switch code {
        case kVK_Escape: close()
        case kVK_ANSI_1: model.page = .trend
        case kVK_ANSI_2: model.page = .sessions
        case kVK_ANSI_3: model.page = .week
        case kVK_ANSI_4: model.page = .how
        case kVK_UpArrow where model.page == .sessions: model.step(-1)
        case kVK_DownArrow where model.page == .sessions: model.step(1)
        default: return false
        }
        return true
    }

    func act(_ action: FatigueStatsModel.Action) {
        switch action {
        case .close: close()
        case .exportCSV: save(type: .commaSeparatedText, ext: "csv")
        case .exportJSON: save(type: .json, ext: "json")
        case .importFile: open()
        }
    }

    /// The panel sits above where the system's dialogs open: down while one is up.
    private func dialog(_ run: (NSWindow?) -> Void) {
        let level = panel?.level
        panel?.level = .normal
        NSApp.activate()
        run(panel)
        if let level { panel?.level = level }
    }

    private func save(type: UTType, ext: String) {
        dialog { _ in
            let save = NSSavePanel()
            save.allowedContentTypes = [type]
            save.nameFieldStringValue = "fatigue-\(Self.stamp()).\(ext)"
            guard save.runModal() == .OK, let url = save.url else { return }
            do {
                try book.export(to: url)
                model.status = tr("Saved %@ to %@", trCount(book.sessions.count, "check", "checks"), url.lastPathComponent)
            } catch { model.status = tr("Could not save: %@", error.localizedDescription) }
        }
    }

    private func open() {
        dialog { _ in
            let open = NSOpenPanel()
            open.allowedContentTypes = [.commaSeparatedText, .json]
            guard open.runModal() == .OK, let url = open.url else { return }
            do {
                let added = try book.importFile(url)
                refresh()
                model.status = tr("Imported %@ from %@", trCount(added, "new check", "new checks"), url.lastPathComponent)
            } catch { model.status = tr("Could not import %@: not a fatigue CSV or JSON from Ledgelings.", url.lastPathComponent) }
        }
    }

    static func stamp(_ date: Date = Date()) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    /// The paper as a PNG: `--fatigue-stats --snapshot out.png`.
    func snapshot(to url: URL) throws {
        guard let view = panel?.contentView, let rep = view.bitmapImageRepForCachingDisplay(in: model.paper) else { return }
        view.cacheDisplay(in: model.paper, to: rep)
        try rep.representation(using: .png, properties: [:])?.write(to: url)
    }
}

@MainActor
final class FatigueStatsModel: ObservableObject {
    enum Page: String, CaseIterable { case trend, sessions, week, how }
    enum Action { case close, exportCSV, exportJSON, importFile }

    /// One session as a row and a point.
    struct Row: Identifiable, Equatable {
        let id: UUID
        let session: Fatigue.Session
        let metrics: Fatigue.Metrics
        /// The verdict word, "day 2 of 5", or why it does not count.
        let standing: String
        let level: Fatigue.Level?
    }

    @Published var page = Page.trend
    @Published var rows: [Row] = []
    @Published var chosen: UUID?
    @Published var baseline: Fatigue.Baseline?
    @Published var week: Fatigue.Week?
    @Published var links: [Fatigue.Link] = []
    @Published var streak = 0
    @Published var lapseMs = Fatigue.defaultLapseMs
    @Published var status = ""
    @Published var paper = CGRect(origin: .zero, size: FatigueStatsController.size)
    var room = CGSize.zero
    var moved: (CGRect) -> Void = { _ in }
    var act: (Action) -> Void = { _ in }

    func load(_ sessions: [Fatigue.Session], settings: AppSettings, now: Date) {
        let rules = settings.fatigueRules
        lapseMs = settings.fatigueLapseMs
        rows = sessions.map { s in
            let standing = Fatigue.standing(of: s, among: sessions, rules: rules)
            let (word, level): (String, Fatigue.Level?) = switch standing {
            case .calibrating(let d, let of): (tr("day %d of %d", d, of), nil)
            case .scored(let v, _): (v.level.title.lowercased(), v.level)
            case .invalid: (tr("not counted"), nil)
            }
            return Row(id: s.id, session: s, metrics: s.metrics(lapseMs: rules.lapseMs), standing: word, level: level)
        }
        if chosen == nil || !rows.contains(where: { $0.id == chosen }) { chosen = rows.last?.id }
        baseline = Fatigue.baseline(sessions, before: now.addingTimeInterval(1), rules: rules, seconds: Double(settings.fatigueMinutes) * 60)
        week = Fatigue.week(sessions, now: now, lapseMs: rules.lapseMs)
        links = Fatigue.links(sessions, lapseMs: rules.lapseMs, tags: settings.fatigueTags)
        streak = Fatigue.streak(sessions, now: now)
    }

    var valid: [Row] { rows.filter(\.session.isValid) }
    var chosenRow: Row? { rows.first { $0.id == chosen } }

    /// The next or previous session in the list, newest first.
    func step(_ by: Int) {
        let list = Array(rows.reversed())
        guard let at = list.firstIndex(where: { $0.id == chosen }) else { chosen = list.first?.id; return }
        chosen = list[min(max(at + by, 0), list.count - 1)].id
    }
}

struct FatigueStatsView: View {
    @ObservedObject var model: FatigueStatsModel
    static let orange = Color(nsColor: FatigueController.counterColour)
    static let band = Color(red: 1, green: 0.85, blue: 0.7)
    /// Dates in the app's language, not the system's.
    static var locale: Locale { Locale(identifier: Language.current.code) }

    var body: some View {
        let paper = model.paper
        ZStack(alignment: .topLeading) {
            Color.black.opacity(0.001).onTapGesture { model.act(.close) }
            sheet.frame(width: paper.width, height: paper.height)
                .paperDrag($model.paper, room: model.room) { model.moved($0) }
                .offset(x: paper.minX, y: paper.minY)
        }
    }

    private var sheet: some View {
        let size = model.paper.size
        return ZStack(alignment: .topLeading) {
            NotePaper(width: size.width, height: size.height)
            VStack(alignment: .leading, spacing: Look.Space.s) {
                PaperTitle(tr("FATIGUE STATS")) {
                    Button(tr("EXPORT CSV")) { model.act(.exportCSV) }.buttonStyle(TinyPixelButtonStyle())
                        .modifier(PixelTag(text: tr("Every check and every reaction as CSV, for a spreadsheet")))
                    Button(tr("EXPORT JSON")) { model.act(.exportJSON) }.buttonStyle(TinyPixelButtonStyle())
                        .modifier(PixelTag(text: tr("Every check as JSON, to keep or move to another Mac")))
                    Button(tr("IMPORT…")) { model.act(.importFile) }.buttonStyle(TinyPixelButtonStyle())
                        .modifier(PixelTag(text: tr("Add checks from a CSV or JSON this app exported")))
                }
                HStack(spacing: Look.Space.s) {
                    ForEach(Array(FatigueStatsModel.Page.allCases.enumerated()), id: \.offset) { i, page in
                        PixelButton(title: Self.title(page), small: true, chosen: model.page == page) { model.page = page }
                            .modifier(PixelTag(text: tr("%@ (%d)", Self.title(page).lowercased(), i + 1)))
                    }
                    Spacer()
                    if model.streak > 1 { Text(tr("%d DAYS IN A ROW", model.streak)).font(Pixel.Font.hint).foregroundStyle(Pixel.softInk) }
                }
                Group {
                    switch model.page {
                    case .trend: trend
                    case .sessions: sessions
                    case .week: weekPage
                    case .how: how
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                PaperHints(model.status.isEmpty ? tr("1–4 PAGES  ↑↓ SESSIONS  ⎋ CLOSE") : model.status)
            }
            .padding(.horizontal, 33).padding(.top, 24).padding(.bottom, 20)
            .frame(width: size.width, height: size.height, alignment: .topLeading)
        }
        .contentShape(Rectangle())
        .onTapGesture {}
    }

    static func title(_ page: FatigueStatsModel.Page) -> String {
        switch page {
        case .trend: tr("TREND")
        case .sessions: tr("EVERY CHECK")
        case .week: tr("WEEK AND LINKS")
        case .how: tr("HOW THIS WORKS")
        }
    }

    private func line(_ words: String, _ font: Font = Pixel.Font.body, _ colour: Color = Pixel.ink) -> some View {
        Text(words).font(font).foregroundStyle(colour).fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Trend

    private var trend: some View {
        VStack(alignment: .leading, spacing: Look.Space.s) {
            if model.valid.isEmpty {
                PaperEmpty(tr("No checks yet. Fatigue Check… in the menu, or the Tools screen, starts the first."))
            } else {
                FatigueChart(rows: Array(model.valid.suffix(60)), baseline: model.baseline)
                    .frame(height: 300)
                    .background(PixelBox(style: .well))
                HStack(spacing: Look.Space.l) {
                    legend(Pixel.ink, tr("MEDIAN REACTION (LEFT, MS)"))
                    legend(Pixel.softInk.opacity(0.5), tr("LAPSES (BARS)"))
                    legend(Self.orange, tr("SLEEPINESS, KSS (RIGHT)"))
                    legend(Self.band, tr("YOUR USUAL ± SPREAD"))
                }
                line(summary, Pixel.Font.body, Pixel.softInk)
            }
        }
    }

    private func legend(_ colour: Color, _ words: String) -> some View {
        HStack(spacing: Look.Space.xs) {
            Rectangle().fill(colour).frame(width: 9, height: 9)
            Text(words).font(Pixel.Font.hint).foregroundStyle(Pixel.softInk)
        }
    }

    private var summary: String {
        let all = model.rows.count, valid = model.valid.count
        var s = tr("%@, %d valid.", trCount(all, "check", "checks"), valid)
        if let b = model.baseline {
            s += " " + tr("Your usual: a median reaction of %d ms (give or take %d), %@ lapses, from the last %d valid checks.",
                          Int(b.medianRT.median.rounded()), Int(b.medianRT.mad.rounded()), String(format: "%g", b.lapses.median), b.sessions)
        }
        return s
    }

    // MARK: Every session

    private var sessions: some View {
        HStack(alignment: .top, spacing: Look.Space.m) {
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    if model.rows.isEmpty { PaperEmpty(tr("No checks yet.")) }
                    ForEach(model.rows.reversed()) { row in
                        Button { model.chosen = row.id } label: {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(row.session.started.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(FatigueStatsView.locale))).font(Pixel.Font.strong)
                                Text(rowDetail(row)).font(Pixel.Font.hint).foregroundStyle(Pixel.softInk)
                            }
                            .foregroundStyle(row.session.isValid || model.chosen == row.id ? Pixel.ink : Pixel.faintInk)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(model.chosen == row.id ? PixelBox(style: .chosen) : nil)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(6)
                .snapsScrollToPixels()
            }
            .frame(width: 300)
            .background(PixelBox(style: .well))
            if let row = model.chosenRow { detail(row) } else { Spacer() }
        }
    }

    private func rowDetail(_ row: FatigueStatsModel.Row) -> String {
        let rt = row.metrics.medianRT.map { tr("%d ms", Int($0.rounded())) } ?? "—"
        return tr("%@ · %@ · %@", rt, trCount(row.metrics.lapses, "lapse", "lapses"), row.standing)
    }

    private func detail(_ row: FatigueStatsModel.Row) -> some View {
        let m = row.metrics, s = row.session
        func ms(_ v: Double?) -> String { v.map { tr("%d ms", Int($0.rounded())) } ?? "—" }
        return VStack(alignment: .leading, spacing: Look.Space.s) {
            line((s.invalid.map { tr("not counted: %@", $0.title) } ?? row.standing).uppercased(), Pixel.Font.label, Pixel.softInk)
            FatigueHistogram(trials: s.trials, lapseMs: Double(model.lapseMs))
                .frame(height: 150)
                .background(PixelBox(style: .well))
            Grid(alignment: .leading, horizontalSpacing: Look.Space.m, verticalSpacing: 2) {
                stat(tr("MEDIAN REACTION"), ms(m.medianRT), tr("SPEED (MEAN 1/RT)"), m.speed.map { String(format: "%.2f", $0) + tr(" /s") } ?? "—")
                stat(tr("LAPSES (%d MS OR SLOWER)", model.lapseMs), "\(m.lapses)", tr("FALSE STARTS"), "\(m.falseStarts)")
                stat(tr("SLOWEST 10 %"), ms(m.slowest10), tr("REACTIONS"), "\(m.responses)")
                stat(tr("SLEEPINESS (KSS 1–9)"), s.kss.map(String.init) ?? "—", tr("LAPSES + FALSE STARTS"), "\(m.lapsesAndFalseStarts)")
            }
            line(context(s), Pixel.Font.body, Pixel.softInk)
            line(tr("On %@.", s.device.title), Pixel.Font.hint, Pixel.softInk)
        }
    }

    private func stat(_ a: String, _ av: String, _ b: String, _ bv: String) -> some View {
        GridRow {
            Text(a).font(Pixel.Font.hint).foregroundStyle(Pixel.softInk)
            Text(av).font(Pixel.Font.strong).foregroundStyle(Pixel.ink).monospacedDigit()
            Text(b).font(Pixel.Font.hint).foregroundStyle(Pixel.softInk)
            Text(bv).font(Pixel.Font.strong).foregroundStyle(Pixel.ink).monospacedDigit()
        }
    }

    private func context(_ s: Fatigue.Session) -> String {
        let c = s.context
        var parts: [String] = []
        if let h = c.hoursSlept { parts.append(tr("slept %@ h", String(format: "%g", h))) }
        if let q = c.sleepQuality, FatigueCheckView.qualities.indices.contains(q - 1) { parts.append(tr("sleep %@", FatigueCheckView.qualities[q - 1].lowercased())) }
        if let coffee = c.caffeine { parts.append(coffee ? tr("caffeine") : tr("no caffeine")) }
        parts += c.tags.map { tr($0) }
        return parts.isEmpty ? tr("No context asked.") : parts.joined(separator: " · ")
    }

    // MARK: The week and the links

    private var weekPage: some View {
        VStack(alignment: .leading, spacing: Look.Space.m) {
            line(tr("THE LAST 7 DAYS"), Pixel.Font.label, Pixel.softInk)
            if let w = model.week, w.sessions > 0 {
                line(tr("%@ this week; median reaction %@.", trCount(w.sessions, "valid check", "valid checks"), w.direction))
                if let best = w.best { line(tr("Best day: %@, a median reaction of %d ms.", best.day.formatted(.dateTime.weekday(.wide).day().month().locale(FatigueStatsView.locale)), Int(best.medianRT.rounded()))) }
                if let worst = w.worst, w.sessions > 1 { line(tr("Worst day: %@, %d ms.", worst.day.formatted(.dateTime.weekday(.wide).day().month().locale(FatigueStatsView.locale)), Int(worst.medianRT.rounded()))) }
            } else {
                line(tr("No valid check in the last 7 days."), Pixel.Font.body, Pixel.softInk)
            }
            line(tr("WHAT GOES TOGETHER"), Pixel.Font.label, Pixel.softInk).padding(.top, Look.Space.s)
            if model.links.isEmpty {
                line(model.valid.count < Fatigue.linksAfter
                     ? tr("With %d valid checks this page compares sleep, caffeine and tags with your results: %d so far.", Fatigue.linksAfter, model.valid.count)
                     : tr("No group is big enough to compare yet: each side needs 3 checks or more."), Pixel.Font.body, Pixel.softInk)
            } else {
                ForEach(model.links, id: \.text) { line("· " + $0.text) }
                line(Fatigue.linksCaveat, Pixel.Font.hint, Pixel.softInk)
            }
        }
    }

    // MARK: How this works

    private var how: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Look.Space.s) {
                ForEach(Array(Self.howSections.enumerated()), id: \.offset) { _, section in
                    line(section.0, Pixel.Font.label, Pixel.softInk).padding(.top, Look.Space.xs)
                    line(section.1)
                }
            }
            .padding(Look.Space.m)
            .snapsScrollToPixels()
        }
        .background(PixelBox(style: .well))
    }

    static var howSections: [(String, String)] {
        [
            (tr("WHAT THIS IS"), Fatigue.notMedical),
            (tr("THE REACTION TEST"), tr("A brief psychomotor vigilance test, PVT-B (Basner, Mollicone & Dinges, Acta Astronautica 2011): 3 minutes, a counter appearing 1 to 4 seconds apart, a press as fast as you can. It is sensitive to lost sleep while barely improving with practice once the first days are over.")),
            (tr("HOW SLEEPY YOU FEEL"), tr("The Karolinska Sleepiness Scale (Åkerstedt & Gillberg, International Journal of Neuroscience 1990): 1, extremely alert, to 9, fighting sleep, about the last few minutes.")),
            (tr("THE NUMBERS"), tr("Median reaction: the middle of your reaction times, untouched by one odd press. Speed: the mean of 1/RT, reactions per second; it sinks when you slow down. Lapses: reactions of 355 ms or slower (as set), the moments attention slips. False starts: a press before the counter, or faster than 100 ms. Slowest 10 %: the mean of your slowest tenth. Lapses plus false starts: PVT-B's own summary.")),
            (tr("YOUR USUAL AND THE VERDICT"), tr("The first 5 valid days (as set) only learn: people speed up with practice at first. After them, today is compared with the median and spread (median absolute deviation) of your last 14 valid checks. Lapses and speed each become a score of how far from your usual they are; a fifth of the verdict is how sleepy you feel against your own usual. Sharp, Normal for you, Below your usual, Significantly impaired. The raw numbers are always beside it.")),
            (tr("WHAT IT CANNOT KNOW"), tr("Keyboards, mice, trackpads and screens each add their own delay, from a few to tens of milliseconds, so checks on another screen, refresh rate or input are not comparable; it warns when they change. Your time of day matters: alertness has its own daily rhythm, so a check at the same hour reads best. The counter is timed from the frame it appears on and the press from its own event, to within about one frame. Practice still helps a little. A wrong night's sleep entry changes nothing but the links.")),
            (tr("WHERE IT IS KEPT"), tr("Every check, every reaction with its time, the screen, its refresh rate and the input, in fatigue.json in the app's folder on this Mac. Nothing is sent anywhere. Export writes CSV or JSON; import adds checks back, never twice.")),
        ]
    }
}

// MARK: - The pictures

/// The trend, in the game's style: square points and flat bars, no curves.
struct FatigueChart: View {
    let rows: [FatigueStatsModel.Row]
    let baseline: Fatigue.Baseline?

    var body: some View {
        Canvas { context, size in
            let p = Pixel.px, pad = EdgeInsets(top: 14, leading: 50, bottom: 24, trailing: 40)
            let area = CGRect(x: pad.leading, y: pad.top, width: size.width - pad.leading - pad.trailing, height: size.height - pad.top - pad.bottom)
            let rts = rows.compactMap(\.metrics.medianRT) + [baseline.map { $0.medianRT.median + $0.medianRT.mad } ?? 0].filter { $0 > 0 }
            let lo = floor(((rts.min() ?? 200) - 20) / 50) * 50, hi = ceil(((rts.max() ?? 400) + 20) / 50) * 50
            func y(_ ms: Double) -> CGFloat { area.maxY - CGFloat((ms - lo) / max(hi - lo, 1)) * area.height }
            func snap(_ v: CGFloat) -> CGFloat { (v / p).rounded() * p }
            let ink = Color(cgColor: ScreenOverlay.ink), soft = Color(cgColor: ScreenOverlay.softInk), faint = Color(cgColor: ScreenOverlay.faintInk)
            if let b = baseline {
                let top = snap(y(b.medianRT.median + b.medianRT.mad)), bottom = snap(y(b.medianRT.median - b.medianRT.mad))
                context.fill(Path(CGRect(x: area.minX, y: top, width: area.width, height: max(p, bottom - top))), with: .color(FatigueStatsView.band))
            }
            // The axes and their ends.
            context.fill(Path(CGRect(x: area.minX - p, y: area.minY, width: p, height: area.height)), with: .color(soft))
            context.fill(Path(CGRect(x: area.minX - p, y: area.maxY, width: area.width + p, height: p)), with: .color(soft))
            for ms in [lo, (lo + hi) / 2, hi] {
                context.draw(Text(verbatim: "\(Int(ms))").font(Pixel.Font.hint).foregroundColor(soft), at: CGPoint(x: area.minX - 8, y: y(ms)), anchor: .trailing)
            }
            for k in [1, 5, 9] {
                context.draw(Text(verbatim: "\(k)").font(Pixel.Font.hint).foregroundColor(FatigueStatsView.orange),
                             at: CGPoint(x: area.maxX + 10, y: area.maxY - CGFloat(k - 1) / 8 * area.height), anchor: .leading)
            }
            guard !rows.isEmpty else { return }
            let step = rows.count > 1 ? area.width / CGFloat(rows.count - 1) : 0
            func x(_ i: Int) -> CGFloat { snap(rows.count > 1 ? area.minX + CGFloat(i) * step : area.midX) }
            let maxLapses = max(5, rows.map(\.metrics.lapses).max() ?? 0)
            let barW = max(p, snap(min(step * 0.5, 4 * p)))
            for (i, r) in rows.enumerated() where r.metrics.lapses > 0 {
                let h = snap(CGFloat(r.metrics.lapses) / CGFloat(maxLapses) * area.height * 0.4)
                context.fill(Path(CGRect(x: x(i) - barW / 2, y: area.maxY - h, width: barW, height: h)), with: .color(soft.opacity(0.5)))
            }
            // Median reaction: square points joined by stepped lines.
            var last: CGPoint?
            for (i, r) in rows.enumerated() {
                guard let rt = r.metrics.medianRT else { continue }
                let pt = CGPoint(x: x(i), y: snap(y(rt)))
                if let l = last {
                    context.fill(Path(CGRect(x: l.x, y: l.y, width: pt.x - l.x, height: p)), with: .color(ink.opacity(0.5)))
                    context.fill(Path(CGRect(x: pt.x, y: min(l.y, pt.y), width: p, height: abs(pt.y - l.y) + p)), with: .color(ink.opacity(0.5)))
                }
                context.fill(Path(CGRect(x: pt.x - p, y: pt.y - p, width: 3 * p, height: 3 * p)), with: .color(ink))
                last = pt
            }
            // Sleepiness: orange squares on the right scale.
            for (i, r) in rows.enumerated() {
                guard let k = r.session.kss else { continue }
                let ky = snap(area.maxY - CGFloat(k - 1) / 8 * area.height)
                context.fill(Path(CGRect(x: x(i) - p, y: ky - p, width: 2 * p, height: 2 * p)), with: .color(FatigueStatsView.orange))
            }
            let first = rows.first!.session.started.formatted(.dateTime.day().month().locale(FatigueStatsView.locale)), end = rows.last!.session.started.formatted(.dateTime.day().month().locale(FatigueStatsView.locale))
            context.draw(Text(verbatim: first).font(Pixel.Font.hint).foregroundColor(faint), at: CGPoint(x: area.minX, y: area.maxY + 6), anchor: .topLeading)
            context.draw(Text(verbatim: end).font(Pixel.Font.hint).foregroundColor(faint), at: CGPoint(x: area.maxX, y: area.maxY + 6), anchor: .topTrailing)
        }
    }
}

/// One session's reaction times in 25 ms bins, the lapse threshold marked.
struct FatigueHistogram: View {
    let trials: [Fatigue.Trial]
    let lapseMs: Double

    var body: some View {
        Canvas { context, size in
            let p = Pixel.px
            let bins = Fatigue.histogram(trials, upTo: max(600, lapseMs + 100))
            let area = CGRect(x: 12, y: 10, width: size.width - 24, height: size.height - 32)
            let top = max(1, bins.map(\.count).max() ?? 1)
            let w = floor(area.width / CGFloat(bins.count) / p) * p
            let ink = Color(cgColor: ScreenOverlay.ink), soft = Color(cgColor: ScreenOverlay.softInk)
            for (i, bin) in bins.enumerated() where bin.count > 0 {
                let h = max(p, (CGFloat(bin.count) / CGFloat(top) * area.height / p).rounded() * p)
                let lapse = bin.from >= lapseMs
                context.fill(Path(CGRect(x: area.minX + CGFloat(i) * w, y: area.maxY - h, width: w - p, height: h)),
                             with: .color(lapse ? FatigueStatsView.orange : ink))
            }
            let lx = area.minX + CGFloat((lapseMs - Fatigue.falseStartBelow) / 25) * w
            context.fill(Path(CGRect(x: lx, y: area.minY, width: p, height: area.height)), with: .color(soft))
            context.draw(Text(tr("%d MS: LAPSE", Int(lapseMs))).font(Pixel.Font.hint).foregroundColor(soft), at: CGPoint(x: lx + 4, y: area.minY), anchor: .topLeading)
            context.draw(Text(verbatim: "100").font(Pixel.Font.hint).foregroundColor(soft), at: CGPoint(x: area.minX, y: area.maxY + 4), anchor: .topLeading)
            context.draw(Text(tr("%d+ MS", Int(bins.last?.from ?? 600))).font(Pixel.Font.hint).foregroundColor(soft), at: CGPoint(x: area.maxX, y: area.maxY + 4), anchor: .topTrailing)
        }
    }
}
