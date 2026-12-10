import AppKit
import Foundation
import LedgelingsCore
import Testing
@testable import Ledgelings

/// Tools › Fatigue meter: its settings, the shortcut, the tile, the outcome a
/// session gets and the check's keys, all headless. Nothing here opens a window.
@MainActor
@Suite(.serialized) struct FatigueSettingsTests {
    let name = "ledgelings-fatigue-settings-tests"

    final class Secrets: SecretStore, @unchecked Sendable {
        func get(_ account: String) -> String? { nil }
        func set(_ value: String?, for account: String) {}
    }

    func fresh() -> (UserDefaults, AppSettings) {
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return (defaults, AppSettings(defaults: defaults, keychain: Secrets()))
    }

    @Test func theDefaultsAndAChangeSurviveARelaunch() {
        let (defaults, s) = fresh()
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(s.fatigueEnabled && !s.fatigueShortcutEnabled && s.fatigueShortcut == .fatigue)
        #expect(GlobalShortcut.spoken(s.fatigueShortcut) == "Control + Option + F" && GlobalShortcut.label(s.fatigueShortcut) == "⌃⌥F")
        #expect(s.fatigueMinutes == 3 && s.fatigueLapseMs == 355 && s.fatigueCalibrationDays == 5 && s.fatigueBaselineSessions == 14)
        #expect(!s.fatigueReminderEnabled && s.fatigueReminderMinute == 9 * 60 && s.fatigueContext)
        #expect(s.fatigueTags == ["alcohol last night", "hard workout", "sick", "stressed"])
        #expect(s.fatigueRules == Fatigue.Rules())

        s.fatigueEnabled = false; s.fatigueShortcutEnabled = true
        s.fatigueShortcut = Shortcut(keyCode: 3, modifiers: [.command, .option])
        s.fatigueMinutes = 5; s.fatigueLapseMs = 400; s.fatigueCalibrationDays = 7; s.fatigueBaselineSessions = 30
        s.fatigueReminderEnabled = true; s.fatigueReminderMinute = 8 * 60 + 30; s.fatigueContext = false
        s.fatigueTags = ["late meeting"]
        let again = AppSettings(defaults: defaults, keychain: Secrets())
        #expect(!again.fatigueEnabled && again.fatigueShortcutEnabled && again.fatigueShortcut == Shortcut(keyCode: 3, modifiers: [.command, .option]))
        #expect(again.fatigueMinutes == 5 && again.fatigueLapseMs == 400 && again.fatigueCalibrationDays == 7 && again.fatigueBaselineSessions == 30)
        #expect(again.fatigueReminderEnabled && again.fatigueReminderMinute == 510 && !again.fatigueContext && again.fatigueTags == ["late meeting"])
    }

    @Test func numbersAreClampedOnLoadAndTagsCleaned() {
        let (defaults, _) = fresh()
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(99, forKey: "fatigueMinutes")
        defaults.set(10, forKey: "fatigueLapseMs")
        defaults.set(0, forKey: "fatigueCalibrationDays")
        defaults.set(1000, forKey: "fatigueBaselineSessions")
        defaults.set(5000, forKey: "fatigueReminderMinute")
        defaults.set(["  sick ", "", "Sick", "a;b"], forKey: "fatigueTags")
        let s = AppSettings(defaults: defaults, keychain: Secrets())
        #expect(s.fatigueMinutes == 10 && s.fatigueLapseMs == 250 && s.fatigueCalibrationDays == 2 && s.fatigueBaselineSessions == 60)
        #expect(s.fatigueReminderMinute == 24 * 60 - 1)
        #expect(s.fatigueTags == ["sick", "a,b"])
    }

    @Test func theShortcutIsFreeAmongOurs() {
        let (defaults, s) = fresh()
        defer { defaults.removePersistentDomain(forName: name) }
        let ours = [s.shortcut, s.clipHistoryShortcut, s.clipSnippetsShortcut, s.shotCaptureShortcut, s.shotFullShortcut, s.shotLastShortcut,
                    s.dictationShortcut, s.toolsScreenShortcut, s.translateShortcut, s.translateClipShortcut, s.readAloudShortcut, s.chatShortcut,
                    s.stopActivityShortcut]
        #expect(!ours.contains(s.fatigueShortcut))
    }

