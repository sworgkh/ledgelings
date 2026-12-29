import AppKit
import LedgelingsCore
import SwiftUI
import Testing
@testable import Ledgelings

/// The snippet suggestions in the app: their settings, their file, the picker's rows, and that
/// nothing about them can leave this Mac. Every copy and every secret here is made up.
@MainActor
@Suite(.serialized) struct SnippetSuggesterTests {
    typealias Secrets = ClipboardSettingsTests.Secrets
    let name = "ledgelings-snippet-suggest-tests"

    final class Log: @unchecked Sendable {
        private let lock = NSLock()
        private var kept: [String] = []
        func add(_ s: String) { lock.withLock { kept.append(s) } }
        var all: [String] { lock.withLock { kept } }
    }

    struct World {
        let settings: AppSettings, book: ClipBook, suggester: SnippetSuggester, spend: SpendLedger, folder: URL, defaults: UserDefaults
    }

    func world(_ copies: [String: Int] = ["Best regards, Dana Levi": 4, "hunter2hunter2": 9, "4111 1111 1111 1111": 9]) -> World {
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let settings = AppSettings(defaults: defaults, keychain: Secrets())
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("suggest-\(UUID().uuidString)")
        let book = ClipBook(directory: folder, secrets: Secrets())
        for (text, n) in copies { for day in (0..<n).reversed() {
            book.add(.init(text: text, copiedAt: Date().addingTimeInterval(-Double(day) * 86_400 - 60)), limit: 500, days: 0)
        } }
        let spend = SpendLedger(directory: folder)
        let suggester = SnippetSuggester(settings: settings, book: book, spend: spend)
        suggester.namers = { _ in .failure(.init("no model in a test")) }
        return World(settings: settings, book: book, suggester: suggester, spend: spend, folder: folder, defaults: defaults)
    }

    func forget(_ w: World) { w.defaults.removePersistentDomain(forName: name); try? FileManager.default.removeItem(at: w.folder) }

    @Test func theDefaultsAndAChangeSurviveARelaunch() {
        let w = world([:])
        defer { forget(w) }
        let s = w.settings
        #expect(s.snippetSuggestEnabled && s.snippetSuggestDaily && s.snippetSuggestDays == 30 && s.snippetSuggestMinCount == 3)
        #expect(s.snippetSuggestMinLength == 10 && s.snippetSuggestModel == .apple)
        s.snippetSuggestEnabled = false; s.snippetSuggestDaily = false; s.snippetSuggestDays = 14; s.snippetSuggestMinCount = 5
        s.snippetSuggestMinLength = 20; s.snippetSuggestModel = .lmStudio
        let again = AppSettings(defaults: w.defaults, keychain: Secrets())
        #expect(!again.snippetSuggestEnabled && !again.snippetSuggestDaily && again.snippetSuggestDays == 14 && again.snippetSuggestMinCount == 5)
        #expect(again.snippetSuggestMinLength == 20 && again.snippetSuggestModel == .lmStudio)
        w.defaults.set(9999, forKey: "snippetSuggestDays"); w.defaults.set(0, forKey: "snippetSuggestMinCount")
        w.defaults.set(1, forKey: "snippetSuggestMinLength"); w.defaults.set("openRouter", forKey: "snippetSuggestModel")
        let clamped = AppSettings(defaults: w.defaults, keychain: Secrets())
        #expect(clamped.snippetSuggestDays == 365 && clamped.snippetSuggestMinCount == 2 && clamped.snippetSuggestMinLength == 4)
        #expect(clamped.snippetSuggestModel == .apple, "a model on the internet is no choice here")
    }

    @Test func foundAcceptedDismissedAndRemembered() async throws {
        let w = world(["Best regards, Dana Levi": 4, "see you at the usual place": 5, "hunter2hunter2": 9])
        defer { forget(w) }
        #expect(w.suggester.suggestions.isEmpty)
        await w.suggester.find()
        #expect(w.suggester.suggestions.map(\.text) == ["see you at the usual place", "Best regards, Dana Levi"])
        #expect(w.suggester.memory.ranWith == .off && w.suggester.memory.trouble == "no model in a test")
        let made = try #require(w.suggester.accept(w.suggester.suggestions[0].id))
        #expect(w.book.snippets.snippet(made)?.text == "see you at the usual place")
        w.suggester.dismiss(w.suggester.suggestions[0].id)
        await w.suggester.find()
        #expect(w.suggester.suggestions.isEmpty, "one is a snippet, the other was turned down")
        w.book.removeSnippetOrFolder(made)
        // Another launch.
        let again = SnippetSuggester(settings: w.settings, book: w.book, spend: nil)
        again.namers = w.suggester.namers
        await again.find()
        #expect(again.suggestions.isEmpty, "taken once is not offered again, deleted or not")
        let file = try String(contentsOf: again.file, encoding: .utf8)
        #expect(!file.contains("Dana") && !file.contains("hunter"), "the file has no words of what went")
        again.forgetDismissed()
        await again.find()
        #expect(again.suggestions.map(\.text) == ["Best regards, Dana Levi"])
        w.settings.snippetSuggestEnabled = false
        #expect(again.suggestions.isEmpty)
        let off = await again.find()
        #expect(off == nil, "off, it does not look")
    }

