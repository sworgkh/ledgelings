import AppKit
import Combine
import LedgelingsCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let settings = AppSettings()
    private let history = ChatHistory()
    private let library = SpriteLibrary()
    private let spend = SpendLedger()
    private let bonds = BondBook()
    private let reminders = ReminderBook()
    private let hunts = HuntBook()
    private let beds = BedBook()
    private lazy var voice = Voice(settings: settings, spend: spend, history: history)
    private lazy var settingsWindow = SettingsWindowController(
        settings: settings, history: history, library: library, spend: spend, bonds: bonds, reminders: reminders, hunts: hunts, beds: beds, voice: voice, clips: clips,
        send: { [weak self] in self?.colony?.deliverNow($0) },
        clearGarden: { [weak self] in self?.colony?.clearGarden() ?? 0 },
        editSnippets: { [weak self] in self?.snippetsWindow.show() },
        openRelationships: { [weak self] in self?.relationshipsWindow.show() },
        seedMemory: { [weak self] dryRun in await self?.seedMemory(dryRun: dryRun) ?? "" })
    private lazy var relationshipsWindow = RelationshipsWindowController(settings: settings, bonds: bonds)
    private lazy var note = ReminderNoteController(reminders: reminders, settings: settings, keeper: { [weak self] in self?.colony?.noteKeeper() })
    private lazy var actions = ActionsController(settings: settings, colony: { [weak self] in self?.colony },
                                                 addReminder: { [weak self] in self?.openReminders() },
                                                 open: { [weak self] in self?.follow($0) })
    private let clips = ClipBook()
    private lazy var suggester = SnippetSuggester(settings: settings, book: clips, spend: spend)
    private let savedTranslations = SavedTranslations()
    private var clipWatcher: ClipWatcher?
    private var clipShortcuts: ClipShortcuts?
    private lazy var picker = ClipPickerController(settings: settings, book: clips, watcher: { [weak self] in self?.clipWatcher },
                                                   editSnippets: { [weak self] in self?.snippetsWindow.show() },
                                                   helper: { [weak self] in self?.colony })
    private lazy var snippetsWindow = SnippetsWindowController(settings: settings, book: clips)
    private lazy var shots = ShotController(settings: settings, colony: { [weak self] in self?.colony })
    private lazy var dictation = DictationController(settings: settings, spend: spend, clips: clips, colony: { [weak self] in self?.colony },
                                                     watcher: { [weak self] in self?.clipWatcher })
    private(set) lazy var translate = TranslateController(settings: settings, spend: spend, clips: clips, saved: savedTranslations, watcher: { [weak self] in self?.clipWatcher },
                                                          helper: { [weak self] in self?.colony })
    private lazy var toolsScreen = ToolsScreenController(settings: settings)
    /// Every fatigue check, the check itself (a dark window) and its stats (§7.21).
    private let fatigueBook = FatigueBook()
    private(set) lazy var fatigue = FatigueController(settings: settings, book: fatigueBook, colony: { [weak self] in self?.colony })
    private(set) lazy var fatigueStats = FatigueStatsController(settings: settings, book: fatigueBook)
    private var fatigueReminder: Timer?
    /// What each creature remembers of chatting with the owner, and the chat window (⌃⌥C).
    private let ownerChats = OwnerChatBook()
    private(set) lazy var chat = ChatController(settings: settings, colony: { [weak self] in self?.colony })
    private(set) lazy var readAloud = ReadAloudController(settings: settings, spend: spend, voice: voice, library: library, clips: clips,
                                                          watcher: { [weak self] in self?.clipWatcher }, helper: { [weak self] in self?.colony })
    private var statusItem: NSStatusItem?
    private var shortcut: GlobalShortcut?
    /// Stop activity from any app (⌃⌥⎋), and the watch that stops one when the owner uses the computer.
    private var stopShortcut: GlobalShortcut?
    private var shortcutShown: AnyCancellable?
    private var colony: Colony?
    private let phaseItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let talkStatusItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let spendItem = NSMenuItem(title: "", action: #selector(openSpend), keyEquivalent: "")
    private let voiceItem = NSMenuItem(title: "", action: #selector(toggleVoice), keyEquivalent: "v")
    private let activitiesItem = NSMenuItem(title: "", action: #selector(openActivities), keyEquivalent: "")
    private let diveItem = NSMenuItem(title: "", action: #selector(toggleDive), keyEquivalent: "")
    /// Weather › Snow, Clear: by hand, at any time.
    private let weatherItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    /// Holidays › Put the Hanukkiah Away / Bring It Out, the tree the same, Light the Candles Now.
    private let holidaysItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    /// Shown only while snow is out.
    private let stopWeatherItem = NSMenuItem(title: "", action: #selector(stopWeather), keyEquivalent: "")
    private let stopActivityItem = NSMenuItem(title: "", action: #selector(stopActivity), keyEquivalent: "")
    private let relationshipsItem = NSMenuItem(title: "", action: #selector(openRelationships), keyEquivalent: "")
    private let pointer = SystemPointer()
    private let nextReminderItem = NSMenuItem(title: "", action: #selector(openReminderList), keyEquivalent: "")

    private var speaking: AnyCancellable?
    private var minding: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // `LEDGELINGS_PIXEL_TRACE=<seconds>`: every window's views and layers that land between two pixels, that long after launch.
        if let wait = ProcessInfo.processInfo.environment["LEDGELINGS_PIXEL_TRACE"].flatMap(Double.init) {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(wait))
                for window in NSApp.windows where window.isVisible { if let root = window.contentView {
                    PixelTrace.report(root) { FileHandle.standardError.write(Data("\($0)\n".utf8)) }
                } }
            }
        }
        // Before anything is drawn or said: the language everything looks its words up in.
        Language.choose(settings.language)
        // The Costs page names each feature in the language chosen: summed again once it is known, and on every change.
        speaking = settings.$language.sink { [weak self] in Language.choose($0); self?.spend.reload() }
        CursorMood.choose(settings.cursorMood)
        minding = settings.$cursorMood.sink { CursorMood.choose($0) }
        if let at = CommandLine.arguments.firstIndex(of: "--kit-images") {
            // The sprite kit's attachments and its prompt (from the saved form), written to a folder.
            let args = CommandLine.arguments
            let folder = URL(fileURLWithPath: args.indices.contains(at + 1) ? args[at + 1] : "build/sprite-kit")
            do {
                for file in try library.saveKitImages(to: folder) { print("kit \(file.path)") }
                let prompt = folder.appendingPathComponent("prompt.txt")
                try library.prompt(settings.spriteKitForm).write(to: prompt, atomically: true, encoding: .utf8)
                print("kit \(prompt.path)")
                exit(0)
            } catch { FileHandle.standardError.write(Data("Ledgelings kit: \(error)\n".utf8)); exit(1) }
        }
        if let at = CommandLine.arguments.firstIndex(of: "--kit-import"), CommandLine.arguments.indices.contains(at + 1) {
            // Import one picture with the saved form, as Import… does, and print what was read: name, colour, idle pose.
            do {
                let name = try library.importFile(URL(fileURLWithPath: CommandLine.arguments[at + 1]), form: settings.spriteKitForm)
                if !settings.species.contains(name) { settings.species.append(name) }
                let atlas = library.atlas(named: name)
                print("imported \(name) colour \(atlas?.meta.colour ?? "none") kind \(atlas?.meta.kind ?? "none")")
                if let image = try? atlas?.image() { for row in SpriteText.describe(image, pose: "idle", palette: .blocky) { print(row) } }
                exit(0)
            } catch { FileHandle.standardError.write(Data("Ledgelings kit: \(error)\n".utf8)); exit(1) }
        }
        if let at = CommandLine.arguments.firstIndex(of: "--promo") {
            let out = CommandLine.arguments.indices.contains(at + 1) ? CommandLine.arguments[at + 1] : "build/promo.mp4"
            Task { @MainActor in
                do { try await Promo.run(output: URL(fileURLWithPath: out)) }
                catch { FileHandle.standardError.write(Data("Ledgelings promo: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--reminder-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/reminder.mp4"
            let text = args.indices.contains(at + 2) ? args[at + 2] : "Stretch your back and drink some water"
            Task { @MainActor in
                do { try await ReminderFilm.run(output: URL(fileURLWithPath: out), text: text) }
                catch { FileHandle.standardError.write(Data("Ledgelings reminder film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--garden-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/garden.mp4"
            Task { @MainActor in
                do { try await GardenFilm.run(output: URL(fileURLWithPath: out)) }
                catch { FileHandle.standardError.write(Data("Ledgelings garden film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--bed-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/beds.mp4"
            Task { @MainActor in
                do { try await BedFilm.run(output: URL(fileURLWithPath: out)) }
                catch { FileHandle.standardError.write(Data("Ledgelings bed film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--invite-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/invite.mp4"
            let offer = args.indices.contains(at + 2) ? Deeds.Offer(word: args[at + 2]) : nil
            Task { @MainActor in
                do { try await InviteFilm.run(output: URL(fileURLWithPath: out), offer: offer ?? .game(.soccer)); exit(0) }
                catch { FileHandle.standardError.write(Data("invite film: \(error)\n".utf8)); exit(1) }
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--surf-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/surf.mp4"
            Task { @MainActor in
                do { try await SurfFilm.run(output: URL(fileURLWithPath: out)) }
                catch { FileHandle.standardError.write(Data("Ledgelings surf film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--play-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/play.mp4"
            let only = args.indices.contains(at + 2) ? Plays.Kind(rawValue: args[at + 2]) : nil
            Task { @MainActor in
                do { try await PlayFilm.run(output: URL(fileURLWithPath: out), only: only) }
                catch { FileHandle.standardError.write(Data("Ledgelings play film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--effects-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/effects.mp4"
            Task { @MainActor in
                do { try await EffectsFilm.run(output: URL(fileURLWithPath: out)) }
                catch { FileHandle.standardError.write(Data("Ledgelings effects film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--holiday-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/holidays.mp4"
            Task { @MainActor in
                do { try await HolidayFilm.run(output: URL(fileURLWithPath: out)) }
                catch { FileHandle.standardError.write(Data("Ledgelings holiday film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--weather-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/weather.mp4"
            let only = args.indices.contains(at + 2) ? Weather.Kind(rawValue: args[at + 2]) : nil
            Task { @MainActor in
                do { try await WeatherFilm.run(output: URL(fileURLWithPath: out), only: only) }
                catch { FileHandle.standardError.write(Data("Ledgelings weather film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--dive-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/dive.mp4"
            Task { @MainActor in
                do { try await DiveFilm.run(output: URL(fileURLWithPath: out)) }
                catch { FileHandle.standardError.write(Data("Ledgelings dive film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--screens-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/screens.mp4"
            Task { @MainActor in
                do { try await ScreensFilm.run(output: URL(fileURLWithPath: out)) }
                catch { FileHandle.standardError.write(Data("Ledgelings screens film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--clip-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/clipboard.mp4"
            Task { @MainActor in
                do { try await ClipFilm.run(output: URL(fileURLWithPath: out)) }
                catch { FileHandle.standardError.write(Data("Ledgelings clip film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--shot-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/screenshots.mp4"
            Task { @MainActor in
                do { try await ShotFilm.run(output: URL(fileURLWithPath: out)) }
                catch { FileHandle.standardError.write(Data("Ledgelings shot film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--dictate-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/dictation.mp4"
            Task { @MainActor in
                do { try await DictationFilm.run(output: URL(fileURLWithPath: out)) }
                catch { FileHandle.standardError.write(Data("Ledgelings dictate film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--chat-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/chat.mp4"
            Task { @MainActor in
                do { try await ChatFilm.run(output: URL(fileURLWithPath: out)) }
                catch { FileHandle.standardError.write(Data("Ledgelings chat film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--fatigue-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/fatigue.mp4"
            Task { @MainActor in
                do { try await FatigueFilm.run(output: URL(fileURLWithPath: out)) }
                catch { FileHandle.standardError.write(Data("Ledgelings fatigue film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--translate-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/translate.mp4"
            Task { @MainActor in
                do { try await TranslateFilm.run(output: URL(fileURLWithPath: out)) }
                catch { FileHandle.standardError.write(Data("Ledgelings translate film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        if CommandLine.arguments.contains("--mic-check") {
            Task { @MainActor in exit(await DictationDemo.check() ? 0 : 1) }
            return
        }
        if CommandLine.arguments.contains("--shot-check") {
            Task { @MainActor in exit(await ShotDemo.check() ? 0 : 1) }
            return
        }
        if CommandLine.arguments.contains("--paste-check") {
            let ticked = CommandLine.arguments.contains("--ticked")
            Task { @MainActor [settings] in exit(await (ticked ? PasteCheck.ticked(settings: settings) : PasteCheck.run()) ? 0 : 1) }
            return
        }
        if CommandLine.arguments.contains("--clip-demo") {
            let shot = CommandLine.arguments.firstIndex(of: "--snapshot").flatMap { CommandLine.arguments.indices.contains($0 + 1) ? CommandLine.arguments[$0 + 1] : nil }
            Task { @MainActor in
                exit(await ClipDemo.run(settings: settings, snapshot: shot.map { URL(fileURLWithPath: $0) }) ? 0 : 1)
            }
            return
        }
        // `--snippet-suggest [--dry-run]`: what would be suggested from the real history, and each copy left out as its
        // category only. Without `--dry-run` it is kept, as Find snippets now does.
        if CommandLine.arguments.contains("--snippet-suggest") {
            Task { @MainActor in
                exit(await SnippetSuggestDemo.run(settings: settings, suggester: suggester, dryRun: CommandLine.arguments.contains("--dry-run")) ? 0 : 1)
            }
            return
        }
        if let at = CommandLine.arguments.firstIndex(of: "--tea-film") {
            let args = CommandLine.arguments
            let out = args.indices.contains(at + 1) ? args[at + 1] : "build/tea.mp4"
            Task { @MainActor in
                do { try await TeaFilm.run(output: URL(fileURLWithPath: out)) }
                catch { FileHandle.standardError.write(Data("Ledgelings tea film: \(error)\n".utf8)); exit(1) }
                exit(0)
            }
            return
        }
        do {
            colony = try Colony(settings: settings, history: history, library: library, spend: spend, bonds: bonds, reminders: reminders, hunts: hunts, beds: beds)
            colony?.voice = voice
            colony?.pointer = pointer
            colony?.ownerChats = ownerChats
            freeTheCursorWhenTheScreenGoes()
        } catch {
            FileHandle.standardError.write(Data("Ledgelings: \(error)\n".utf8))
            NSApp.terminate(nil)
            return
        }
        installStatusItem()
        clips.owner = OwnerUnlock(settings: settings)
        clips.owner.watchTheMac()
        // After an update from before 0.74.0: the keychain's last dialogs, together, once.
        DispatchQueue.main.async { [clips] in clips.sealOldSecrets() }
        clipWatcher = ClipWatcher(settings: settings, book: clips)
        picker.suggester = suggester
        settingsWindow.suggester = suggester
        // A run from a terminal is for one thing: it looks for nothing on its own.
        if CommandLine.arguments.count == 1 { suggester.watch() }
        clipShortcuts = ClipShortcuts(settings: settings, book: clips, open: { [weak self] in self?.clipShortcutPressed($0) },
                                      paste: { [weak self] in self?.picker.pasteNow($0) })
        shortcut = GlobalShortcut(settings: settings) { [weak self] in self?.shortcutPressed() }
        setUpActivities()
        shots.takeShortcuts { [weak self] in self?.shotShortcutPressed($0) }
        dictation.takeShortcut { [weak self] in self?.dictationShortcutPressed() }
        translate.takeShortcuts { [weak self] in self?.translateShortcutPressed($0) }
        readAloud.takeShortcut { [weak self] in self?.readAloudShortcutPressed() }
        chat.takeShortcut { [weak self] in self?.chatShortcutPressed() }
        chat.openSettings = { [weak self] in self?.settingsWindow.show($0) }
        if ProcessInfo.processInfo.environment["LEDGELINGS_FAKE_CHAT"] != nil { chat.fake = ChatDemo.fake }
        settingsWindow.ownerChats = ownerChats
        settingsWindow.readAloud = readAloud
        settingsWindow.savedTranslations = savedTranslations
        picker.readRow = { [weak self] in self?.readAloud.read($0) }
        setUpToolsScreen()
        setUpFatigue()
        translate.sheet.openSettings = { [weak self] in self?.settingsWindow.show(.translate) }
        picker.translateRow = { [weak self] text, after in
            guard let self else { return (nil, .failure(.cancelled)) }
            return await self.translate.translateRow(text, after: after)
        }
        picker.openInSheet = { [weak self] in self?.translate.sheet.show(text: $0) }
        shortcutShown = Publishers.CombineLatest(settings.$shortcutEnabled, settings.$shortcut)
            .sink { [weak self] enabled, shortcut in self?.showShortcutInMenu(enabled ? shortcut : nil) }
        // `--shortcut`: says on stderr whether the system took the shortcut, then each press; quits after the first.
        if CommandLine.arguments.contains("--shortcut") {
            let label = GlobalShortcut.label(settings.shortcut)
            let state = !settings.shortcutEnabled ? "off" : settings.shortcutProblem.isEmpty ? "registered" : "refused: \(settings.shortcutProblem)"
            FileHandle.standardError.write(Data("shortcut \(label) \(state)\n".utf8))
            for (name, on, key) in [("history", settings.clipHistoryShortcutEnabled, settings.clipHistoryShortcut),
                                    ("snippets", settings.clipSnippetsShortcutEnabled, settings.clipSnippetsShortcut)] {
                let clipState = !settings.clipboardEnabled || !on ? "off" : settings.clipShortcutProblem.isEmpty ? "registered" : "refused: \(settings.clipShortcutProblem)"
                FileHandle.standardError.write(Data("shortcut \(GlobalShortcut.label(key)) \(name) \(clipState)\n".utf8))
            }
            for (name, on, key) in [("screenshot", settings.shotCaptureShortcutEnabled, settings.shotCaptureShortcut),
                                    ("full screen", settings.shotFullShortcutEnabled, settings.shotFullShortcut),
                                    ("last rectangle", settings.shotLastShortcutEnabled, settings.shotLastShortcut)] {
                let problem = settings.shotShortcutProblem.contains(GlobalShortcut.label(key)) ? settings.shotShortcutProblem : ""
                let shotState = !settings.shotEnabled || !on ? "off" : problem.isEmpty ? "registered" : "refused: \(problem)"
                FileHandle.standardError.write(Data("shortcut \(GlobalShortcut.label(key)) \(name) \(shotState)\n".utf8))
            }
            let dictationState = !settings.dictationEnabled || !settings.dictationShortcutEnabled ? "off"
                : settings.dictationShortcutProblem.isEmpty ? "registered" : "refused: \(settings.dictationShortcutProblem)"
            FileHandle.standardError.write(Data("shortcut \(GlobalShortcut.label(settings.dictationShortcut)) dictation \(dictationState)\n".utf8))
            let toolsState = !settings.toolsScreenEnabled || !settings.toolsScreenShortcutEnabled ? "off"
                : settings.toolsScreenShortcutProblem.isEmpty ? "registered" : "refused: \(settings.toolsScreenShortcutProblem)"
            FileHandle.standardError.write(Data("shortcut \(GlobalShortcut.label(settings.toolsScreenShortcut)) tools \(toolsState)\n".utf8))
            for (name, on, key) in [("translate", settings.translateShortcutEnabled, settings.translateShortcut),
                                    ("translate last copy", settings.translateClipShortcutEnabled, settings.translateClipShortcut)] {
                let problem = settings.translateShortcutProblem.contains(GlobalShortcut.label(key)) ? settings.translateShortcutProblem : ""
                let translateState = !settings.translateEnabled || !on ? "off" : problem.isEmpty ? "registered" : "refused: \(problem)"
                FileHandle.standardError.write(Data("shortcut \(GlobalShortcut.label(key)) \(name) \(translateState)\n".utf8))
            }
            let stopState = !settings.stopActivityShortcutEnabled ? "off"
                : settings.stopActivityShortcutProblem.isEmpty ? "registered" : "refused: \(settings.stopActivityShortcutProblem)"
            FileHandle.standardError.write(Data("shortcut \(GlobalShortcut.label(settings.stopActivityShortcut)) stop activity \(stopState)\n".utf8))
            let readState = !settings.readAloudEnabled || !settings.readAloudShortcutEnabled ? "off"
                : settings.readAloudShortcutProblem.isEmpty ? "registered" : "refused: \(settings.readAloudShortcutProblem)"
            FileHandle.standardError.write(Data("shortcut \(GlobalShortcut.label(settings.readAloudShortcut)) read aloud \(readState)\n".utf8))
            let chatState = !settings.chatEnabled || !settings.chatShortcutEnabled ? "off"
                : settings.chatShortcutProblem.isEmpty ? "registered" : "refused: \(settings.chatShortcutProblem)"
            FileHandle.standardError.write(Data("shortcut \(GlobalShortcut.label(settings.chatShortcut)) chat \(chatState)\n".utf8))
            let fatigueState = !settings.fatigueEnabled || !settings.fatigueShortcutEnabled ? "off"
                : settings.fatigueShortcutProblem.isEmpty ? "registered" : "refused: \(settings.fatigueShortcutProblem)"
            FileHandle.standardError.write(Data("shortcut \(GlobalShortcut.label(settings.fatigueShortcut)) fatigue check \(fatigueState)\n".utf8))
            Task { @MainActor in try? await Task.sleep(for: .seconds(30)); FileHandle.standardError.write(Data("shortcut: not pressed\n".utf8)); exit(2) }
        }
        // `--shot-demo [--snapshot out.png]`: a shot of the real screen with marks, the clipboard put back after.
        if CommandLine.arguments.contains("--shot-demo") {
            let shot = CommandLine.arguments.firstIndex(of: "--snapshot").flatMap { CommandLine.arguments.indices.contains($0 + 1) ? CommandLine.arguments[$0 + 1] : nil }
            let shots = shots
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                exit(await ShotDemo.run(settings: settings, controller: shots, snapshot: shot.map { URL(fileURLWithPath: $0) }) ? 0 : 1)
            }
        }
        // `--translate "text" [--to he] [--model id]`, `--translate-bench [--runs 10]`,
        // `--translate-sheet "text" [--drawer] [--snapshot out.png]`: the translator from a terminal, through the real call.
        let args = CommandLine.arguments
        func value(_ flag: String) -> String? { args.firstIndex(of: flag).flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil } }
        if ProcessInfo.processInfo.environment["LEDGELINGS_FAKE_TRANSLATE"] != nil { translate.translator.fake = TranslateDemo.fake }
        if let text = value("--translate") {
            let translate = translate, spend = spend
            Task { @MainActor in
                translate.trace = { FileHandle.standardError.write(Data("  \($0)\n".utf8)) }
                exit(await TranslateDemo.once(text, to: value("--to"), model: value("--model"), controller: translate, settings: settings, spend: spend) ? 0 : 1)
            }
        }
        if args.contains("--translate-bench") {
            let translate = translate, spend = spend
            Task { @MainActor in
                exit(await TranslateDemo.bench(runs: value("--runs").flatMap(Int.init) ?? 10, controller: translate, settings: settings, spend: spend) ? 0 : 1)
            }
        }
        // `--read "text" [--preset name] [--out file.m4a]`, `--read-bench`, `--read-sheet "text" [--snapshot out.png]`:
        // Read aloud from a terminal, through the real calls.
        if let text = value("--read") {
            let readAloud = readAloud, spend = spend
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(0.5))
                exit(await ReadAloudDemo.once(text, preset: value("--preset"), out: value("--out").map { URL(fileURLWithPath: $0) },
                                              controller: readAloud, settings: settings, spend: spend) ? 0 : 1)
            }
        }
        if args.contains("--read-bench") {
            let readAloud = readAloud, spend = spend
            Task { @MainActor in
                exit(await ReadAloudDemo.bench(models: value("--models"), controller: readAloud, settings: settings, spend: spend) ? 0 : 1)
            }
        }
        if let text = value("--read-sheet") {
            let readAloud = readAloud
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                readAloud.trace = { FileHandle.standardError.write(Data("  \($0)\n".utf8)) }
                exit(await ReadAloudDemo.sheet(text, preset: value("--preset"), snapshot: value("--snapshot").map { URL(fileURLWithPath: $0) },
                                               controller: readAloud, settings: settings) ? 0 : 1)
            }
        }
        // `--chat "text" [--to Blocky|all]`: one message through the real calls, each answer, voice cue, price and time on stderr.
        // `--chat-window [--to name] [--send "text"] [--snapshot out.png]`: the window on the real screen, written to a PNG.
        if let text = value("--chat"), let colony {
            let chat = chat, spend = spend
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                exit(await ChatDemo.once(text, to: value("--to"), controller: chat, colony: colony, settings: settings, spend: spend) ? 0 : 1)
            }
        }
        if args.contains("--chat-window"), let colony {
            let chat = chat
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                exit(await ChatDemo.window(to: value("--to"), send: value("--send"), snapshot: value("--snapshot").map { URL(fileURLWithPath: $0) },
                                           controller: chat, colony: colony) ? 0 : 1)
            }
        }
        // `--tools [--snapshot out.png]`: the Tools screen on the real screen, written to a PNG, then closed.
        // `--drag-check`: every window that moves, dragged on the real screen and reopened (`DragCheck`).
        if args.contains("--drag-check") {
            let (settings, tools, translate, readAloud, picker, actions, note) = (settings, toolsScreen, translate, readAloud, picker, actions, note)
            let (settingsWindow, relationships, snippets, chat, stats) = (settingsWindow, relationshipsWindow, snippetsWindow, chat, fatigueStats)
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                let targets: [DragCheck.Target] = [
                    .init(window: .settings, open: { settingsWindow.show() }, close: { DragCheck.close(titled: tr("Ledgelings Settings")) },
                          place: { DragCheck.titled(tr("Ledgelings Settings")) }),
                    .init(window: .relationships, open: { relationships.show() }, close: { DragCheck.close(titled: tr("Relationships")) },
                          place: { DragCheck.titled(tr("Relationships")) }),
                    .init(window: .snippets, open: { snippets.show() }, close: { DragCheck.close(titled: tr("Snippets")) },
                          place: { DragCheck.titled(tr("Snippets")) }),
                    .init(window: .actions, open: { actions.show() }, close: { if actions.isUp { actions.toggle() } }, place: { DragCheck.note() }),
                    .init(window: .reminder, open: { note.show() }, close: { note.close() }, place: { DragCheck.note() }),
                    .init(window: .tools, open: { tools.show() }, close: { tools.close() }, place: { DragCheck.paper(tools.model.paper) }),
                    .init(window: .translate, open: { translate.sheet.show() }, close: { translate.sheet.close() },
                          place: { DragCheck.paper(translate.sheet.model.paper) }),
                    .init(window: .readAloud, open: { readAloud.sheet.show(text: nil, start: false) }, close: { readAloud.sheet.close() },
                          place: { DragCheck.paper(readAloud.sheet.model.paper) }),
                    .init(window: .clipPicker, open: { picker.show(.recent) }, close: { picker.close() }, place: { DragCheck.paper(picker.model.paper) }),
                    .init(window: .chat, open: { chat.show() }, close: { chat.close() }, place: { DragCheck.paper(chat.model.paper) }),
                    .init(window: .fatigueStats, open: { stats.show() }, close: { stats.close() }, place: { DragCheck.paper(stats.model.paper) }),
                ]
                let only = value("--drag-check").flatMap(WindowPlaces.Window.init(rawValue:))
                exit(await DragCheck.run(targets.filter { only == nil || $0.window == only }, settings: settings) ? 0 : 1)
            }
        }
        // `--layout-check`: every settings page opened in turn, and whether one scrolls (`SettingsWindowController.layoutCheck`).
        if args.contains("--layout-check") {
            let settingsWindow = settingsWindow
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                exit(await settingsWindow.layoutCheck() ? 0 : 1)
            }
        }
        // `--menu`: the menu bar menu as it would open now, one line per item (`---` a separator, `  ` a submenu's item), then quit.
        if args.contains("--menu") {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                guard let menu = statusItem?.menu else { exit(1) }
                menuNeedsUpdate(menu)
                func mods(_ m: NSEvent.ModifierFlags) -> String {
                    (m.contains(.control) ? "⌃" : "") + (m.contains(.option) ? "⌥" : "") + (m.contains(.shift) ? "⇧" : "") + (m.contains(.command) ? "⌘" : "")
                }
                func dump(_ menu: NSMenu, _ indent: String) {
                    for item in menu.items where !item.isHidden {
                        if item.isSeparatorItem { print(indent + "---"); continue }
                        let key = item.keyEquivalent.isEmpty ? "" : "  [\(mods(item.keyEquivalentModifierMask))\(item.keyEquivalent.uppercased())]"
                        print(indent + (item.state == .on ? "✓ " : "") + item.title.trimmingCharacters(in: .whitespaces) + key + (item.isEnabled ? "" : "  (shown, not clickable)"))
                        if let sub = item.submenu { dump(sub, indent + "    ") }
                    }
                }
                dump(menu, "")
                exit(0)
            }
        }
        // `--clip-picker [snippets] [--snapshot out.png]`, `--snippets [--snapshot out.png]`: the clipboard picker over the
        // real history (or on its snippets), or the Snippets editor, on the real screen, written to a PNG, then closed.
        if args.contains("--clip-picker") || args.contains("--snippets") {
            let (picker, snippets) = (picker, snippetsWindow)
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                if args.contains("--snippets") { snippets.show() } else { picker.show(value("--clip-picker") == "snippets" ? .snippets : .recent) }
                try? await Task.sleep(for: .seconds(1.5))
                // Every list on whole screen pixels, or its rows come out soft (`PixelScrollSnap`), and at its top, the
                // first heading in full; `--layers out.png` draws the sheet from its live layers, each where the window server puts it.
                var sharp = true
                if let root = args.contains("--snippets") ? NSApp.keyWindow?.contentView : picker.panelView {
                    for line in PixelTrace.scrolls(in: root) {
                        FileHandle.standardError.write(Data("pixel \(line.text)\n".utf8))
                        sharp = sharp && line.sharp && line.topHidden == 0
                    }
                    if let out = value("--layers"), !args.contains("--snippets") {
                        let paper = picker.model.paper
                        PixelTrace.renderLayers(root, rect: CGRect(x: paper.minX, y: root.bounds.height - paper.maxY, width: paper.width, height: paper.height),
                                                to: URL(fileURLWithPath: out))
                    }
                }
                if let out = value("--snapshot").map({ URL(fileURLWithPath: $0) }) {
                    if args.contains("--snippets") { try? snippets.snapshot(to: out) } else { try? picker.snapshot(to: out) }
                }
                exit(sharp ? 0 : 1)
            }
        }
        // `--fatigue-stats [--page trend|sessions|week|how] [--snapshot out.png]`: the stats window over the real checks, written to a PNG.
        // `--fatigue-check [--step context|kss|ready] [--snapshot out.png]`: the check's first steps on the real screen; nothing is measured or kept.
        if args.contains("--fatigue-stats") {
            let stats = fatigueStats
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                stats.show(page: value("--page").flatMap(FatigueStatsModel.Page.init(rawValue:)))
                FileHandle.standardError.write(Data("fatigue stats: \(stats.model.rows.count) checks, \(stats.model.valid.count) valid, streak \(stats.model.streak)\n".utf8))
                for row in stats.model.rows.suffix(10) {
                    FileHandle.standardError.write(Data("  \(row.session.started) \(row.metrics.medianRT.map { "\(Int($0)) ms" } ?? "-") \(row.metrics.lapses) lapses: \(row.standing)\n".utf8))
                }
                try? await Task.sleep(for: .seconds(1))
                if let out = value("--snapshot") { try? stats.snapshot(to: URL(fileURLWithPath: out)) }
                stats.close()
                exit(0)
            }
        }
        if args.contains("--fatigue-check") {
            let check = fatigue
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                check.trace = { FileHandle.standardError.write(Data("\($0)\n".utf8)) }
                check.show()
                switch value("--step") {
                case "kss": check.model.step = .kss
                case "ready": check.model.kss = 4; check.model.step = .ready
                case "context": check.model.step = .context
                default: break
                }
                try? await Task.sleep(for: .seconds(1.5))
                if let out = value("--snapshot"), let view = NSApp.windows.first(where: { $0 is FatigueWindow })?.contentView,
                   let rep = view.bitmapImageRepForCachingDisplay(in: check.model.paper) {
                    view.cacheDisplay(in: check.model.paper, to: rep)
                    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out))
                }
                check.close()
                exit(0)
            }
        }
        if args.contains("--tools") {
            let toolsScreen = toolsScreen
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                toolsScreen.trace = { FileHandle.standardError.write(Data("\($0)\n".utf8)) }
                toolsScreen.show()
                for tile in toolsScreen.model.tiles {
                    FileHandle.standardError.write(Data("tools \(tile.number) \(tile.tool.rawValue)\(tile.on ? "" : " (off)"): \(tile.tooltip)\n".utf8))
                }
                try? await Task.sleep(for: .seconds(1))
                if let out = value("--snapshot") { try? toolsScreen.snapshot(to: URL(fileURLWithPath: out)) }
                toolsScreen.close()
                exit(0)
            }
        }
        if let text = value("--translate-sheet") {
            let translate = translate
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                translate.trace = { FileHandle.standardError.write(Data("  \($0)\n".utf8)) }
                exit(await TranslateDemo.sheet(text, into: value("--to").flatMap(Translate.language), drawer: args.contains("--drawer"), snapshot: value("--snapshot").map { URL(fileURLWithPath: $0) }, controller: translate) ? 0 : 1)
            }
        }
        // `--dictate-demo [--model id] [--engine tinyasr]`: a line the Mac says, through the real call
        // (or TinyASR here, a line a language), onto the clipboard; put back after.
        if CommandLine.arguments.contains("--dictate-demo") {
            let args = CommandLine.arguments
            let model = args.firstIndex(of: "--model").flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil }
            let engine = args.firstIndex(of: "--engine").flatMap { args.indices.contains($0 + 1) ? Dictation.Engine(rawValue: args[$0 + 1]) : nil } ?? .cloud
            let dictation = dictation, clips = clips
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                exit(await DictationDemo.run(settings: settings, controller: dictation, clips: clips, model: model, engine: engine) ? 0 : 1)
            }
        }
        // `--twist join|leave|back <name>`: that change of the gang, made by hand as if
        // it had just happened, and every conversation brings it up; the roster and the
        // news on stderr. With `--converse` or `--memory` that runs next; alone, it quits.
        if let at = CommandLine.arguments.firstIndex(of: "--twist"), let colony {
            let args = CommandLine.arguments
            let kinds: [String: Gang.Event.Kind] = ["join": .joined, "leave": .left, "back": .returned]
            guard args.indices.contains(at + 2), let kind = kinds[args[at + 1]] else {
                FileHandle.standardError.write(Data("usage: --twist join|leave|back <name>\n".utf8)); exit(2)
            }
            colony.forceNews = true
            let tracing = colony.trace
            colony.trace = { FileHandle.standardError.write(Data(($0 + "\n").utf8)) }
            colony.fakeTwist(kind, args[at + 2])
            colony.trace = tracing
            colony.gangDump().forEach { FileHandle.standardError.write(Data(($0 + "\n").utf8)) }
            if !args.contains("--converse") && !args.contains("--memory") && !args.contains("--tea") { exit(0) }
        }
        // `--converse`: one conversation, every line and voice cue on stderr with
        // the time since it started, then quit once the pair is let go.
        // `--invite soccer|tag|basketball|baseball|surf|tea`: it opens with that
        // invitation, and runs on until what was agreed has started (or lapsed).
        if CommandLine.arguments.contains("--converse"), let colony {
            let start = Date(), args = CommandLine.arguments
            colony.trace = { line in
                FileHandle.standardError.write(Data(String(format: "converse %6.2f  %@\n", Date().timeIntervalSince(start), line).utf8))
            }
            let invite = args.firstIndex(of: "--invite").flatMap { args.indices.contains($0 + 1) ? Deeds.Offer(word: args[$0 + 1]) : nil }
            colony.forcedOffer = invite
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                colony.talkNow()
                try? await Task.sleep(for: .seconds(1))
                for _ in 0..<900 where !colony.busy.isEmpty || !colony.chats.isEmpty { try? await Task.sleep(for: .seconds(0.1)) }
                colony.trace?("pair let go")
                if invite != nil {
                    for _ in 0..<1800 where !colony.agreed.isEmpty || colony.play != nil || colony.teaParty != nil || colony.teaInvite != nil {
                        try? await Task.sleep(for: .seconds(0.1))
                    }
                    colony.trace?("deeds done")
                }
                exit(0)
            }
        }
        // `--memory [name]`: every pair's memory (or those with `name`), as the
        // Relationships window and a prompt see it, on stderr; then quit.
        if let at = CommandLine.arguments.firstIndex(of: "--memory"), let colony {
            let args = CommandLine.arguments
            let only = args.indices.contains(at + 1) && !args[at + 1].hasPrefix("--") ? args[at + 1] : nil
            colony.memoryDump(only: only).forEach { FileHandle.standardError.write(Data(($0 + "\n").utf8)) }
            exit(0)
        }
        // `--memory-seed [--dry-run]`: read the last `seedDays` days of the chat log
        // into the pairs' memory, every step on stderr; the dry run sends and changes nothing.
        if CommandLine.arguments.contains("--memory-seed"), let colony {
            let dry = CommandLine.arguments.contains("--dry-run")
            Task { @MainActor in
                let report = await colony.seedMemory(dryRun: dry) { FileHandle.standardError.write(Data(($0 + "\n").utf8)) }
                if !dry { colony.memoryDump().forEach { FileHandle.standardError.write(Data(($0 + "\n").utf8)) } }
                exit(report.pairs.isEmpty ? 1 : 0)
            }
        }
        // `--diary`: every pair with something new gets its diary now, whatever the
        // hour; what the model wrote on stderr, then quit.
        if CommandLine.arguments.contains("--diary"), let colony {
            colony.trace = { if $0.hasPrefix("memory") { FileHandle.standardError.write(Data(($0 + "\n").utf8)) } }
            Task { @MainActor in
                let n = colony.writeDiaries(force: true)
                colony.trace?("memory: \(n) pairs asked")
                for _ in 0..<1200 where !colony.writingMemory.isEmpty { try? await Task.sleep(for: .seconds(0.1)) }
                exit(n == 0 ? 1 : 0)
            }
        }
        // `--screens [all|N]`: every monitor, the choice and where each creature is, on stderr.
        // With `all` or a monitor's number (left to right, from 1) the choice is made live
        // (saved, as the menu would), every step of the move is printed, and it all again once they have landed.
        if let at = CommandLine.arguments.firstIndex(of: "--screens"), let colony {
            let args = CommandLine.arguments, start = Date()
            func log(_ line: String) { FileHandle.standardError.write(Data(String(format: "screens %6.2f  %@\n", Date().timeIntervalSince(start), line).utf8)) }
            colony.trace = { if $0.hasPrefix("move") || $0.hasPrefix("screens") || $0.hasPrefix("let go") { log($0) } }
            let pick = args.indices.contains(at + 1) ? args[at + 1] : nil
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                colony.describeScreens().forEach(log)
                guard let pick else { exit(0) }
                let choices = ScreenChoice.attached
                if pick == "all" { settings.liveOn(nil) }
                else if let n = Int(pick), choices.indices.contains(n - 1) { settings.liveOn(choices[n - 1]) }
                else { log("no screen \(pick): all, or 1 to \(choices.count)"); exit(2) }
                try? await Task.sleep(for: .seconds(0.5))
                for _ in 0..<300 where !colony.moves.isEmpty { try? await Task.sleep(for: .seconds(0.1)) }
                try? await Task.sleep(for: .seconds(1))
                colony.describeScreens().forEach(log)
                exit(colony.creatures.allSatisfy { colony.isHome($0.position, slack: 1) } ? 0 : 1)
            }
        }
        // `--effect <name> [--on Blocky]`: one style or moment (or a pixelfx id) on the real screen, every start
        // printed with its time; quits once it is over.
        if let at = CommandLine.arguments.firstIndex(of: "--effect"), let colony {
            let args = CommandLine.arguments, start = Date()
            let what = args.indices.contains(at + 1) ? args[at + 1] : "smitten"
            let who = args.firstIndex(of: "--on").flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil }
            colony.fx.trace = { FileHandle.standardError.write(Data(String(format: "effect %6.2f  %@\n", Date().timeIntervalSince(start), $0).utf8)) }
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                let i = who.flatMap { name in colony.creatures.indices.first { colony.character(forCreature: $0).name.lowercased() == name.lowercased() } }
                guard colony.preview(what, on: i) else {
                    FileHandle.standardError.write(Data("effect: nothing called \(what), or nobody to show it on\n".utf8)); exit(1)
                }
                while colony.effectsShowing { try? await Task.sleep(for: .seconds(0.1)) }
                FileHandle.standardError.write(Data(String(format: "effect %6.2f  over\n", Date().timeIntervalSince(start)).utf8))
                exit(0)
            }
        }
        // `--weather <kind> [--stop-after seconds]`: that weather on the real screen now, every step printed with its
        // time; it eases off after `--stop-after` (or its own time), and the app quits once it is over.
        if let at = CommandLine.arguments.firstIndex(of: "--weather"), let colony {
            let args = CommandLine.arguments, start = Date()
            let name = args.indices.contains(at + 1) ? args[at + 1] : "snow"
            let kind = Weather.Kind(rawValue: name), light = Effects.Moment(rawValue: name).flatMap { $0.ambient ? $0 : nil }
            let stopAfter = args.firstIndex(of: "--stop-after").flatMap { args.indices.contains($0 + 1) ? Double(args[$0 + 1]) : nil }
            func say(_ line: String) { FileHandle.standardError.write(Data(String(format: "weather %6.2f  %@\n", Date().timeIntervalSince(start), line).utf8)) }
            colony.weather.trace = say
            colony.fx.trace = say
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                if let kind { colony.startWeather(kind) } else if let light { colony.startLight(light, byHand: true) } else {
                    FileHandle.standardError.write(Data("weather: snow or winter\n".utf8)); exit(1)
                }
                // How many are falling, and where the newest were born (below zero: above the top edge).
                let counting = Task { @MainActor in
                    while !Task.isCancelled {
                        try? await Task.sleep(for: .seconds(5))
                        for (k, e) in colony.weather.skies.enumerated() {
                            say(String(format: "sky %d: %d falling on screen, born at row %.0f (%@ the top edge)", k + 1, e.sky.falling, e.sky.spawnTop,
                                       e.sky.spawnTop < 0 ? "above" : "below"))
                        }
                    }
                }
                if let stopAfter {
                    try? await Task.sleep(for: .seconds(stopAfter))
                    if args.contains("--stop-activity") { Activities.shared.stopAll(why: "--stop-activity") } else { colony.clearWeather(); colony.easeLight() }
                }
                while colony.weatherShowing || colony.weather.light != nil || colony.weather.stoppingSince != nil {
                    try? await Task.sleep(for: .seconds(0.2))
                }
                counting.cancel()
                try? await Task.sleep(for: .seconds(2))
                exit(0)
            }
        }
        // `--grab`: the first creature grabs the cursor now; every step on stderr
        // with the time since, then quit once it has let go.
        if CommandLine.arguments.contains("--grab"), let colony {
            let start = Date()
            colony.trace = { line in
                FileHandle.standardError.write(Data(String(format: "grab %6.2f  %@\n", Date().timeIntervalSince(start), line).utf8))
            }
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                colony.grabCursor(0)
                while colony.grab != nil { try? await Task.sleep(for: .seconds(0.1)) }
                try? await Task.sleep(for: .seconds(2))
                exit(0)
            }
        }
        // `--tea`: a tea party now, every line and voice cue on stderr with the
        // time since it started, then quit once the pair has walked on.
        // `--dive [--stop-after seconds]`, `--surf [--stop-after seconds]`: a dive or a surf on the real screen, every
        // step on stderr with its time and where the Stop button stands; quits once it is over, or presses Stop
        // activity after that many seconds. A click on the Stop button stops it too, and says so.
        let realRun = CommandLine.arguments.contains("--dive") ? "dive" : CommandLine.arguments.contains("--surf") ? "surf" : nil
        if let realRun, let colony {
            let start = Date(), args = CommandLine.arguments
            func log(_ line: String) { FileHandle.standardError.write(Data(String(format: "\(realRun) %7.2f  %@\n", Date().timeIntervalSince(start), line).utf8)) }
            colony.trace = { if $0.hasPrefix("dive") || $0.hasPrefix("say") || $0.hasPrefix("play surf") || $0.hasPrefix("stop button") { log($0) } }
            Activities.shared.trace = { log($0) }
            let stopAfter = args.firstIndex(of: "--stop-after").flatMap { args.indices.contains($0 + 1) ? Double(args[$0 + 1]) : nil }
            let running = { realRun == "dive" ? colony.isDiving : colony.play?.kind == .surf }
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                let started = realRun == "dive" ? colony.startDive() : colony.startPlay(.surf)
                guard started else { log("no \(realRun): \(colony.talkStatus)"); exit(1) }
                var stopped: Date?, button: CGRect?
                while true {
                    try? await Task.sleep(for: .seconds(0.05))
                    if let at = colony.stopButton(), button == nil {
                        button = at.frame
                        log(String(format: "stop button at (%.0f, %.0f) %.0f×%.0f on %@: %@", at.frame.minX, at.frame.minY, at.frame.width,
                                   at.frame.height, colony.overlays[at.overlay].display.name, StopButton.tag(spokenShortcut: colony.stopShortcutSpoken)))
                    }
                    if let stopAfter, stopped == nil, Date().timeIntervalSince(start) > stopAfter + 1 {
                        stopped = Date()
                        Activities.shared.stopAll()
                    }
                    if !running(), colony.overlays.allSatisfy({ !$0.hasWater }) {
                        if let stopped { log(String(format: "stop activity: the screen clear after %.2f s", Date().timeIntervalSince(stopped))) }
                        log(colony.overlays.allSatisfy { $0.stopButtonFrame == nil } ? "the Stop button is gone" : "the Stop button is STILL there")
                        try? await Task.sleep(for: .seconds(stopped == nil ? 3.5 : 0.5))
                        exit(0)
                    }
                }
            }
        }
        if CommandLine.arguments.contains("--tea"), let colony {
            let start = Date()
            colony.trace = { line in
                FileHandle.standardError.write(Data(String(format: "tea %7.2f  %@\n", Date().timeIntervalSince(start), line).utf8))
            }
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                colony.teaNow()
                try? await Task.sleep(for: .seconds(1))
                guard colony.teaParty != nil || colony.teaInvite != nil else { colony.trace?("no party: \(colony.talkStatus)"); exit(1) }
                while colony.teaParty != nil || colony.teaInvite != nil || !colony.chats.isEmpty { try? await Task.sleep(for: .seconds(0.1)) }
                colony.trace?("pair walks on")
                exit(0)
            }
        }
        // `--plot`: the first two creatures on screen get their next story now,
        // however long they have lived together; bond, story, their story so far
        // and prompt text on stderr, then quit.
        if CommandLine.arguments.contains("--plot"), let colony {
            let start = Date()
            colony.trace = { FileHandle.standardError.write(Data(String(format: "plot %6.2f  %@\n", Date().timeIntervalSince(start), $0).utf8)) }
            Task { @MainActor in
                guard colony.creatures.count >= 2 else { colony.trace?("needs two creatures"); exit(1) }
                let a = colony.character(forCreature: 0).name, b = colony.character(forCreature: 1).name
                colony.writePlotIfDue(a, b, now: true)
                // The built-in lines write it at once; a model in the background.
                guard colony.plotting.contains(Bonds.key(a, b)) || colony.bonds.bond(a, b)?.plot != nil else {
                    colony.trace?("not asked: \(colony.settings.brainProblem)"); exit(1)
                }
                while colony.plotting.contains(Bonds.key(a, b)) { try? await Task.sleep(for: .seconds(0.1)) }
                colony.trace?("story so far: \(colony.bonds.bond(a, b)?.chronicle ?? "-")")
                colony.trace?("\(a) hears: \(colony.relationship(of: 0, with: 1))")
                colony.trace?("\(b) hears: \(colony.relationship(of: 1, with: 0))")
                exit(colony.bonds.bond(a, b)?.plot == nil ? 1 : 0)
            }
        }
        // `--cast`: the brain model casts everyone on screen, one line each on stderr, then quit.
        if CommandLine.arguments.contains("--cast") {
            let voice = voice
            Task { @MainActor in
                var seen: [String] = []
                for name in voice.cast() where !seen.contains(name) {
                    seen.append(name)
                    do { FileHandle.standardError.write(Data("cast: \(name) → \(try await voice.castWithModel(name))\n".utf8)) }
                    catch { FileHandle.standardError.write(Data("cast: \(name) failed: \(error)\n".utf8)) }
                }
                exit(0)
            }
        }
        // `--say "text"`: one line in the current voice settings, its cues on stderr, then quit.
        if let at = CommandLine.arguments.firstIndex(of: "--say"), CommandLine.arguments.indices.contains(at + 1) {
            let text = CommandLine.arguments[at + 1], name = voice.cast().first ?? "Blocky"
            let voice = voice
            func log(_ s: String) { FileHandle.standardError.write(Data("say: \(s)\n".utf8)) }
            let started = voice.sayOnce(text, as: name) { cue in
                log("\(cue) · \(voice.status)")
                if cue == .done || cue == .dropped { exit(cue == .done ? 0 : 1) }
            }
            if !started { log("not said: \(voice.status)"); exit(1) }
            Task { @MainActor in try? await Task.sleep(for: .seconds(60)); log("timed out"); exit(2) }
        }
        // `--remind "text"`: a reminder delivered now, on the real screen, without saving it.
        if let at = CommandLine.arguments.firstIndex(of: "--remind"), CommandLine.arguments.indices.contains(at + 1), let colony {
            let text = CommandLine.arguments[at + 1]
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                colony.deliverNow(Reminders.Reminder(text: text, time: Date()))
            }
        }
        // `--note`: the paper note of Add a Reminder…; `--snapshot <file.png>` with it writes it to a file and quits.
        if CommandLine.arguments.contains("--note") {
            let note = note
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                note.show()
                guard let shot = CommandLine.arguments.firstIndex(of: "--snapshot"), CommandLine.arguments.indices.contains(shot + 1) else { return }
                try? await Task.sleep(for: .seconds(1))
                do { try note.snapshot(to: URL(fileURLWithPath: CommandLine.arguments[shot + 1])) } catch { FileHandle.standardError.write(Data("Ledgelings snapshot: \(error)\n".utf8)) }
                exit(0)
            }
        }
        // `--actions [--activities]`: the Creature Actions sheet (on its Activities page); `--snapshot <file.png>` with it writes it to a file and quits.
        // `--relationships [--snapshot out.png]`: the Relationships window, written to a PNG.
        if CommandLine.arguments.contains("--relationships") {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                relationshipsWindow.show()
                guard let shot = CommandLine.arguments.firstIndex(of: "--snapshot"), CommandLine.arguments.indices.contains(shot + 1) else { return }
                try? await Task.sleep(for: .seconds(2))
                do { try relationshipsWindow.snapshot(to: URL(fileURLWithPath: CommandLine.arguments[shot + 1])) } catch { FileHandle.standardError.write(Data("Ledgelings snapshot: \(error)\n".utf8)) }
                exit(0)
            }
        }
        if CommandLine.arguments.contains("--actions") {
            let actions = actions
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                actions.show(page: CommandLine.arguments.contains("--activities") ? .activities : CommandLine.arguments.contains("--styles") ? .styles : .main)
                guard let shot = CommandLine.arguments.firstIndex(of: "--snapshot"), CommandLine.arguments.indices.contains(shot + 1) else { return }
                try? await Task.sleep(for: .seconds(1))
                do { try actions.snapshot(to: URL(fileURLWithPath: CommandLine.arguments[shot + 1])) } catch { FileHandle.standardError.write(Data("Ledgelings snapshot: \(error)\n".utf8)) }
                exit(0)
            }
        }
        // `--settings <page>` (any `SettingsPage`, or the old `productivity`): open the window at launch, for
        // looking at it from a script. `--settings-search <words>` opens it with them in the search box.
        let search = CommandLine.arguments.firstIndex(of: "--settings-search").flatMap { CommandLine.arguments.indices.contains($0 + 1) ? CommandLine.arguments[$0 + 1] : nil }
        if let at = CommandLine.arguments.firstIndex(of: "--settings") ?? CommandLine.arguments.firstIndex(of: "--settings-search") {
            let name = CommandLine.arguments[at] == "--settings" && CommandLine.arguments.indices.contains(at + 1) ? CommandLine.arguments[at + 1] : ""
            settingsWindow.show(SettingsPage.named(name), search: search)
            // `--snapshot <file.png>` with it: write the window to a file two seconds later and quit.
            if let shot = CommandLine.arguments.firstIndex(of: "--snapshot"), CommandLine.arguments.indices.contains(shot + 1) {
                let out = URL(fileURLWithPath: CommandLine.arguments[shot + 1])
                Task { @MainActor [settingsWindow] in
                    try? await Task.sleep(for: .seconds(2))
                    do { try settingsWindow.snapshot(to: out) } catch { FileHandle.standardError.write(Data("Ledgelings snapshot: \(error)\n".utf8)) }
                    exit(0)
                }
            }
        }
    }

    private let actionsItem = NSMenuItem(title: "", action: #selector(openActions), keyEquivalent: "a")
    private let chatsItem = NSMenuItem(title: "", action: #selector(openChats), keyEquivalent: "h")
    private let settingsItem = NSMenuItem(title: "", action: #selector(openSettings), keyEquivalent: ",")
    private let clipHistoryItem = NSMenuItem(title: "", action: #selector(openClipHistory), keyEquivalent: "")
    private let clipSnippetsItem = NSMenuItem(title: "", action: #selector(openClipSnippets), keyEquivalent: "")
    private let editSnippetsItem = NSMenuItem(title: "", action: #selector(openSnippetsEditor), keyEquivalent: "")
    private let shotItem = NSMenuItem(title: "", action: #selector(takeShot), keyEquivalent: "")
    private let shotFullItem = NSMenuItem(title: "", action: #selector(takeFullShot), keyEquivalent: "")
    private let shotLastItem = NSMenuItem(title: "", action: #selector(takeLastShot), keyEquivalent: "")
    private let dictationItem = NSMenuItem(title: "", action: #selector(dictate), keyEquivalent: "")
    private let translateItem = NSMenuItem(title: "", action: #selector(openTranslate), keyEquivalent: "")
    private let readAloudItem = NSMenuItem(title: "", action: #selector(openReadAloud), keyEquivalent: "")
    private let stopReadingItem = NSMenuItem(title: "", action: #selector(stopReading), keyEquivalent: "")
    private let toolsItem = NSMenuItem(title: "", action: #selector(openToolsScreen), keyEquivalent: "")
    private let chatItem = NSMenuItem(title: "", action: #selector(openChat), keyEquivalent: "")
    private let fatigueItem = NSMenuItem(title: "", action: #selector(openFatigue), keyEquivalent: "")
    private let fatigueStatsItem = NSMenuItem(title: "", action: #selector(openFatigueStats), keyEquivalent: "")
    private let aboutItem = NSMenuItem(title: "", action: #selector(openAbout), keyEquivalent: "")
    private let quitItem = NSMenuItem(title: "", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

    /// The menu holds things to do now and windows to open, in groups: where they stand, what
    /// the creatures do, the tools, the one switch used often, the windows, Quit. Every switch and
    /// choice (revenge, deeds, language, the cursor's mood, the monitor) is in Settings, where its
    /// search finds it (docs/DESIGN.md).
    private func installStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = StatusIcon.image()
        let menu = NSMenu()
        menu.delegate = self
        func add(_ items: [NSMenuItem]) {
            for item in items {
                if item.action != nil { item.target = self } else if item.submenu == nil { item.isEnabled = false }
                menu.addItem(item)
            }
        }
        // Where they stand: the day, the talk, the next reminder (a click opens the reminders).
        add([phaseItem, talkStatusItem, nextReminderItem])
        menu.addItem(.separator())
        // What the creatures do now.
        weatherItem.submenu = NSMenu()
        holidaysItem.submenu = NSMenu()
        add([actionsItem, activitiesItem, diveItem, weatherItem, holidaysItem, stopWeatherItem, stopActivityItem])
        menu.addItem(.separator())
        // The tools.
        add([chatItem, toolsItem, fatigueItem, translateItem, readAloudItem, stopReadingItem, dictationItem,
             shotItem, shotFullItem, shotLastItem, clipHistoryItem, clipSnippetsItem, editSnippetsItem])
        menu.addItem(.separator())
        // The one switch kept here: toggled often, as the talk starts and stops being welcome.
        add([voiceItem])
        menu.addItem(.separator())
        // Windows.
        add([chatsItem, relationshipsItem, fatigueStatsItem, spendItem, settingsItem, aboutItem])
        menu.addItem(.separator())
        menu.addItem(quitItem)
        item.menu = menu
        statusItem = item
        retitleMenu()
    }

    /// The fixed titles, in the current language.
    private func retitleMenu() {
        actionsItem.title = tr("Creature Actions…")
        voiceItem.title = tr("Hear Them Talk")
        activitiesItem.title = tr("Activities…")
        diveItem.title = colony?.isDiving == true ? tr("Out of the Water") : tr("Go Scuba Diving")
        weatherItem.title = tr("Weather")
        let now = colony?.weather.spell.flatMap { $0.isEasing ? nil : $0.kind }
        weatherItem.submenu?.items = Weather.Kind.allCases.map { kind in
            let item = NSMenuItem(title: kind.title, action: #selector(weatherChosen(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = kind.rawValue
            item.state = now == kind ? .on : .off
            item.toolTip = kind.detail
            return item
        } + [.separator(), {
            let item = NSMenuItem(title: tr("Clear sky"), action: #selector(weatherChosen(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = "clear"
            item.state = now == nil ? .on : .off
            item.toolTip = tr("Let the snow ease off now")
            return item
        }(), {
            let item = NSMenuItem(title: tr("Pause Snow for Today"), action: #selector(togglePauseWeather), keyEquivalent: "")
            item.target = self
            item.state = settings.weatherPaused() ? .on : .off
            item.toolTip = tr("No snow until tomorrow; what is falling now stops")
            return item
        }(), .separator(), {
            let item = NSMenuItem(title: tr("Snow Settings…"), action: #selector(openWeatherSettings), keyEquivalent: "")
            item.target = self
            return item
        }()]
        retitleHolidays()
        stopWeatherItem.title = tr("Stop Snow")
        stopWeatherItem.toolTip = tr("The snow fades out now, and the snow lying goes")
        stopWeatherItem.isHidden = colony?.weatherRunning != true
        stopActivityItem.title = settings.stopActivityShortcutEnabled
            ? tr("Stop Activity (%@)", GlobalShortcut.spoken(settings.stopActivityShortcut)) : tr("Stop Activity")
        stopActivityItem.isEnabled = Activities.shared.isRunning
        chatsItem.title = tr("Chat History…")
        relationshipsItem.title = tr("Relationships…")
        settingsItem.title = tr("Settings…")
        quitItem.title = tr("Quit Ledgelings")
        clipHistoryItem.title = tr("Clipboard History…")
        clipSnippetsItem.title = tr("Paste a Snippet…")
        editSnippetsItem.title = tr("Edit Snippets…")
        for (item, shortcut, on) in [(clipHistoryItem, settings.clipHistoryShortcut, settings.clipHistoryShortcutEnabled),
                                     (clipSnippetsItem, settings.clipSnippetsShortcut, settings.clipSnippetsShortcutEnabled)] {
            item.isHidden = !settings.clipboardEnabled
            let key = GlobalShortcut.keyName(shortcut.keyCode).lowercased()
            item.keyEquivalent = on && key.count == 1 ? key : ""
            item.keyEquivalentModifierMask = GlobalShortcut.flags(shortcut.modifiers)
        }
        editSnippetsItem.isHidden = !settings.clipboardEnabled
        shotItem.title = tr("Take a Screenshot…")
        shotFullItem.title = tr("Screenshot the Full Screen")
        shotLastItem.title = tr("Screenshot the Last Rectangle")
        for (item, shortcut, on) in [(shotItem, settings.shotCaptureShortcut, settings.shotCaptureShortcutEnabled),
                                     (shotFullItem, settings.shotFullShortcut, settings.shotFullShortcutEnabled),
                                     (shotLastItem, settings.shotLastShortcut, settings.shotLastShortcutEnabled)] {
            item.isHidden = !settings.shotEnabled
            let key = GlobalShortcut.keyName(shortcut.keyCode).lowercased()
            item.keyEquivalent = on && key.count == 1 ? key : ""
            item.keyEquivalentModifierMask = GlobalShortcut.flags(shortcut.modifiers)
        }
        dictationItem.title = dictation.isRecording ? tr("Stop Dictating") : tr("Dictate")
        dictationItem.isHidden = !settings.dictationEnabled
        let dictationKey = GlobalShortcut.keyName(settings.dictationShortcut.keyCode).lowercased()
        dictationItem.keyEquivalent = settings.dictationShortcutEnabled && dictationKey.count == 1 ? dictationKey : ""
        dictationItem.keyEquivalentModifierMask = GlobalShortcut.flags(settings.dictationShortcut.modifiers)
        translateItem.title = tr("Translate…")
        translateItem.isHidden = !settings.translateEnabled
        let translateKey = GlobalShortcut.keyName(settings.translateShortcut.keyCode).lowercased()
        translateItem.keyEquivalent = settings.translateShortcutEnabled && translateKey.count == 1 ? translateKey : ""
        translateItem.keyEquivalentModifierMask = GlobalShortcut.flags(settings.translateShortcut.modifiers)
        readAloudItem.title = tr("Read Aloud…")
        readAloudItem.isHidden = !settings.readAloudEnabled
        let readKey = GlobalShortcut.keyName(settings.readAloudShortcut.keyCode).lowercased()
        readAloudItem.keyEquivalent = settings.readAloudShortcutEnabled && readKey.count == 1 ? readKey : ""
        readAloudItem.keyEquivalentModifierMask = GlobalShortcut.flags(settings.readAloudShortcut.modifiers)
        chatItem.title = tr("Chat with the Creatures…")
        chatItem.isHidden = !settings.chatEnabled
        let chatKey = GlobalShortcut.keyName(settings.chatShortcut.keyCode).lowercased()
        chatItem.keyEquivalent = settings.chatShortcutEnabled && chatKey.count == 1 ? chatKey : ""
        chatItem.keyEquivalentModifierMask = GlobalShortcut.flags(settings.chatShortcut.modifiers)
        fatigueItem.title = tr("Fatigue Check…")
        fatigueItem.isHidden = !settings.fatigueEnabled
        let fatigueKey = GlobalShortcut.keyName(settings.fatigueShortcut.keyCode).lowercased()
        fatigueItem.keyEquivalent = settings.fatigueShortcutEnabled && fatigueKey.count == 1 ? fatigueKey : ""
        fatigueItem.keyEquivalentModifierMask = GlobalShortcut.flags(settings.fatigueShortcut.modifiers)
        fatigueStatsItem.title = tr("Fatigue Stats…")
        fatigueStatsItem.isHidden = !settings.fatigueEnabled
        stopReadingItem.title = tr("Stop Reading")
        stopReadingItem.isHidden = !readAloud.player.isActive
        aboutItem.title = tr("About Ledgelings")
        toolsItem.title = tr("Tools…")
        toolsItem.isHidden = !settings.toolsScreenEnabled
        let toolsKey = GlobalShortcut.keyName(settings.toolsScreenShortcut.keyCode).lowercased()
        toolsItem.keyEquivalent = settings.toolsScreenShortcutEnabled && toolsKey.count == 1 ? toolsKey : ""
        toolsItem.keyEquivalentModifierMask = GlobalShortcut.flags(settings.toolsScreenShortcut.modifiers)
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        retitleMenu()
        guard let colony else { return }
        let left = Int(colony.secondsLeftInPhase.rounded(.up))
        let clock = String(format: "%d:%02d", left / 60, left % 60)
        phaseItem.title = colony.isNight ? tr("Night — they wake in %@", clock) : tr("Day — they sleep in %@", clock)
        if settings.nightMinutes == 0 { phaseItem.title = tr("Always day — night is set to 0") }
        voiceItem.state = settings.voiceEnabled ? .on : .off
        if let next = reminders.book.upcoming {
            nextReminderItem.title = "   " + tr("Next: %@, %@", String(next.text.prefix(40)), Reminders.when(next.time, now: Date()))
                + (settings.remindersEnabled ? "" : " " + tr("(off)"))
            nextReminderItem.isHidden = false
        } else {
            nextReminderItem.isHidden = true
        }
        talkStatusItem.title = "   " + String(colony.talkStatus.prefix(70))
        let s = spend.summary
        spendItem.title = tr("Spent: %@ today, %@ this month", Spend.label(s.today.cost), Spend.label(s.month.cost))
        spendItem.isHidden = s.allTime.calls == 0
        if colony.isHiding {
            let back = Int(colony.hideout.remaining(at: colony.elapsed).rounded(.up))
            phaseItem.title = back > 0 ? tr("Hiding in the house — out in %@", String(format: "%d:%02d", back / 60, back % 60)) : tr("Coming home…")
        }
    }

    @objc private func openAbout() { About.show() }
    @objc private func openActions() { actions.show() }
    @objc private func openRelationships() { relationshipsWindow.show() }

    /// The seed, from the Relationships tab: its log in a line for the tab.
    private func seedMemory(dryRun: Bool) async -> String {
        guard let colony else { return tr("The creatures are not on screen.") }
        let report = await colony.seedMemory(dryRun: dryRun) { FileHandle.standardError.write(Data(($0 + "\n").utf8)) }
        return dryRun ? tr("%@ to read, about %@ tokens to send. Nothing was sent.", trCount(report.pairs.count, "pair", "pairs"), "\(report.tokens)")
                      : tr("%@ read in. See them in Relationships….", trCount(report.pairs.count, "pair", "pairs"))
    }
    @objc private func openClipHistory() { picker.show(.recent) }
    @objc private func openClipSnippets() { picker.show(.snippets) }
    @objc private func openSnippetsEditor() { snippetsWindow.show() }
    // From the menu: once it has closed, so it is not in the picture.
    @objc private func takeShot() { Task { @MainActor in try? await Task.sleep(for: .milliseconds(250)); shots.withToolbar() } }
    @objc private func takeFullShot() { Task { @MainActor in try? await Task.sleep(for: .milliseconds(250)); shots.fullScreen() } }
    @objc private func takeLastShot() { Task { @MainActor in try? await Task.sleep(for: .milliseconds(250)); shots.lastRectangle() } }

    // From the menu: once it has closed, so the app in front is the one dictated into.
    @objc private func dictate() { Task { @MainActor in try? await Task.sleep(for: .milliseconds(250)); dictation.press() } }

    // From the menu: once it has closed, so the sheet knows the app that was in front.
    @objc private func openToolsScreen() { Task { @MainActor in try? await Task.sleep(for: .milliseconds(250)); toolsScreen.show() } }
    @objc private func openTranslate() { Task { @MainActor in try? await Task.sleep(for: .milliseconds(250)); translate.sheet.show() } }
    @objc private func openReadAloud() { Task { @MainActor in try? await Task.sleep(for: .milliseconds(250)); if !readAloud.sheet.isUp { readAloud.sheet.toggle() } } }
    @objc private func stopReading() { readAloud.player.stop() }
    @objc private func openFatigue() { Task { @MainActor in try? await Task.sleep(for: .milliseconds(250)); if !fatigue.isUp { fatigue.show() } } }
    @objc private func openFatigueStats() { fatigueStats.show() }
    @objc private func openChat() { Task { @MainActor in try? await Task.sleep(for: .milliseconds(250)); if !chat.isUp { chat.show() } } }

    /// The chat shortcut from any app, for `--shortcut`: said, then quit once the window is closed.
    private func chatShortcutPressed() {
        guard CommandLine.arguments.contains("--shortcut") else { return }
        FileHandle.standardError.write(Data("shortcut pressed: chat\n".utf8))
        Task { @MainActor in try? await Task.sleep(for: .seconds(2)); while chat.isUp { try? await Task.sleep(for: .seconds(0.2)) }; exit(0) }
    }

    /// The read-aloud shortcut from any app, for `--shortcut`: said, then quit once the sheet is closed.
    private func readAloudShortcutPressed() {
        guard CommandLine.arguments.contains("--shortcut") else { return }
        FileHandle.standardError.write(Data("shortcut pressed: read aloud\n".utf8))
        Task { @MainActor in try? await Task.sleep(for: .seconds(2)); while readAloud.sheet.isUp { try? await Task.sleep(for: .seconds(0.2)) }; readAloud.player.stop(); exit(0) }
    }

    /// A translate shortcut from any app, for `--shortcut`: said, then quit once the sheet is closed.
    private func translateShortcutPressed(_ which: String) {
        guard CommandLine.arguments.contains("--shortcut") else { return }
        FileHandle.standardError.write(Data("shortcut pressed: \(which == "type" ? "translate" : "translate last copy")\n".utf8))
        Task { @MainActor in try? await Task.sleep(for: .seconds(2)); while translate.sheet.isUp { try? await Task.sleep(for: .seconds(0.2)) }; exit(0) }
    }

    /// The dictation shortcut from any app, for `--shortcut`: said, then quit once it has listened and written.
    private func dictationShortcutPressed() {
        guard CommandLine.arguments.contains("--shortcut") else { return }
        FileHandle.standardError.write(Data("shortcut pressed: dictation \(dictation.isRecording ? "stops" : "starts")\n".utf8))
        Task { @MainActor in try? await Task.sleep(for: .seconds(2)); while dictation.isBusy { try? await Task.sleep(for: .seconds(0.2)) }; exit(0) }
    }

    /// A screenshot shortcut from any app, for `--shortcut`: said, then quit once the shot is done with.
    private func shotShortcutPressed(_ name: String) {
        guard CommandLine.arguments.contains("--shortcut") else { return }
        FileHandle.standardError.write(Data("shortcut pressed: \(name)\n".utf8))
        Task { @MainActor in try? await Task.sleep(for: .seconds(2)); while shots.isUp { try? await Task.sleep(for: .seconds(0.2)) }; exit(0) }
    }

    /// A clipboard shortcut from any app: its picker up, or switched, or away.
    private func clipShortcutPressed(_ group: ClipPickerModel.Group) {
        picker.toggle(group)
        if CommandLine.arguments.contains("--shortcut") {
            FileHandle.standardError.write(Data("shortcut pressed: \(group == .recent ? "history" : "snippets") picker \(picker.isUp ? "up" : "away")\n".utf8))
            Task { @MainActor in try? await Task.sleep(for: .seconds(2)); exit(0) }
        }
    }

    /// The shortcut from any app: the sheet comes up, or goes away if it is up.
    private func shortcutPressed() {
        actions.toggle()
        if CommandLine.arguments.contains("--shortcut") {
            FileHandle.standardError.write(Data("shortcut pressed: sheet \(actions.isUp ? "up" : "away")\n".utf8))
            Task { @MainActor in try? await Task.sleep(for: .seconds(2)); exit(0) }
        }
    }

    /// Creature Actions… in the menu wears the shortcut from any app, so it can be
    /// learnt there; ⌘A, which only works with the menu open, while there is none.
    private func showShortcutInMenu(_ shortcut: Shortcut?) {
        let key = shortcut.map { GlobalShortcut.keyName($0.keyCode).lowercased() } ?? ""
        guard let shortcut, key.count == 1 else {
            actionsItem.keyEquivalent = "a"
            actionsItem.keyEquivalentModifierMask = .command
            return
        }
        actionsItem.keyEquivalent = key
        actionsItem.keyEquivalentModifierMask = GlobalShortcut.flags(shortcut.modifiers)
    }

    /// Opened again while running: with the icon hidden, the way in that needs no shortcut.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        actions.reopened()
        return false
    }

    private func follow(_ link: ActionsLink) {
        switch link {
        case .settings: openSettings()
        case .chats: openChats()
        case .quit: NSApp.terminate(nil)
        case .chat:
            NSApp.deactivate()
            Task { @MainActor in try? await Task.sleep(for: .milliseconds(200)); chat.show() }
        case .tools:
            // The Actions sheet made Ledgelings the active app: give the keyboard back
            // first, so a tool that pastes pastes into the app you were in.
            NSApp.deactivate()
            Task { @MainActor in try? await Task.sleep(for: .milliseconds(200)); toolsScreen.show() }
        }
    }

    /// What each tile of the Tools screen starts, whether it is on, its shortcut, and its shortcut from any app.
    private func setUpToolsScreen() {
        toolsScreen.start = { [weak self] tool in
            guard let self else { return }
            switch tool {
            case .translate: translate.sheet.show()
            case .readAloud: if !readAloud.sheet.isUp { readAloud.sheet.toggle() }
            case .dictation: dictation.press()
            case .screenshot: shots.withToolbar()
            case .fullScreen: shots.fullScreen()
            case .lastRectangle: shots.lastRectangle()
            case .clipHistory: picker.show(.recent)
            case .snippets: picker.show(.snippets)
            case .reminder: openReminders()
            case .dive: toggleDive()
            case .chat: chat.show()
            case .fatigue: fatigue.show()
            }
        }
        toolsScreen.isOn = { [weak self] tool in
            guard let s = self?.settings else { return false }
            switch tool {
            case .translate: return s.translateEnabled
            case .readAloud: return s.readAloudEnabled
            case .dictation: return s.dictationEnabled
            case .screenshot, .fullScreen, .lastRectangle: return s.shotEnabled
            case .clipHistory, .snippets: return s.clipboardEnabled
            case .reminder: return s.remindersEnabled
            case .dive: return true
            case .chat: return s.chatEnabled
            case .fatigue: return s.fatigueEnabled
            }
        }
        toolsScreen.shortcutLabel = { [weak self] tool in
            guard let s = self?.settings else { return nil }
            let pair: (Bool, Shortcut)? = switch tool {
            case .translate: (s.translateShortcutEnabled, s.translateShortcut)
            case .readAloud: (s.readAloudShortcutEnabled, s.readAloudShortcut)
            case .chat: (s.chatShortcutEnabled, s.chatShortcut)
            case .fatigue: (s.fatigueShortcutEnabled, s.fatigueShortcut)
            case .dictation: (s.dictationShortcutEnabled, s.dictationShortcut)
            case .screenshot: (s.shotCaptureShortcutEnabled, s.shotCaptureShortcut)
            case .fullScreen: (s.shotFullShortcutEnabled, s.shotFullShortcut)
            case .lastRectangle: (s.shotLastShortcutEnabled, s.shotLastShortcut)
            case .clipHistory: (s.clipHistoryShortcutEnabled, s.clipHistoryShortcut)
            case .snippets: (s.clipSnippetsShortcutEnabled, s.clipSnippetsShortcut)
            case .reminder, .dive: nil
            }
            return pair.flatMap { $0.0 ? GlobalShortcut.label($0.1) : nil }
        }
        toolsScreen.openSettings = { [weak self] in self?.settingsWindow.show($0) }
        toolsScreen.takeShortcut { [weak self] in self?.toolsShortcutPressed() }
    }

    /// The fatigue check: its shortcut, its stats, the Settings page's buttons and the daily reminder.
    private func setUpFatigue() {
        fatigue.openStats = { [weak self] in self?.fatigueStats.show() }
        fatigue.takeShortcut { [weak self] in self?.fatigueShortcutPressed() }
        settingsWindow.startFatigue = { [weak self] in self?.fatigue.show() }
        settingsWindow.openFatigueStats = { [weak self] in self?.fatigueStats.show() }
        fatigueReminder = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.remindOfFatigue() }
        }
    }

    /// Once a day at the chosen time, while there is no check yet today, a paper plane says so.
    private func remindOfFatigue(now: Date = Date()) {
        guard settings.fatigueEnabled, settings.fatigueReminderEnabled, let colony, !fatigue.isUp,
              Fatigue.reminderDue(now: now, minute: settings.fatigueReminderMinute, lastDay: settings.fatigueReminderDay, sessions: fatigueBook.sessions)
        else { return }
        settings.fatigueReminderDay = Fatigue.dayKey(now)
        colony.deliverNow(Reminders.Reminder(text: tr("Time for your fatigue check: Fatigue Check… in the menu"), time: now))
    }

    /// The check's shortcut from any app, for `--shortcut`: said, then quit once the check is closed.
    private func fatigueShortcutPressed() {
        guard CommandLine.arguments.contains("--shortcut") else { return }
        FileHandle.standardError.write(Data("shortcut pressed: fatigue check\n".utf8))
        Task { @MainActor in try? await Task.sleep(for: .seconds(2)); while fatigue.isUp { try? await Task.sleep(for: .seconds(0.2)) }; exit(0) }
    }

    /// The Tools screen's shortcut from any app, for `--shortcut`: said, then quit once the screen is closed.
    private func toolsShortcutPressed() {
        guard CommandLine.arguments.contains("--shortcut") else { return }
        FileHandle.standardError.write(Data("shortcut pressed: tools\n".utf8))
        Task { @MainActor in try? await Task.sleep(for: .seconds(2)); while toolsScreen.isUp { try? await Task.sleep(for: .seconds(0.2)) }; exit(0) }
    }
    @objc private func toggleVoice() { settings.voiceEnabled.toggle() }
    /// The games, on the Actions sheet's inner page: Play Now for each, and games on or off.
    @objc private func openActivities() { actions.show(page: .activities) }

    /// Everything that runs for a while registers its stop; Stop activity (the
    /// shortcut, the menu, the Stop button) calls them all.
    private func setUpActivities() {
        let activities = Activities.shared
        // Surfing is a game, but its water and score go with it at once.
        activities.register(.surf, isRunning: { [weak self] in self?.colony?.play?.kind == .surf }, stop: { [weak self] in
            self?.colony?.stopSurf(); self?.colony?.render()
        })
        activities.register(.dive, isRunning: { [weak self] in self?.colony?.isDiving == true }, stop: { [weak self] in self?.colony?.stopDive() })
        activities.register(.game, isRunning: { [weak self] in self?.colony?.play != nil }, stop: { [weak self] in
            self?.colony?.endPlay(completed: false); self?.colony?.render()
        })
        // The snow fades out over a second, the piles with it; nothing is switched off.
        activities.register(.weather, isRunning: { [weak self] in self?.colony?.weatherRunning == true },
                            stop: { [weak self] in self?.colony?.stopWeather(why: "stop activity") })
        stopShortcut = GlobalShortcut(settings: settings, enabled: settings.$stopActivityShortcutEnabled, shortcut: settings.$stopActivityShortcut,
                                      problem: { [weak settings] in if settings?.stopActivityShortcutProblem != $0 { settings?.stopActivityShortcutProblem = $0 } },
                                      pressed: { [weak self] in self?.stopActivity() })
        settingsWindow.startDive = { [weak self] in self?.colony?.startDive() }
        settingsWindow.previewEffect = { [weak self] name in if self?.colony?.preview(name) != true { NSSound.beep() } }
        settingsWindow.playWeather = { [weak self] name in self?.playWeather(name) }
        settingsWindow.allowCalendar = { [weak self] in
            Task { @MainActor in
                guard let colony = self?.colony else { return }
                if !(await colony.fx.meetings.ask()) { NSSound.beep() }
            }
        }
    }

    /// Holidays: each prop put away or brought out, the candles lit now as a preview, and the page.
    private func retitleHolidays() {
        holidaysItem.title = tr("Holidays")
        func entry(_ title: String, _ tip: String, _ name: String, enabled: Bool = true) -> NSMenuItem {
            let item = NSMenuItem(title: title, action: #selector(holidayChosen(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = name
            item.toolTip = tip
            item.isEnabled = enabled
            return item
        }
        let shown = { (prop: Holidays.Prop) in self.colony?.propShown(prop) == true }
        var items: [NSMenuItem] = []
        if settings.hanukkahEnabled {
            items.append(shown(.hanukkiah)
                ? entry(tr("Put the Hanukkiah Away"), tr("It goes now and stays away until next Hanukkah"), "hide hanukkiah")
                : entry(tr("Bring Out the Hanukkiah"), tr("A creature carries it out now"), "show hanukkiah"))
            items.append(entry(tr("Light the Candles Now"), tr("A creature lights them for a minute, as a preview; it counts for nothing"), "light"))
        }
        if settings.christmasEnabled {
            items.append(shown(.tree)
                ? entry(tr("Put the Tree Away"), tr("It goes now and stays away until next Christmas"), "hide tree")
                : entry(tr("Bring Out the Tree"), tr("A creature carries it out now"), "show tree"))
        }
        if !items.isEmpty { items.append(.separator()) }
        items.append(entry(tr("Holiday Settings…"), tr("Hanukkah, Christmas, where you are"), "settings"))
        holidaysItem.submenu?.items = items
    }

    @objc private func holidayChosen(_ item: NSMenuItem) { playHoliday(item.representedObject as? String ?? "") }

    func playHoliday(_ name: String) {
        guard name != "settings" else { settingsWindow.show(.holidays); return }
        guard let colony else { return }
        switch name {
        case "hide hanukkiah": colony.putAway(.hanukkiah)
        case "show hanukkiah": colony.bringOut(.hanukkiah)
        case "hide tree": colony.putAway(.tree)
        case "show tree": colony.bringOut(.tree)
        case "light": colony.previewCandles()
        default: break
        }
    }

    @objc private func weatherChosen(_ item: NSMenuItem) { playWeather(item.representedObject as? String ?? "clear") }
    @objc private func stopWeather() { playWeather("stop") }
    @objc private func togglePauseWeather() { playWeather(settings.weatherPaused() ? "resume" : "pause") }
    @objc private func openWeatherSettings() { settingsWindow.show(.weather) }

    /// Snow by name now (`snow`), `clear` (ease off), `stop` (fade out at once), `pause` (for today) or `resume`;
    /// the winter's light snow (`winter`): from the menu, the Snow page and Creature Actions.
    func playWeather(_ name: String) {
        guard let colony else { return }
        switch name {
        case "clear": colony.clearWeather()
        case "stop": colony.stopWeather(why: "Stop Weather")
        case "pause":
            settings.pauseWeather(true)
            colony.stopWeather(why: "paused for today")
        case "resume": settings.pauseWeather(false)
        default:
            if let kind = Weather.Kind(rawValue: name) { colony.startWeather(kind) }
            else if let moment = Effects.Moment(rawValue: name), moment.ambient { if !colony.startLight(moment, byHand: true) { NSSound.beep() } }
        }
    }

    @objc private func toggleDive() {
        guard let colony else { return }
        if colony.isDiving { colony.stopDive() } else if !colony.startDive() { NSSound.beep() }
    }

    /// Stop activity: whatever runs stops at once.
    @objc private func stopActivity() {
        let stopped = Activities.shared.stopAll()
        if CommandLine.arguments.contains("--shortcut") {
            FileHandle.standardError.write(Data("shortcut pressed: stop activity (\(stopped.isEmpty ? "nothing running" : stopped.map(\.rawValue).joined(separator: ", ")))\n".utf8))
            exit(0)
        }
    }

    /// A creature holding the cursor lets go the moment the screen sleeps or locks,
    /// the user switches away, or the app quits.
    private func freeTheCursorWhenTheScreenGoes() {
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.willSleepNotification,
                     NSWorkspace.sessionDidResignActiveNotification] {
            workspace.addObserver(self, selector: #selector(freeTheCursor), name: name, object: nil)
        }
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(freeTheCursor),
                                                            name: .init("com.apple.screenIsLocked"), object: nil)
    }

    @objc private func freeTheCursor() { colony?.letGoOfCursor(.escape) }

    func applicationWillTerminate(_ notification: Notification) { colony?.letGoOfCursor(.escape) }
    @objc private func openSettings() { settingsWindow.show() }
    @objc private func openChats() { settingsWindow.show(.chats) }
    @objc private func openReminders() { settings.reminderPaperNote ? note.show() : settingsWindow.show(.reminders) }
    @objc private func openReminderList() { settingsWindow.show(.reminders) }
    @objc private func openSpend() { settingsWindow.show(.costs) }
}
