import AppKit
import Combine
import LedgelingsCore

/// Looks through the clipboard history for texts copied again and again and suggests them as
/// snippets, in the picker and in Settings › Tools › Clipboard suggestions (SPEC §7.11.2).
///
/// It runs when asked (*Find snippets now*) and, with the daily run on, once a day while nobody
/// is at the Mac; the owner coming back stops it, and it starts over at the next quiet moment.
/// What it found, and fingerprints of what was dismissed, are in `snippet-suggestions.json`.
@MainActor
final class SnippetSuggester: ObservableObject {
    @Published private(set) var memory: SnippetSuggest.Memory
    @Published private(set) var isLooking = false

    private let settings: AppSettings
    private let book: ClipBook
    private let spend: SpendLedger?
    let file: URL
    private var timer: Timer?
    private var changes: Set<AnyCancellable> = []

    /// Seconds since the last key or mouse move, in any app.
    var idle: () -> TimeInterval = {
        CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
    }
    /// Who may be asked, in turn: the model chosen, then LM Studio when Apple's is not here.
    /// The tests hand in their own.
    var namers: ((SnippetSuggest.Model) async -> Result<LocalNamer, SnippetSuggest.NoModel>)?
    /// Each step, for `--snippet-suggest`. Never a skipped copy's words.
    var trace: ((String) -> Void)?

