import AppKit
import Foundation
import LedgelingsCore
import Testing
@testable import Ledgelings

/// Productivity tools › Dictation: its settings, its place among the tools, and
/// the creature who holds the microphone.
@MainActor
@Suite(.serialized) struct DictationSettingsTests {
    let name = "ledgelings-dictation-settings-tests"
    static let helloPack = "H4sIAAAAAAAAA8tIzcnJVyhITM4GAMho5XIKAAAA"
    static let helloHash = "96220baa861d0040b41a0004825fbf9375fb963aa2a4fd09e016a732f1166004"

    final class Secrets: SecretStore, @unchecked Sendable {
        func get(_ account: String) -> String? { nil }
        func set(_ value: String?, for account: String) {}
    }

    @Test func theDefaultsAndAChangeSurviveARelaunch() {
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }
        let s = AppSettings(defaults: defaults, keychain: Secrets())
        #expect(s.dictationEnabled && s.dictationShortcutEnabled && s.dictationShortcut == .dictation && !s.dictationHoldToTalk)
        #expect(s.dictationModel == Dictation.defaultModel && s.dictationLanguage == .auto && s.dictationCleanUp)
        #expect(s.dictationMaxSeconds == 120 && !s.dictationPaste && s.dictationCreature && s.dictationHelper.isEmpty)
        #expect(Shortcut.dictation == Shortcut(keyCode: 2, modifiers: [.control, .option]), "⌃⌥D")

        s.dictationEnabled = false; s.dictationShortcutEnabled = false
        s.dictationShortcut = Shortcut(keyCode: 2, modifiers: [.command, .option])
        s.dictationHoldToTalk = true; s.dictationModel = "openai/gpt-audio-mini"; s.dictationLanguage = .russian
        s.dictationCleanUp = false; s.dictationMaxSeconds = 300; s.dictationPaste = true
        s.dictationCreature = false; s.dictationHelper = "Zed"
        let again = AppSettings(defaults: defaults, keychain: Secrets())
        #expect(!again.dictationEnabled && !again.dictationShortcutEnabled && again.dictationShortcut == Shortcut(keyCode: 2, modifiers: [.command, .option]))
        #expect(again.dictationHoldToTalk && again.dictationModel == "openai/gpt-audio-mini" && again.dictationLanguage == .russian)
        #expect(!again.dictationCleanUp && again.dictationMaxSeconds == 300 && again.dictationPaste)
        #expect(!again.dictationCreature && again.dictationHelper == "Zed")

