import Foundation
import LedgelingsCore

/// TinyASR in this process (§7.13): Telegram's speech recogniser, GPL v3 or later,
/// built from `vendor/tinyasr` by `scripts/build-tinyasr.sh` and put in the app's
/// Frameworks by `make-app.sh`. Loaded when first needed, so a plain `swift build`
/// (and the tests) work without it and say so.
///
/// The models are loaded for one recording and freed after it: that takes a fifth
/// of a second, and nothing stays in memory between two dictations.
final class TinyASR: @unchecked Sendable {
    struct Failure: Error, CustomStringConvertible {
        let description: String
        init(_ description: String) { self.description = description }
    }

    private typealias LoadFile = @convention(c) (UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafeMutablePointer<CChar>, Int) -> OpaquePointer?
    private typealias SetThreads = @convention(c) (OpaquePointer, UInt32) -> Void
    private typealias FileNew = @convention(c) (OpaquePointer, UnsafePointer<CChar>, UInt32, UnsafeMutablePointer<CChar>, Int) -> OpaquePointer?
    private typealias FilePush = @convention(c) (OpaquePointer, UnsafePointer<Float>, Int) -> Void
    private typealias FileNext = @convention(c) (OpaquePointer) -> UnsafePointer<CChar>?
    private typealias OnPointer = @convention(c) (OpaquePointer) -> Void

    private let loadFile: LoadFile, setThreads: SetThreads, free: OnPointer
    private let fileNew: FileNew, filePush: FilePush, fileFinish: OnPointer, fileNext: FileNext, fileFree: OnPointer

    /// The library inside the app, or the one `LEDGELINGS_TINYASR_LIB` names (a build that is not an app).
    static var library: URL? {
        if let path = ProcessInfo.processInfo.environment["LEDGELINGS_TINYASR_LIB"], !path.isEmpty { return URL(fileURLWithPath: path) }
        guard let url = Bundle.main.privateFrameworksURL?.appendingPathComponent("libtinyasr.dylib"),
              FileManager.default.fileExists(atPath: url.path) else { return nil }
        return url
    }

    /// Nil when this build has none inside.
    static let shared: TinyASR? = library.flatMap(TinyASR.init(library:))

    init?(library: URL) {
        guard let handle = dlopen(library.path, RTLD_NOW | RTLD_LOCAL) else {
            FileHandle.standardError.write(Data("Ledgelings TinyASR: \(dlerror().map { String(cString: $0) } ?? "would not load")\n".utf8))
            return nil
        }
        func symbol<T>(_ name: String, _ type: T.Type) -> T? { dlsym(handle, name).map { unsafeBitCast($0, to: type) } }
        guard let loadFile = symbol("tinyasr_load_file", LoadFile.self), let setThreads = symbol("tinyasr_set_threads", SetThreads.self),
              let free = symbol("tinyasr_free", OnPointer.self), let fileNew = symbol("tinyasr_file_new", FileNew.self),
              let filePush = symbol("tinyasr_file_push", FilePush.self), let fileFinish = symbol("tinyasr_file_finish", OnPointer.self),
              let fileNext = symbol("tinyasr_file_next", FileNext.self), let fileFree = symbol("tinyasr_file_free", OnPointer.self) else { return nil }
        self.loadFile = loadFile; self.setThreads = setThreads; self.free = free
        self.fileNew = fileNew; self.filePush = filePush; self.fileFinish = fileFinish; self.fileNext = fileNext; self.fileFree = fileFree
    }

    /// The words in a finished recording, 16 kHz mono. Blocks while it works: call it off the main thread.
    func transcribe(_ samples: [Int16], language: Dictation.DeviceLanguage, model: URL, voiceDetector: URL) throws -> String {
        var why = [CChar](repeating: 0, count: 512)
        func problem() -> Failure { Failure(String(decoding: why.prefix { $0 != 0 }.map(UInt8.init(bitPattern:)), as: UTF8.self)) }
        guard let models = loadFile(model.path, voiceDetector.path, &why, why.count) else { throw problem() }
        defer { free(models) }
        setThreads(models, Self.threads)
        guard let file = fileNew(models, language.code, 0, &why, why.count) else { throw problem() }
        defer { fileFree(file) }
        let sound = samples.map { Float($0) / 32_768 }
        filePush(file, sound, sound.count)
        fileFinish(file)
        var words: [String] = []
        while let piece = fileNext(file) { words += Dictation.deviceWords(String(cString: piece)) }
        return words.joined(separator: " ")
    }

    /// The fast cores, at most four: its own measurements gain nothing past that.
    private static let threads: UInt32 = {
        var cores: Int32 = 0, size = MemoryLayout<Int32>.size
        guard sysctlbyname("hw.perflevel0.physicalcpu", &cores, &size, nil, 0) == 0 else { return 2 }
        return UInt32(min(max(cores, 1), 4))
    }()
}