    @Test func theTileHasItsPictureAndPage() {
        #expect(Tools.Tool.fatigue.page == .fatigue && SettingsPage.fatigue.group == .tools)
        #expect(Tools.Tool.fatigue.icon.count == 11 && Tools.Tool.fatigue.icon.allSatisfy { $0.count == 11 })
        #expect(Tools.Tool.fatigue.tooltip(number: 12, shortcut: "⌃⌥F", on: true).contains("⌃⌥F"))
        #expect(SettingsPage.named("fatigue") == .fatigue)
    }

    func session(day: Int, rt: Double, lapses: Int = 1, valid: Bool = true) -> Fatigue.Session {
        var trials = (0..<60).map { Fatigue.Trial(at: Double($0) * 3, rt: rt + Double($0 % 5)) }
        for i in 0..<lapses { trials[i].rt = 420 }
        return Fatigue.Session(started: Date().addingTimeInterval(Double(day - 30) * 86_400), seconds: 180, kss: 4, trials: trials,
                               device: Fatigue.Device(monitor: "Screen", refreshHz: 120, input: .keyboard), invalid: valid ? nil : .focusLost)
    }

    @Test func theOutcomeSaysWhatStandsForAVerdict() {
        let (defaults, s) = fresh()
        defer { defaults.removePersistentDomain(forName: name) }
        let first = session(day: 0, rt: 260)
        let early = FatigueOutcome(first, book: [first], settings: s)
        #expect(early.headline == "DAY 1 OF 5")
        #expect(early.lines.first?.contains("No verdict yet") == true)
        #expect(early.rows.contains { $0.label == "LAPSES (355 MS OR SLOWER)" && $0.value == "1" && $0.usual == nil })

        let past = (0..<10).map { session(day: $0, rt: 260 + Double($0 % 3) * 5) }
        let today = session(day: 20, rt: 262)
        let scored = FatigueOutcome(today, book: past + [today], settings: s)
        #expect(scored.headline == "NORMAL FOR YOU")
        #expect(scored.rows.first?.usual != nil)

        let bad = session(day: 21, rt: 300, valid: false)
        #expect(FatigueOutcome(bad, book: past + [bad], settings: s).headline == "NOT COUNTED")
    }

    @Test func theCheckModelStepsThroughTheQuestions() {
        let model = FatigueCheckModel()
        model.step = .note
        model.advance(contextOn: true)
        #expect(model.step == .context)
        model.stepHours(-0.5)
        #expect(model.context.hoursSlept == 7)
        model.toggle("sick"); model.toggle("stressed"); model.toggle("sick")
        #expect(model.context.tags == ["stressed"])
        model.advance(contextOn: true)
        #expect(model.step == .kss)
        model.advance(contextOn: true)
        #expect(model.step == .kss, "no sleepiness chosen yet")
        model.kss = 5
        model.advance(contextOn: true)
        #expect(model.step == .ready)
        model.back(contextOn: true)
        #expect(model.step == .kss)
        model.step = .note
        model.advance(contextOn: false)
        #expect(model.step == .kss, "without context questions")
    }

    @Test func theKeysAnswerAndAPressBeforeTheTestIsNoPress() {
        let (defaults, s) = fresh()
        defer { defaults.removePersistentDomain(forName: name) }
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("fatigue-keys-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let check = FatigueController(settings: s, book: FatigueBook(directory: dir), colony: { nil })
        check.prepare(screen: nil)
        #expect(check.model.step == .note)
        #expect(check.key(36))                     // ⏎
        #expect(check.model.step == .context && s.fatigueNoteSeen)
        #expect(check.key(18 + 3))                 // 4: quality good
        #expect(check.model.context.sleepQuality == 4)
        #expect(check.key(123))                    // ←
        #expect(check.model.context.hoursSlept == 7)
        _ = check.key(36)
        #expect(check.key(25))                     // 9 on the scale
        #expect(check.model.kss == 9 && check.model.step == .ready)
        // Space on the ready page would start the test; with no window there is none, and nothing is kept.
        #expect(check.handle(.init(isKey: false, timestamp: 1, input: .mouse)) == false)
        #expect(check.book.sessions.isEmpty)
    }
}
