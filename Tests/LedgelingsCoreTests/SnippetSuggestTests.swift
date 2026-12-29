import Foundation
import Testing
@testable import LedgelingsCore

/// Counting what is copied often, with made-up copies, and what a model on this computer may add.
struct SnippetSuggestTests {
    let now = Date(timeIntervalSince1970: 1_798_000_000)
    let utc: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }()

    /// A history built the way the app builds one: copy by copy.
    func history(_ copies: [(text: String, daysAgo: [Double])]) -> Clipboard.History {
        var h = Clipboard.History()
        for (text, at) in copies.flatMap({ c in c.daysAgo.map { (c.text, $0) } }).sorted(by: { $0.1 > $1.1 }) {
            h.add(.init(text: text, copiedAt: now.addingTimeInterval(-at * 86_400)))
        }
        return h
    }

    func count(_ h: Clipboard.History, _ snippets: Clipboard.SnippetBook = .init(), _ limits: SnippetSuggest.Limits = .init(), known: (String) -> Bool = { _ in false }) -> SnippetSuggest.Counted {
        SnippetSuggest.count(h, snippets: snippets, limits: limits, now: now, calendar: utc, known: known)
    }

    @Test func aClipRemembersItsEarlierCopiesAndOldFilesStillRead() throws {
        var h = history([("git fetch origin", [3, 2, 1])])
        #expect(h.clips.count == 1 && h.clips[0].copyTimes.count == 3 && h.clips[0].copyTimes == h.clips[0].copyTimes.sorted())
        for i in 0..<300 { h.add(.init(text: "git fetch origin", copiedAt: now.addingTimeInterval(Double(i)))) }
        #expect(h.clips[0].earlier?.count == Clipboard.copiesCounted, "never without end")
        let old = #"{"id":"6F1B6A52-0C53-4B0E-9C1B-5B8E8F0C7A11","kind":"text","text":"hello","copiedAt":0,"pinned":false}"#
        let clip = try JSONDecoder().decode(Clipboard.Clip.self, from: Data(old.utf8))
        #expect(clip.earlier == nil && clip.copyTimes.count == 1, "a history saved before 0.80 starts counting now")
    }

    @Test func whatIsCopiedOftenIsFoundTheMostDailyFirst() {
        let found = count(history([
            ("git fetch origin && git rebase origin/main", [9, 8, 7, 6, 1]),
            ("12 Herzl Street, Tel Aviv", [2.03, 2.02, 2.01, 2.005, 2.004, 2.003]),
            ("a sentence copied only twice", [3, 1]),
        ]))
        #expect(found.candidates.map(\.text) == ["git fetch origin && git rebase origin/main", "12 Herzl Street, Tel Aviv"], "five days beat six copies in one")
        #expect(found.candidates[0].times.count == 5 && found.candidates[0].days == 8)
        #expect(found.candidates[1].days == 1)
        #expect(found.rest == 1)
    }

    @Test func nearlyTheSameWordsAreCountedTogether() {
        let found = count(history([("Best regards, Dana Levi", [5, 4]), ("best regards,\nDana Levi", [3]), ("  Best regards, Dana Levi.  ", [2])]))
        #expect(found.candidates.count == 1)
        #expect(found.candidates.first?.times.count == 4 && found.candidates.first?.clips.count == 3)
        #expect(found.candidates.first?.text == "Best regards, Dana Levi", "as it was copied most")
        // A command's every sign counts.
        #expect(count(history([("git branch -d old-work", [5, 4]), ("git branch -D old-work", [3])])).candidates.isEmpty)
        #expect(SnippetSuggest.normal("https://example.com/a/") == SnippetSuggest.normal("https://example.com/a"))
        #expect(SnippetSuggest.normal("https://example.com/a") != SnippetSuggest.normal("https://example.com/A"))
    }

    @Test func twoPressesAtOnceAreOneCopyAndTheWindowAndLimitsHold() {
        let second = 1.0 / 86_400
        #expect(count(history([("the weekly report link", [2, 2 - second, 2 - 2 * second])])).candidates.isEmpty)
        let old = history([("the weekly report link", [40, 35, 2])])
        #expect(count(old).candidates.isEmpty && count(old, .init(), .init(days: 60)).candidates.count == 1)
        #expect(count(history([("thanks all", [3, 2])]), .init(), .init(minCount: 2)).candidates.count == 1)
        #expect(count(history([("thanks all", [3, 2, 1])]), .init(), .init(minLength: 11)).skipped == [.tooShort])
    }

    @Test func wordsPicturesFilesAndDocumentsAreLeftOut() {
        var h = history([("internationalization", [3, 2, 1]), ("dana.levi@example.com", [3, 2, 1]), ("https://example.com/board", [3, 2, 1]),
                         (String(repeating: "long ", count: 1000), [3, 2, 1])])
        h.add(.init(kind: .files, text: "/tmp/some file.txt", copiedAt: now))
        h.add(.image(.init(width: 8, height: 8, bytes: 1, digest: "x", types: []), copiedAt: now))
        let found = count(h)
        #expect(Set(found.candidates.map(\.text)) == ["dana.levi@example.com", "https://example.com/board"])
        #expect(found.skipped.filter { $0 == .notText }.count == 2 && found.skipped.contains(.oneWord) && found.skipped.contains(.tooLong))
    }

    /// The rule of the feature: whatever the filter names never comes out of the counting, and so never reaches a model.
    @Test func aSecretCopiedAHundredTimesIsNeverCountedNorAskedAbout() async throws {
        let days = (0..<20).map { Double($0) + 0.5 }
        var copies = SecretFilterTests.secrets.map { ($0.0, days) }
        copies.append(("Thanks, I will have a look today", days))
        let found = count(history(copies), .init(), .init(minCount: 2, minLength: 4))
        #expect(found.candidates.map(\.text) == ["Thanks, I will have a look today"])
        #expect(found.skipped.count == Set(SecretFilterTests.secrets.map(\.0)).count)
        final class Asked: @unchecked Sendable { var all: [String] = [] }
        let asked = Asked()
        _ = try await SnippetSuggest.suggest(found.candidates, fingerprint: { $0 }) { q in asked.all.append(q.system + q.user); return "Quick reply" }
        #expect(asked.all.count == 1)
        for (secret, _) in SecretFilterTests.secrets { #expect(!asked.all[0].contains(secret), "\(secret)") }
    }

    @Test func whatIsASnippetOrProtectedOrDismissedIsNotSuggested() {
        let h = history([("Best regards, Dana Levi", [3, 2, 1]), ("open sesame please", [3, 2, 1]), ("see you at the usual place", [3, 2, 1])])
        var gate = Clipboard.Snippet(title: "Gate", protected: true)
        gate.seal("open sesame please")
        let book = Clipboard.SnippetBook(folders: [.init(title: "Mine", snippets: [.init(title: "Sign", text: "best regards\nDana Levi"), gate])])
        let found = count(h, book)
        #expect(found.candidates.map(\.text) == ["see you at the usual place"])
        #expect(found.skipped == [.secret(.protected)])
        var memory = SnippetSuggest.Memory()
        memory.suggestions = [.init(title: "Place", text: "see you at the usual place", keys: found.candidates[0].keys.map(memory.fingerprint), clips: found.candidates[0].clips, copies: 3, days: 2)]
        #expect(!memory.knows(found.candidates[0].keys[0]))
        memory.dismiss(memory.suggestions[0].id)
        #expect(memory.suggestions.isEmpty)
        #expect(count(h, book, known: memory.knows).candidates.isEmpty, "a dismissed one never comes back")
        #expect(count(history([("See you, at the usual place!", [3, 2, 1])]), book, known: memory.knows).candidates.isEmpty, "nor written a little differently")
        #expect(!"\(memory)".contains("usual"), "its words are not kept")
    }

    @Test func aSuggestionGoesWithItsCopies() {
        var h = history([("see you at the usual place", [3, 2, 1])])
        var memory = SnippetSuggest.Memory()
        memory.suggestions = [.init(title: "Place", text: "see you at the usual place", keys: ["k"], clips: h.clips.map(\.id), copies: 3, days: 2)]
        #expect(memory.standing(h, .init()).count == 1)
        #expect(memory.standing(h, .init(folders: [.init(title: "", snippets: [.init(title: "", text: "See you at the usual place")])])).isEmpty)
        h.clear()
        #expect(memory.standing(h, .init()).isEmpty)
    }

    // MARK: The model's part

    func candidate(_ text: String, _ copies: Int) -> SnippetSuggest.Candidate {
        .init(text: text, keys: [SnippetSuggest.normal(text)], clips: [UUID()], times: (0..<copies).map { now.addingTimeInterval(Double($0) * 86_400 + Double(text.count) * 60) })
    }

    @Test func aModelNamesAndJoinsButNeverWritesTheWords() async throws {
        let all = [candidate("Best regards, Dana Levi", 5), candidate("Best regards, Dana Levi, Pixel", 3), candidate("git push origin main", 4), candidate("git push origin main --force", 3)]
        let made = try await SnippetSuggest.suggest(all, fingerprint: { "#" + $0 }) { q in
            if q.user.hasSuffix("Same?") { return "Yes." }
            return q.user.contains("Best regards") ? "\"E-mail sign-off\"" : "Text:\nI pushed it for you"
        }
        #expect(made.suggestions.map(\.text) == ["Best regards, Dana Levi", "git push origin main", "git push origin main --force"], "commands are never joined, whatever it says")
        #expect(made.suggestions[0].title == "E-mail sign-off" && made.suggestions[0].copies == 8 && made.suggestions[0].keys.count == 2)
        #expect(made.suggestions[1].title == "git push origin main", "an answer that is no name leaves the first words")
        #expect(made.named == 2 && made.trouble == nil)
    }

    @Test func noModelOrOneThatGivesUpStillSuggests() async throws {
        let all = [candidate("https://www.example.com/board/7?tab=all", 3), candidate("Thanks, I will have a look today and write back in the evening", 3)]
        let plain = try await SnippetSuggest.suggest(all, fingerprint: { $0 })
        #expect(plain.suggestions.map(\.title) == ["example.com/board/7", "Thanks, I will have a look today and wr…"] && plain.named == 0)
        final class Calls: @unchecked Sendable { var n = 0 }
        let calls = Calls()
        let gone = try await SnippetSuggest.suggest(all, fingerprint: { $0 }) { _ in calls.n += 1; throw SnippetSuggest.NoModel("not running") }
        #expect(gone.suggestions.count == 2 && gone.trouble == "not running" && calls.n == 1, "asked once, not ten times")
        struct Refused: Error {}
        let refused = try await SnippetSuggest.suggest(all, fingerprint: { $0 }) { q in if q.user.contains("https") { throw Refused() }; return "Quick reply" }
        #expect(refused.suggestions.map(\.title) == ["example.com/board/7", "Quick reply"] && refused.trouble == nil)
        await #expect(throws: CancellationError.self) { try await SnippetSuggest.suggest(all, fingerprint: { $0 }) { _ in throw CancellationError() } }
    }

    @Test func aNameIsShortAndOneLine() {
        #expect(SnippetSuggest.readName("<think>hm\nwell</think>\n**Home address**.") == "Home address")
        for bad in ["", "a", "Text:\nhello", String(repeating: "word ", count: 9), "482913"] { #expect(SnippetSuggest.readName(bad) == nil, "\(bad)") }
    }

    // MARK: Where and when

    @Test func onlyThisComputersAddressesPass() {
        for here in ["http://localhost:1234", "http://127.0.0.1:1234/v1/models", "http://127.8.9.1", "http://[::1]:1234", "http://LOCALHOST:1"] {
            #expect(SnippetSuggest.isThisComputer(URL(string: here)!), "\(here)")
        }
        for away in ["https://openrouter.ai/api/v1", "http://192.168.1.20:1234", "http://my-mac.local:1234", "http://localhost.example.com", "http://127.0.0.1.example.com",
                     "http://127.evil.0.1", "http://localhost@example.com/", "http://0.0.0.0:1234", "ftp://localhost", "file:///localhost"] {
            #expect(!SnippetSuggest.isThisComputer(URL(string: away)!), "\(away)")
        }
    }

    @Test func aLinkedLMStudioIsNotThisComputer() {
        #expect(!SnippetSuggest.isLinkedElsewhere(Data(#"{"status":"offline","issues":["notLoggedIn"],"peers":[],"deviceIdentifier":null,"deviceName":"x"}"#.utf8)))
        #expect(SnippetSuggest.isLinkedElsewhere(Data(#"{"status":"online","peers":[{"deviceName":"tower"}]}"#.utf8)))
        for unclear in ["", "LM Link not running", "{}"] { #expect(SnippetSuggest.isLinkedElsewhere(Data(unclear.utf8)), "no clear answer is a yes") }
    }

    @Test func onceADayAndOnlyWhileNobodyIsThere() {
        let hour = 3600.0
        #expect(SnippetSuggest.isDue(lastRun: nil, now: now, idle: 600, calendar: utc))
        #expect(!SnippetSuggest.isDue(lastRun: nil, now: now, idle: 5, calendar: utc))
        #expect(!SnippetSuggest.isDue(lastRun: now.addingTimeInterval(-60), now: now, idle: 600, calendar: utc))
        #expect(SnippetSuggest.isDue(lastRun: now.addingTimeInterval(-25 * hour), now: now, idle: 600, calendar: utc))
    }

    @Test func theButtonsArePicturesThatSayWhatTheyDoAndTheReasonReads() {
        for language in Language.allCases {
            Language.$override.withValue(language) {
                for button in SnippetSuggest.Button.allCases {
                    #expect(button.icon.count == 11 && button.icon.allSatisfy { $0.count == 11 && $0.allSatisfy { ".#".contains($0) } }, "\(button)")
                    #expect(button.tooltip.contains(button.key) && button.tooltip.count > button.key.count + 5)
                }
            }
        }
        let s = SnippetSuggest.Suggestion(title: "", text: "", keys: [], clips: [], copies: 14, days: 9)
        #expect(Language.$override.withValue(.english) { s.why } == "copied 14 times in 9 days")
        #expect(Language.$override.withValue(.russian) { s.why } == "скопировано 14 раз за 9 дней")
    }

    @Test func lmStudiosCallsHaveTheirOwnLineInCosts() {
        let r = Spend.Record(time: now, provider: "LM Studio", model: "m", usage: .init(promptTokens: 5, completionTokens: 2, cost: 0), purpose: .snippets)
        #expect(Language.$override.withValue(.english) { Spend.summarise([r], now: now).byPurpose.map(\.purpose) } == ["Snippet suggestions"])
    }
}
