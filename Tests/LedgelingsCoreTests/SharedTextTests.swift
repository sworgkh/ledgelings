import Foundation
import Testing
@testable import LedgelingsCore

/// The Windows app speaks the same Russian as this one: everything written in
/// each language here is exported to `Sources/LedgelingsCore/l10n/<code>.json`
/// (`ru.json`), which the Windows build links. This test fails when the file is stale; rerun it with
/// `LEDGELINGS_WRITE_L10N=1` to write it afresh.
@Suite struct SharedTextTests {
    static func file(_ l: Language) -> URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/LedgelingsCore/l10n/\(l.code).json")
    }

    static func letter(_ v: Letters.Voice) -> [String: [String]] {
        ["topics": v.topics, "notes": v.notes, "musings": v.musings, "replies": v.replies]
    }

    static func surf(_ v: Plays.SurfVoice) -> [String: String] {
        ["start": v.start, "wave": v.wave, "wipeout": v.wipeout, "trick": v.trick, "win": v.win, "invite": v.invite, "yes": v.yes, "no": v.no]
    }

    static func export(_ l: Language) -> [String: Any] {
        [
            "language": l.code,
            "strings": Strings.tables[l] ?? [:],
            "script": Script.builtInTexts(l),
            "letters": ["anyone": letter(Letters.anyones(l)), "voices": Letters.voiceSets(l).mapValues(letter)],
            "tea": ["stories": Tea.storyBooks(l), "replies": Tea.replyBooks(l),
                    "anyoneStories": Tea.anyoneStoryBooks(l), "anyoneReplies": Tea.anyoneReplyBooks(l)],
            "complaints": ["anyone": Complaints.anyones(l), "lines": Complaints.lineSets(l)],
            "reminders": ["anyone": Reminders.anyones(l), "notes": Reminders.noteSets(l)],
            "cursorMood": [
                "rewrites": CursorMood.rewrites(l).mapValues { ["good": $0.good, "neutral": $0.neutral] },
                "fitsEveryMood": CursorMood.fitsEveryMood(l).sorted(),
                "notes": ["good": CursorMood.notes(.good)(l), "neutral": CursorMood.notes(.neutral)(l)],
                "agentPhrases": Dictionary(uniqueKeysWithValues: CursorMood.allCases.map { mood in
                    (mood.rawValue, Language.$override.withValue(l) { mood.agentPhrase }) }),
                "complaints": ["good": ["anyone": Complaints.anyones(for: .good)(l), "lines": Complaints.lineSets(for: .good)(l)],
                               "neutral": ["anyone": Complaints.anyones(for: .neutral)(l), "lines": Complaints.lineSets(for: .neutral)(l)]],
                "complaintPrompts": ["good": Complaints.prompts(for: .good)(l), "neutral": Complaints.prompts(for: .neutral)(l)],
            ],
            "hunts": Dictionary(uniqueKeysWithValues: CursorMood.allCases.map { mood in
                (mood.rawValue, ["anyone": Hunts.anyones(for: mood)(l), "lines": Hunts.lineSets(for: mood)(l)] as [String: Any]) }),
            "revenge": Dictionary(uniqueKeysWithValues: CursorMood.allCases.map { mood in
                (mood.rawValue, ["anyone": Revenge.anyones(for: mood)(l), "lines": Revenge.lineSets(for: mood)(l),
                                 "anyoneLastWords": Revenge.anyoneLastWords(for: mood)(l), "lastWords": Revenge.lastWordSets(for: mood)(l),
                                 "prompt": Revenge.prompts(for: mood)(l)] as [String: Any]) }),
            "beds": ["settle": Beds.settleSets(l), "settleAnyone": Beds.settleAnyone(l),
                     "moved": Beds.movedSets(l), "movedAnyone": Beds.movedAnyone(l)],
            "clipHelper": ["lines": ClipHelper.lineSets(l), "anyone": ClipHelper.anyoneLines(l)],
            "dive": ["lines": Dive.lineSets(l), "anyone": Dive.anyoneSets(l)],
            "weather": ["lines": Weather.lineSets(l), "anyone": Weather.anyoneSets(l)],
            "holidayLines": ["lines": Holidays.lineSets(l), "anyone": Holidays.anyoneSets(l)],
            "gang": ["new": Gang.newSets(l), "newAnyone": Gang.newAnyone(l), "gone": Gang.goneSets(l), "goneAnyone": Gang.goneAnyone(l),
                     "back": Gang.backSets(l), "backAnyone": Gang.backAnyone(l), "arrival": Gang.arrivalSets(l),
                     "arrivalAnyone": Gang.arrivalAnyone(l), "backSelfAnyone": Gang.backSelfAnyone(l)],
            "plays": ["start": Plays.startSets(l), "startAnyone": Plays.startAnyone(l),
                      "done": Plays.doneSets(l), "doneAnyone": Plays.doneAnyone(l),
                      "cheer": Plays.cheerSets(l), "cheerAnyone": Plays.cheerAnyone(l)],
            "surf": ["voices": Plays.surfVoiceSets(l).mapValues(surf), "anyone": surf(Plays.surfAnyones(l))],
            "deeds": ["voices": Deeds.voiceSets(l).mapValues { ["invite": $0.invite, "yes": $0.yes, "no": $0.no] },
                      "anyone": ["invite": Deeds.anyones(l).invite, "yes": Deeds.anyones(l).yes, "no": Deeds.anyones(l).no]],
            "holidays": Almanac.holidayNames[l] ?? [:],
            "flowers": Gifts.names(l),
            "prompts": [
                "system": Banter.systemPrompts(l), "line": Banter.linePrompts(l), "reply": Banter.replyPrompts(l),
                "plot": Bonds.plotPrompts(l), "plotSystem": Bonds.plotSystemPrompts(l),
                "planeNote": Letters.notePrompts(l), "planeReply": Letters.replyPrompts(l), "planeMusing": Letters.musingPrompts(l),
                "teaSystem": Tea.systemPrompts(l), "teaStory": Tea.storyPrompts(l), "teaReply": Tea.replyPrompts(l),
                "complaint": Complaints.prompts(l), "reminder": Reminders.notePrompts(l),
                "spriteImage": SpriteKit.imagePrompts(l), "spriteRefine": SpriteKit.refinePrompts(l),
                "spriteRefineSystem": SpriteKit.refineSystems(l),
                "deedMenu": Deeds.menuTexts(l), "deedAnswer": Deeds.answerTexts(l), "deedNote": Deeds.noteTexts(l),
                "diary": Bonds.diaryPrompts(l), "diarySystem": Bonds.diarySystemPrompts(l), "seed": Bonds.seedPrompts(l),
                "play": Plays.linePrompts(l), "playSystem": Plays.lineSystemPrompts(l), "playCheer": Plays.cheerPrompts(l),
                "chatSystem": OwnerChat.systemPrompts(l), "chatMessage": OwnerChat.messagePrompts(l), "chatSummary": OwnerChat.summaryPrompts(l),
            ],
        ]
    }

    @Test func theExportIsUpToDate() throws {
        for language in Language.allCases where language != .english {
            let data = try JSONSerialization.data(withJSONObject: Self.export(language), options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]) + Data("\n".utf8)
            if ProcessInfo.processInfo.environment["LEDGELINGS_WRITE_L10N"] != nil { try data.write(to: Self.file(language)) }
            let saved = try Data(contentsOf: Self.file(language))
            #expect(saved == data, "\(language.code).json is stale: run LEDGELINGS_WRITE_L10N=1 swift test --filter SharedTextTests")
        }
    }
}
