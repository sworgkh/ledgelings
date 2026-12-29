import Foundation
import LedgelingsCore

/// `--snippet-suggest [--dry-run]`: the suggestions from the real history. A copy left out is
/// printed as why and nothing else, so the output can be shown to anybody but the suggestions
/// themselves, which are the owner's words.
@MainActor
enum SnippetSuggestDemo {
    static func run(settings: AppSettings, suggester: SnippetSuggester, dryRun: Bool) async -> Bool {
        let start = Date()
        func log(_ line: String) { FileHandle.standardError.write(Data(String(format: "suggest %6.2f  %@\n", Date().timeIntervalSince(start), line).utf8)) }
        guard settings.clipboardEnabled, settings.snippetSuggestEnabled else { log("off in Settings › Tools › Clipboard"); return false }
        log("the last \(settings.snippetSuggestDays) days, at least \(settings.snippetSuggestMinCount) times, \(settings.snippetSuggestMinLength) characters or more, model \(settings.snippetSuggestModel.rawValue)")
        for skip in suggester.count().skipped { log("skipped: \(skip.label)") }
        suggester.trace = log
        guard let found = await suggester.find(keep: !dryRun) else { log("nothing looked at"); return false }
        log("named by \(found.ranWith?.rawValue ?? "off")\(found.trouble.map { " (no model: \($0))" } ?? "")")
        // The owner's own words: on standard output, apart from the rest.
        for s in found.suggestions { print("suggest \"\(s.title)\" — \(s.why): \(Clipboard.oneLine(s.text))") }
        log("\(found.suggestions.count) suggested\(dryRun ? ", nothing kept" : "")")
        return true
    }
}