    init(settings: AppSettings, book: ClipBook, spend: SpendLedger?) {
        self.settings = settings; self.book = book; self.spend = spend
        file = book.store.directory.appendingPathComponent("snippet-suggestions.json")
        memory = Self.load(file) ?? SnippetSuggest.Memory()
        // A copy forgotten, a snippet added or protected: a suggestion may have to go.
        Publishers.Merge(book.$history.map { _ in }, book.$snippets.map { _ in })
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.dropStale() }
            .store(in: &changes)
    }

    /// What to show now: nothing while the feature or the clipboard manager is off.
    var suggestions: [SnippetSuggest.Suggestion] {
        settings.snippetSuggestEnabled && settings.clipboardEnabled ? memory.standing(book.history, book.snippets) : []
    }

    // MARK: Looking

    private var limits: SnippetSuggest.Limits {
        .init(days: settings.snippetSuggestDays, minCount: settings.snippetSuggestMinCount, minLength: settings.snippetSuggestMinLength)
    }

    func count(now: Date = Date()) -> SnippetSuggest.Counted {
        SnippetSuggest.count(book.history, snippets: book.snippets, limits: limits, now: now, known: memory.knows)
    }

    /// Finds them now. `keep` false (`--dry-run`) changes nothing. Returns what was found, or nil when it was stopped.
    @discardableResult
    func find(now: Date = Date(), keep: Bool = true) async -> SnippetSuggest.Memory? {
        guard !isLooking, settings.snippetSuggestEnabled, settings.clipboardEnabled else { return nil }
        isLooking = true
        defer { isLooking = false }
        let counted = count(now: now)
        trace?("counted: \(counted.candidates.count) copied often enough, \(counted.rest) not, \(counted.skipped.count) left out before counting")
        var found = memory
        var trouble: String?, namer: LocalNamer?
        if !counted.candidates.isEmpty { (namer, trouble) = await chooseNamer() }
        do {
            let salted = memory
            let made = try await SnippetSuggest.suggest(counted.candidates, fingerprint: salted.fingerprint, ask: namer?.ask)
            found.suggestions = made.suggestions
            found.ranWith = made.named > 0 ? namer?.model ?? .off : .off
            found.trouble = made.trouble ?? (made.named > 0 ? nil : trouble)
        } catch {
            trace?("stopped: somebody is at the Mac")
            return nil
        }
        found.lastRun = now
        // Dismissed or accepted while it looked: those stay gone.
        let settled = Set(memory.dismissed + memory.accepted)
        found.dismissed = memory.dismissed
        found.accepted = memory.accepted
        found.suggestions.removeAll { $0.keys.contains(where: settled.contains) }
        if keep { memory = found; save() }
        return found
    }

    private func chooseNamer() async -> (LocalNamer?, String?) {
        let wanted: [SnippetSuggest.Model] = switch settings.snippetSuggestModel {
        case .off: []
        case .apple: [.apple, .lmStudio]
        case .lmStudio: [.lmStudio]
        }
        var trouble: String?
        for model in wanted {
            switch await (namers ?? namer)(model) {
            case .success(let namer): trace?("asking \(model.rawValue)"); return (namer, nil)
            case .failure(let none): trace?("not \(model.rawValue): \(none.why)"); trouble = trouble ?? none.why
            }
        }
        return (nil, trouble)
    }

    private func namer(_ model: SnippetSuggest.Model) async -> Result<LocalNamer, SnippetSuggest.NoModel> {
        switch model {
        case .off: return .failure(.init(""))
        case .apple: return LocalNamer.apple()
        case .lmStudio:
            let name = settings.talkModel.trimmingCharacters(in: .whitespaces)
            return await LocalNamer.lmStudio(server: settings.talkServerURL, name: name) { [weak spend] usage in
                await MainActor.run { spend?.record(provider: .lmStudio, model: name, usage: usage, purpose: .snippets) }
            }
        }
    }

    // MARK: Once a day

    /// Looks every minute whether today's search may start.
    func watch() {
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { _ = self?.lookIfQuiet() }
        }
    }

    /// Starts today's search if it is due and nobody is at the Mac; a key or the mouse stops it.
    func lookIfQuiet(now: Date = Date()) -> Task<Void, Never>? {
        guard settings.snippetSuggestEnabled, settings.snippetSuggestDaily, settings.clipboardEnabled, !isLooking,
              SnippetSuggest.isDue(lastRun: memory.lastRun, now: now, idle: idle()) else { return nil }
        let search = Task { @MainActor in _ = await find(now: now) }
        return Task { @MainActor in
            let watch = Task { @MainActor in
                while !Task.isCancelled {
                    if idle() < 1 { search.cancel(); return }
                    try? await Task.sleep(for: .milliseconds(250))
                }
            }
            await search.value
            watch.cancel()
        }
    }

    // MARK: The owner's answer

    /// Into the snippets, at the end of the first folder. Returns the new snippet.
    @discardableResult
    func accept(_ id: UUID) -> UUID? {
        guard let s = memory.suggestions.first(where: { $0.id == id }) else { return nil }
        memory.accept(id)
        save()
        return book.addSnippet(title: s.title, text: s.text)
    }

    /// Gone, and never suggested again.
    func dismiss(_ id: UUID) {
        memory.dismiss(id)
        save()
    }

    func forgetDismissed() {
        memory.dismissed = []
        save()
    }

    /// Who named the last ones and when, or that it has not looked yet.
    var status: String {
        guard let last = memory.lastRun else { return tr("Not looked yet.") }
        let when = last.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened, locale: Locale(identifier: Language.current.code)))
        let how = switch memory.ranWith ?? .off {
        case .off: tr("Counted only, %@.", when)
        case .apple: tr("Counted, then named by Apple's model on this Mac, %@.", when)
        case .lmStudio: tr("Counted, then named by LM Studio on this Mac, %@.", when)
        }
        guard let trouble = memory.trouble, !trouble.isEmpty else { return how }
        return how + " " + tr("No model: %@.", trouble)
    }

    // MARK: File

    /// Suggestions whose copies were all forgotten leave the file too: their words are not kept longer than the history's.
    private func dropStale() {
        let standing = memory.standing(book.history, book.snippets)
        guard standing.count != memory.suggestions.count else { return }
        memory.suggestions = standing
        save()
    }

    private static func load(_ file: URL) -> SnippetSuggest.Memory? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(SnippetSuggest.Memory.self, from: data)
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try encoder.encode(memory).write(to: file, options: .atomic)
        } catch { FileHandle.standardError.write(Data("Ledgelings snippet suggestions: \(error)\n".utf8)) }
    }
}
