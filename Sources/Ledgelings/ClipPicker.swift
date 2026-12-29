import AppKit
import Carbon.HIToolbox
import Combine
import LedgelingsCore
import SwiftUI

/// The clipboard picker: a sheet of the letter's pixel paper with one search
/// field over the recent copies and the snippets at once, run from the keyboard.
/// Type to filter, ↑↓ to choose, ⏎ to paste (⌥⏎ the other way round: plain or
/// formatted), ⌘1–9 for the first nine, ⇥ to jump between the two groups, ⌘P to
/// pin, ⌫ (or ⌘⌫ while searching) to forget a copy, ⎋ to close. The mouse works too.
/// Command + K ticks a row (or its box is clicked), each tick wearing its turn, and
/// Command + Return (or the Paste button) pastes the ticked ones as one text, in turn.
///
/// The sheet opens in a see-through panel over the whole screen that never makes
/// Ledgelings the active app, so the app you were typing in stays in front and
/// gets the paste. Once something is chosen the panel goes at once, ⌘V is pressed
/// a moment later, and a picture of the sheet collapses into the text cursor on
/// its own, so the paste never waits for the animation.
@MainActor
final class ClipPickerController {
    static let size = CGSize(width: 600, height: 484)
    /// Milliseconds between the panel going and ⌘V: the app in front needs its keyboard back first.
    static let pasteDelay = 40
    /// Seconds a pasted secret stays on the pasteboard before what was there comes back.
    static let putBackDelay = 1.0
    /// The pasteboard pastes go through: the general one, a private one in tests.
    var pasteboard = NSPasteboard.general
    /// A secret's put-back still waiting: the pasteboard from before it, and the paste it belongs to.
    private(set) var putBack: (before: [[NSPasteboard.PasteboardType: Data]], turn: Int)?
    private var putBackTurn = 0

    private let settings: AppSettings
    private let book: ClipBook
    private let watcher: () -> ClipWatcher?
    /// The colony, whose creature brings the sheet; nil (as in tests) and the sheet unfolds by itself.
    private let helper: () -> ClipHelping?
    /// A creature is holding the sheet's corner.
    private var helped = false
    private let editSnippets: () -> Void
    let model = ClipPickerModel()
    private var panel: ClipPanel?
    /// The panel's root view while up, for `PixelTrace`.
    var panelView: NSView? { panel?.contentView }
    private var monitor: Any?
    /// The app in front when the picker was called, which gets the paste.
    private var previous: NSRunningApplication?
    /// Where its text cursor was, if it said.
    private(set) var caret: CGRect?
    /// Every step, for `--clip-demo`.
    var trace: ((String) -> Void)?
    /// Off in `--clip-demo`, which must not press ⌘V into whatever app is in front.
    var pressKeys = true
    /// Off in `--clip-demo` only: a script has no finger for Touch ID.
    var askOwner = true
    /// A row's words into another language (the translator); nil: no translate buttons.
    var translateRow: ((String, Translate.Language?) async -> (target: Translate.Language?, result: Result<String, Translator.Trouble>))?
    /// The row's words in the Translate sheet.
    var openInSheet: ((String) -> Void)?
    /// The row's words read aloud, in the Read aloud sheet; nil: no read buttons.
    var readRow: ((String) -> Void)?
    /// The snippet suggestions, taken or turned down from their rows (§7.11.2); nil: none are shown.
    var suggester: SnippetSuggester? { didSet { model.suggested = { [weak suggester] in suggester?.suggestions ?? [] } } }
    private var translating: Task<Void, Never>?

    init(settings: AppSettings, book: ClipBook, watcher: @escaping () -> ClipWatcher?, editSnippets: @escaping () -> Void,
         helper: @escaping () -> ClipHelping? = { nil }) {
        self.helper = helper
        self.settings = settings
        self.book = book
        self.watcher = watcher
        self.editSnippets = editSnippets
        model.source = { [weak book] in (book?.history ?? .init(), book?.snippets ?? .init()) }
        model.thumbnail = { [weak book] in book?.thumbnail(of: $0) }
        model.choose = { [weak self] row, other in self?.choose(row, otherWay: other) }
        model.close = { [weak self] in self?.close() }
        model.askTrust = { ClipPaster.askForTrust() }
        model.edit = { [weak self] in self?.close(); self?.editSnippets() }
        model.translate = { [weak self] in self?.toggleTranslation($0) }
        model.openTranslation = { [weak self] in self?.openTranslationInSheet() }
        model.read = { [weak self] in self?.read($0) }
        model.tick = { [weak self] in self?.tick($0) }
        model.pasteTicked = { [weak self] in self?.pasteTicked() }
        model.accept = { [weak self] in self?.accept($0) }
        model.dismiss = { [weak self] in self?.forget($0) }
    }

    var isUp: Bool { panel != nil }

    /// Up with `first` on top and chosen; pressed again while up, it switches to that group, or closes when already there.
    func toggle(_ first: ClipPickerModel.Group) {
        if isUp {
            if model.first == first { close() } else { model.first = first; model.refresh(selectFirst: true) }
            return
        }
        show(first)
    }

