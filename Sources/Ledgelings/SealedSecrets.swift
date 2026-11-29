import CryptoKit
import Foundation
import Security

/// Secrets sealed with a key that never leaves this Mac's Secure Enclave, kept in
/// `secrets.sealed` beside the chats (`secrets.key` holds the key's wrapped blob,
/// which only this Mac's Secure Enclave can use). Neither file holds a secret as
/// it is: copied to another Mac, or into a backup, they open nothing.
///
/// Why not the login keychain any more: an item there carries a partition list
/// naming the build that saved it. An ad-hoc signed app has no team, so its
/// partition is its code hash (`cdhash:…`), which every rebuild changes; the next
/// build's read put up "Ledgelings wants to use your confidential information…
/// enter the login keychain password", once per item and once per build, and
/// "Always Allow" only lasted until the next build. A fixed designated requirement
/// (which keeps the Accessibility grant) does not change the partition, nor does an
/// item that allows every application: both were measured, a second build still
/// could not read without the dialog (errSecAuthFailed with interaction off).
/// A Secure Enclave key needs no entitlement and no partition, so every build reads
/// with no prompt.
///
/// A secret still in the login keychain from an older build is read there once (the
/// last dialog it costs), sealed here, and removed there. On a Mac without a Secure
/// Enclave everything stays in the login keychain, as before.
struct SealedSecrets: SecretStore {
    enum Sealer: Sendable {
        /// The real one: the private key lives in the Secure Enclave.
        case enclave
        /// For tests: a software key in the same file, the same sealing.
        case software

        var available: Bool { self == .software || SecureEnclave.isAvailable }

        func newKey() throws -> Data {
            switch self {
            case .enclave: try SecureEnclave.P256.KeyAgreement.PrivateKey().dataRepresentation
            case .software: P256.KeyAgreement.PrivateKey().rawRepresentation
            }
        }

        func publicKey(_ key: Data) throws -> P256.KeyAgreement.PublicKey {
            switch self {
            case .enclave: try SecureEnclave.P256.KeyAgreement.PrivateKey(dataRepresentation: key).publicKey
            case .software: try P256.KeyAgreement.PrivateKey(rawRepresentation: key).publicKey
            }
        }

        func agree(_ key: Data, with other: P256.KeyAgreement.PublicKey) throws -> SharedSecret {
            switch self {
            case .enclave: try SecureEnclave.P256.KeyAgreement.PrivateKey(dataRepresentation: key).sharedSecretFromKeyAgreement(with: other)
            case .software: try P256.KeyAgreement.PrivateKey(rawRepresentation: key).sharedSecretFromKeyAgreement(with: other)
            }
        }
    }

    var service: String
    var directory: URL
    var sealer: Sealer
    /// Where secrets lived before: read once, sealed here, removed there. Also the
    /// whole store on a Mac without a Secure Enclave.
    var legacy: (any SecretStore)?

    /// `keychain`: look in the login keychain for what an older build kept there (the app's
    /// stores); off for a store of its own in a scratch folder. `legacy` replaces it in tests.
    init(service: String = "Ledgelings", directory: URL = SpendLedger.defaultDirectory, sealer: Sealer = .enclave,
         keychain: Bool = true, legacy: (any SecretStore)? = nil) {
        self.service = service
        self.directory = directory
        self.sealer = sealer
        self.legacy = legacy ?? (keychain ? Keychain(service: service) : nil)
    }

    var file: URL { directory.appendingPathComponent("secrets.sealed") }
    var keyFile: URL { directory.appendingPathComponent("secrets.key") }

    /// Every store in the process shares the two files: one at a time.
    private static let lock = NSLock()

    func get(_ account: String) -> String? {
        if case .found(let value) = read(account) { return value }
        return nil
    }