        defaults.set(5000, forKey: "dictationMaxSeconds"); defaults.set("klingon", forKey: "dictationLanguage"); defaults.set(" ", forKey: "dictationModel")
        defaults.set(Shortcut.Modifiers.shift.rawValue, forKey: "dictationShortcutModifiers")
        let clamped = AppSettings(defaults: defaults, keychain: Secrets())
        #expect(clamped.dictationMaxSeconds == 600, "clamped on load")
        #expect(clamped.dictationLanguage == .auto && clamped.dictationModel == Dictation.defaultModel)
        #expect(clamped.dictationShortcut == .dictation, "a shortcut with no Command, Control or Option is the standard one")
        defaults.set(1, forKey: "dictationMaxSeconds")
        #expect(AppSettings(defaults: defaults, keychain: Secrets()).dictationMaxSeconds == 10)
    }

    @Test func whoWritesItDownSurvivesARelaunch() {
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }
        let s = AppSettings(defaults: defaults, keychain: Secrets())
        #expect(s.dictationEngine == .cloud && s.dictationDeviceLanguage == .english, "the cloud model until someone chooses")
        s.dictationEngine = .tinyasr; s.dictationDeviceLanguage = .hebrew
        let again = AppSettings(defaults: defaults, keychain: Secrets())
        #expect(again.dictationEngine == .tinyasr && again.dictationDeviceLanguage == .hebrew)
        #expect(again.dictationLanguage == .auto, "the cloud model keeps its own language")
        defaults.set("whisper", forKey: "dictationEngine"); defaults.set("klingon", forKey: "dictationDeviceLanguage")
        let odd = AppSettings(defaults: defaults, keychain: Secrets())
        #expect(odd.dictationEngine == .cloud && odd.dictationDeviceLanguage == .english)
    }

    @Test func aWrongFileIsRefusedAndNothingIsKept() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ledgelings-packs-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let packs = TinyASRPacks(directory: folder) { _, _ in Data("not the model".utf8) }
        #expect(packs.state(.hebrew) == .missing)
        #expect(packs.toFetch(.hebrew) == 37_799_563 + 1_936_861)
        await #expect(throws: TinyASRPacks.Failure.self) { try await packs.get(.hebrew) }
        guard case .failed(let why) = packs.state(.hebrew) else { Issue.record("no failure told"); return }
        #expect(why.contains("he.tzf"))
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).isEmpty)
    }

    @Test func aFileIsKeptOnlyWithItsHashAndSize() throws {
        // `printf 'hello pack' | gzip -n`
        let packed = Data(base64Encoded: Self.helloPack)!
        let good = Dictation.PackFile(name: "x", bytes: packed.count, sha256: Self.helloHash, unpackedBytes: 10)
        #expect(try TinyASRPacks.unpack(packed, of: good) == Data("hello pack".utf8))
        var other = good; other.sha256 = String(repeating: "0", count: 64)
        #expect(throws: TinyASRPacks.Failure.self) { try TinyASRPacks.unpack(packed, of: other) }
        var short = good; short.unpackedBytes = 11
        #expect(throws: TinyASRPacks.Failure.self) { try TinyASRPacks.unpack(packed, of: short) }
    }

    @Test func theVoiceDetectorGoesWithTheLastPack() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ledgelings-packs-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let packs = TinyASRPacks(directory: folder) { _, _ in Data() }
        // Files of the right size, holding nothing: enough to be counted.
        for file in Dictation.Pack.allCases.map(\.model) + [Dictation.voiceDetector] {
            FileManager.default.createFile(atPath: packs.url(file).path, contents: nil)
            let handle = try FileHandle(forWritingTo: packs.url(file))
            try handle.truncate(atOffset: UInt64(file.unpackedBytes))
            try handle.close()
        }
        #expect(packs.isReady(.englishRussian) && packs.state(.hebrew) == .ready(42_249_722 + 2_204_103))
        packs.remove(.hebrew)
        #expect(packs.state(.hebrew) == .missing && packs.isReady(.englishRussian))
        #expect(packs.toFetch(.hebrew) == 37_799_563, "the detector is still here")
        packs.remove(.englishRussian)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).isEmpty)
    }

    @Test func aboutSaysTheAppIsUnderTheGPLAndWhereTheSourceIs() {
        let text = About.credits
        #expect(text.string.contains("GNU") && text.string.contains("MIT") && text.string.contains("TinyASR"))
        var links: [URL] = []
        text.enumerateAttribute(.link, in: NSRange(location: 0, length: text.length)) { value, _, _ in if let url = value as? URL { links.append(url) } }
        #expect(links.contains(About.source))
    }

    @Test func dictationIsTheFourthTool() {
        #expect(Array(SettingsGroup.tools.pages.dropFirst().prefix(5)) == [.reminders, .clipboard, .clipboardPasting, .screenshots, .dictation])
        #expect(SettingsPage.dictation.title == tr("Dictation"))
    }

    @Test func theMicrophoneIsAPictureTurnedToFaceOut() {
        let image = Colony.picture(Dictation.microphone(bars: 5))
        #expect(image?.width == 18 && image?.height == 14)
        #expect(Set(Colony.microphoneInks.keys) == Set([.outline, .body, .light, .shade, .grille, .lit, .unlit]))
    }
}
