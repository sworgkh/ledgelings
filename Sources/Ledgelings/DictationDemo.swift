import AVFoundation
import AppKit
import LedgelingsCore

/// Dictation on the real pipeline, from a script.
///
/// `--mic-check` says whether this build may use the microphone and records a
/// second and a half, printing how loud it was: a refused or dead microphone
/// hears nothing. Started from a terminal it borrows the terminal's permission;
/// `open build/Ledgelings.app --stderr /dev/stdout --args --mic-check` asks for the app's own.
///
/// `--dictate-demo [--model id]` has the Mac say a test line into a file, turns
/// it into the 16 kHz WAV the microphone would give, and sends it through the
/// real call to the chosen model (or `--model`), with the creature on screen.
/// It checks the words land on the clipboard and in the history, prints each
/// step with its time and the price, then puts the clipboard and the history
/// back. Exit 1 if anything is wrong. It needs the OpenRouter key.
///
/// `--dictate-demo --engine tinyasr` does the same on this Mac, with no key and no
/// price: the Mac says a line in English, Russian and Hebrew, each fetched first if
/// its pack is not here, and TinyASR writes each down.
@MainActor
enum DictationDemo {
    static let line = "Please send me the quarterly report by Friday, and book the meeting room for ten thirty."
    /// Words the transcript must hold, any case, for the demo to pass.
    static let expected = ["send", "report", "friday", "meeting", "room"]

    /// TinyASR's lines: who says each, and the words that must come back.
    static let deviceLines: [(language: Dictation.DeviceLanguage, voice: String, line: String, expected: [String])] = [
        (.english, "Samantha", line, expected),
        (.russian, "Milena", "Пожалуйста, пришли мне отчёт до пятницы и забронируй переговорную на утро.", ["пришли", "отчёт", "пятницы", "переговорную"]),
        (.hebrew, "Carmit", "בבקשה תשלח לי את הדוח עד יום שישי, ותזמין את חדר הישיבות לבוקר.", ["תשלח", "הדוח", "שישי", "הישיבות"]),
    ]

    static func check() async -> Bool {
        func log(_ line: String) { FileHandle.standardError.write(Data("mic \(line)\n".utf8)) }
        let permission = DictationRecorder.permission
        log("microphone \(permission == .granted ? "granted" : permission == .notAsked ? "not asked yet" : "NOT granted to this build")")
        log("device: \(DictationRecorder.microphoneName ?? "none")")
        if permission == .notAsked {
            log("asking…")
            log(await DictationRecorder.askForPermission() ? "allowed" : "refused")
        }
        guard DictationRecorder.permission == .granted else { return false }
        let recorder = DictationRecorder()
        do { try recorder.start() } catch { log("would not start: \(error)"); return false }
        var loudest = 0.0
        for _ in 0..<30 {
            try? await Task.sleep(for: .milliseconds(50))
            loudest = max(loudest, recorder.level)
        }
        let samples = recorder.stop()
        let seconds = Double(samples.count) / Double(Dictation.sampleRate)
        log(String(format: "heard %.2f s, %d samples at %d Hz, loudest %.2f", seconds, samples.count, Dictation.sampleRate, loudest))
        let ok = seconds > 1 && samples.contains { $0 != 0 }
        log(ok ? "microphone works" : "the microphone gave silence: refused, or muted?")
        return ok
    }

    /// The settings the demo changes: put back after, and a key that was not saved before is removed again.
    static let touched = ["dictationModel", "dictationPaste"]

