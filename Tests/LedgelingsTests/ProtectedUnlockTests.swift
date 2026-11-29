import Foundation
import Testing
@testable import Ledgelings

/// Protected snippets: one check unlocks them for `clipUnlockFor`, Lock Now and the Mac
/// sleeping lock them again; their words are sealed, read with no prompt, and moved
/// out of the keychain once.
@MainActor
@Suite(.serialized) struct ProtectedUnlockTests {
    let name = "ledgelings-protected-unlock-tests"

    final class Sheets { var count = 0; var kinds: [UnlockCheck] = []; var answer = OwnerCheck.Answer.yes }

    func fresh() -> UserDefaults {
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    func gate(_ defaults: UserDefaults, period: TimeInterval, kind: UnlockCheck = .touchIDOrPassword, onSleep: Bool = false,
              clock: @escaping () -> Date) -> (OwnerUnlock, Sheets) {
        let sheets = Sheets()
        let owner = OwnerUnlock(defaults: defaults, period: { period }, kind: { kind }, lockOnSleep: { onSleep })
        owner.now = clock
        owner.asker = { kind, _ in sheets.count += 1; sheets.kinds.append(kind); return sheets.answer }
        return (owner, sheets)
    }

    @Test func insideThePeriodNoSheetAfterItOneAgain() async {
        let defaults = fresh(); defer { defaults.removePersistentDomain(forName: name) }
        var now = Date(timeIntervalSince1970: 1_800_000_000)
        let (owner, sheets) = gate(defaults, period: 30 * 86_400) { now }
        #expect(!owner.isUnlocked)
        #expect(await owner.check("paste") == .yes && sheets.count == 1)
        now += 29 * 86_400
        #expect(owner.isUnlocked)
        #expect(await owner.check("paste") == .yes && sheets.count == 1)
        now += 2 * 86_400
        #expect(!owner.isUnlocked)
        #expect(await owner.check("paste") == .yes && sheets.count == 2)
        #expect(sheets.kinds == [.touchIDOrPassword, .touchIDOrPassword])
    }

    @Test func everyTimeAlwaysAsks() async {
        let defaults = fresh(); defer { defaults.removePersistentDomain(forName: name) }
        let (owner, sheets) = gate(defaults, period: 0, kind: .touchID) { Date() }
        for _ in 0..<3 { _ = await owner.check("paste") }
        #expect(sheets.count == 3 && sheets.kinds.allSatisfy { $0 == .touchID })
        #expect(!owner.isUnlocked)
    }

    @Test func aNoOrACancelUnlocksNothing() async {
        let defaults = fresh(); defer { defaults.removePersistentDomain(forName: name) }
        let (owner, sheets) = gate(defaults, period: 3600) { Date() }
        sheets.answer = .no
        #expect(await owner.check("paste") == .no && !owner.isUnlocked)
        sheets.answer = .unavailable("no sensor")
        #expect(await owner.check("paste") == .unavailable("no sensor") && !owner.isUnlocked)
    }

    @Test func lockNowAsksAgain() async {
        let defaults = fresh(); defer { defaults.removePersistentDomain(forName: name) }
        let (owner, sheets) = gate(defaults, period: 3600) { Date() }
        _ = await owner.check("paste")
        owner.lockNow()
        #expect(!owner.isUnlocked && owner.unlockedUntil == nil)
        _ = await owner.check("paste")
        #expect(sheets.count == 2)
    }

    @Test func theMacSleepingLocksOnlyWhenAsked() async {
        let defaults = fresh(); defer { defaults.removePersistentDomain(forName: name) }
        let (staysOpen, _) = gate(defaults, period: 3600) { Date() }
        _ = await staysOpen.check("paste")
        staysOpen.macLockedOrSlept()
        #expect(staysOpen.isUnlocked)
        let (locks, _) = gate(defaults, period: 3600, onSleep: true) { Date() }
        #expect(locks.isUnlocked) // the same moment, read back from the preferences
        locks.macLockedOrSlept()
        #expect(!locks.isUnlocked)
    }

    @Test func theUnlockSurvivesARelaunchAndAShorterPeriodAppliesAtOnce() async {
        let defaults = fresh(); defer { defaults.removePersistentDomain(forName: name) }
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let (owner, _) = gate(defaults, period: 7 * 86_400) { start }
        _ = await owner.check("paste")
        let (relaunched, sheets) = gate(defaults, period: 7 * 86_400) { start + 86_400 }
        #expect(relaunched.isUnlocked && relaunched.unlockedUntil == start + 7 * 86_400)
        #expect(await relaunched.check("paste") == .yes && sheets.count == 0)
        let (shorter, _) = gate(defaults, period: 3600) { start + 86_400 }
        #expect(!shorter.isUnlocked)
        let (clockBack, _) = gate(defaults, period: 7 * 86_400) { start - 60 }
        #expect(!clockBack.isUnlocked)
    }

    @Test func twoPastesWaitingShareOneSheet() async {
        let defaults = fresh(); defer { defaults.removePersistentDomain(forName: name) }
        let sheets = Sheets()
        let owner = OwnerUnlock(defaults: defaults, period: { 0 })
        owner.asker = { _, _ in
            sheets.count += 1
            try? await Task.sleep(for: .milliseconds(100))
            return .yes
        }
        async let first = owner.check("paste")
        async let second = owner.check("paste")
        let answers = await [first, second]
        #expect(answers == [.yes, .yes] && sheets.count == 1)
    }

    @Test func theSettingsDefaultClampAndSurviveARelaunch() {
        let defaults = fresh(); defer { defaults.removePersistentDomain(forName: name) }
        let s = AppSettings(defaults: defaults, keychain: SettingsTests.SpyStore())
        #expect(s.clipUnlockFor == 30 * 86_400 && s.clipUnlockCheck == .touchIDOrPassword && !s.clipLockOnSleep)
        s.clipUnlockFor = 0; s.clipUnlockCheck = .touchID; s.clipLockOnSleep = true
        let again = AppSettings(defaults: defaults, keychain: SettingsTests.SpyStore())
        #expect(again.clipUnlockFor == 0 && again.clipUnlockCheck == .touchID && again.clipLockOnSleep)
        defaults.set(365 * 86_400, forKey: "clipUnlockFor"); defaults.set("retina", forKey: "clipUnlockCheck")
        let clamped = AppSettings(defaults: defaults, keychain: SettingsTests.SpyStore())
        #expect(clamped.clipUnlockFor == 90 * 86_400 && clamped.clipUnlockCheck == .touchIDOrPassword)
        #expect(AppSettings.clipUnlockForChoices.allSatisfy(AppSettings.clipUnlockForRange.contains))
        #expect(AppSettings.clipUnlockForChoices.contains(AppSettings.clipUnlockForDefault))
    }

    // MARK: Sealed secrets

    final class OldKeychain: SecretStore, @unchecked Sendable {
        var items: [String: String] = [:]
        var reads = 0
        func get(_ account: String) -> String? { items[account] }
        func set(_ value: String?, for account: String) { items[account] = value?.isEmpty == false ? value : nil }
        func read(_ account: String) -> SecretRead { reads += 1; return items[account].map(SecretRead.found) ?? .missing }
    }

    func folder() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("sealed-\(UUID().uuidString)") }

