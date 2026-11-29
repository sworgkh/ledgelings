import AppKit
import Combine
import LedgelingsCore
import LocalAuthentication

/// How the owner proves it is them before protected snippets unlock.
enum UnlockCheck: String, CaseIterable, Sendable {
    /// One sheet: Touch ID, with "Use Password…" in the same sheet (and the password
    /// alone when Touch ID cannot be asked: no sensor, the lid closed).
    case touchIDOrPassword
    /// Touch ID only; the sheet has no password button.
    case touchID
}

/// The one system sheet that asks who is there: `.deviceOwnerAuthentication` (Touch ID,
/// the password in the same sheet) or `.deviceOwnerAuthenticationWithBiometrics`.
/// Asked once per unlock, never twice in a row: the words themselves are read with
/// no prompt at all (`SealedSecrets`).
enum OwnerCheck {
    enum Answer: Equatable {
        case yes
        /// Cancelled, or the wrong finger.
        case no
        /// It cannot be asked now; the words say why, for the user.
        case unavailable(String)
    }

    static func ask(_ check: UnlockCheck, _ reason: String) async -> Answer {
        let context = LAContext()
        let policy: LAPolicy = check == .touchID ? .deviceOwnerAuthenticationWithBiometrics : .deviceOwnerAuthentication
        // Touch ID only: no "Enter Password" button, which would open a second sheet.
        if check == .touchID { context.localizedFallbackTitle = "" }
        var problem: NSError?
        guard context.canEvaluatePolicy(policy, error: &problem) else { return .unavailable(why(problem?.code)) }
        do {
            return try await context.evaluatePolicy(policy, localizedReason: reason) ? .yes : .no
        } catch let error as LAError where error.code == .biometryLockout {
            return .unavailable(why(error.code.rawValue))
        } catch {
            return .no
        }
    }

    /// Why it cannot be asked, in plain words.
    static func why(_ code: Int?) -> String {
        switch code.flatMap(LAError.Code.init(rawValue:)) {
        case .biometryNotEnrolled: tr("No fingerprint is set up. Add one in System Settings › Touch ID & Password, or let your password unlock protected snippets (Settings › Clipboard).")
        case .biometryLockout: tr("Touch ID is locked after too many tries. Lock the Mac and unlock it with your password, then try again.")
        default: tr("Touch ID is not available (no sensor, or the lid is closed). Let your password unlock protected snippets in Settings › Clipboard.")
        }
    }
}

/// Protected snippets unlock after one check and stay unlocked for `clipUnlockFor`
/// (30 days unless changed; 0 asks every time), even across relaunches and rebuilds:
/// the moment of the last check is kept in the preferences (`clipUnlockedAt`), never
/// the words. **Lock Now** locks them again; with `clipLockOnSleep` so does the Mac
/// locking its screen or going to sleep. Two pastes waiting at once share one sheet.
@MainActor
final class OwnerUnlock: ObservableObject {
    static let savedKey = "clipUnlockedAt"

    /// When the owner was last checked; nil when locked.
    @Published private(set) var unlockedAt: Date?

    private let defaults: UserDefaults
    private let period: () -> TimeInterval
    private let kind: () -> UnlockCheck
    private let lockOnSleep: () -> Bool
    /// The clock and the sheet, replaced in tests.
    var now: () -> Date = Date.init
    var asker: (UnlockCheck, String) async -> OwnerCheck.Answer = { await OwnerCheck.ask($0, $1) }
    private var pending: Task<OwnerCheck.Answer, Never>?
    private var watching: [(NotificationCenter, NSObjectProtocol)] = []

    init(defaults: UserDefaults = .standard, period: @escaping () -> TimeInterval = { TimeInterval(AppSettings.clipUnlockForDefault) },
         kind: @escaping () -> UnlockCheck = { .touchIDOrPassword }, lockOnSleep: @escaping () -> Bool = { false }) {
        self.defaults = defaults
        self.period = period
        self.kind = kind
        self.lockOnSleep = lockOnSleep
        let saved = defaults.object(forKey: Self.savedKey) as? Double
        unlockedAt = saved.map(Date.init(timeIntervalSince1970:))
    }

    /// The app's own: the settings decide.
    convenience init(settings: AppSettings, defaults: UserDefaults = .standard) {
        self.init(defaults: defaults, period: { [weak settings] in TimeInterval(settings?.clipUnlockFor ?? 0) },
                  kind: { [weak settings] in settings?.clipUnlockCheck ?? .touchIDOrPassword },
                  lockOnSleep: { [weak settings] in settings?.clipLockOnSleep ?? false })
    }

    /// Still inside the period since the last check. A clock set back counts as locked.
    var isUnlocked: Bool { unlockedUntil != nil }

    /// When it locks again by itself; nil when locked already.
    var unlockedUntil: Date? {
        guard let unlockedAt, period() > 0 else { return nil }
        let until = unlockedAt.addingTimeInterval(period())
        let now = now()
        return now >= unlockedAt && now < until ? until : nil
    }

    /// `.yes` at once while unlocked; otherwise the one sheet, and a yes unlocks.
    func check(_ reason: String) async -> OwnerCheck.Answer {
        if isUnlocked { return .yes }
        if let pending { return await pending.value }
        let task = Task { await asker(kind(), reason) }
        pending = task
        let answer = await task.value
        pending = nil
        if answer == .yes { remember(now()) }
        return answer
    }

    func lockNow() { remember(nil) }

    /// The Mac locked its screen or is going to sleep.
    func macLockedOrSlept() {
        if lockOnSleep() { lockNow() }
    }

    private func remember(_ date: Date?) {
        unlockedAt = date
        if let date { defaults.set(date.timeIntervalSince1970, forKey: Self.savedKey) } else { defaults.removeObject(forKey: Self.savedKey) }
    }

    /// Listens for the screen locking and the Mac going to sleep.
    func watchTheMac() {
        guard watching.isEmpty else { return }
        let workspace = NSWorkspace.shared.notificationCenter, distributed = DistributedNotificationCenter.default()
        for (center, name) in [(workspace, NSWorkspace.willSleepNotification), (workspace, NSWorkspace.sessionDidResignActiveNotification),
                               (distributed as NotificationCenter, Notification.Name("com.apple.screenIsLocked"))] {
            let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.macLockedOrSlept() }
            }
            watching.append((center, token))
        }
    }
}