    static func run(settings: AppSettings, controller: DictationController, clips: ClipBook, model: String?, engine: Dictation.Engine = .cloud,
                    defaults: UserDefaults = .standard) async -> Bool {
        let start = Date()
        func log(_ line: String) { FileHandle.standardError.write(Data(String(format: "dictate %5.2f  %@\n", Date().timeIntervalSince(start), line).utf8)) }
        let board = ClipPaster.saved()
        let keptModel = settings.dictationModel, keptPaste = settings.dictationPaste
        let before = Set(clips.history.clips.map(\.id))
        let unsaved = touched.filter { defaults.object(forKey: $0) == nil }
        defer {
            ClipPaster.restore(board)
            for clip in clips.history.clips where !before.contains(clip.id) { clips.remove(clip.id) }
            settings.dictationModel = keptModel
            settings.dictationPaste = keptPaste
            unsaved.forEach(defaults.removeObject(forKey:))
            log("clipboard, history and settings put back")
        }
        if let model { settings.dictationModel = model }
        settings.dictationPaste = false
        controller.trace = { log($0) }

        guard engine == .tinyasr else {
            return await one(line, voice: nil, expected: expected, settings: settings, controller: controller, clips: clips, log: log) { samples in
                let wav = Dictation.wav(samples)
                log(String(format: "%.0f KB of WAV", Double(wav.count) / 1024))
                await controller.transcribe(wav, seconds: Double(samples.count) / Double(Dictation.sampleRate))
            }
        }
        guard TinyASR.shared != nil else { log("FAILED: no TinyASR in this build"); return false }
        var ok = true
        for (language, voice, line, expected) in deviceLines {
            if !controller.packs.isReady(language.pack) {
                log("fetching \(language.pack.rawValue), \(Dictation.megabytes(controller.packs.toFetch(language.pack)))")
                do { try await controller.packs.get(language.pack) } catch { log("FAILED: \(error)"); return false }
                log("\(language.pack.rawValue) is here, checked against its hash")
            }
            if await !one(line, voice: voice, expected: expected, settings: settings, controller: controller, clips: clips, log: log, write: { samples in
                await controller.transcribeHere(samples, language: language)
            }) { ok = false }
        }
        return ok
    }

    /// The Mac says `line`, `write` has it written down, and what landed is checked.
    private static func one(_ line: String, voice: String?, expected: [String], settings: AppSettings, controller: DictationController, clips: ClipBook,
                            log: (String) -> Void, write: @escaping @MainActor ([Int16]) async -> Void) async -> Bool {
        log("the Mac says: \"\(line)\"")
        let samples: [Int16]
        do {
            samples = try said(line, voice: voice)
            log(String(format: "%.1f s of speech", Double(samples.count) / Double(Dictation.sampleRate)))
        } catch {
            log("could not make the clip: \(error)")
            return false
        }
        let result: Result<String, DictationController.DictationFailure> = await withCheckedContinuation { done in
            controller.finished = { done.resume(returning: $0) }
            Task { @MainActor in await write(samples) }
        }
        controller.finished = nil
        switch result {
        case .failure(let failure):
            log("FAILED: \(failure.trouble.line)")
            return false
        case .success(let text):
            let onBoard = NSPasteboard.general.string(forType: .string) ?? ""
            let missing = expected.filter { !text.lowercased().contains($0) }
            // The same words copied before are moved up, not added again: there, whatever their id.
            let inHistory = clips.history.clips.contains { $0.text == text }
            log("transcript: \(text)")
            log(onBoard == text ? "ok: on the clipboard" : "WRONG: the clipboard holds \"\(onBoard.prefix(60))\"")
            log(!settings.clipboardEnabled || !settings.clipHistoryEnabled ? "history is off: not checked" : inHistory ? "ok: in the clipboard history" : "WRONG: not in the history")
            log(missing.isEmpty ? "ok: every expected word is there" : "WRONG: missing \(missing.joined(separator: ", "))")
            // Long enough for the creature to say it and hop home.
            try? await Task.sleep(for: .seconds(4))
            return onBoard == text && missing.isEmpty && (inHistory || !settings.clipboardEnabled || !settings.clipHistoryEnabled)
        }
    }

    /// The Mac's voice saying `text`, as the 16 kHz mono samples the microphone would give.
    static func said(_ text: String, voice: String? = nil) throws -> [Int16] {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ledgelings-dictate-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("line.aiff")
        let say = Process()
        say.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        say.arguments = (voice.map { ["-v", $0] } ?? []) + ["-o", file.path, text]
        try say.run()
        say.waitUntilExit()
        let audio = try AVAudioFile(forReading: file)
        let source = audio.processingFormat
        guard let all = AVAudioPCMBuffer(pcmFormat: source, frameCapacity: AVAudioFrameCount(audio.length)) else { return [] }
        try audio.read(into: all)
        let target = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: Double(Dictation.sampleRate), channels: 1, interleaved: true)!
        guard let converter = AVAudioConverter(from: source, to: target),
              let out = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: AVAudioFrameCount(Double(all.frameLength) * target.sampleRate / source.sampleRate) + 64)
        else { return [] }
        var given = false
        var error: NSError?
        converter.convert(to: out, error: &error) { _, status in
            if given { status.pointee = .endOfStream; return nil }
            given = true
            status.pointee = .haveData
            return all
        }
        if let error { throw error }
        guard let ints = out.int16ChannelData?[0] else { return [] }
        return Array(UnsafeBufferPointer(start: ints, count: Int(out.frameLength)))
    }
}
