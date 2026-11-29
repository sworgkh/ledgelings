import Foundation
import Testing
@testable import LedgelingsCore

/// SPEC §7.11: ticking several rows of the clipboard picker and pasting them as one,
/// in the order they were ticked.
@Suite struct ClipboardTicksTests {
    let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func ticksKeepTheirOrderAndUntickingRenumbersTheRest() {
        let (a, b, c, d) = (UUID(), UUID(), UUID(), UUID())
        var ticks = Clipboard.Ticks()
        for id in [c, a, d, b] { ticks.toggle(id) }
        #expect(ticks.order == [c, a, d, b])
        #expect([c, a, d, b].map { ticks.number(of: $0) } == [1, 2, 3, 4])
        ticks.toggle(a)
        #expect(ticks.number(of: a) == nil)
        #expect([c, d, b].map { ticks.number(of: $0) } == [1, 2, 3], "the ones after it move up")
        ticks.toggle(a)
        #expect(ticks.number(of: a) == 4, "ticked again, it is the last in turn")
        ticks.keep(only: [a, b, c])
        #expect(ticks.order == [c, b, a], "a tick on a row gone goes, the rest keep their turn")
        ticks.clear()
        #expect(ticks.isEmpty && ticks.count == 0)
    }

    @Test func everySeparatorJoins() {
        let words = ["one", "two", "three"]
        let expected: [Clipboard.JoinWith: String] = [.newLine: "one\ntwo\nthree", .space: "one two three", .comma: "one, two, three",
                                                      .nothing: "onetwothree", .custom: "one | two | three"]
        for way in Clipboard.JoinWith.allCases {
            #expect(words.joined(separator: way.separator(custom: " | ")) == expected[way], "\(way)")
        }
        #expect(Clipboard.JoinWith.custom.separator(custom: "\\n--\\n") == "\n--\n", "\\n in my own is a new line")
        #expect(Clipboard.JoinWith.custom.separator(custom: "\\t") == "\t")
        #expect(Clipboard.JoinWith.named("comma") == .comma && Clipboard.JoinWith.named("nonsense") == .newLine)
    }

    @Test func gatheringJoinsInTurnLeavesPicturesOutAndTakesProtectedWordsFromTheSecretStore() {
        var history = Clipboard.History()
        _ = history.add(Clipboard.Clip(text: "first copy", copiedAt: t0))
        _ = history.add(Clipboard.Clip(text: "second copy", copiedAt: t0.addingTimeInterval(1)))
        _ = history.add(.image(Clipboard.Picture(width: 4, height: 4, bytes: 64, digest: "d", types: ["public.png"]), copiedAt: t0.addingTimeInterval(2)))
        var book = Clipboard.SnippetBook()
        let folder = book.addFolder("Work")
        let sig = Clipboard.Snippet(title: "Sig", text: "Best regards")
        var wifi = Clipboard.Snippet(title: "Wi-Fi", protected: true)
        wifi.seal("pixel-perfect-42")
        _ = book.add(sig, to: folder)
        _ = book.add(wifi, to: folder)
        let first = history.clips.first { $0.text == "first copy" }!.id, second = history.clips.first { $0.text == "second copy" }!.id
        let picture = history.clips.first { $0.kind == .image }!.id

        var asked: [String] = []
        let secretWords: (Clipboard.Snippet) -> String = { asked.append($0.title); return $0.protected ? "pixel-perfect-42" : $0.text }
        let gathered = Clipboard.gather(Clipboard.Ticks([second, wifi.id, picture, sig.id, first]), history: history, snippets: book,
                                        separator: "\n", secretWords: secretWords)
        #expect(gathered.text == "second copy\npixel-perfect-42\nBest regards\nfirst copy", "in the order ticked")
        #expect(gathered.joined == 4 && gathered.picturesLeftOut == 1)
        #expect(gathered.secret, "with protected words in it, it is pasted concealed")
        #expect(asked == ["Wi-Fi"], "only the protected one is read from the secret store")
        #expect(wifi.preview() == Clipboard.mask, "the picker still shows its dots")

        let plain = Clipboard.gather(Clipboard.Ticks([first, sig.id, UUID()]), history: history, snippets: book, separator: ", ") { _ in "" }
        #expect(plain.text == "first copy, Best regards" && !plain.secret && plain.joined == 2, "a tick on something gone is skipped")

        _ = history.add(Clipboard.Clip(text: "pixel-perfect-42", copiedAt: t0.addingTimeInterval(3)))
        let copyOfSecret = history.clips.first!.id
        #expect(Clipboard.gather(Clipboard.Ticks([copyOfSecret]), history: history, snippets: book, separator: "") { _ in "" }.secret,
                "a copy of protected words makes the joined text secret too")
        let onlyPictures = Clipboard.gather(Clipboard.Ticks([picture]), history: history, snippets: book, separator: "") { _ in "" }
        #expect(onlyPictures.joined == 0 && onlyPictures.text.isEmpty)
    }

    /// AGENTS rule 4: the tick box and the paste button are pictures, their tags naming their keys in words.
    @Test func everyControlHasItsPictureAndATooltipNamingItsKey() {
        Language.$override.withValue(.english) {
            for button in Clipboard.Button.allCases {
                #expect(button.icon.count == 11 && button.icon.allSatisfy { $0.count == 11 && $0.allSatisfy { ".#".contains($0) } }, "\(button)")
                #expect(button.icon.joined().contains("#"))
                #expect(!button.key.isEmpty && button.tooltip.contains("(\(button.key))"), "\(button)")
                #expect(button.key.hasPrefix("Command + "), "spelled out, no ⌘")
            }
            #expect(Set(Clipboard.Button.allCases.map(\.icon)).count == Clipboard.Button.allCases.count)
        }
        let english = Language.$override.withValue(.english) { Clipboard.Button.allCases.map(\.tooltip) }
        let russian = Language.$override.withValue(.russian) { Clipboard.Button.allCases.map(\.tooltip) }
        #expect(zip(english, russian).allSatisfy { $0 != $1 }, "translated")
    }
}