    func show(_ first: ClipPickerModel.Group) {
        previous = NSWorkspace.shared.frontmostApplication
        if previous?.bundleIdentifier == Bundle.main.bundleIdentifier { previous = nil }
        caret = ClipPaster.caret()
        let (screen, paper) = WindowPlacer.paper(.clipPicker, size: Self.size, screen: Self.screen(caret: caret), settings: settings)
        model.first = first
        model.query = ""
        model.refusal = ""
        model.needsTrust = settings.clipAutoPaste && !ClipPaster.trusted
        model.plainFirst = settings.clipPlainText
        model.translateOn = translateRow != nil && settings.translateEnabled && settings.translatePickerButton
        model.readOn = readRow != nil && settings.readAloudEnabled && settings.readAloudPickerButton
        model.translation = nil
        model.multiOn = settings.clipMultiSelect
        if !model.multiOn { model.ticks.clear() }
        model.refresh(selectFirst: true)
        model.unfolded = !settings.clipAnimate
        let made = ClipPanel(frame: screen.visibleFrame)
        model.paper = paper
        model.room = screen.visibleFrame.size
        model.moved = { [settings] in WindowPlacer.paperMoved(.clipPicker, paper: $0, room: screen.visibleFrame, settings: settings) }
        let hosting = NSHostingView(rootView: ClipPickerView(model: model))
        hosting.frame = CGRect(origin: .zero, size: screen.visibleFrame.size)
        made.contentView = hosting
        panel = made
        made.makeKeyAndOrderFront(nil)
        trace?("open \(first == .recent ? "history" : "snippets") on \(screen.localizedName), \(model.rows.count) rows, caret \(caret.map { "at \(Int($0.midX)),\(Int($0.midY))" } ?? "unknown")")
        // The keyboard is the sheet's at once; the creature's leap only delays how it looks.
        let frame = screen.visibleFrame
        let wait = settings.clipAnimate && settings.clipHelperEnabled
            ? helper()?.clipHelperCome(paper: paper.offsetBy(dx: frame.minX, dy: frame.maxY - paper.maxY - paper.minY),
                                       centre: CGPoint(x: frame.midX, y: frame.midY)) : nil
        helped = wait != nil
        model.anchor = helped ? .topLeading : .center
        if settings.clipAnimate {
            let unfold = { [weak self] in
                guard let self, self.isUp else { return }
                self.model.unfold(seconds: ClipHelper.unfoldSeconds / self.settings.clipAnimationSpeed)
            }
            if let wait { Task { @MainActor in try? await Task.sleep(for: .seconds(wait)); unfold() } } else { unfold() }
        }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let code = Int(event.keyCode), flags = event.modifierFlags
            let handled = MainActor.assumeIsolated { self?.key(code, flags) ?? false }
            return handled ? nil : event
        }
    }

    /// The screen with the text cursor, else with the front window, else with the pointer.
    static func screen(caret: CGRect?) -> NSScreen {
        let screens = NSScreen.screens
        if let caret, let s = screens.first(where: { $0.frame.contains(CGPoint(x: caret.midX, y: caret.midY)) }) { return s }
        if let window = frontWindow(), let s = screens.max(by: { $0.frame.intersection(window).area < $1.frame.intersection(window).area }),
           s.frame.intersects(window) { return s }
        let pointer = NSEvent.mouseLocation
        return screens.first { $0.frame.contains(pointer) } ?? NSScreen.main ?? screens[0]
    }

    /// The front app's front window, in AppKit's screen points, from the window list (no permission needed).
    static func frontWindow() -> CGRect? {
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier,
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { return nil }
        let top = NSScreen.screens.first?.frame.maxY ?? 0
        for info in list where (info[kCGWindowOwnerPID as String] as? pid_t) == pid && (info[kCGWindowLayer as String] as? Int) == 0 {
            guard let b = info[kCGWindowBounds as String] as? [String: CGFloat], let w = b["Width"], let h = b["Height"],
                  let x = b["X"], let y = b["Y"] else { continue }
            return CGRect(x: x, y: top - y - h, width: w, height: h)
        }
        return nil
    }

    // MARK: Keys

    /// Handles a key pressed on the picker; false lets it through to the search field.
    func key(_ code: Int, _ flags: NSEvent.ModifierFlags) -> Bool {
        let command = flags.contains(.command), option = flags.contains(.option), control = flags.contains(.control)
        switch code {
        case kVK_Escape:
            // A translation open under a row closes first, the picker after.
            if model.translation != nil { model.translation = nil; translating?.cancel() } else { close() }
        case kVK_ANSI_T where command && flags.contains(.shift) && model.translateOn: openTranslationInSheet()
        case kVK_ANSI_T where command && model.translateOn: model.selectedRow.map(toggleTranslation)
        case kVK_Tab where option && model.translation != nil: nextTarget()
        case kVK_ANSI_R where command && model.readOn: model.selectedRow.map(read)
        case kVK_DownArrow: model.step(1)
        case kVK_UpArrow: model.step(-1)
        case kVK_PageDown: model.step(8)
        case kVK_PageUp: model.step(-8)
        case kVK_ANSI_N where control: model.step(1)
        case kVK_ANSI_P where control: model.step(-1)
        case kVK_ANSI_K where command && model.multiOn: model.selectedRow.map(tick)
        case kVK_Return where command && model.multiOn && !model.ticks.isEmpty, kVK_ANSI_KeypadEnter where command && model.multiOn && !model.ticks.isEmpty:
            pasteTicked()
        case kVK_Return, kVK_ANSI_KeypadEnter:
            // With its translation open, ⏎ pastes the translation; ⌥⏎ the original.
            if let row = model.selectedRow, let t = model.translation, t.id == row.id, !option {
                if case .done(let words) = t.state { pasteTranslation(words, from: row) } else { NSSound.beep() }
            } else if let row = model.selectedRow { choose(row, otherWay: option && model.translation?.id != row.id) }
        case kVK_Tab: model.jumpGroup()
        case kVK_ANSI_P where command: model.selectedRow.map(pin)
        case kVK_ANSI_E where command: model.edit()
        case kVK_ANSI_S where command: model.selectedRow.map(accept)
        case kVK_Delete where command || model.query.isEmpty, kVK_ForwardDelete where model.query.isEmpty:
            model.selectedRow.map(forget)
        default:
            if command, let n = Self.digits.firstIndex(of: code), let row = model.numbered(n + 1) {
                choose(row, otherWay: option)
                return true
            }
            return false
        }
        return true
    }

    private static let digits = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5, kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9]

    func pin(_ row: ClipPickerModel.Row) {
        guard row.group == .recent else { NSSound.beep(); return }
        book.togglePin(row.id)
        model.refresh()
        trace?("pin \(row.text)")
    }

    /// Command + S or the row's page with a plus: a suggestion becomes a snippet.
    func accept(_ row: ClipPickerModel.Row) {
        guard row.group == .suggested, let made = suggester?.accept(row.id) else { NSSound.beep(); return }
        model.refresh()
        model.selected = made
        trace?("suggestion added: \(row.title ?? "")")
    }

    /// A copy is forgotten, a suggestion never made again; a snippet is edited in the Snippets window, never deleted
    /// from here by a stray key.
    func forget(_ row: ClipPickerModel.Row) {
        if row.group == .suggested {
            let at = model.rows.firstIndex { $0.id == row.id }
            suggester?.dismiss(row.id)
            model.refresh(keeping: at)
            trace?("suggestion dismissed")
            return
        }
        guard row.group == .recent else { NSSound.beep(); return }
        book.remove(row.id)
        model.refresh(keeping: model.rows.firstIndex { $0.id == row.id })
        trace?("forget \(row.text)")
    }

    // MARK: Ticking rows, pasting them as one

    /// Command + K or the row's box: ticked as the last in turn, or unticked and the rest move up.
    /// A picture has no words to join, so it has no box.
    func tick(_ row: ClipPickerModel.Row) {
        guard model.multiOn, row.tickable else { NSSound.beep(); return }
        model.ticks.toggle(row.id)
        model.refusal = ""
        trace?("tick \(row.title ?? row.text): \(model.ticks.number(of: row.id).map { "number \($0)" } ?? "unticked"), \(model.ticks.count) ticked")
    }

    /// Command + Return or the Paste button: the ticked ones joined in their turn, pasted as one.
    /// A protected snippet among them asks for the one unlock check (unless unlocked already), then joins with its own words.
    func pasteTicked() {
        guard model.multiOn, !model.ticks.isEmpty else { NSSound.beep(); return }
        let ticks = model.ticks
        let separator = settings.clipJoinWith.separator(custom: settings.clipJoinCustom)
        let go: () -> Void = { [weak self] in
            guard let self else { return }
            let gathered = Clipboard.gather(ticks, history: book.history, snippets: book.snippets, separator: separator,
                                            secretWords: { self.book.words(of: $0) })
            guard gathered.joined > 0 else { model.refusal = tr("Nothing ticked has words to paste."); NSSound.beep(); return }
            trace?("paste ticked: \(gathered.joined) joined\(gathered.picturesLeftOut > 0 ? ", \(gathered.picturesLeftOut) pictures left out" : "")")
            if settings.clipClearTicks { model.ticks.clear() }
            paste(ClipPaster.Item(text: gathered.text, secret: gathered.secret), plain: true,
                  label: trCount(gathered.joined, "ticked entry", "ticked entries"))
        }
        let protected = ticks.order.compactMap { book.snippets.snippet($0) }.filter(\.protected)
        // Unlocked a while ago (`clipUnlockFor`), or nothing protected ticked: pasted at once. Otherwise the one check,
        // the same unlock a single protected snippet asks for, then all of them together.
        guard askOwner, !protected.isEmpty, !book.owner.isUnlocked else { go(); return }
        model.checking = true
        model.refusal = ""
        Task { @MainActor in
            let answer = await book.owner.check(tr("paste the protected snippet “%@”", protected.map(\.title).joined(separator: ", ")))
            model.checking = false
            switch answer {
            case .yes: if isUp { go() }
            case .no: trace?("ticked: not checked")
            case .unavailable(let why): trace?("ticked: refused, \(why)"); if isUp { model.refusal = why }
            }
        }
    }

    // MARK: Translating a row

    /// The words a row would be translated from, or nil when it may not be.
    private func words(of row: ClipPickerModel.Row, reading: Bool = false) -> String? {
        guard reading ? row.readable : row.translatable else { return nil }
        switch row.group {
        case .recent: return book.history.clips.first { $0.id == row.id }?.text
        case .snippets: return book.snippets.snippet(row.id).flatMap { $0.protected ? nil : $0.text }
        case .suggested: return nil
        }
    }

    /// ⌘T or the row's button: its translation opens under it, or closes.
    func toggleTranslation(_ row: ClipPickerModel.Row) {
        if model.translation?.id == row.id { model.translation = nil; translating?.cancel(); return }
        model.selected = row.id
        translateSelected(after: nil)
    }

    /// ⌥⇥: the same row into the next language that is on.
    private func nextTarget() {
        guard let t = model.translation, model.selected == t.id else { return }
        translateSelected(after: t.target)
    }

    private func translateSelected(after: Translate.Language?) {
        guard let row = model.selectedRow, let words = words(of: row), let translateRow else { NSSound.beep(); return }
        translating?.cancel()
        model.translation = .init(id: row.id, target: after, state: .waiting)
        trace?("translate row \(row.text.prefix(40))")
        translating = Task { @MainActor [weak self] in
            let (target, result) = await translateRow(words, after)
            guard let self, !Task.isCancelled, self.model.translation?.id == row.id else { return }
            switch result {
            case .success(let text):
                self.model.translation = .init(id: row.id, target: target, state: .done(text))
                self.trace?("row translated into \(target?.code ?? "?"): \(text.prefix(60))")
            case .failure(.cancelled): return
            case .failure(let trouble):
                self.model.translation = .init(id: row.id, target: target, state: .trouble(trouble == .empty ? Translate.Refusal.nothingToTranslate.line : trouble.line))
            }
        }
    }

    /// ⌘R or the row's button: the picker goes, the row's words are read aloud in the Read aloud sheet.
    func read(_ row: ClipPickerModel.Row) {
        guard row.readable, let words = words(of: row, reading: true), let readRow else { NSSound.beep(); return }
        trace?("read row \(row.text.prefix(40))")
        close()
        readRow(words)
    }

    /// ⌘⇧T: the row's words in the Translate sheet; the picker goes.
    private func openTranslationInSheet() {
        guard let row = model.selectedRow, let words = words(of: row), let openInSheet else { NSSound.beep(); return }
        close()
        openInSheet(words)
    }

    /// The translation pasted as plain text into the app that was in front, and kept in the history.
    private func pasteTranslation(_ words: String, from row: ClipPickerModel.Row) {
        paste(ClipPaster.Item(text: words), plain: true, from: row)
        keepInHistory(words, clips: book, settings: settings)
    }

    // MARK: Choosing

    /// Pastes `row`: written to the pasteboard, the panel gone, ⌘V pressed for the app
    /// that was in front. `otherWay` swaps plain text and formatting for this once.
    func choose(_ row: ClipPickerModel.Row, otherWay: Bool = false) {
        let plain = settings.clipPlainText != otherWay
        switch row.group {
        case .recent:
            guard let clip = book.history.clips.first(where: { $0.id == row.id }) else { return }
            let images = clip.kind == .image ? book.imageData(of: clip) : []
            guard clip.kind != .image || !images.isEmpty else {
                // Its files went missing: nothing to paste, so the copy goes too.
                trace?("\(clip.text): its picture is gone")
                NSSound.beep()
                forget(row)
                return
            }
            paste(ClipPaster.Item(text: clip.text, rtf: clip.rtf, files: clip.paths, images: images), plain: plain, from: row)
            book.bump(clip.id)
        case .suggested:
            guard let s = suggester?.suggestions.first(where: { $0.id == row.id }) else { return }
            paste(ClipPaster.Item(text: s.text), plain: true, from: row)
        case .snippets:
            guard let snippet = book.snippets.snippet(row.id) else { return }
            guard snippet.protected else {
                paste(ClipPaster.Item(text: snippet.text), plain: true, from: row)
                return
            }
            // Unlocked a while ago (`clipUnlockFor`): pasted at once, no sheet.
            guard askOwner, !book.owner.isUnlocked else {
                paste(ClipPaster.Item(text: book.words(of: snippet), secret: true), plain: true, from: row)
                return
            }
            // The one check's sheet comes up over the paper; the paste waits for it, the picker stays.
            model.checking = true
            model.refusal = ""
            // From the picker, closing it meanwhile cancels; from the snippet's own shortcut there is none.
            let fromPicker = isUp
            Task { @MainActor in
                let answer = await book.owner.check(tr("paste the protected snippet “%@”", snippet.title))
                model.checking = false
                switch answer {
                case .yes:
                    guard isUp == fromPicker else { return }
                    paste(ClipPaster.Item(text: book.words(of: snippet), secret: true), plain: true, from: row)
                case .no:
                    trace?("protected \(snippet.title): not checked")
                case .unavailable(let why):
                    trace?("protected \(snippet.title): refused, \(why)")
                    if isUp { model.refusal = why } else { ClipToast.show(why, near: caret) }
                }
            }
        }
    }

    /// Pastes a snippet straight from its own shortcut, with no picker.
    func pasteNow(_ snippet: Clipboard.Snippet) {
        previous = NSWorkspace.shared.frontmostApplication
        caret = ClipPaster.caret()
        let row = ClipPickerModel.Row(id: snippet.id, group: .snippets, text: snippet.preview(), detail: "", title: snippet.title,
                                      pinned: false, protected: snippet.protected)
        choose(row)
    }

    private func paste(_ item: ClipPaster.Item, plain: Bool, from row: ClipPickerModel.Row) {
        paste(item, plain: plain, label: row.title ?? row.text)
    }

    private func paste(_ item: ClipPaster.Item, plain: Bool, label: String) {
        // A secret pasted while the last one's put-back still waits: what was there before is the pasteboard from
        // before the first of them, never the earlier secret, and only the latest put-back runs. Anything else
        // pasted replaces the secret on the pasteboard, so the waiting put-back is dropped.
        let before = item.secret ? (putBack?.before ?? ClipPaster.saved(pasteboard)) : []
        putBackTurn += 1
        putBack = item.secret ? (before, putBackTurn) : nil
        let turn = putBackTurn
        ClipPaster.put(item, plain: plain, on: pasteboard)
        watcher()?.ownWrite()
        let started = Date()
        collapse()
        guard settings.clipAutoPaste else { trace?("copied \(label)"); return }
        guard ClipPaster.trusted || !pressKeys else {
            trace?("copied \(label): no Accessibility, press ⌘V")
            ClipToast.show(tr("Copied. Press ⌘V to paste."), near: caret)
            return
        }
        // The front app has its keyboard back once the panel is gone; give it a beat to notice.
        if pressKeys, let previous, !previous.isActive { previous.activate() }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(Self.pasteDelay))
            if pressKeys { ClipPaster.pressPaste() }
            trace?(String(format: "%@ %@ after %.0f ms%@", pressKeys ? "paste" : "would paste", label, Date().timeIntervalSince(started) * 1000,
                          item.secret ? ", concealed" : ""))
            guard item.secret else { return }
            // The secret leaves the pasteboard again, and what was there before comes back.
            try? await Task.sleep(for: .seconds(Self.putBackDelay))
            guard putBack?.turn == turn else { trace?("put-back handed to the next paste"); return }
            putBack = nil
            ClipPaster.restore(before, on: pasteboard)
            watcher()?.ownWrite()
            trace?("pasteboard put back")
        }
    }

    /// Closes with nothing pasted: the sheet folds back to the middle and is gone.
    func close() {
        guard isUp else { return }
        trace?("close")
        collapse(toCaret: false)
    }

    /// The panel goes now; a picture of the paper shrinks into the text cursor (or the middle) on its own.
    private func collapse(toCaret: Bool = true) {
        guard let panel else { return }
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        let paper = model.paper.offsetBy(dx: panel.frame.minX, dy: 0)
        let onScreen = CGRect(x: paper.minX, y: panel.frame.maxY - paper.maxY, width: paper.width, height: paper.height)
        // Into the text cursor; else into the creature's grip, the paper's top-left corner; else the middle.
        let corner = helped ? CGRect(x: onScreen.minX, y: onScreen.maxY, width: 1, height: 1) : nil
        let to = (toCaret ? caret : nil) ?? corner
        let picture = settings.clipAnimate ? snapshotImage() : nil
        let seconds = ClipHelper.collapseSeconds / settings.clipAnimationSpeed
        panel.orderOut(nil)
        self.panel = nil
        if helped { helper()?.clipHelperGoHome(after: picture == nil ? 0 : seconds) }
        helped = false
        guard let picture else { return }
        ClipGhost.fly(picture, from: onScreen, to: to, seconds: seconds)
        trace?(to.map { "collapse into \($0 == corner ? "the creature's corner" : "the caret") at \(Int($0.midX)),\(Int($0.midY))" } ?? "collapse to the middle")
    }

    /// The paper as it looks now.
    private func snapshotImage() -> NSImage? {
        guard let view = panel?.contentView else { return nil }
        let rect = model.paper
        guard let rep = view.bitmapImageRepForCachingDisplay(in: rect) else { return nil }
        view.cacheDisplay(in: rect, to: rep)
        let image = NSImage(size: rect.size)
        image.addRepresentation(rep)
        return image
    }

    /// The paper as a PNG: `--clip-demo --snapshot out.png`.
    func snapshot(to url: URL) throws {
        guard let image = snapshotImage(), let tiff = image.tiffRepresentation,
              let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else { return }
        try png.write(to: url)
    }
}

private extension CGRect {
    var area: CGFloat { isNull ? 0 : width * height }
}

/// Whoever brings the sheet and holds it by its top-left corner: the colony.
@MainActor
protocol ClipHelping: AnyObject {
    /// Sends a creature to hold `paper` (global points); seconds until it is there, nil when nobody can come.
    func clipHelperCome(paper: CGRect, centre: CGPoint) -> Double?
    /// The same, with `wanted` asked first (empty: whoever is nearest the middle).
    func clipHelperCome(paper: CGRect, centre: CGPoint, wanted: String) -> Double?
    /// How the helper holds the sheet while it waits on something.
    func clipHelperMood(_ mood: ClipHelperMood)
    /// Back to its edge, `after` seconds from now.
    func clipHelperGoHome(after: Double)
    var clipHelperPerch: CGPoint? { get }
}

enum ClipHelperMood: Equatable {
    /// `reading`: Read aloud's reader, nodding over the page with a dot running in its bubble.
    case calm, thinking, puzzled, reading
}

/// A borderless, see-through panel over the screen that takes the keyboard
/// without making Ledgelings the active app.
final class ClipPanel: NSPanel {
    init(frame: CGRect) {
        super.init(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isReleasedWhenClosed = false
        level = .popUpMenu
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

/// A picture of the paper flying into a point and fading, in a window that never takes the keyboard.
@MainActor
enum ClipGhost {
    static func fly(_ image: NSImage, from: CGRect, to target: CGRect?, seconds: Double) {
        let window = NSWindow(contentRect: from, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.isReleasedWhenClosed = false
        window.level = .popUpMenu
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        let view = NSImageView(frame: CGRect(origin: .zero, size: from.size))
        view.image = image
        view.imageScaling = .scaleAxesIndependently
        view.wantsLayer = true
        view.layer?.magnificationFilter = .nearest
        view.layer?.minificationFilter = .nearest
        view.autoresizingMask = [.width, .height]
        window.contentView = view
        window.orderFrontRegardless()
        let point = target.map { CGPoint(x: $0.minX, y: $0.midY) } ?? CGPoint(x: from.midX, y: from.midY)
        let end = CGRect(x: point.x - 6, y: point.y - 4, width: 12, height: 9)
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = seconds
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            window.animator().setFrame(end, display: true)
            window.animator().alphaValue = 0.2
        }, completionHandler: { window.close() })
    }
}

/// A one-line note on the paper's pixel box, near the text cursor, gone in two seconds.
@MainActor
enum ClipToast {
    private static var window: NSWindow?

    static func show(_ text: String, near caret: CGRect?) {
        window?.close()
        let label = Text(text).font(Pixel.Font.button).foregroundStyle(PixelBox.rim)
            .padding(.horizontal, 14).padding(.vertical, 10).background(PixelBox(style: .raised)).fixedSize()
        let hosting = NSHostingView(rootView: label)
        let size = hosting.fittingSize
        let screen = ClipPickerController.screen(caret: caret).visibleFrame
        let origin = caret.map { CGPoint(x: $0.minX, y: $0.minY - size.height - 6) }
            ?? CGPoint(x: screen.midX - size.width / 2, y: screen.midY - size.height / 2)
        let made = NSWindow(contentRect: CGRect(origin: origin, size: size), styleMask: [.borderless], backing: .buffered, defer: false)
        made.isOpaque = false
        made.backgroundColor = .clear
        made.ignoresMouseEvents = true
        made.isReleasedWhenClosed = false
        made.level = .popUpMenu
        made.contentView = hosting
        made.orderFrontRegardless()
        window = made
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            if window === made { made.close(); window = nil }
        }
    }
}

// MARK: The model

@MainActor
final class ClipPickerModel: ObservableObject {
    /// `suggested`: texts copied often that could be snippets.
    enum Group { case recent, snippets, suggested }

    struct Row: Identifiable, Equatable {
        let id: UUID
        let group: Group
        /// The words, folded to one line, or dots for a protected snippet.
        let text: String
        /// Where it came from and when, the snippet's folder, or why it is suggested.
        let detail: String
        /// A snippet's title.
        let title: String?
        let pinned: Bool
        let protected: Bool
        /// A picture's few pixels, drawn big and square.
        var thumbnail: NSImage? = nil
        /// A copy of a protected snippet's words: `text` is its mask, the row a shade apart.
        var masked = false
        /// It has words a model may see: text, not a picture, a file, a password or a protected snippet.
        var translatable = false
        /// It may be read aloud: the same rule, and words to say.
        var readable = false
        /// It may be ticked to paste with others: it has words, so anything but a picture.
        var tickable = true
    }

    @Published var query = "" { didSet { if query != oldValue { refresh(selectFirst: true) } } }
    @Published private(set) var rows: [Row] = []
    @Published var selected: UUID?
    @Published var first: Group = .recent
    /// Paste would only copy: no Accessibility permission yet.
    @Published var needsTrust = false
    @Published var plainFirst = false
    /// Waiting for Touch ID.
    @Published var checking = false
    /// Why a protected snippet was refused: no Touch ID to ask. Empty while all is well.
    @Published var refusal = ""
    /// The sheet is open all the way; false while it unfolds.
    @Published var unfolded = true
    /// Counts unfolds finished: the list is put back where it belongs after each.
    @Published private(set) var settled = 0
    /// Where it unfolds from: its top-left corner, held by a creature, or its middle.
    @Published var anchor = UnitPoint.center
    /// Where the paper sits in the panel, in the panel's points from its top-left.
    @Published var paper = CGRect.zero
    /// The panel the paper is drawn in, and where the owner let go of it after a drag.
    var room = CGSize.zero
    var moved: (CGRect) -> Void = { _ in }
    @Published private(set) var counts = (recent: 0, snippets: 0)
    /// Rows get a translate button (⌘T): the translator is on and so is its button.
    @Published var translateOn = false
    /// Rows get a read-aloud button (⌘R): Read aloud is on and so is its button.
    @Published var readOn = false
    /// A row's translation, open under it.
    @Published var translation: RowTranslation?
    /// Rows have a tick box (Command + K) and the ticked ones paste as one (Command + Return).
    @Published var multiOn = false
    /// The rows ticked, in turn; kept while the picker is away, until pasted (or always, with clearing off).
    @Published var ticks = Clipboard.Ticks()

    struct RowTranslation: Equatable {
        enum State: Equatable { case waiting, done(String), trouble(String) }
        let id: UUID
        /// The language it went into; nil while the first answer is on its way.
        let target: Translate.Language?
        let state: State
    }

    var source: () -> (Clipboard.History, Clipboard.SnippetBook) = { (.init(), .init()) }
    var thumbnail: (Clipboard.Clip) -> NSImage? = { _ in nil }
    var suggested: () -> [SnippetSuggest.Suggestion] = { [] }
    var accept: (Row) -> Void = { _ in }
    var dismiss: (Row) -> Void = { _ in }
    var choose: (Row, Bool) -> Void = { _, _ in }
    var close: () -> Void = {}
    var askTrust: () -> Void = {}
    var edit: () -> Void = {}
    var translate: (Row) -> Void = { _ in }
    var openTranslation: () -> Void = {}
    var read: (Row) -> Void = { _ in }
    var tick: (Row) -> Void = { _ in }
    var pasteTicked: () -> Void = {}

    var selectedRow: Row? { rows.first { $0.id == selected } }

    /// Opens the sheet all the way over `seconds`.
    func unfold(seconds: Double) {
        withAnimation(.easeOut(duration: seconds)) { unfolded = true } completion: { [weak self] in self?.settled += 1 }
    }

    /// The rows again, after a search or a change: the first chosen, or the same one kept,
    /// or the one now at `keeping`'s place when that row went.
    func refresh(selectFirst: Bool = false, keeping index: Int? = nil) {
        let (history, snippets) = source()
        let found = Clipboard.search(query, history: history, snippets: snippets)
        let now = Date()
        let recent = found.clips.map { clip in
            let mask = snippets.mask(for: clip)
            return Row(id: clip.id, group: .recent, text: mask ?? clip.preview(90), detail: Self.detail(clip, now: now), title: nil,
                       pinned: clip.pinned, protected: false, thumbnail: thumbnail(clip), masked: mask != nil,
                       translatable: translateOn && Translate.mayTranslate(clip, snippets: snippets),
                       readable: readOn && ReadAloud.refusal(clip, snippets: snippets) == nil, tickable: clip.kind != .image)
        }
        let saved = found.snippets.map { snippet in
            Row(id: snippet.id, group: .snippets, text: snippet.preview(90), detail: snippets.folder(of: snippet.id)?.title ?? "",
                title: snippet.title, pinned: false, protected: snippet.protected,
                translatable: translateOn && Translate.refusal(snippet, snippets: snippets) == nil,
                readable: readOn && ReadAloud.refusal(snippet, snippets: snippets) == nil)
        }
        let offered = SnippetSuggest.search(query, suggested()).map { s in
            Row(id: s.id, group: .suggested, text: Clipboard.oneLine(s.text), detail: s.why, title: s.title, pinned: false, protected: false, tickable: false)
        }
        rows = first == .recent ? recent + saved + offered : saved + offered + recent
        // A tick on a copy forgotten or a snippet deleted goes; one hidden by the search stays.
        let existing = Set(history.clips.filter { $0.kind != .image }.map(\.id) + snippets.all.map(\.snippet.id))
        if ticks.order.contains(where: { !existing.contains($0) }) { ticks.keep(only: existing) }
        counts = (recent.count, saved.count)
        if let index, !rows.isEmpty, selectedRow == nil {
            selected = rows[min(index, rows.count - 1)].id
        } else if selectFirst || selectedRow == nil {
            selected = rows.first(where: { $0.group == first })?.id ?? rows.first?.id
        }
    }

    func step(_ by: Int) {
        guard !rows.isEmpty else { return }
        let at = rows.firstIndex { $0.id == selected } ?? 0
        selected = rows[min(max(at + by, 0), rows.count - 1)].id
    }

    /// ⇥: to the first row of the next group, and from the last one back to the first.
    func jumpGroup() {
        let current = selectedRow?.group ?? first
        let after = rows.lastIndex { $0.group == current }.map { rows[($0 + 1)...] } ?? []
        if let row = after.first ?? rows.first(where: { $0.group != current }) { selected = row.id }
    }

    /// The row wearing number `n` (1–9): the first nine rows.
    func numbered(_ n: Int) -> Row? { rows.indices.contains(n - 1) ? rows[n - 1] : nil }

    /// "Safari · 5 min", "PINNED · Notes · 2 d", "FILES · Finder · now".
    static func detail(_ clip: Clipboard.Clip, now: Date) -> String {
        var parts: [String] = []
        if clip.kind == .files { parts.append(tr("FILES")) }
        if let app = clip.app, !app.isEmpty { parts.append(app) }
        parts.append(ago(clip.copiedAt, now: now))
        return parts.joined(separator: " · ")
    }

    static func ago(_ date: Date, now: Date) -> String {
        let seconds = max(now.timeIntervalSince(date), 0)
        switch seconds {
        case ..<60: return tr("now")
        case ..<3600: return tr("%d min", Int(seconds / 60))
        case ..<86_400: return tr("%d h", Int(seconds / 3600))
        default: return tr("%d d", Int(seconds / 86_400))
        }
    }
}

// MARK: The sheet

struct ClipPickerView: View {
    @ObservedObject var model: ClipPickerModel
    @FocusState private var typing: Bool
    @State private var position = ScrollPosition(edge: .top)

    private static let ink = Color(cgColor: ScreenOverlay.ink)
    private static let softInk = Color(cgColor: ScreenOverlay.softInk)
    private static let faintInk = Color(cgColor: ScreenOverlay.faintInk)
    private static let rowHeight: CGFloat = 36
    /// A row's picture button (read, translate): the same place in every row.
    private static let slot: CGFloat = 26
    /// A copy holding a protected snippet's words: the ink's own violet, faint on the paper.
    static let maskTint = Color(cgColor: ScreenOverlay.softInk).opacity(0.12)

    var body: some View {
        let paper = model.paper
        ZStack(alignment: .topLeading) {
            // Nearly clear, so a click anywhere off the paper reaches the panel and closes it.
            Color.black.opacity(0.001).onTapGesture { model.close() }
            sheet
                .frame(width: paper.width, height: paper.height)
                .paperDrag($model.paper, room: model.room, enabled: model.unfolded) { model.moved($0) }
                .scaleEffect(model.unfolded ? 1 : 0.06, anchor: model.anchor)
                .opacity(model.unfolded ? 1 : 0)
                .offset(x: paper.minX, y: paper.minY)
        }
        .onAppear { typing = true }
    }

    private var sheet: some View {
        let size = model.paper.size
        return ZStack(alignment: .topLeading) {
            NotePaper(width: size.width, height: size.height)
            VStack(alignment: .leading, spacing: 0) {
                PaperTitle(tr("CLIPBOARD")) {
                    Text(tr("%d RECENT · %d SNIPPETS", model.counts.recent, model.counts.snippets))
                        .font(Pixel.Font.hint).foregroundStyle(Self.faintInk).lineLimit(1)
                }
                .padding(.bottom, Look.Space.s)
                field.padding(.bottom, 10)
                list
                footer.padding(.top, 8)
            }
            .padding(.horizontal, 27)
            .padding(.top, 24)
            .padding(.bottom, 20)
            .frame(width: size.width, height: size.height, alignment: .topLeading)
        }
        .contentShape(Rectangle())
        .onTapGesture {}
    }

    private var field: some View {
        // The hint is drawn by hand: a prompt in a panel of an app that is not active
        // came out white and cut off at the top.
        TextField("", text: $model.query)
            .textFieldStyle(.plain)
            .font(Pixel.Font.field)
            .foregroundStyle(Self.ink)
            .focused($typing)
            .background(alignment: .leading) {
                if model.query.isEmpty {
                    Text(tr("search copies and snippets…")).font(Pixel.Font.field).lineLimit(1)
                        .foregroundStyle(Self.faintInk).allowsHitTesting(false)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(PixelBox(style: .well))
    }

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    if model.rows.isEmpty {
                        PaperEmpty(model.query.isEmpty ? tr("Nothing yet: copy something, or add a snippet (⌘E).") : tr("Nothing matches."))
                    }
                    ForEach(Array(model.rows.enumerated()), id: \.element.id) { index, row in
                        if index == 0 || model.rows[index - 1].group != row.group { header(row.group) }
                        line(row, number: index < 9 ? index + 1 : nil).id(row.id)
                        if let t = model.translation, t.id == row.id { translation(t) }
                    }
                }
                .padding(Pixel.px * 2)
                .snapsScrollToPixels()
            }
            .scrollIndicators(.never)
            // In a well, so a row, chosen or long, never reaches the paper's edge.
            .clipped()
            .background(PixelBox(style: .well))
            .scrollPosition($position)
            .onChange(of: model.selected) { _, id in reveal(id, proxy) }
            // The unfold's scale moves the list under it, 1 to 9 points: put it back once open.
            .onChange(of: model.settled) { reveal(model.selected, proxy) }
        }
    }

    /// Brings the chosen row into sight; the first one with the whole top of the list, its heading in full.
    private func reveal(_ id: UUID?, _ proxy: ScrollViewProxy) {
        guard let id else { return }
        if id == model.rows.first?.id { position.scrollTo(edge: .top) } else { proxy.scrollTo(id) }
    }

    /// A row's translation, under it: where it went, the words (or dots, or the trouble), and the sheet.
    private func translation(_ t: ClipPickerModel.RowTranslation) -> some View {
        let words: String, ink: Color
        switch t.state {
        case .waiting: words = "•••"; ink = Self.softInk
        case .done(let text): words = text; ink = PixelBox.rim
        case .trouble(let why): words = why; ink = Self.softInk
        }
        let rtl = t.target?.rightToLeft ?? false
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text(t.target.map { tr("INTO %@ · ⌥⇥ NEXT · ⏎ PASTES IT", $0.title.uppercased()) } ?? tr("TRANSLATING…"))
                    .font(Pixel.Font.hint).foregroundStyle(Self.faintInk).lineLimit(1)
                Spacer()
                TranslateButtonView(button: .openSheet) { model.openTranslation() }
            }
            Text(words).font(Pixel.Font.body).foregroundStyle(ink)
                .lineLimit(4).textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, rtl ? .rightToLeft : .leftToRight)
                .multilineTextAlignment(rtl ? .trailing : .leading)
        }
        .padding(.horizontal, Look.Space.xl).padding(.vertical, 6)
        .background(Rectangle().fill(Self.maskTint))
    }

    private func header(_ group: ClipPickerModel.Group) -> some View {
        Text(group == .recent ? tr("RECENT") : group == .snippets ? tr("SNIPPETS") : tr("SUGGESTED SNIPPETS"))
            .font(Pixel.Font.label).foregroundStyle(Self.softInk)
            .padding(.top, 6).padding(.bottom, 2).padding(.leading, 9)
    }

    private func line(_ row: ClipPickerModel.Row, number: Int?) -> some View {
        let chosen = row.id == model.selected
        return HStack(spacing: 8) {
            if model.multiOn { tickBox(row) }
            Text(number.map { "\($0)" } ?? " ")
                .font(Pixel.Font.hint).foregroundStyle(chosen ? PixelBox.rim : Self.faintInk)
                .frame(width: 12)
            if let thumbnail = row.thumbnail { Self.picture(thumbnail) }
            if row.pinned { Text("▲").font(Pixel.Font.hint).foregroundStyle(PixelBox.rim) }
            if let title = row.title {
                Text(title).font(Pixel.Font.strong).foregroundStyle(PixelBox.rim).lineLimit(1)
                    .truncationMode(.tail).layoutPriority(1)
            }
            Text(row.text).font(row.title == nil ? Pixel.Font.body : Pixel.Font.plain)
                .foregroundStyle(row.title == nil && !row.masked ? PixelBox.rim : Self.softInk).lineLimit(1).truncationMode(.tail)
            Spacer(minLength: 6)
            Text(row.protected ? tr("LOCKED · %@", row.detail) : row.detail)
                .font(Pixel.Font.hint).foregroundStyle(chosen ? PixelBox.rim : Self.faintInk)
                .lineLimit(1).fixedSize()
            if row.group == .suggested {
                suggestionButton(.accept, chosen) { model.accept(row) }
                suggestionButton(.dismiss, chosen) { model.dismiss(row) }
            }
            // Each picture in its own slot, there or not, so the pictures line up row under row.
            if model.readOn && row.group != .suggested { Group {
                if row.readable {
                    Button { model.read(row) } label: { PixelIcon(rows: ReadAloud.Button.readRow.icon).opacity(chosen ? 1 : 0.55) }
                        .buttonStyle(.plain)
                        .modifier(PixelTag(text: ReadAloud.Button.readRow.tooltip))
                        .accessibilityLabel(ReadAloud.Button.readRow.tooltip)
                } else { Color.clear }
            }
            .frame(width: Self.slot) }
            if model.translateOn && row.group != .suggested { Group {
                if row.translatable {
                    Button { model.translate(row) } label: { PixelIcon(rows: Translate.Button.translate.icon).opacity(chosen ? 1 : 0.55) }
                        .buttonStyle(.plain)
                        .modifier(PixelTag(text: Translate.Button.translate.tooltip()))
                        .accessibilityLabel(Translate.Button.translate.tooltip())
                } else { Color.clear }
            }
            .frame(width: Self.slot) }
        }
        .padding(.horizontal, 9)
        .frame(height: Self.rowHeight)
        .background {
            if chosen { PixelBox(style: .chosen) } else if row.masked { Rectangle().fill(Self.maskTint) }
        }
        .contentShape(Rectangle())
        .onHover { if $0 { model.selected = row.id } }
        .onTapGesture { model.choose(row, NSEvent.modifierFlags.contains(.option)) }
    }

    /// Add it to the snippets, or never see it again.
    private func suggestionButton(_ button: SnippetSuggest.Button, _ chosen: Bool, _ act: @escaping () -> Void) -> some View {
        Button(action: act) { PixelIcon(rows: button.icon).opacity(chosen ? 1 : 0.55) }
            .buttonStyle(.plain)
            .modifier(PixelTag(text: button.tooltip))
            .accessibilityLabel(button.tooltip)
            .frame(width: Self.slot)
    }

    /// The row's tick box: empty, or Blocky's orange wearing its turn. A picture has none, its slot kept.
    @ViewBuilder private func tickBox(_ row: ClipPickerModel.Row) -> some View {
        let button = Clipboard.Button.tick
        if row.tickable {
            Button { model.tick(row) } label: {
                if let n = model.ticks.number(of: row.id) {
                    Text(verbatim: String(n)).font(Pixel.Font.hint).foregroundStyle(PixelBox.rim).lineLimit(1).fixedSize()
                        .frame(width: Self.tickSide, height: Self.tickSide).background(PixelBox(style: .chosen))
                } else {
                    PixelIcon(rows: button.icon).frame(width: Self.tickSide, height: Self.tickSide)
                }
            }
            .buttonStyle(.plain)
            .modifier(PixelTag(text: button.tooltip))
            .accessibilityLabel(button.tooltip)
        } else {
            Color.clear.frame(width: Self.tickSide, height: Self.tickSide)
        }
    }

    /// A tick box's side: the icon's 11 pixels at 2 points, a number fitting two digits.
    static let tickSide: CGFloat = 22

    /// A picture's thumbnail, its few pixels drawn big, square and sharp, in a 1-pixel rim like the creatures'.
    static func picture(_ image: NSImage) -> some View {
        let box = CGSize(width: 40, height: rowHeight - 10)
        let scale = min(box.width / max(image.size.width, 1), box.height / max(image.size.height, 1))
        return Image(nsImage: image).interpolation(.none).resizable()
            .frame(width: (image.size.width * scale).rounded(), height: (image.size.height * scale).rounded())
            .padding(1)
            .background(PixelBox.rim)
            .frame(width: box.width + 2)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 6) {
            if model.needsTrust {
                HStack(spacing: Look.Space.s) {
                    Text(tr("To paste for you, Ledgelings needs Accessibility (System Settings › Privacy & Security). Until then it copies; you press ⌘V."))
                        .font(Pixel.Font.hint).foregroundStyle(Self.softInk)
                        .fixedSize(horizontal: false, vertical: true)
                    PixelButton(title: tr("ALLOW…"), small: true, action: model.askTrust).fixedSize()
                }
                .padding(.trailing, Pixel.cornerRoom)
            }
            if !model.refusal.isEmpty {
                Text(model.refusal).font(Pixel.Font.hint).foregroundStyle(PixelBox.rim)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.trailing, Pixel.cornerRoom)
            }
            if model.multiOn && !model.ticks.isEmpty && !model.checking {
                HStack(spacing: Look.Space.s) {
                    PaperHints(Self.tickedHints)
                    pasteTickedButton
                }
            } else {
                PaperHints(hints)
            }
        }
    }

    /// The keys line while some rows are ticked: the tick keys spelled out, then the rest.
    static var tickedHints: String {
        tr("COMMAND + K: TICK  COMMAND + RETURN: PASTE TICKED")
    }

    /// The keys line on a suggestion.
    static var suggestedHints: String { tr("COMMAND + S: ADD TO SNIPPETS  DELETE: NEVER SUGGEST  ⏎ PASTE  ⇥ GROUP  ⎋ CLOSE") }

    private var hints: String {
        if model.checking { return tr("Waiting for Touch ID…") }
        if model.selectedRow?.group == .suggested { return Self.suggestedHints }
        let way = model.plainFirst ? tr("FORMATTED") : tr("PLAIN")
        let keys = model.translateOn && model.readOn ? tr("⏎ PASTE  ⌥⏎ %@  ⌘1–9 PICK  ⇥ GROUP  ⌘T TRANSLATE  ⌘R READ  ⌘P PIN  ⌫ FORGET  ⌘E EDIT  ⎋ CLOSE", way)
            : model.translateOn ? tr("⏎ PASTE  ⌥⏎ %@  ⌘1–9 PICK  ⇥ GROUP  ⌘T TRANSLATE  ⌘P PIN  ⌫ FORGET  ⌘E EDIT  ⎋ CLOSE", way)
            : tr("⏎ PASTE  ⌥⏎ %@  ⌘1–9 PICK  ⇥ GROUP  ⌘P PIN  ⌫ FORGET  ⌘E EDIT  ⎋ CLOSE", way)
        return model.multiOn ? tr("COMMAND + K: TICK") + "  " + keys : keys
    }

    /// Pastes the ticked ones as one: the picture of several lines becoming one, and how many.
    private var pasteTickedButton: some View {
        let button = Clipboard.Button.pasteTicked
        return Button { model.pasteTicked() } label: {
            HStack(spacing: Look.Space.xs) {
                PixelIcon(rows: button.icon)
                Text(tr("PASTE %d", model.ticks.count))
            }
        }
        .buttonStyle(PixelButtonStyle(small: true, chosen: true))
        .fixedSize()
        .modifier(PixelTag(text: button.tooltip))
        .accessibilityLabel(button.tooltip)
        .padding(.trailing, Pixel.cornerRoom)
    }
}
