import CryptoKit
import Foundation
import LedgelingsCore

/// TinyASR's language packs on this Mac (§7.13): fetched from Telegram's page on
/// Hugging Face when first wanted, checked against the hash they were published
/// with, unpacked into Application Support › Ledgelings › tinyasr, and removed from Settings.
@MainActor
final class TinyASRPacks: ObservableObject {
    enum State: Equatable {
        case missing
        /// Being fetched, 0 to 1.
        case fetching(Double)
        /// Here, taking this many bytes.
        case ready(Int)
        case failed(String)
    }

    struct Failure: Error, CustomStringConvertible {
        let description: String
    }

    /// Gets one published file, telling how far it is: the network, or a stand-in in the tests.
    typealias Fetch = @Sendable (Dictation.PackFile, @escaping @Sendable (Double) -> Void) async throws -> Data

    static let shared = TinyASRPacks()

    let directory: URL
    private let fetch: Fetch
    @Published private var fetching: [Dictation.Pack: Double] = [:]
    @Published private var failures: [Dictation.Pack: String] = [:]
    /// Goes up when files come or go, so a view looks again.
    @Published private var changes = 0
    private var tasks: [Dictation.Pack: Task<Void, Error>] = [:]

    init(directory: URL = SpendLedger.defaultDirectory.appendingPathComponent("tinyasr", isDirectory: true), fetch: @escaping Fetch = TinyASRPacks.source) {
        self.directory = directory
        self.fetch = fetch
    }

    func url(_ file: Dictation.PackFile) -> URL { directory.appendingPathComponent(file.name) }

    private func isHere(_ file: Dictation.PackFile) -> Bool {
        (try? FileManager.default.attributesOfItem(atPath: url(file).path)[.size] as? Int) == file.unpackedBytes
    }

    func isReady(_ pack: Dictation.Pack) -> Bool { pack.files.allSatisfy(isHere) }

    func state(_ pack: Dictation.Pack) -> State {
        if let part = fetching[pack] { return .fetching(part) }
        if isReady(pack) { return .ready(pack.files.reduce(0) { $0 + $1.unpackedBytes }) }
        return failures[pack].map(State.failed) ?? .missing
    }

    /// What is still to come over the network for `pack`.
    func toFetch(_ pack: Dictation.Pack) -> Int { pack.files.filter { !isHere($0) }.reduce(0) { $0 + $1.bytes } }

    /// Fetches what is missing of `pack`; a second call while it runs waits for the same fetch.
    func get(_ pack: Dictation.Pack) async throws {
        if let running = tasks[pack] { return try await running.value }
        fetching[pack] = 0
        failures[pack] = nil
        let task = Task { try await download(pack) }
        tasks[pack] = task
        defer { tasks[pack] = nil; fetching[pack] = nil; changes += 1 }
        do { try await task.value } catch {
            // Stopped by hand is not a failure to report.
            if !task.isCancelled { failures[pack] = String(describing: error as? Failure ?? Failure(description: error.localizedDescription)) }
            throw error
        }
    }

    func stop(_ pack: Dictation.Pack) { tasks[pack]?.cancel() }

    private func download(_ pack: Dictation.Pack) async throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let wanted = pack.files.filter { !isHere($0) }
        let all = Double(max(wanted.reduce(0) { $0 + $1.bytes }, 1))
        var before = 0.0
        for file in wanted {
            let start = before, share = Double(file.bytes)
            let packed = try await fetch(file) { part in
                Task { @MainActor [weak self] in
                    guard let self, let now = self.fetching[pack] else { return }
                    self.fetching[pack] = max(now, (start + share * part) / all)
                }
            }
            try Task.checkCancellation()
            let target = url(file)
            try await Task.detached { try Self.unpack(packed, of: file).write(to: target, options: .atomic) }.value
            before += share
        }
    }

    /// Takes `pack` off the disk; the voice detector goes with the last one.
    func remove(_ pack: Dictation.Pack) {
        stop(pack)
        failures[pack] = nil
        try? FileManager.default.removeItem(at: url(pack.model))
        if !Dictation.Pack.allCases.contains(where: { FileManager.default.fileExists(atPath: url($0.model).path) }) {
            try? FileManager.default.removeItem(at: url(Dictation.voiceDetector))
        }
        changes += 1
    }

    // MARK: The files

    /// The published bytes, only if they are the published ones, unpacked.
    nonisolated static func unpack(_ packed: Data, of file: Dictation.PackFile) throws -> Data {
        let hash = SHA256.hash(data: packed).map { String(format: "%02x", $0) }.joined()
        guard hash == file.sha256 else { throw Failure(description: tr("%@ is not the file that was published, so it was not kept.", file.name)) }
        let whole = try gunzip(packed)
        guard whole.count == file.unpackedBytes else { throw Failure(description: tr("%@ is not the file that was published, so it was not kept.", file.name)) }
        return whole
    }

    /// A gzip file's contents. Foundation inflates the bare stream, so the header and the 8 bytes after it are taken off.
    nonisolated static func gunzip(_ data: Data) throws -> Data {
        let bytes = [UInt8](data.prefix(4096))
        guard data.count > 18, bytes[0] == 0x1f, bytes[1] == 0x8b, bytes[2] == 8 else { throw Failure(description: "not gzip") }
        let flags = bytes[3]
        var at = 10
        if flags & 4 != 0 { at += 2 + Int(bytes[10]) + Int(bytes[11]) << 8 }
        for flag: UInt8 in [8, 16] where flags & flag != 0 {
            while at < bytes.count, bytes[at] != 0 { at += 1 }
            at += 1
        }
        if flags & 2 != 0 { at += 2 }
        guard at < data.count - 8 else { throw Failure(description: "not gzip") }
        return try (data.subdata(in: data.startIndex + at..<data.endIndex - 8) as NSData).decompressed(using: .zlib) as Data
    }

    /// From Hugging Face; or from the folder `LEDGELINGS_TINYASR_PACKS` names, which holds the same `.gz` files.
    nonisolated static let source: Fetch = { file, progress in
        if let folder = ProcessInfo.processInfo.environment["LEDGELINGS_TINYASR_PACKS"], !folder.isEmpty {
            return try Data(contentsOf: URL(fileURLWithPath: folder).appendingPathComponent(file.name + ".gz"))
        }
        let (place, response) = try await URLSession.shared.download(for: URLRequest(url: file.url, timeoutInterval: 60), delegate: Progress(progress))
        defer { try? FileManager.default.removeItem(at: place) }
        if let code = (response as? HTTPURLResponse)?.statusCode, code != 200 { throw Failure(description: "Hugging Face: \(code)") }
        return try Data(contentsOf: place)
    }

    /// Follows a download's own progress.
    private final class Progress: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
        private let tell: @Sendable (Double) -> Void
        private var watch: NSKeyValueObservation?
        init(_ tell: @escaping @Sendable (Double) -> Void) { self.tell = tell }
        func urlSession(_ session: URLSession, didCreateTask task: URLSessionTask) {
            let tell = tell
            watch = task.progress.observe(\.fractionCompleted) { progress, _ in tell(progress.fractionCompleted) }
        }
    }
}