    @Test func aSecretIsSealedNotWrittenAsItIs() throws {
        let dir = folder(); defer { try? FileManager.default.removeItem(at: dir) }
        let store = SealedSecrets(service: "Ledgelings Snippets", directory: dir, sealer: .software, keychain: false)
        store.set("pixel-perfect-42", for: "wifi")
        #expect(store.get("wifi") == "pixel-perfect-42")
        let file = try Data(contentsOf: store.file)
        #expect(!String(decoding: file, as: UTF8.self).contains("pixel-perfect-42"))
        let mode = try FileManager.default.attributesOfItem(atPath: store.file.path)[.posixPermissions] as? Int
        #expect(mode == 0o600)
        // Another build is another process with the same files: it reads with no keychain at all.
        let nextBuild = SealedSecrets(service: "Ledgelings Snippets", directory: dir, sealer: .software, keychain: false)
        #expect(nextBuild.read("wifi") == .found("pixel-perfect-42"))
        // Services stay apart; an empty value removes it.
        #expect(SealedSecrets(service: "Ledgelings", directory: dir, sealer: .software, keychain: false).read("wifi") == .missing)
        store.set("", for: "wifi")
        #expect(store.read("wifi") == .missing)
    }

    @Test func aBoxMovedToAnotherAccountDoesNotOpen() throws {
        let dir = folder(); defer { try? FileManager.default.removeItem(at: dir) }
        let store = SealedSecrets(service: "S", directory: dir, sealer: .software, keychain: false)
        store.set("one", for: "a")
        var all = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: store.file))
        all["S\nb"] = all["S\na"]
        try JSONEncoder().encode(all).write(to: store.file)
        #expect(store.read("b") == .failed(errSecDecode))
    }

    @Test func anOldKeychainSecretMovesOverOnce() {
        let dir = folder(); defer { try? FileManager.default.removeItem(at: dir) }
        let old = OldKeychain()
        old.items["openRouterKey"] = "sk-or-old"
        let store = SealedSecrets(service: "Ledgelings", directory: dir, sealer: .software, legacy: old)
        #expect(store.read("openRouterKey") == .found("sk-or-old"))
        #expect(old.items["openRouterKey"] == nil && old.reads == 1)
        #expect(store.read("openRouterKey") == .found("sk-or-old") && old.reads == 1)
        // A new value never lands in the keychain.
        store.set("sk-or-new", for: "openRouterKey")
        #expect(old.items.isEmpty && store.get("openRouterKey") == "sk-or-new")
    }

    @Test func adoptMovesOnlyWhatIsNotSealedYet() {
        let dir = folder(); defer { try? FileManager.default.removeItem(at: dir) }
        let old = OldKeychain()
        old.items = ["snippet.a": "one", "snippet.b": "two"]
        let store = SealedSecrets(service: "Ledgelings Snippets", directory: dir, sealer: .software, legacy: old)
        store.set("three", for: "snippet.c")
        #expect(store.adopt(["snippet.a", "snippet.b", "snippet.c", "snippet.gone"]) == 2)
        #expect(old.items.isEmpty && old.reads == 3)
        #expect(store.adopt(["snippet.a", "snippet.b", "snippet.c"]) == 0 && old.reads == 3)
        #expect(store.get("snippet.a") == "one" && store.get("snippet.b") == "two" && store.get("snippet.c") == "three")
    }

    @Test func theRealSecureEnclaveSealsAndOpens() throws {
        guard SealedSecrets.Sealer.enclave.available else { return }
        let dir = folder(); defer { try? FileManager.default.removeItem(at: dir) }
        let store = SealedSecrets(service: "Ledgelings.tests", directory: dir, sealer: .enclave, keychain: false)
        store.set("sk-or-enclave", for: "k")
        #expect(SealedSecrets(service: "Ledgelings.tests", directory: dir, sealer: .enclave, keychain: false).get("k") == "sk-or-enclave")
    }
}