    func read(_ account: String) -> SecretRead {
        // A snapshot or a check from a script reads no secret, as the keychain did.
        if ProcessInfo.processInfo.environment["LEDGELINGS_NO_KEYCHAIN"] != nil { return .missing }
        guard sealer.available else { return legacy?.read(account) ?? .missing }
        let sealed: SecretRead? = Self.lock.withLock {
            guard let box = load()[id(account)] else { return nil }
            do { return .found(try open(box, account)) } catch {
                FileHandle.standardError.write(Data("Ledgelings secrets: \(account) cannot be opened: \(error)\n".utf8))
                return .failed(errSecDecode)
            }
        }
        if let sealed { return sealed }
        // Not sealed yet: the keychain, once.
        guard let legacy else { return .missing }
        let old = legacy.read(account)
        if case .found(let value) = old, (try? Self.lock.withLock({ try seal(value, account) })) != nil {
            legacy.set(nil, for: account)
        }
        return old
    }

    func set(_ value: String?, for account: String) {
        guard sealer.available else { legacy?.set(value, for: account); return }
        do {
            try Self.lock.withLock { try seal(value?.isEmpty == false ? value : nil, account) }
            // An older copy in the keychain goes: the words are kept in one place only.
            legacy?.set(nil, for: account)
        } catch {
            FileHandle.standardError.write(Data("Ledgelings secrets: \(account) cannot be sealed: \(error)\n".utf8))
            legacy?.set(value, for: account)
        }
    }

    /// Moves these accounts out of the login keychain now, those not sealed yet: one last
    /// keychain dialog each, all together right after an update rather than one at a
    /// paste over the next days. Returns how many moved.
    @discardableResult
    func adopt(_ accounts: [String]) -> Int {
        guard sealer.available, let legacy,
              ProcessInfo.processInfo.environment["LEDGELINGS_NO_KEYCHAIN"] == nil else { return 0 }
        let sealed = Self.lock.withLock { load() }
        var moved = 0
        for account in accounts where sealed[id(account)] == nil {
            if case .found = read(account) { moved += 1 }
        }
        return moved
    }

    // MARK: Sealing

    /// One store's accounts apart from another's: the service and the account.
    private func id(_ account: String) -> String { "\(service)\n\(account)" }

    /// The box is bound to its account: moved to another one in the file, it no longer opens.
    private func symmetric(_ secret: SharedSecret, _ account: String) -> SymmetricKey {
        secret.hkdfDerivedSymmetricKey(using: SHA256.self, salt: Data("Ledgelings sealed secrets".utf8),
                                       sharedInfo: Data(id(account).utf8), outputByteCount: 32)
    }

    /// A fresh one-off key each time, agreed with the Secure Enclave's: its public half, then AES-GCM.
    private func seal(_ value: String?, _ account: String) throws {
        var all = load()
        if let value {
            let ours = try key()
            let once = P256.KeyAgreement.PrivateKey()
            let secret = try once.sharedSecretFromKeyAgreement(with: try sealer.publicKey(ours))
            let box = try AES.GCM.seal(Data(value.utf8), using: symmetric(secret, account))
            guard let combined = box.combined else { throw CocoaError(.coderInvalidValue) }
            all[id(account)] = (once.publicKey.x963Representation + combined).base64EncodedString()
        } else {
            guard all.removeValue(forKey: id(account)) != nil else { return }
        }
        try write(JSONEncoder().encode(all), to: file)
    }

    private func open(_ box: String, _ account: String) throws -> String {
        guard let data = Data(base64Encoded: box), data.count > 65 else { throw CocoaError(.coderReadCorrupt) }
        let theirs = try P256.KeyAgreement.PublicKey(x963Representation: data.prefix(65))
        let secret = try sealer.agree(try key(), with: theirs)
        let words = try AES.GCM.open(AES.GCM.SealedBox(combined: data.dropFirst(65)), using: symmetric(secret, account))
        return String(decoding: words, as: UTF8.self)
    }

    private func load() -> [String: String] {
        guard let data = try? Data(contentsOf: file) else { return [:] }
        return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
    }

    /// The key's blob, made the first time.
    private func key() throws -> Data {
        if let data = try? Data(contentsOf: keyFile), !data.isEmpty { return data }
        let data = try sealer.newKey()
        try write(data, to: keyFile)
        return data
    }

    /// Readable by this user only.
    private func write(_ data: Data, to url: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}
