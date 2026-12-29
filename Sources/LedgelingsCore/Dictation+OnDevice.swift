import Foundation

/// Dictation written down on the computer itself (§7.13): Telegram's TinyASR, a
/// second engine beside the OpenRouter model. Its library is inside the app; its
/// language packs are not, and are fetched the first time one is wanted.
///
/// Everything here is pure: which engine, which languages, which files make a
/// pack, where they come from and what they must hash to, and the reply read.
extension Dictation {
    /// Who writes the recording down.
    public enum Engine: String, CaseIterable, Sendable {
        /// The OpenRouter model of `dictationModel`: any language, a price each time.
        case cloud
        /// TinyASR on this computer: free, nothing sent, one language at a time.
        case tinyasr

        public var title: String { self == .cloud ? tr("Cloud model") : tr("On device (TinyASR)") }

        /// Where a dictated clip came from, in the clipboard history.
        public var source: String { self == .cloud ? tr("Dictation (cloud)") : tr("Dictation (on device)") }
    }

    /// The languages TinyASR is offered in here. It hears one per recording and
    /// never guesses, so there is no "any".
    public enum DeviceLanguage: String, CaseIterable, Sendable {
        case english, russian, hebrew

        public var code: String {
            switch self {
            case .english: "en"
            case .russian: "ru"
            case .hebrew: "he"
            }
        }

        public var title: String { tr(rawValue.capitalized) }

        public var pack: Pack { self == .hebrew ? .hebrew : .englishRussian }
    }

    /// One file as it is published, gzipped, and as it lies on disk, unpacked.
    public struct PackFile: Equatable, Sendable {
        /// Its name on disk; published with `.gz` after it.
        public var name: String
        public var bytes: Int
        public var sha256: String
        /// Its size once unpacked: a file of any other size is not the whole of it.
        public var unpackedBytes: Int

        public init(name: String, bytes: Int, sha256: String, unpackedBytes: Int) {
            self.name = name; self.bytes = bytes; self.sha256 = sha256; self.unpackedBytes = unpackedBytes
        }

        /// Telegram's page on Hugging Face, at the revision these hashes were read from.
        public var url: URL { URL(string: "https://huggingface.co/TelegramMessenger/TinyASR/resolve/\(Dictation.packRevision)/models/\(name).gz")! }
    }

    static let packRevision = "fd84d0d9d53869464859e521b7e783ddae89f056"

    /// Tells speech from silence; every language needs it.
    public static let voiceDetector = PackFile(name: "silero_vad.onnx", bytes: 1_936_861,
                                               sha256: "4f4fd094f7d05a852d037c5c190c91fd2c0b87047f4f788da63ad7322e7fbc13", unpackedBytes: 2_204_103)

    /// A language pack: what is fetched, kept and removed as one.
    public enum Pack: String, CaseIterable, Sendable {
        case englishRussian = "en-ru-uk", hebrew = "he"

        public var title: String { self == .hebrew ? tr("Hebrew") : tr("English and Russian") }

        public var model: PackFile {
            switch self {
            case .englishRussian: PackFile(name: "en-ru-uk.tzf", bytes: 33_400_935,
                                           sha256: "5215d4e6c90b9c119f1267862d83833ba5b6ea9c28c5df4ebefe4265e26f2f53", unpackedBytes: 38_257_705)
            case .hebrew: PackFile(name: "he.tzf", bytes: 37_799_563,
                                   sha256: "dcda824d137c690816796803af6dfccaab82beb3a1d9387e446803b12aa2d365", unpackedBytes: 42_249_722)
            }
        }

        public var files: [PackFile] { [model, Dictation.voiceDetector] }
    }

    /// "35 MB", in millions of bytes as Finder counts them.
    public static func megabytes(_ bytes: Int) -> String { tr("%@ MB", String(max(Int((Double(bytes) / 1_000_000).rounded()), 1))) }

    /// Extra time it keeps listening after the stop, on device: the last word is
    /// still on its way through the microphone when the key goes down.
    public static let deviceTail = 0.25

    /// The words of one piece of TinyASR's answer: a JSON list of `{"text", "start", "end"}`.
    public static func deviceWords(_ json: String) -> [String] {
        struct Word: Decodable { let text: String }
        return ((try? JSONDecoder().decode([Word].self, from: Data(json.utf8))) ?? []).map(\.text).filter { !$0.isEmpty }
    }

    /// The bubble while TinyASR writes: nobody is asked.
    public static var deviceThinkingBubble: String { tr("Hmm… writing it down myself") }
    /// The bubble when the pack is not here yet; `bytes` still to come.
    public static func fetchingBubble(_ bytes: Int) -> String { tr("I'm fetching the language first, %@. I'll tell you when I can listen.", megabytes(bytes)) }
    public static var packReadyBubble: String { tr("The language is here. Press again and speak.") }
}