    @Test func aDryRunKeepsNothing() async {
        let w = world()
        defer { forget(w) }
        let found = await w.suggester.find(keep: false)
        #expect(found?.suggestions.count == 1 && w.suggester.suggestions.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: w.suggester.file.path))
    }

    @Test func forgettingTheCopiesForgetsTheSuggestion() async throws {
        let w = world()
        defer { forget(w) }
        await w.suggester.find()
        #expect(try String(contentsOf: w.suggester.file, encoding: .utf8).contains("Dana"))
        w.book.clearHistory()
        #expect(w.suggester.suggestions.isEmpty)
        for _ in 0..<100 where !w.suggester.memory.suggestions.isEmpty { try await Task.sleep(for: .milliseconds(20)) }
        #expect(!(try String(contentsOf: w.suggester.file, encoding: .utf8).contains("Dana")), "in the file too")
    }

    // MARK: Nothing leaves this Mac

    /// The cloud brain on, its key there: LM Studio at its own address is all that is ever asked, and no secret is in it.
    @Test func withACloudBrainOnlyThisMacIsAsked() async throws {
        let w = world()
        defer { forget(w) }
        w.settings.brain = .openRouter
        w.settings.openRouterKey = "a-made-up-key"
        w.settings.talkModel = "tiny"
        let log = Log()
        let fetch: LocalNamer.Fetch = { request in
            log.add("\(request.url!.absoluteString) \(String(decoding: request.httpBody ?? Data(), as: UTF8.self)) \(request.allHTTPHeaderFields ?? [:])")
            return Data((request.url!.path.hasSuffix("models") ? #"{"data":[{"id":"tiny"}]}"#
                : #"{"choices":[{"message":{"content":"Sign-off"}}],"usage":{"prompt_tokens":9,"completion_tokens":2}}"#).utf8)
        }
        let spend = w.spend, server = w.settings.talkServerURL
        w.suggester.namers = { model in
            guard model == .lmStudio else { return .failure(.init("not here")) }
            return await LocalNamer.lmStudio(server: server, name: "tiny", fetch: fetch, linked: { false }) { usage in
                await MainActor.run { spend.record(provider: .lmStudio, model: "tiny", usage: usage, purpose: .snippets) }
            }
        }
        await w.suggester.find()
        #expect(w.suggester.suggestions.map(\.title) == ["Sign-off"] && w.suggester.memory.ranWith == .lmStudio)
        #expect(log.all.count == 2 && log.all.allSatisfy { $0.hasPrefix("http://localhost:1234/v1/") }, "\(log.all)")
        for secret in ["hunter2", "4111", "a-made-up-key"] { #expect(!log.all.contains { $0.contains(secret) }) }
        #expect(spend.recent.first?.purpose == "snippets" && spend.recent.first?.usage.cost == 0)
    }

    @Test func anotherComputersLMStudioIsRefusedBeforeItIsAsked() async {
        let log = Log()
        let fetch: LocalNamer.Fetch = { log.add($0.url!.absoluteString); return Data(#"{"data":[{"id":"tiny"}]}"#.utf8) }
        for away in ["https://openrouter.ai/api", "http://192.168.1.20:1234", "http://tower.local:1234"] {
            guard case .failure = await LocalNamer.lmStudio(server: URL(string: away), name: "tiny", fetch: fetch, linked: { false }, used: { _ in }) else { Issue.record("\(away)"); continue }
        }
        #expect(log.all.isEmpty)
        let here = URL(string: "http://127.0.0.1:1234")
        guard case .failure = await LocalNamer.lmStudio(server: here, name: "tiny", fetch: fetch, linked: { true }, used: { _ in }) else { Issue.record("linked to another machine"); return }
        guard case .failure = await LocalNamer.lmStudio(server: here, name: "other", fetch: fetch, linked: { false }, used: { _ in }) else { Issue.record("a model it lacks"); return }
        #expect(log.all.allSatisfy { $0 == "http://127.0.0.1:1234/v1/models" }, "nothing but the list of its models")
    }

    @Test func theOnlyWayOutRefusesAnyOtherAddressProxyAndRedirect() async throws {
        await #expect(throws: LocalNamer.NotHere.self) { try await LocalNamer.fetchHere(URLRequest(url: URL(string: "https://openrouter.ai/api/v1/models")!)) }
        #expect(LocalNamer.straight().connectionProxyDictionary?.isEmpty == true)
        let away = URL(string: "https://example.com/")!
        let task = URLSession.shared.dataTask(with: away)      // never started
        let moved = HTTPURLResponse(url: away, statusCode: 307, httpVersion: nil, headerFields: nil)!
        let next = await LocalNamer.NoRedirects().urlSession(.shared, task: task, willPerformHTTPRedirection: moved, newRequest: URLRequest(url: away))
        #expect(next == nil)
    }

    /// The code itself: none of the feature's files names a way to the internet. Whoever adds one meets this test first.
    @Test func theFeaturesFilesNameNoCloud() throws {
        let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../Sources").standardizedFileURL
        let files = ["LedgelingsCore/SecretFilter.swift", "LedgelingsCore/SnippetSuggest.swift", "Ledgelings/LocalNamer.swift",
                     "Ledgelings/SnippetSuggester.swift", "Ledgelings/SnippetSuggestSettingsRows.swift", "Ledgelings/SnippetSuggestDemo.swift"]
        for file in files {
            let code = try String(contentsOf: sources.appendingPathComponent(file), encoding: .utf8)
                .components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }.joined(separator: "\n")
            for way in ["openRouter", "OpenRouter", "chatClient(", "refineClient(", "URLSession.shared", "PrivateCloudCompute", "NWConnection", "https://", "Translator", "SpeechClient"] {
                #expect(!code.contains(way), "\(file) has \(way)")
            }
            if file != "Ledgelings/LocalNamer.swift" { #expect(!code.contains("URLSession") && !code.contains("URLRequest"), "\(file): requests are LocalNamer's alone") }
        }
    }

    // MARK: Once a day

    @Test func theDailyLookStopsWhenSomebodyComesBackAndLeavesTheDayOpen() async throws {
        let w = world()
        defer { forget(w) }
        final class Seat: @unchecked Sendable { var idle = 5.0 }
        let seat = Seat()
        w.suggester.idle = { seat.idle }
        #expect(w.suggester.lookIfQuiet() == nil, "somebody is typing")
        seat.idle = 600
        w.settings.snippetSuggestDaily = false
        #expect(w.suggester.lookIfQuiet() == nil)
        w.settings.snippetSuggestDaily = true
        w.suggester.namers = { _ in .success(LocalNamer(model: .apple) { _ in
            seat.idle = 0      // a key is pressed while the model thinks
            try await Task.sleep(for: .seconds(60))
            return "Too late"
        }) }
        await w.suggester.lookIfQuiet()?.value
        #expect(w.suggester.memory.lastRun == nil && w.suggester.suggestions.isEmpty && !w.suggester.isLooking)
        seat.idle = 600
        w.suggester.namers = { _ in .success(LocalNamer(model: .apple) { _ in "Sign-off" }) }
        await w.suggester.lookIfQuiet()?.value
        #expect(w.suggester.suggestions.map(\.title) == ["Sign-off"])
        #expect(w.suggester.lookIfQuiet() == nil, "once a day")
    }

    // MARK: The picker

    @Test func thePickerShowsThemUnderTheSnippetsAndItsKeysAnswer() async throws {
        let w = world(["Best regards, Dana Levi": 4, "see you at the usual place": 5])
        defer { forget(w) }
        w.book.addSnippet(title: "Mine", text: "my own snippet")
        await w.suggester.find()
        let picker = ClipPickerController(settings: w.settings, book: w.book, watcher: { nil }, editSnippets: {})
        let board = NSPasteboard(name: .init("ledgelings-suggest-tests"))
        defer { board.releaseGlobally() }
        picker.pasteboard = board
        picker.pressKeys = false
        picker.suggester = w.suggester
        let model = picker.model
        model.first = .snippets
        model.refresh(selectFirst: true)
        #expect(model.rows.map(\.group) == [.snippets, .suggested, .suggested, .recent, .recent])
        #expect(model.rows[1].detail == w.suggester.suggestions[0].why && !model.rows[1].tickable)
        model.jumpGroup()
        #expect(model.selectedRow?.group == .suggested)
        model.jumpGroup()
        #expect(model.selectedRow?.group == .recent)
        model.jumpGroup()
        #expect(model.selectedRow?.group == .snippets, "round again")
        model.selected = model.rows[1].id
        #expect(picker.key(1, [.command]), "Command + S")
        #expect(w.book.snippets.all.map(\.snippet.text) == ["my own snippet", "see you at the usual place"])
        #expect(model.rows.map(\.group) == [.snippets, .snippets, .suggested, .recent, .recent])
        let last = try #require(model.rows.first { $0.group == .suggested })
        picker.choose(last)
        #expect(board.string(forType: .string) == "Best regards, Dana Levi", "chosen, it pastes like any row")
        model.selected = last.id
        #expect(picker.key(51, []), "Delete")
        #expect(!model.rows.contains { $0.group == .suggested } && w.suggester.memory.dismissed.count == 1)
        #expect(w.book.history.clips.count == 2, "only the suggestion went, not the copy")
        model.query = "usual"
        #expect(model.rows.count == 2)
    }

    @Test func aSuggestedRowsButtonsAndHintsFit() {
        for language in Language.allCases {
            Language.$override.withValue(language) {
                let width = ClipPickerController.size.width - 54 - Pixel.cornerRoom
                #expect(Pixel.textWidth(ClipPickerView.suggestedHints, size: 10) <= width * 2 * 0.95, "two lines of keys at most")
            }
        }
    }

    // MARK: How it looks

    /// Drawn off every screen; `LEDGELINGS_SUGGEST_SHOTS=<folder>` keeps the pictures.
    /// All in one turn, in `language` for this test alone: the app's own language is every other test's too.
    private func draw(_ view: () -> some View, _ size: CGSize, _ language: Language, _ shot: String) throws -> NSView {
      try Language.$override.withValue(language) {
        let window = NSWindow(contentRect: OffScreen.frame(width: size.width, height: size.height), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let hosting = NSHostingView(rootView: view())
        hosting.frame = CGRect(origin: .zero, size: size)
        window.contentView = hosting
        window.orderFrontRegardless()
        defer { window.close() }
        hosting.layoutSubtreeIfNeeded()
        hosting.displayIfNeeded()
        if let folder = ProcessInfo.processInfo.environment["LEDGELINGS_SUGGEST_SHOTS"], let rep = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) {
            hosting.cacheDisplay(in: hosting.bounds, to: rep)
            try rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: folder).appendingPathComponent(shot + ".png"))
        }
        return hosting
      }
    }

    @Test func theClipboardPageFitsWithItsSuggestionsAndThePickerShowsThem() async throws {
        for language in Language.allCases {
            let w = world(["Best regards,\nDana Levi\nPixel Works": 9, "git fetch origin && git rebase origin/main": 14, "12 Herzl Street, apt. 4, Tel Aviv 6350671": 5,
                           "Thanks, I will have a look today": 4, "https://example.com/team/board": 6])
            defer { forget(w) }
            let names = ["Best": "E-mail signature", "git": "Update my branch", "Herzl": "Home address", "Thanks": "Quick reply", "https": "Team board"]
            w.suggester.namers = { _ in .success(LocalNamer(model: .apple) { q in names.first { q.user.contains($0.key) }?.value ?? "" }) }
            w.book.addSnippet(title: "Standup", text: "Yesterday, today, blockers:")
            await w.suggester.find()
            w.suggester.dismiss(w.suggester.suggestions.last!.id)
            #expect(w.suggester.suggestions.count == 4)
            let library = SpriteLibrary()
            let page = { ClipboardSettingsView(settings: w.settings, clips: w.book, library: library, editSnippets: {}, suggester: w.suggester)
                .background(Color(nsColor: .windowBackgroundColor)) }
            // The window less its sidebar and the page's title line.
            let root = try draw(page, CGSize(width: Look.settingsSize.width - Look.sidebarWidth - 1, height: Look.settingsSize.height - 32), language, "page-\(language.code)")
            var columns = 0
            func walk(_ v: NSView) {
                if let s = v as? NSScrollView, let doc = s.documentView, s.frame.height > Look.settingsSize.height / 2 {
                    columns += 1
                    #expect(doc.frame.height <= s.contentView.frame.height, "\(language.code): a column scrolls by \(doc.frame.height - s.contentView.frame.height)")
                }
                v.subviews.forEach(walk)
            }
            walk(root)
            #expect(columns == 2)

            let model = ClipPickerModel()
            model.source = { (w.book.history, w.book.snippets) }
            model.suggested = { w.suggester.suggestions }
            model.first = .snippets
            model.translateOn = true; model.readOn = true; model.multiOn = true
            model.paper = CGRect(origin: CGPoint(x: 20, y: 20), size: ClipPickerController.size)
            Language.$override.withValue(language) { model.refresh(selectFirst: true) }
            model.jumpGroup()
            _ = try draw({ ClipPickerView(model: model) }, CGSize(width: 640, height: 524), language, "picker-\(language.code)")
        }
    }
}
