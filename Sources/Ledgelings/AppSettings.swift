import Combine
import Foundation
import LedgelingsCore

/// Everything the user can change, saved to UserDefaults as it changes.
@MainActor
final class AppSettings: ObservableObject {
    static let countRange = 1...24
    /// Screen points per sprite pixel. Half steps stay crisp on a Retina display.
    static let sizeRange = 1.0...5.0
    static let sizeStep = 0.5
    static let defaultColors = ["#ff8a3d", "#3dc7b5", "#ff6fa3", "#ffd23d", "#9b7bff", "#7bd65a"]

    /// What the app and the creatures speak; the app hands it to `Language.choose`. Prompts and built-in lines the user
    /// never edited follow it; edited ones stay as they were written.
    /// A window or sheet the owner dragged somewhere reopens there (`WindowPlaces`).
    @Published var rememberWindowPlaces: Bool { didSet { save(rememberWindowPlaces, "rememberWindowPlaces") } }
    /// Each moved window's top-left in screen points, by `WindowPlaces.Window.rawValue`: [x, y].
    @Published var windowPlaces: [String: [Double]] { didSet { save(windowPlaces, "windowPlaces") } }

    @Published var language: Language {
        didSet {
            save(language.rawValue, "language")
            followLanguage()
        }
    }
    @Published var creatureCount: Int { didSet { save(creatureCount, "creatureCount") } }
    /// The monitor the creatures live on, by its id (`HomeScreen`, the display's UUID); empty: every monitor.
    /// Kept while that monitor is unplugged (they live on all meanwhile) and applied again when it is back.
    @Published var homeScreen: String { didSet { save(homeScreen, "homeScreen") } }
    /// That monitor's name when it was chosen, to show while it is away.
    @Published var homeScreenName: String { didSet { save(homeScreenName, "homeScreenName") } }
    /// Names of the sprite sheets in use; creature i wears species i, wrapping round.
    @Published var species: [String] { didSet { save(species, "species") } }
    /// Creature number i wears colour i, wrapping round when there are more creatures than colours.
    @Published var colors: [String] { didSet { save(colors, "colors") } }
    /// Each creature gets its own size somewhere from `minSize` to `maxSize`.
    /// Setting one past the other drags the other along, so min <= max always holds.
    @Published var minSize: Double {
        didSet { save(minSize, "minSize"); if maxSize < minSize { maxSize = minSize } }
    }
    @Published var maxSize: Double {
        didSet { save(maxSize, "maxSize"); if minSize > maxSize { minSize = maxSize } }
    }
    @Published var dayMinutes: Double { didSet { save(dayMinutes, "dayMinutes") } }
    /// Zero means they never sleep.
    @Published var nightMinutes: Double { didSet { save(nightMinutes, "nightMinutes") } }

    // MARK: Patience

    /// Times in a row a creature can be chased by the cursor or picked up before it complains.
    static let complainAfterRange = 1...20
    /// Seconds of peace that start its count over.
    static let complainCalmRange = 5.0...120.0
    /// Pushed around by the cursor too often in a row, a creature tells the user off.
    @Published var complainEnabled: Bool { didSet { save(complainEnabled, "complainEnabled") } }
    @Published var complainAfter: Int { didSet { save(complainAfter, "complainAfter") } }
    @Published var complainCalmSeconds: Double { didSet { save(complainCalmSeconds, "complainCalmSeconds") } }
    /// What the creatures make of the cursor: a playmate, nothing at all, or a menace. The app hands it
    /// to `CursorMood.choose`; prompts, built-in lines and complaints follow it.
    @Published var cursorMood: CursorMood { didSet { save(cursorMood.rawValue, "cursorMood") } }

    // MARK: Chases

    /// Percent of the moments they could bring their count up that they do.
    static let huntTalkChanceRange = 0.0...100.0
    /// Hunts in one day before a creature keeps further from the cursor (menace mood only).
    static let huntWaryAfterRange = 5...200
    /// Count every chase and pick-up, per character: today, this week, in all (`Hunts`).
    @Published var huntCountEnabled: Bool { didSet { save(huntCountEnabled, "huntCountEnabled") } }
    /// The creatures know their count: it reaches the prompts and the built-in lines.
    @Published var huntTalkEnabled: Bool { didSet { save(huntTalkEnabled, "huntTalkEnabled") } }
    @Published var huntTalkChance: Double { didSet { save(huntTalkChance, "huntTalkChance") } }
    /// In the menace mood, much-hunted creatures jump away from further off.
    @Published var huntWary: Bool { didSet { save(huntWary, "huntWary") } }
    @Published var huntWaryAfter: Int { didSet { save(huntWaryAfter, "huntWaryAfter") } }

    // MARK: Revenge

    /// Chases or pick-ups of one creature, inside the window, before it grabs the cursor.
    static let revengeAfterRange = 3...50
    /// Seconds those chases must fall within.
    static let revengeWindowRange = 30.0...600.0
    /// Longest a creature may hold the cursor, in seconds; then it lets go by itself. 0: until shaken off.
    static let revengeHoldRange = 0.0...30.0
    /// Seconds between tellings-off while it holds on. 0: only the first.
    static let revengeTauntRange = 0.0...60.0
    /// Quick back-and-forth strokes it takes to shake a creature off.
    static let revengeShakesRange = 2...16
    /// Points a stroke must travel one way before turning back counts as a shake.
    static let revengeShakeStrokeRange = 10.0...60.0
    /// Seconds the shakes must fall within.
    static let revengeShakeWindowRange = 1.0...4.0
    /// Minutes after one grab before any creature grabs again.
    static let revengeCooldownRange = 1.0...120.0
    /// Hunted too often in a short time, a creature grabs the cursor and shames the user until shaken off.
    @Published var revengeEnabled: Bool { didSet { save(revengeEnabled, "revengeEnabled") } }
    @Published var revengeAfter: Int { didSet { save(revengeAfter, "revengeAfter") } }
    @Published var revengeWindowSeconds: Double { didSet { save(revengeWindowSeconds, "revengeWindowSeconds") } }
    @Published var revengeHoldSeconds: Double { didSet { save(revengeHoldSeconds, "revengeHoldSeconds") } }
    @Published var revengeTauntSeconds: Double { didSet { save(revengeTauntSeconds, "revengeTauntSeconds") } }
    @Published var revengeShakes: Int { didSet { save(revengeShakes, "revengeShakes") } }
    @Published var revengeShakeStroke: Double { didSet { save(revengeShakeStroke, "revengeShakeStroke") } }
    @Published var revengeShakeWindowSeconds: Double { didSet { save(revengeShakeWindowSeconds, "revengeShakeWindowSeconds") } }
    /// Off, the creature rides along on the pointer; on, it holds the pointer where it was.
    @Published var revengePinsCursor: Bool { didSet { save(revengePinsCursor, "revengePinsCursor") } }
    @Published var revengeCooldownMinutes: Double { didSet { save(revengeCooldownMinutes, "revengeCooldownMinutes") } }

    // MARK: Tea parties

    /// Share of bumps, in percent, that become a tea party instead of a quick word.
    static let teaChanceRange = 1.0...100.0
    /// Minutes a tea party lasts.
    static let teaMinutesRange = 1.0...10.0
    /// Seconds of quiet sipping between one story and the next.
    static let teaSipRange = 0.0...30.0
    /// Two creatures who bump into each other now and then sit down to tea and tell each other their life stories.
    @Published var teaPartiesEnabled: Bool { didSet { save(teaPartiesEnabled, "teaPartiesEnabled") } }
    /// The Creature Actions sheet stays up after a tile is pressed, for another go. Off: it folds away.
    @Published var actionsStayOpen: Bool { didSet { save(actionsStayOpen, "actionsStayOpen") } }
    /// A shortcut that works in every app, for when the menu bar has no room for the icon.
    @Published var shortcutEnabled: Bool { didSet { save(shortcutEnabled, "shortcutEnabled") } }
    @Published var shortcut: Shortcut {
        didSet { save(shortcut.keyCode, "shortcutKeyCode"); save(shortcut.modifiers.rawValue, "shortcutModifiers") }
    }
    /// Opening the app again while it runs (Spotlight, Finder, the Dock) brings the Creature Actions sheet up.
    @Published var reopenShowsActions: Bool { didSet { save(reopenShowsActions, "reopenShowsActions") } }
    /// The settings window is listening for a new shortcut, so the old one is let go. Not saved.
    @Published var recordingShortcut = false
    /// Why the shortcut does nothing, when the system refused it; empty while all is well. Not saved.
    @Published var shortcutProblem = ""
    @Published var teaPartyChance: Double { didSet { save(teaPartyChance, "teaPartyChance") } }
    @Published var teaPartyMinutes: Double { didSet { save(teaPartyMinutes, "teaPartyMinutes") } }
    @Published var teaSipSeconds: Double { didSet { save(teaSipSeconds, "teaSipSeconds") } }

    // MARK: Talk

    /// Where the words come from. The built-in lines need nothing set up.
    enum Brain: String, CaseIterable, Codable, Sendable {
        case script, lmStudio, openRouter

        var title: String {
            switch self {
            case .script: tr("Built-in lines")
            case .lmStudio: ChatClient.Provider.lmStudio.title
            case .openRouter: ChatClient.Provider.openRouter.title
            }
        }
    }

    static let defaultTalkServer = "http://localhost:1234"
    static let defaultTalkModel = "google/gemma-3-1b"
    static let defaultOpenRouterModel = "anthropic/claude-haiku-4.5"
    /// Seconds a speech bubble stays up, for a line of typical length.
    static let bubbleRange = 4.0...60.0
    /// Minutes a gifted flower stays on a head before it wilts away.
    static let flowerRange = 0.5...30.0
    /// Minutes a planted flower stands in the edge before it wilts.
    static let gardenMinutesRange = 1.0...240.0
    /// Most flowers in the ground at once; planting one more wilts the oldest.
    static let gardenSizeRange = 1...40
    /// Minutes from one paper plane to the next.
    static let planeRange = 0.5...60.0
    /// Lines each character remembers saying, so it does not say them again soon.
    static let lineMemoryRange = 0...40
    /// Tokens a model may spend on one line, thinking included. 80 was too few:
    /// a thinking model spent them thinking and stopped mid-sentence.
    static let lineTokensRange = 100...4000

    @Published var talkEnabled: Bool { didSet { save(talkEnabled, "talkEnabled") } }
    /// The one wearing a flower trails the one who gave it while the flower lasts.
    @Published var followGiver: Bool { didSet { save(followGiver, "followGiver") } }
    /// Every `planeMinutes`, one creature throws another a paper plane with a note in it.
    @Published var planesEnabled: Bool { didSet { save(planesEnabled, "planesEnabled") } }
    @Published var planeMinutes: Double { didSet { save(planeMinutes, "planeMinutes") } }
    /// Who answers, for banter and for anything else that wants words.
    @Published var brain: Brain { didSet { save(brain.rawValue, "brainProvider") } }
    /// The conversations said when the brain is the built-in lines, in `Script`'s text form.
    @Published var script: String { didSet { save(script, "script") } }
    /// LM Studio's local server and the model loaded in it.
    @Published var talkServer: String { didSet { save(talkServer, "talkServer") } }
    @Published var talkModel: String { didSet { save(talkModel, "talkModel") } }
    @Published var openRouterModel: String { didSet { save(openRouterModel, "openRouterModel") } }
    /// Lives in the keychain, never in the preferences file. Empty means no key.
    /// Read the first time something asks, which only happens once OpenRouter
    /// is the chosen brain: touching the keychain at launch put up its
    /// permission dialog for everyone, OpenRouter user or not.
    var openRouterKey: String {
        get {
            if keyCache == nil { readKey() }
            return keyCache ?? ""
        }
        set {
            // The key field writes its text back whenever it loses focus; an
            // unchanged value must not cost a keychain prompt.
            guard newValue != openRouterKey else { return }
            keyCache = newValue
            keyReadFailed = false
            keychain.set(newValue, for: Self.keychainKeyAccount)
        }
    }
    @Published private var keyCache: String?
    /// The last read failed (the keychain's dialog refused or closed), so the
    /// empty key is not the owner's answer: something they start by hand reads
    /// it again. Creatures talking on their own do not, or the dialog would
    /// come back with every line.
    private var keyReadFailed = false

    private func readKey() {
        switch keychain.read(Self.keychainKeyAccount) {
        case .found(let key): keyCache = key; keyReadFailed = false
        case .missing: keyCache = ""; keyReadFailed = false
        case .failed: keyCache = ""; keyReadFailed = true
        }
    }

    /// Reads the key again if the last read failed: the Translate sheet opens,
    /// dictation starts. A key read fine, or none saved, costs nothing.
    func retryOpenRouterKey() {
        if keyReadFailed { readKey() }
    }
    @Published var bubbleSeconds: Double { didSet { save(bubbleSeconds, "bubbleSeconds") } }
    /// How many of its own last lines a character avoids saying again; 0 lets it repeat freely.
    @Published var lineMemory: Int { didSet { save(lineMemory, "lineMemory") } }
    /// Room for each model-written line (`ChatClient.line`); only what is used is paid for.
    @Published var lineTokens: Int { didSet { save(lineTokens, "lineTokens") } }
    @Published var flowerMinutes: Double { didSet { save(flowerMinutes, "flowerMinutes") } }
    /// A creature with a flower plants it, when and where its character likes, instead of wearing it till it wilts.
    @Published var plantFlowers: Bool { didSet { save(plantFlowers, "plantFlowers") } }
    @Published var gardenMinutes: Double { didSet { save(gardenMinutes, "gardenMinutes") } }
    @Published var gardenSize: Int { didSet { save(gardenSize, "gardenSize") } }

    // MARK: Beds

    /// How strongly a character walks back to its favourite place at nightfall, 0...100 %.
    static let bedPullRange = 0.0...100.0
    /// Farthest, in screen points along its edge, a creature walks to its bed at nightfall.
    static let bedWalkRange = 100.0...6000.0
    /// Each character puts its own bed down where it sleeps, and learns a favourite place for it.
    @Published var bedsEnabled: Bool { didSet { save(bedsEnabled, "bedsEnabled") } }
    @Published var bedPull: Double { didSet { save(bedPull, "bedPull") } }
    @Published var bedWalkDistance: Double { didSet { save(bedWalkDistance, "bedWalkDistance") } }
    /// Now and then a creature says a line as it lays its bed down, or when its bed is moved.
    @Published var bedTalk: Bool { didSet { save(bedTalk, "bedTalk") } }

    // MARK: Holidays

    /// Hour of the night the candles go out (`Holidays.CandleRules.untilHour`); past 24 is after midnight.
    static let hanukkahUntilRange = 18.0...26.0
    /// How long the candles burn, in minutes, when they burn for a while; never under the custom's half hour.
    static let hanukkahMinutesRange = 30.0...360.0
    static let latitudeRange = -90.0...90.0
    static let longitudeRange = -180.0...180.0
    /// Hour of the night the tree's lights go out.
    static let christmasLightsRange = 18.0...26.0
    /// The creatures carry out a hanukkiah and light it at sunset on each night of Hanukkah.
    @Published var hanukkahEnabled: Bool { didSet { save(hanukkahEnabled, "hanukkahEnabled") } }
    /// The city the sunset is taken from (`Holidays.cities`), or `custom` for the latitude and longitude below.
    @Published var holidayCity: String { didSet { save(holidayCity, "holidayCity"); followCity() } }
    @Published var holidayLatitude: Double { didSet { save(holidayLatitude, "holidayLatitude") } }
    @Published var holidayLongitude: Double { didSet { save(holidayLongitude, "holidayLongitude") } }
    @Published var hanukkahBurn: Holidays.Burn { didSet { save(hanukkahBurn.rawValue, "hanukkahBurn") } }
    @Published var hanukkahUntilHour: Double { didSet { save(hanukkahUntilHour, "hanukkahUntilHour") } }
    @Published var hanukkahMinutes: Double { didSet { save(hanukkahMinutes, "hanukkahMinutes") } }
    /// Who lights the candles: "" for anyone awake, else a character's name.
    @Published var hanukkahLighter: String { didSet { save(hanukkahLighter, "hanukkahLighter") } }
    /// The creatures say a line as they set things up and light the candles.
    @Published var holidayTalk: Bool { didSet { save(holidayTalk, "holidayTalk") } }
    /// The creatures put up a Christmas tree.
    @Published var christmasEnabled: Bool { didSet { save(christmasEnabled, "christmasEnabled") } }
    @Published var christmasUpMonth: Int { didSet { save(christmasUpMonth, "christmasUpMonth") } }
    @Published var christmasUpDay: Int { didSet { save(christmasUpDay, "christmasUpDay") } }
    /// The tree comes down by itself on a date; off, it stays until put away.
    @Published var christmasComesDown: Bool { didSet { save(christmasComesDown, "christmasComesDown") } }
    @Published var christmasDownMonth: Int { didSet { save(christmasDownMonth, "christmasDownMonth") } }
    @Published var christmasDownDay: Int { didSet { save(christmasDownDay, "christmasDownDay") } }
    @Published var christmasPresents: Bool { didSet { save(christmasPresents, "christmasPresents") } }
    @Published var christmasLightsUntilHour: Double { didSet { save(christmasLightsUntilHour, "christmasLightsUntilHour") } }

    /// A city picked: the latitude and longitude follow it.
    private func followCity() {
        guard let city = Holidays.city(holidayCity) else { return }
        if holidayLatitude != city.latitude { holidayLatitude = city.latitude }
        if holidayLongitude != city.longitude { holidayLongitude = city.longitude }
    }

    var candleRules: Holidays.CandleRules {
        Holidays.CandleRules(burn: hanukkahBurn, untilHour: hanukkahUntilHour, minutes: hanukkahMinutes)
    }

    var treeRules: Holidays.TreeRules {
        Holidays.TreeRules(upMonth: christmasUpMonth, upDay: christmasUpDay, comesDown: christmasComesDown,
                           downMonth: christmasDownMonth, downDay: christmasDownDay)
    }

    // MARK: Plays

    /// Average minutes between games, before close friends shorten it.
    static let playEveryRange = 1.0...60.0
    /// How much a close pair speeds the games up, in percent: 100 halves the wait.
    static let playBondBoostRange = 0.0...300.0
    /// Seconds a game of tag lasts.
    static let tagSecondsRange = 10.0...120.0
    /// Points per second a parachute comes down at.
    static let parachuteFallRange = 30.0...200.0
    /// Percent of its speed the ball keeps on each bounce.
    static let ballBounceRange = 0.0...90.0
    /// Throws each player has at the hoop.
    static let basketballThrowsRange = 1...10
    /// Now and then, and more between friends, they play: tag, a rope swing, a parachute jump, basketball.
    @Published var playEnabled: Bool { didSet { save(playEnabled, "playEnabled") } }
    @Published var playTagEnabled: Bool { didSet { save(playTagEnabled, "playTagEnabled") } }
    @Published var playRopeEnabled: Bool { didSet { save(playRopeEnabled, "playRopeEnabled") } }
    @Published var playParachuteEnabled: Bool { didSet { save(playParachuteEnabled, "playParachuteEnabled") } }
    @Published var playBasketballEnabled: Bool { didSet { save(playBasketballEnabled, "playBasketballEnabled") } }
    @Published var playEveryMinutes: Double { didSet { save(playEveryMinutes, "playEveryMinutes") } }
    @Published var playBondBoost: Double { didSet { save(playBondBoost, "playBondBoost") } }
    @Published var tagSeconds: Double { didSet { save(tagSeconds, "tagSeconds") } }
    @Published var parachuteFallSpeed: Double { didSet { save(parachuteFallSpeed, "parachuteFallSpeed") } }
    @Published var ballBounce: Double { didSet { save(ballBounce, "ballBounce") } }
    @Published var basketballThrows: Int { didSet { save(basketballThrows, "basketballThrows") } }
    /// A line as a game starts and once it is over, in the character's own voice.
    @Published var playTalk: Bool { didSet { save(playTalk, "playTalk") } }

    /// The fewest minutes between two matches of soccer, or two games of baseball.
    static let ballGameEveryRange = 2.0...240.0
    /// Minutes a soccer match lasts at most.
    static let soccerMinutesRange = 0.5...10.0
    /// Goals that win a soccer match.
    static let soccerGoalsRange = 1...10
    /// Innings in a game of baseball.
    static let baseballInningsRange = 1...9
    /// The most who join a soccer match or a baseball game.
    static let ballPlayersRange = Plays.teamPlayersRange
    /// Soccer on the widest floor, for however many are free (Plays+Soccer).
    @Published var playSoccerEnabled: Bool { didSet { save(playSoccerEnabled, "playSoccerEnabled") } }
    @Published var soccerEveryMinutes: Double { didSet { save(soccerEveryMinutes, "soccerEveryMinutes") } }
    @Published var soccerMinutes: Double { didSet { save(soccerMinutes, "soccerMinutes") } }
    @Published var soccerGoals: Int { didSet { save(soccerGoals, "soccerGoals") } }
    @Published var soccerPlayers: Int { didSet { save(soccerPlayers, "soccerPlayers") } }
    /// Baseball across every edge, for however many are free (Plays+Baseball).
    @Published var playBaseballEnabled: Bool { didSet { save(playBaseballEnabled, "playBaseballEnabled") } }
    @Published var baseballEveryMinutes: Double { didSet { save(baseballEveryMinutes, "baseballEveryMinutes") } }
    @Published var baseballInnings: Int { didSet { save(baseballInnings, "baseballInnings") } }
    @Published var baseballPlayers: Int { didSet { save(baseballPlayers, "baseballPlayers") } }

    // MARK: Diving and Stop activity

    /// Stop activity (⌃⌥Q): from any app, ends a dive, a surf or a game at once.
    @Published var stopActivityShortcutEnabled: Bool { didSet { save(stopActivityShortcutEnabled, "stopActivityShortcutEnabled") } }
    @Published var stopActivityShortcut: Shortcut {
        didSet { save(stopActivityShortcut.keyCode, "stopActivityShortcutKeyCode"); save(stopActivityShortcut.modifiers.rawValue, "stopActivityShortcutModifiers") }
    }
    /// Why the Stop activity shortcut does nothing, when the system refused it. Not saved.
    @Published var stopActivityShortcutProblem = ""
    /// The Stop button, a small stop sign in the bottom-right corner while an activity runs; its tag names the shortcut.
    @Published var stopButtonShown: Bool { didSet { save(stopButtonShown, "stopButtonShown") } }
    /// Scuba diving (started by hand only): how much of the screen the water covers, from the bottom.
    @Published var diveWaterShare: Double { didSet { save(diveWaterShare, "diveWaterShare") } }
    /// How see-through the water is: 0 is clear glass, 1 would hide the apps under it.
    @Published var diveWaterOpacity: Double { didSet { save(diveWaterOpacity, "diveWaterOpacity") } }
    @Published var diveMinutes: Double { didSet { save(diveMinutes, "diveMinutes") } }
    @Published var diveDivers: Int { didSet { save(diveDivers, "diveDivers") } }
    /// How many fish swim, in all; the turtle, jellyfish, crab and octopus come once there are enough.
    @Published var diveSeaLife: Int { didSet { save(diveSeaLife, "diveSeaLife") } }
    /// The water covers the creatures' home monitor only, or every monitor.
    @Published var diveAllScreens: Bool { didSet { save(diveAllScreens, "diveAllScreens") } }
    /// The divers say a line as they jump in, when they see something, and as they climb out.
    @Published var diveTalk: Bool { didSet { save(diveTalk, "diveTalk") } }

    static let diveWaterShareRange = 0.15...0.6
    static let diveWaterOpacityRange = 0.1...0.7
    static let diveMinutesRange = 0.5...15.0
    static let diveDiversRange = 1...8
    static let diveSeaLifeRange = 3...40

    /// Minutes a surfing session lasts at most.
    static let surfMinutesRange = 0.5...10.0
    /// Waves in a session.
    static let surfWavesRange = 1...20
    /// How tall a wave stands, in creature heights.
    static let surfWaveHeightRange = 1.0...4.0
    /// How solid the water is drawn, in percent: the desktop shows through the rest.
    static let surfWaterOpacityRange = 20.0...90.0
    /// The calm water's depth, in creature heights: a little over one, so a board floats above the floor.
    static let surfDepth: CGFloat = 1.2
    /// Surfing on a wave along the bottom edge, for however many are free (Plays+Surf).
    @Published var playSurfEnabled: Bool { didSet { save(playSurfEnabled, "playSurfEnabled") } }
    @Published var surfEveryMinutes: Double { didSet { save(surfEveryMinutes, "surfEveryMinutes") } }
    @Published var surfMinutes: Double { didSet { save(surfMinutes, "surfMinutes") } }
    @Published var surfWaves: Int { didSet { save(surfWaves, "surfWaves") } }
    @Published var surfWaveHeight: Double { didSet { save(surfWaveHeight, "surfWaveHeight") } }
    @Published var surfPlayers: Int { didSet { save(surfPlayers, "surfPlayers") } }
    @Published var surfWaterOpacity: Double { didSet { save(surfWaterOpacity, "surfWaterOpacity") } }

    /// The most who may join `kind`, a ball game or surfing.
    var ballGamePlayers: [Plays.Kind: Int] { [.soccer: soccerPlayers, .baseball: baseballPlayers, .surf: surfPlayers] }
    /// The fewest minutes between two of `kind`, a ball game or surfing.
    func ballGameEvery(_ kind: Plays.Kind) -> Double {
        switch kind {
        case .baseball: baseballEveryMinutes
        case .surf: surfEveryMinutes
        default: soccerEveryMinutes
        }
    }

    /// The games switched on, whether or not play itself is.
    var enabledPlays: Set<Plays.Kind> {
        var on: Set<Plays.Kind> = []
        if playTagEnabled { on.insert(.tag) }
        if playRopeEnabled { on.insert(.rope) }
        if playParachuteEnabled { on.insert(.parachute) }
        if playBasketballEnabled { on.insert(.basketball) }
        if playSoccerEnabled { on.insert(.soccer) }
        if playBaseballEnabled { on.insert(.baseball) }
        if playSurfEnabled { on.insert(.surf) }
        return on
    }
    /// The user's own cast per species; a species not listed uses its sheet's cast.
    @Published var casts: [String: [Character]] { didSet { saveJSON(casts, "casts") } }
    /// The sprite kit's form on Settings › Sprites: what the next creature is, its
    /// name, colour and three characters. Empty fields are the model's to choose.
    @Published var spriteKitForm: SpriteKit.Form { didSet { saveJSON(spriteKitForm, "spriteKitForm") } }
    @Published var systemPrompt: String { didSet { save(systemPrompt, "systemPrompt") } }
    @Published var linePrompt: String { didSet { save(linePrompt, "linePrompt") } }
    @Published var replyPrompt: String { didSet { save(replyPrompt, "replyPrompt") } }

    // MARK: Bonds

    /// Hours a pair must share the screen before the model writes them a story.
    static let plotAfterRange = 0.25...72.0
    /// Conversations one story lasts.
    static let plotLengthRange = 2...20
    /// Pairs who have lived together a while get a small story, written by the
    /// model, that colours their next few conversations.
    @Published var plotsEnabled: Bool { didSet { save(plotsEnabled, "plotsEnabled") } }
    @Published var plotAfterHours: Double { didSet { save(plotAfterHours, "plotAfterHours") } }
    @Published var plotLength: Int { didSet { save(plotLength, "plotLength") } }
    @Published var plotPrompt: String { didSet { save(plotPrompt, "plotPrompt") } }
    /// Words a pair's storyline (their story so far) is kept to.
    static let storyWordsRange = 30...200
    /// Moments since the last story the prompt lists one by one.
    static let storyMomentsRange = 2...20
    /// Each new story grows from the pair's whole shared history: a short
    /// chronicle rewritten with every story, plus what they lived through since.
    @Published var storylinesEnabled: Bool { didSet { save(storylinesEnabled, "storylinesEnabled") } }
    @Published var storyWords: Int { didSet { save(storyWords, "storyWords") } }
    @Published var storyMoments: Int { didSet { save(storyMoments, "storyMoments") } }

    /// How much history a new story is told with; nil when storylines are off.
    var storyTelling: Bonds.Telling? { storylinesEnabled ? Bonds.Telling(words: storyWords, moments: storyMoments) : nil }

    // MARK: Deeds

    /// Minutes the colony waits after one deed before another may start; 0: no wait.
    static let deedGapRange = 0.0...60.0
    /// Deeds started in an hour; 0: no limit.
    static let deedsPerHourRange = 0...120
    /// Minutes before the same pair takes the same deed again; 0: no wait.
    static let deedPairGapRange = 0.0...240.0
    /// Minutes an invitation stays open for its answer.
    static let inviteOpenRange = 1.0...60.0
    /// Minutes an agreed deed waits for both to be free.
    static let deedWaitRange = 0.5...15.0
    /// Percent of built-in letters and talks that invite; percent chance a built-in answer is yes.
    static let percentRange = 0.0...100.0
    /// Seconds one creature follows another.
    static let followSecondsRange = 5.0...300.0
    /// What creatures say can turn into what they do: a letter "soccer?" answered
    /// "yes" starts the match (`Deeds`).
    @Published var deedsEnabled: Bool { didSet { save(deedsEnabled, "deedsEnabled") } }
    @Published var deedGapMinutes: Double { didSet { save(deedGapMinutes, "deedGapMinutes") } }
    @Published var deedsPerHour: Int { didSet { save(deedsPerHour, "deedsPerHour") } }
    @Published var deedPairGapMinutes: Double { didSet { save(deedPairGapMinutes, "deedPairGapMinutes") } }
    @Published var inviteOpenMinutes: Double { didSet { save(inviteOpenMinutes, "inviteOpenMinutes") } }
    @Published var deedWaitMinutes: Double { didSet { save(deedWaitMinutes, "deedWaitMinutes") } }
    @Published var builtInInviteShare: Double { didSet { save(builtInInviteShare, "builtInInviteShare") } }
    @Published var builtInAcceptChance: Double { didSet { save(builtInAcceptChance, "builtInAcceptChance") } }
    @Published var followSeconds: Double { didSet { save(followSeconds, "followSeconds") } }
    /// Which deeds may be offered.
    @Published var deedGames: Bool { didSet { save(deedGames, "deedGames") } }
    @Published var deedTea: Bool { didSet { save(deedTea, "deedTea") } }
    @Published var deedFlower: Bool { didSet { save(deedFlower, "deedFlower") } }
    @Published var deedLetter: Bool { didSet { save(deedLetter, "deedLetter") } }
    @Published var deedVisit: Bool { didSet { save(deedVisit, "deedVisit") } }
    @Published var deedFollow: Bool { didSet { save(deedFollow, "deedFollow") } }
    @Published var deedSleep: Bool { didSet { save(deedSleep, "deedSleep") } }

    var deedLimits: Deeds.Limits {
        Deeds.Limits(gap: deedGapMinutes * 60, perHour: deedsPerHour, pairGap: deedPairGapMinutes * 60)
    }

    // MARK: Memory

    static let memoryTokensRange = 0...2000
    static let memoryFactsRange = 0...20
    static let memoryDaysRange = 0...365
    static let diaryEveryRange = 1.0...48.0
    static let diaryPairsRange = 0...50
    static let dayContextItemsRange = 0...10
    static let seedDaysRange = 1...60
    static let seedLinesRange = 5...200
    /// Pairs remember each other in every conversation: facts, games, their days, their story.
    @Published var memoryEnabled: Bool { didSet { save(memoryEnabled, "memoryEnabled") } }
    @Published var memoryTokens: Int { didSet { save(memoryTokens, "memoryTokens") } }
    @Published var memoryFacts: Int { didSet { save(memoryFacts, "memoryFacts") } }
    @Published var memoryDays: Int { didSet { save(memoryDays, "memoryDays") } }
    /// The model may write a fact down as it speaks (`NOTE:`).
    @Published var memoryNotes: Bool { didSet { save(memoryNotes, "memoryNotes") } }
    /// At the colony's nightfall the model condenses a pair's memory: one call per pair.
    @Published var diaryEnabled: Bool { didSet { save(diaryEnabled, "diaryEnabled") } }
    @Published var diaryEveryHours: Double { didSet { save(diaryEveryHours, "diaryEveryHours") } }
    @Published var diaryPairsPerNight: Int { didSet { save(diaryPairsPerNight, "diaryPairsPerNight") } }
    /// Each creature knows what it did today (games, tea, flowers, letters).
    @Published var dayContextEnabled: Bool { didSet { save(dayContextEnabled, "dayContextEnabled") } }
    @Published var dayContextItems: Int { didSet { save(dayContextItems, "dayContextItems") } }
    /// How far back the seed reads the chat log, and how many lines it shows the model per pair.
    @Published var seedDays: Int { didSet { save(seedDays, "seedDays") } }
    @Published var seedLines: Int { didSet { save(seedLines, "seedLines") } }

    // MARK: Plot twists

    static let twistDaysRange = 1...14
    static let twistChanceRange = 5.0...100.0
    /// When a newcomer joins the gang or someone leaves, the others talk about it for a while (`Gang`).
    @Published var twistsEnabled: Bool { didSet { save(twistsEnabled, "twistsEnabled") } }
    /// Days the news stays a topic.
    @Published var twistDays: Int { didSet { save(twistDays, "twistDays") } }
    /// Percent of conversations that bring the news up while it is new; it fades over the days.
    @Published var twistChance: Double { didSet { save(twistChance, "twistChance") } }
    /// Someone leaving (and coming back) is news too, not only a newcomer.
    @Published var twistDepartures: Bool { didSet { save(twistDepartures, "twistDepartures") } }

    // MARK: Calendar

    /// Days before a holiday that the creatures start mentioning it.
    static let holidayLookAheadRange = 0...14
    /// The creatures know the part of the day and the time on the user's clock.
    @Published var knowsTimeOfDay: Bool { didSet { save(knowsTimeOfDay, "knowsTimeOfDay") } }
    /// They know the weekday and the date.
    @Published var knowsDate: Bool { didSet { save(knowsDate, "knowsDate") } }
    /// The holidays they know of, by faith.
    @Published var jewishHolidays: Bool { didSet { save(jewishHolidays, "jewishHolidays") } }
    @Published var christianHolidays: Bool { didSet { save(christianHolidays, "christianHolidays") } }
    @Published var muslimHolidays: Bool { didSet { save(muslimHolidays, "muslimHolidays") } }
    /// 0: a holiday is only mentioned on the day itself.
    @Published var holidayLookAhead: Int { didSet { save(holidayLookAhead, "holidayLookAhead") } }

    /// Everything above, for `Almanac`.
    var awareness: Almanac.Awareness {
        var faiths: Set<Almanac.Faith> = []
        if jewishHolidays { faiths.insert(.jewish) }
        if christianHolidays { faiths.insert(.christian) }
        if muslimHolidays { faiths.insert(.muslim) }
        return Almanac.Awareness(timeOfDay: knowsTimeOfDay, date: knowsDate, faiths: faiths, lookAhead: holidayLookAhead)
    }

    // MARK: Reminders

    /// Seconds a reminder's letter stays open in the middle of the screen, unless clicked away first.
    static let reminderLetterRange = 10.0...600.0
    /// Reminders arrive by paper plane. Off: none is delivered; the ones that
    /// came due meanwhile arrive, late, when it is turned back on.
    @Published var remindersEnabled: Bool { didSet { save(remindersEnabled, "remindersEnabled") } }
    @Published var reminderLetterSeconds: Double { didSet { save(reminderLetterSeconds, "reminderLetterSeconds") } }
    /// With voice on, the creature who threw it reads its note out loud as the letter opens.
    @Published var reminderReadAloud: Bool { didSet { save(reminderReadAloud, "reminderReadAloud") } }
    /// Add a Reminder… opens a sheet of the letter's paper to write on. Off: it opens the Reminders tab.
    @Published var reminderPaperNote: Bool { didSet { save(reminderPaperNote, "reminderPaperNote") } }

    // MARK: Clipboard

    /// Copies kept in the history; pinned ones come on top of these.
    static let clipHistoryLimitRange = 10...2000
    /// Days a copy is kept; 0 keeps it until the limit pushes it out.
    static let clipKeepDaysRange = 0...365
    /// The largest picture kept, in MB.
    static let clipLargestImageRange = 1...100
    /// The clipboard manager: the history of copies, the snippets and their pickers. Off: nothing is watched, no shortcut is taken.
    @Published var clipboardEnabled: Bool { didSet { save(clipboardEnabled, "clipboardEnabled") } }
    /// Every copy goes into the history. Off: only the snippets.
    @Published var clipHistoryEnabled: Bool { didSet { save(clipHistoryEnabled, "clipHistoryEnabled") } }
    @Published var clipHistoryLimit: Int { didSet { save(clipHistoryLimit, "clipHistoryLimit") } }
    @Published var clipKeepDays: Int { didSet { save(clipKeepDays, "clipKeepDays") } }
    /// Apps, by bundle id, whose copies are never kept: password managers to begin with.
    @Published var clipExcludedApps: [String] { didSet { save(clipExcludedApps, "clipExcludedApps") } }
    /// A copy's formatting (RTF) is kept beside its words.
    @Published var clipKeepFormatting: Bool { didSet { save(clipKeepFormatting, "clipKeepFormatting") } }
    /// Files copied in Finder are kept, as their paths, and paste back as files.
    @Published var clipKeepFiles: Bool { didSet { save(clipKeepFiles, "clipKeepFiles") } }
    /// Copied pictures (screenshots, images from a browser or Preview) are kept and paste back as pictures.
    @Published var clipKeepImages: Bool { didSet { save(clipKeepImages, "clipKeepImages") } }
    /// The largest picture kept, in MB, all its types together; a bigger one is left out.
    @Published var clipLargestImageMB: Int { didSet { save(clipLargestImageMB, "clipLargestImageMB") } }
    /// Choosing an item pastes it into the app you were in (needs Accessibility). Off: it is only copied.
    @Published var clipAutoPaste: Bool { didSet { save(clipAutoPaste, "clipAutoPaste") } }
    /// Paste the words without their formatting; ⌥⏎ in the picker does the other one.
    @Published var clipPlainText: Bool { didSet { save(clipPlainText, "clipPlainText") } }
    @Published var clipHistoryShortcutEnabled: Bool { didSet { save(clipHistoryShortcutEnabled, "clipHistoryShortcutEnabled") } }
    @Published var clipHistoryShortcut: Shortcut {
        didSet { save(clipHistoryShortcut.keyCode, "clipHistoryShortcutKeyCode"); save(clipHistoryShortcut.modifiers.rawValue, "clipHistoryShortcutModifiers") }
    }
    @Published var clipSnippetsShortcutEnabled: Bool { didSet { save(clipSnippetsShortcutEnabled, "clipSnippetsShortcutEnabled") } }
    @Published var clipSnippetsShortcut: Shortcut {
        didSet { save(clipSnippetsShortcut.keyCode, "clipSnippetsShortcutKeyCode"); save(clipSnippetsShortcut.modifiers.rawValue, "clipSnippetsShortcutModifiers") }
    }
    /// A snippet given its own shortcut pastes at once when it is pressed.
    @Published var clipSnippetShortcutsEnabled: Bool { didSet { save(clipSnippetShortcutsEnabled, "clipSnippetShortcutsEnabled") } }
    /// How fast the picker unfolds and collapses: 2 is twice as fast. The paste itself never waits for it.
    static let clipAnimationSpeedRange = 0.5...3.0
    /// The picker unfolds and collapses into where the words go. Off: it simply appears and goes.
    @Published var clipAnimate: Bool { didSet { save(clipAnimate, "clipAnimate") } }
    @Published var clipAnimationSpeed: Double { didSet { save(clipAnimationSpeed, "clipAnimationSpeed") } }
    /// A creature leaps to the middle of the screen with the picker and holds it by a corner.
    @Published var clipHelperEnabled: Bool { didSet { save(clipHelperEnabled, "clipHelperEnabled") } }
    /// Which character brings it, by name; empty: whoever is nearest the middle of the screen.
    @Published var clipHelper: String { didSet { save(clipHelper, "clipHelper") } }
    /// It says a short line of its own as the sheet unfolds (with talk on).
    @Published var clipHelperTalks: Bool { didSet { save(clipHelperTalks, "clipHelperTalks") } }
    /// Rows of the picker can be ticked and pasted together as one text (Command + K, Command + Return).
    @Published var clipMultiSelect: Bool { didSet { save(clipMultiSelect, "clipMultiSelect") } }
    /// What goes between the ticked entries: a `Clipboard.JoinWith`.
    @Published var clipJoinWith: Clipboard.JoinWith { didSet { save(clipJoinWith.rawValue, "clipJoinWith") } }
    /// The owner's own separator, for `.custom`; `\n` and `\t` in it are a new line and a tab.
    @Published var clipJoinCustom: String { didSet { save(clipJoinCustom, "clipJoinCustom") } }
    /// The ticks go once the ticked ones are pasted; off, they stay for the next paste.
    @Published var clipClearTicks: Bool { didSet { save(clipClearTicks, "clipClearTicks") } }
    // MARK: Snippet suggestions

    static let snippetSuggestDaysRange = 1...365
    static let snippetSuggestMinCountRange = 2...30
    static let snippetSuggestMinLengthRange = 4...100
    /// Texts copied again and again are suggested as snippets (`SnippetSuggester`), found on this Mac only.
    @Published var snippetSuggestEnabled: Bool { didSet { save(snippetSuggestEnabled, "snippetSuggestEnabled") } }
    /// How far back copies are counted.
    @Published var snippetSuggestDays: Int { didSet { save(snippetSuggestDays, "snippetSuggestDays") } }
    /// How many times a text must have been copied in that time.
    @Published var snippetSuggestMinCount: Int { didSet { save(snippetSuggestMinCount, "snippetSuggestMinCount") } }
    /// The shortest text suggested, in characters.
    @Published var snippetSuggestMinLength: Int { didSet { save(snippetSuggestMinLength, "snippetSuggestMinLength") } }
    /// Which model on this Mac names them; never one on the internet, whatever the brain is.
    @Published var snippetSuggestModel: SnippetSuggest.Model { didSet { save(snippetSuggestModel.rawValue, "snippetSuggestModel") } }
    /// Looks once a day by itself, while nobody is at the Mac.
    @Published var snippetSuggestDaily: Bool { didSet { save(snippetSuggestDaily, "snippetSuggestDaily") } }

    /// Why a clipboard shortcut does nothing, when the system refused it; empty while all is well. Not saved.
    @Published var clipShortcutProblem = ""
    /// How long one check (Touch ID, or the password) unlocks protected snippets, in seconds; 0 asks every time.
    static let clipUnlockForChoices = [0, 5 * 60, 60 * 60, 86_400, 7 * 86_400, 30 * 86_400, 90 * 86_400]
    static let clipUnlockForRange = 0...(90 * 86_400)
    /// A month: the owner asked to be checked rarely, not to be stopped at every paste.
    static let clipUnlockForDefault = 30 * 86_400
    @Published var clipUnlockFor: Int { didSet { save(clipUnlockFor, "clipUnlockFor") } }
    /// Which check unlocks them: Touch ID with the password in the same sheet, or Touch ID only.
    @Published var clipUnlockCheck: UnlockCheck { didSet { save(clipUnlockCheck.rawValue, "clipUnlockCheck") } }
    /// Lock them again when the Mac locks its screen or sleeps. Off: only the period and Lock Now do.
    @Published var clipLockOnSleep: Bool { didSet { save(clipLockOnSleep, "clipLockOnSleep") } }

    // MARK: Screenshots

    /// The screenshot tool (§7.12). Off: no screenshot shortcut is taken and the menu items go.
    @Published var shotEnabled: Bool { didSet { save(shotEnabled, "shotEnabled") } }
    /// Capture with the toolbar: an area, then markup.
    @Published var shotCaptureShortcutEnabled: Bool { didSet { save(shotCaptureShortcutEnabled, "shotCaptureShortcutEnabled") } }
    @Published var shotCaptureShortcut: Shortcut {
        didSet { save(shotCaptureShortcut.keyCode, "shotCaptureShortcutKeyCode"); save(shotCaptureShortcut.modifiers.rawValue, "shotCaptureShortcutModifiers") }
    }
    /// Full screen straight to the output, no toolbar.
    @Published var shotFullShortcutEnabled: Bool { didSet { save(shotFullShortcutEnabled, "shotFullShortcutEnabled") } }
    @Published var shotFullShortcut: Shortcut {
        didSet { save(shotFullShortcut.keyCode, "shotFullShortcutKeyCode"); save(shotFullShortcut.modifiers.rawValue, "shotFullShortcutModifiers") }
    }
    /// What the full-screen shortcut takes: every monitor in one picture, or the screen under the cursor.
    @Published var shotFullScope: Shot.FullScope { didSet { save(shotFullScope.rawValue, "shotFullScope") } }
    /// The last rectangle again, straight to the output.
    @Published var shotLastShortcutEnabled: Bool { didSet { save(shotLastShortcutEnabled, "shotLastShortcutEnabled") } }
    @Published var shotLastShortcut: Shortcut {
        didSet { save(shotLastShortcut.keyCode, "shotLastShortcutKeyCode"); save(shotLastShortcut.modifiers.rawValue, "shotLastShortcutModifiers") }
    }
    /// A finished shot goes onto the clipboard as a PNG.
    @Published var shotCopy: Bool { didSet { save(shotCopy, "shotCopy") } }
    /// A finished shot is also saved as a PNG in `shotFolder`.
    @Published var shotSave: Bool { didSet { save(shotSave, "shotSave") } }
    /// Where shots are saved; `~` is the home folder. Made on the first save.
    @Published var shotFolder: String { didSet { save(shotFolder, "shotFolder") } }
    /// The creatures are left out of the picture and off the screen while it is taken.
    @Published var shotHideCreatures: Bool { didSet { save(shotHideCreatures, "shotHideCreatures") } }
    /// A creature hops to where the shot was taken and carries a tiny picture of it home.
    @Published var shotCreatureBrings: Bool { didSet { save(shotCreatureBrings, "shotCreatureBrings") } }
    /// Boxes and arrows, in points; the freehand blur is four times as wide.
    @Published var shotThickness: Int { didSet { save(shotThickness, "shotThickness") } }
    /// The last colour picked on the toolbar, an index into `Shot.palette`.
    @Published var shotColour: Int { didSet { save(shotColour, "shotColour") } }
    /// The last rectangle taken, "x,y,w,h" in global points, for the last-rectangle shortcut; empty until there is one.
    @Published var shotLastRect: String { didSet { save(shotLastRect, "shotLastRect") } }
    /// The font a new text starts in; the last one picked on the toolbar.
    @Published var shotTextFont: Shot.Font { didSet { save(shotTextFont.rawValue, "shotTextFont") } }
    /// A new text's size in points (`Shot.textSizeRange`); the last one used on the toolbar.
    @Published var shotTextSize: Int { didSet { save(shotTextSize, "shotTextSize") } }
    /// Texts get a rim in a contrasting colour, so they read on any background.
    @Published var shotTextOutline: Bool { didSet { save(shotTextOutline, "shotTextOutline") } }
    /// How far a text turns with ⇧ held or a turn button, in degrees (`Shot.snapRange`).
    @Published var shotTextSnap: Int { didSet { save(shotTextSnap, "shotTextSnap") } }
    /// A chosen rectangle shows eight handles that resize it (§7.12).
    @Published var shotHandles: Bool { didSet { save(shotHandles, "shotHandles") } }
    /// The handles' side, in points (6–16).
    @Published var shotHandleSize: Int { didSet { save(shotHandleSize, "shotHandleSize") } }
    /// Why a screenshot shortcut does nothing, when the system refused it; empty while all is well. Not saved.
    @Published var shotShortcutProblem = ""

    // MARK: The Tools screen

    /// The Tools screen (§7.15): every owner tool on one sheet. Off: its shortcut is let go and the Creature Actions button goes.
    @Published var toolsScreenEnabled: Bool { didSet { save(toolsScreenEnabled, "toolsScreenEnabled") } }
    @Published var toolsScreenShortcutEnabled: Bool { didSet { save(toolsScreenShortcutEnabled, "toolsScreenShortcutEnabled") } }
    @Published var toolsScreenShortcut: Shortcut {
        didSet { save(toolsScreenShortcut.keyCode, "toolsScreenShortcutKeyCode"); save(toolsScreenShortcut.modifiers.rawValue, "toolsScreenShortcutModifiers") }
    }
    /// The tools on the screen, in their order, by name; one left out is not shown.
    @Published var toolsScreenTools: [String] { didSet { save(toolsScreenTools, "toolsScreenTools") } }
    /// Why the Tools screen's shortcut does nothing, when the system refused it; empty while all is well. Not saved.
    @Published var toolsScreenShortcutProblem = ""

    // MARK: Translate

    /// The translator (§7.14). Off: no translate shortcuts are taken, the picker has no button, the menu item goes.
    @Published var translateEnabled: Bool { didSet { save(translateEnabled, "translateEnabled") } }
    @Published var translateShortcutEnabled: Bool { didSet { save(translateShortcutEnabled, "translateShortcutEnabled") } }
    @Published var translateShortcut: Shortcut {
        didSet { save(translateShortcut.keyCode, "translateShortcutKeyCode"); save(translateShortcut.modifiers.rawValue, "translateShortcutModifiers") }
    }
    @Published var translateClipShortcutEnabled: Bool { didSet { save(translateClipShortcutEnabled, "translateClipShortcutEnabled") } }
    @Published var translateClipShortcut: Shortcut {
        didSet { save(translateClipShortcut.keyCode, "translateClipShortcutKeyCode"); save(translateClipShortcut.modifiers.rawValue, "translateClipShortcutModifiers") }
    }
    /// What the last-copy shortcut does: the sheet, or quietly onto the clipboard.
    @Published var translateClipMode: Translate.ClipMode { didSet { save(translateClipMode.rawValue, "translateClipMode") } }
    /// The languages on, by code; always at least two.
    @Published var translateLanguages: [String] { didSet { save(translateLanguages, "translateLanguages") } }
    /// What each language goes into, code to code.
    @Published var translateTargets: [String: String] { didSet { save(translateTargets, "translateTargets") } }
    /// The OpenRouter model that translates.
    @Published var translateModel: String { didSet { save(translateModel, "translateModel") } }
    /// The rest of a phrase guessed in grey as you type.
    @Published var translateAutocomplete: Bool { didSet { save(translateAutocomplete, "translateAutocomplete") } }
    /// The model that guesses; empty: the translating one.
    @Published var translateAutocompleteModel: String { didSet { save(translateAutocompleteModel, "translateAutocompleteModel") } }
    /// Milliseconds after the last keystroke before the text is translated and guessed.
    @Published var translateDelayMs: Int { didSet { save(translateDelayMs, "translateDelayMs") } }
    /// Longer than this many characters, nothing is sent until ⏎, after the parts and price are shown.
    @Published var translateLiveLimit: Int { didSet { save(translateLiveLimit, "translateLiveLimit") } }
    /// A translate button on every text row of the clipboard picker (⌘T).
    @Published var translatePickerButton: Bool { didSet { save(translatePickerButton, "translatePickerButton") } }
    /// A translation copied or pasted goes into the clipboard history, from "Translate".
    @Published var translateKeepInHistory: Bool { didSet { save(translateKeepInHistory, "translateKeepInHistory") } }
    /// A creature brings the sheet and holds it, as the clipboard picker's does.
    @Published var translateHelperEnabled: Bool { didSet { save(translateHelperEnabled, "translateHelperEnabled") } }
    /// Who: a name, or empty for whoever is nearest the middle.
    @Published var translateHelper: String { didSet { save(translateHelper, "translateHelper") } }
    /// Saved translations (§7.14.3): the star (⌘D) and the drawer of them beside the sheet (⌘L). Off: neither is there.
    @Published var translateSavedEnabled: Bool { didSet { save(translateSavedEnabled, "translateSavedEnabled") } }
    /// How many are kept; the oldest beyond it are dropped.
    @Published var translateSavedLimit: Int { didSet { save(translateSavedLimit, "translateSavedLimit") } }
    /// The drawer opens with the sheet, not only on ⌘L.
    @Published var translateSavedOpenDrawer: Bool { didSet { save(translateSavedOpenDrawer, "translateSavedOpenDrawer") } }
    /// Why a translate shortcut does nothing, when the system refused it; empty while all is well. Not saved.
    @Published var translateShortcutProblem = ""

    /// The languages that are on, in the chips' order.
    var translateLanguagesOn: [Translate.Language] { Translate.on(translateLanguages) }

    // MARK: Read aloud

    /// Read aloud (§7.16): text in, sound out. Off: no shortcut is taken, the picker has no button, the menu item goes.
    @Published var readAloudEnabled: Bool { didSet { save(readAloudEnabled, "readAloudEnabled") } }
    @Published var readAloudShortcutEnabled: Bool { didSet { save(readAloudShortcutEnabled, "readAloudShortcutEnabled") } }
    @Published var readAloudShortcut: Shortcut {
        didSet { save(readAloudShortcut.keyCode, "readAloudShortcutKeyCode"); save(readAloudShortcut.modifiers.rawValue, "readAloudShortcutModifiers") }
    }
    /// The sheet opens with the clipboard's text already in it.
    @Published var readAloudFromClipboard: Bool { didSet { save(readAloudFromClipboard, "readAloudFromClipboard") } }
    /// …and starts reading it at once (a long paid text still waits for ⏎).
    @Published var readAloudStartAtOnce: Bool { didSet { save(readAloudStartAtOnce, "readAloudStartAtOnce") } }
    /// The reading goes on when the sheet closes; the menu's Stop Reading ends it.
    @Published var readAloudKeepReading: Bool { didSet { save(readAloudKeepReading, "readAloudKeepReading") } }
    /// A read-aloud button on every text row of the clipboard picker (⌘R).
    @Published var readAloudPickerButton: Bool { didSet { save(readAloudPickerButton, "readAloudPickerButton") } }
    /// A creature brings the sheet and reads beside it.
    @Published var readAloudHelperEnabled: Bool { didSet { save(readAloudHelperEnabled, "readAloudHelperEnabled") } }
    /// Who: a name, or empty for whoever is nearest the middle.
    @Published var readAloudHelper: String { didSet { save(readAloudHelper, "readAloudHelper") } }
    /// The presets, in the sheet's order (⌘1…); never empty.
    @Published var readAloudPresets: [ReadAloud.Preset] { didSet { saveJSON(readAloudPresets, "readAloudPresets") } }
    /// The id of the preset the sheet starts with.
    @Published var readAloudDefaultPreset: String { didSet { save(readAloudDefaultPreset, "readAloudDefaultPreset") } }
    /// Where Save… puts the sound file first; `~` is the home folder.
    @Published var readAloudFolder: String { didSet { save(readAloudFolder, "readAloudFolder") } }
    @Published var readAloudFormat: ReadAloud.Format { didSet { save(readAloudFormat.rawValue, "readAloudFormat") } }
    /// Longer than this many characters, a paid reading waits for ⏎, its price shown first.
    @Published var readAloudLongLimit: Int { didSet { save(readAloudLongLimit, "readAloudLongLimit") } }
    /// Why the read-aloud shortcut does nothing, when the system refused it; empty while all is well. Not saved.
    @Published var readAloudShortcutProblem = ""

    static let defaultReadAloudFolder = "~/Desktop"

    /// The preset the sheet starts with: the chosen one, else the first.
    var readAloudDefault: ReadAloud.Preset {
        readAloudPresets.first { $0.id.uuidString == readAloudDefaultPreset } ?? readAloudPresets.first ?? ReadAloud.defaultPresets[0]
    }

    /// The save folder as a file URL, the home folder for `~`.
    var readAloudFolderURL: URL {
        let path = (readAloudFolder.trimmingCharacters(in: .whitespaces).isEmpty ? Self.defaultReadAloudFolder : readAloudFolder) as NSString
        return URL(fileURLWithPath: path.expandingTildeInPath, isDirectory: true)
    }

    // MARK: Chat with you

    /// Chat with the creatures (§7.18): write to one of them or to all, they answer. Off: no shortcut, no menu item, no tile.
    @Published var chatEnabled: Bool { didSet { save(chatEnabled, "chatEnabled") } }
    @Published var chatShortcutEnabled: Bool { didSet { save(chatShortcutEnabled, "chatShortcutEnabled") } }
    @Published var chatShortcut: Shortcut {
        didSet { save(chatShortcut.keyCode, "chatShortcutKeyCode"); save(chatShortcut.modifiers.rawValue, "chatShortcutModifiers") }
    }
    /// How many answer a message to everyone, one after another.
    @Published var chatEveryone: Int { didSet { save(chatEveryone, "chatEveryone") } }
    @Published var chatLength: OwnerChat.Length { didSet { save(chatLength.rawValue, "chatLength") } }
    /// Answers are said out loud in each one's voice, when voice is on.
    @Published var chatSpeak: Bool { didSet { save(chatSpeak, "chatSpeak") } }
    /// Answers show in a bubble over the creature on screen, as well as in the window.
    @Published var chatBubbles: Bool { didSet { save(chatBubbles, "chatBubbles") } }
    /// Each creature remembers its talks with the owner: the last ones and a summary of the rest.
    @Published var chatRemember: Bool { didSet { save(chatRemember, "chatRemember") } }
    /// How many past exchanges each keeps word for word.
    @Published var chatMemoryExchanges: Int { didSet { save(chatMemoryExchanges, "chatMemoryExchanges") } }
    /// Why the chat shortcut does nothing, when the system refused it; empty while all is well. Not saved.
    @Published var chatShortcutProblem = ""

    // MARK: Fatigue meter

    /// The fatigue meter (§7.21): a daily check of a few minutes against the owner's own usual. Off: no tile, no menu items, no shortcut, no reminder.
    @Published var fatigueEnabled: Bool { didSet { save(fatigueEnabled, "fatigueEnabled") } }
    /// The check from any app; off until the owner wants it.
    @Published var fatigueShortcutEnabled: Bool { didSet { save(fatigueShortcutEnabled, "fatigueShortcutEnabled") } }
    @Published var fatigueShortcut: Shortcut {
        didSet { save(fatigueShortcut.keyCode, "fatigueShortcutKeyCode"); save(fatigueShortcut.modifiers.rawValue, "fatigueShortcutModifiers") }
    }
    /// The reaction test's length, in minutes.
    @Published var fatigueMinutes: Int { didSet { save(fatigueMinutes, "fatigueMinutes") } }
    /// A reaction this slow or slower is a lapse, ms.
    @Published var fatigueLapseMs: Int { didSet { save(fatigueLapseMs, "fatigueLapseMs") } }
    /// A paper plane at `fatigueReminderMinute` each day there is no check yet.
    @Published var fatigueReminderEnabled: Bool { didSet { save(fatigueReminderEnabled, "fatigueReminderEnabled") } }
    @Published var fatigueReminderMinute: Int { didSet { save(fatigueReminderMinute, "fatigueReminderMinute") } }
    /// Valid days before any verdict.
    @Published var fatigueCalibrationDays: Int { didSet { save(fatigueCalibrationDays, "fatigueCalibrationDays") } }
    /// How many recent valid sessions the baseline comes from.
    @Published var fatigueBaselineSessions: Int { didSet { save(fatigueBaselineSessions, "fatigueBaselineSessions") } }
    /// Sleep, caffeine and tags before the test.
    @Published var fatigueContext: Bool { didSet { save(fatigueContext, "fatigueContext") } }
    @Published var fatigueTags: [String] { didSet { save(fatigueTags, "fatigueTags") } }
    /// The not-a-medical-device note was read: it shows once.
    @Published var fatigueNoteSeen: Bool { didSet { save(fatigueNoteSeen, "fatigueNoteSeen") } }
    /// The day the last reminder was thrown ("2026-12-10"), so a relaunch does not throw it again.
    @Published var fatigueReminderDay: String { didSet { save(fatigueReminderDay, "fatigueReminderDay") } }
    /// Why the check's shortcut does nothing, when the system refused it. Not saved.
    @Published var fatigueShortcutProblem = ""

    /// The rules the baseline and verdicts follow.
    var fatigueRules: Fatigue.Rules {
        Fatigue.Rules(lapseMs: Double(fatigueLapseMs), calibrationDays: fatigueCalibrationDays, baselineSessions: fatigueBaselineSessions)
    }

    // MARK: Dictation

    /// Dictation (§7.13). Off: no dictation shortcut is taken and the menu item goes.
    @Published var dictationEnabled: Bool { didSet { save(dictationEnabled, "dictationEnabled") } }
    @Published var dictationShortcutEnabled: Bool { didSet { save(dictationShortcutEnabled, "dictationShortcutEnabled") } }
    @Published var dictationShortcut: Shortcut {
        didSet { save(dictationShortcut.keyCode, "dictationShortcutKeyCode"); save(dictationShortcut.modifiers.rawValue, "dictationShortcutModifiers") }
    }
    /// Record only while the shortcut is held down; let go and it is written down. Off: press to start, press again to stop.
    @Published var dictationHoldToTalk: Bool { didSet { save(dictationHoldToTalk, "dictationHoldToTalk") } }
    /// Who writes it down: the OpenRouter model, or TinyASR on this Mac.
    @Published var dictationEngine: Dictation.Engine { didSet { save(dictationEngine.rawValue, "dictationEngine") } }
    /// The language TinyASR listens in; it hears one at a time.
    @Published var dictationDeviceLanguage: Dictation.DeviceLanguage { didSet { save(dictationDeviceLanguage.rawValue, "dictationDeviceLanguage") } }
    /// The OpenRouter model that listens (one that takes audio in).
    @Published var dictationModel: String { didSet { save(dictationModel, "dictationModel") } }
    /// The language it is spoken in, or `auto` for the model to hear.
    @Published var dictationLanguage: Dictation.Spoken { didSet { save(dictationLanguage.rawValue, "dictationLanguage") } }
    /// Leave out filler words and stutters, add punctuation; in the same call.
    @Published var dictationCleanUp: Bool { didSet { save(dictationCleanUp, "dictationCleanUp") } }
    /// The longest recording, in seconds; at the end it stops by itself and is written down.
    @Published var dictationMaxSeconds: Int { didSet { save(dictationMaxSeconds, "dictationMaxSeconds") } }
    /// The words are also pasted into the app that was in front (needs Accessibility).
    @Published var dictationPaste: Bool { didSet { save(dictationPaste, "dictationPaste") } }
    /// A creature leaps to the middle of the screen with a microphone while it listens.
    @Published var dictationCreature: Bool { didSet { save(dictationCreature, "dictationCreature") } }
    /// Which character holds the microphone, by name; empty: any free one, by chance.
    @Published var dictationHelper: String { didSet { save(dictationHelper, "dictationHelper") } }
    /// Why the dictation shortcut does nothing, when the system refused it; empty while all is well. Not saved.
    @Published var dictationShortcutProblem = ""

    // MARK: Voice

    /// Who reads the lines out loud: the Mac's own voices, or a speech model on OpenRouter.
    enum VoiceEngine: String, CaseIterable, Sendable {
        case system, openRouter, local

        var title: String {
            switch self {
            case .system: tr("Built-in voices")
            case .openRouter: ChatClient.Provider.openRouter.title
            case .local: tr("Local server")
            }
        }
    }

    /// Kokoro-FastAPI's own address and model name; any server speaking
    /// OpenAI's `/v1/audio/speech` will do.
    static let defaultLocalVoiceServer = "http://localhost:8880"
    static let defaultLocalVoiceModel = "kokoro"

    /// Kokoro: dozens of English voices for about $0.00003 a line. The free
    /// speech models have daily limits the creatures would run into.
    static let defaultVoiceModel = "hexgrad/kokoro-82m"
    static let voiceSpeedRange = 0.5...2.0
    static let voicePitchRange = 0.5...2.0

    /// Off by default: a desktop pet that starts talking out loud unasked is a surprise.
    @Published var voiceEnabled: Bool { didSet { save(voiceEnabled, "voiceEnabled") } }
    @Published var voiceEngine: VoiceEngine { didSet { save(voiceEngine.rawValue, "voiceEngine") } }
    /// Every character gets a voice of its own; off, everyone uses the one chosen below.
    @Published var voicePerCharacter: Bool { didSet { save(voicePerCharacter, "voicePerCharacter") } }
    /// A voice identifier from the Mac's list; empty means the system default.
    @Published var systemVoice: String { didSet { save(systemVoice, "systemVoice") } }
    @Published var voiceModel: String { didSet { save(voiceModel, "voiceModel") } }
    /// One of the model's voices; empty means its first.
    @Published var openRouterVoice: String { didSet { save(openRouterVoice, "openRouterVoice") } }
    /// A speech server on this Mac: its address (without `/v1`), model and voice (empty = its first).
    @Published var localVoiceServer: String { didSet { save(localVoiceServer, "localVoiceServer") } }
    @Published var localVoiceModel: String { didSet { save(localVoiceModel, "localVoiceModel") } }
    @Published var localVoice: String { didSet { save(localVoice, "localVoice") } }
    /// 1 is normal speed, for every engine.
    @Published var voiceSpeed: Double { didSet { save(voiceSpeed, "voiceSpeed") } }
    /// Squeakier and sillier: each character's pitch lifted by its own amount, and
    /// the playful voices (Grandma, Zarvox; AnimeCharacter, en_paul_excited) first.
    @Published var cartoonVoices: Bool { didSet { save(cartoonVoices, "cartoonVoices") } }
    /// 1 is the voice's own pitch. Both engines: OpenRouter's clips are shifted as they play.
    @Published var voicePitch: Double { didSet { save(voicePitch, "voicePitch") } }
    @Published var voiceVolume: Double { didSet { save(voiceVolume, "voiceVolume") } }
    /// With voice on, how long after one line ends the next begins. Replaces the
    /// silent-bubble timing, which knows nothing of how long a line takes to say.
    static let voiceTurnPauseRange = 0.0...2.0
    @Published var voiceTurnPause: Double { didSet { save(voiceTurnPause, "voiceTurnPause") } }
    /// Automatic voices fit each character's description and species (old,
    /// tiny, cheerful, robot, ghost…), pitch and speed included. Off: handed
    /// out by name, only different from each other.
    @Published var castByPersonality: Bool { didSet { save(castByPersonality, "castByPersonality") } }
    /// Raising the pitch also quickens the talk a little (by √pitch), so no voice
    /// is ever asked to drawl, which is what smears into an echo. Off: the pace
    /// is kept exactly, at the cost of some smear on big lifts.
    @Published var speedFollowsPitch: Bool { didSet { save(speedFollowsPitch, "speedFollowsPitch") } }
    /// Each character's own voice, speed and pitch, by name; absent means automatic.
    @Published var characterVoices: [String: CharacterVoice] { didSet { saveJSON(characterVoices, "characterVoices") } }
    /// Every line a speech model says is kept as a sound file beside the chats.
    @Published var keepVoices: Bool { didSet { save(keepVoices, "keepVoices") } }
    /// The built-in lines' sounds (OpenRouter or the local server) are kept once
    /// made and played from disk after that, instead of being made every time.
    @Published var reuseLineVoices: Bool { didSet { save(reuseLineVoices, "reuseLineVoices") } }

    // MARK: Effects

    /// Every effect at once: the styles the creatures wear and the moments they mark.
    @Published var effectsEnabled: Bool { didSet { save(effectsEnabled, "effectsEnabled") } }
    /// The styles and moments switched off, by their keys (`Effects.Style.key`, `Effects.Moment.key`): all on is empty.
    @Published var effectsOff: [String] { didSet { save(effectsOff, "effectsOff") } }
    /// How often styles play on their own.
    @Published var effectsFrequency: Effects.Frequency { didSet { save(effectsFrequency.rawValue, "effectsFrequency") } }
    /// Reduce motion turns the busy effects off: as the system says, or always, or never.
    @Published var effectsReduceMotion: Effects.ReduceMotion { didSet { save(effectsReduceMotion.rawValue, "effectsReduceMotion") } }
    /// How long a creature wears a style.
    @Published var effectStyleSeconds: Double { didSet { save(effectStyleSeconds, "effectStyleSeconds") } }
    /// The winter's light snow comes out for this long...
    @Published var effectsAmbientSeconds: Double { didSet { save(effectsAmbientSeconds, "effectsAmbientSeconds") } }
    /// ...once in this many minutes.
    @Published var effectsAmbientEveryMinutes: Double { didSet { save(effectsAmbientEveryMinutes, "effectsAmbientEveryMinutes") } }
    /// A creature nobody has met for this long may frost over.
    @Published var effectsAloneMinutes: Double { didSet { save(effectsAloneMinutes, "effectsAloneMinutes") } }
    /// Keys in an hour that count as a fast hour of typing.
    @Published var effectsTypingKeys: Int { didSet { save(effectsTypingKeys, "effectsTypingKeys") } }
    /// Money spent: the day's spend past this many dollars drops the coins, once a day.
    @Published var effectsDailyBudget: Double { didSet { save(effectsDailyBudget, "effectsDailyBudget") } }
    /// Clock ticking looks at the Mac's calendar for meetings; off until the owner allows it.
    @Published var effectsCalendar: Bool { didSet { save(effectsCalendar, "effectsCalendar") } }

    static let effectStyleSecondsRange = 4.0...60.0
    static let effectsAmbientSecondsRange = 10.0...600.0
    static let effectsAmbientEveryRange = 1.0...120.0
    static let effectsAloneMinutesRange = 5.0...240.0
    static let effectsTypingKeysRange = 1000...20000
    static let effectsDailyBudgetRange = 0.1...50.0

    /// The switches as the rules read them, Reduce motion resolved against the system's.
    func effectSwitches(systemReduceMotion: Bool) -> Effects.Switches {
        var s = Effects.Switches()
        s.enabled = effectsEnabled
        s.styles = Set(Effects.Style.allCases.filter { !effectsOff.contains($0.key) })
        s.moments = Set(Effects.Moment.allCases.filter { !$0.ambient && !effectsOff.contains($0.key) })
        if skyWinterSnow { s.moments.insert(.winter) }
        s.frequency = effectsFrequency
        s.reduceMotion = effectsReduceMotion.isOn(system: systemReduceMotion)
        return s
    }
    /// One style's or moment's switch, by its key.
    func effectOn(_ key: String) -> Bool { !effectsOff.contains(key) }
    func setEffect(_ key: String, on: Bool) {
        if on { effectsOff.removeAll { $0 == key } } else if !effectsOff.contains(key) { effectsOff.append(key) }
    }

    // MARK: Snow (the only weather since 0.75.0)

    /// Snow on a quiet screen (SPEC §7.20).
    @Published var weatherEnabled: Bool { didSet { save(weatherEnabled, "weatherEnabled") } }
    /// Minutes with no typing and the cursor barely moving before snow may come.
    @Published var weatherQuietMinutes: Double { didSet { save(weatherQuietMinutes, "weatherQuietMinutes") } }
    @Published var weatherFrequency: Weather.Frequency { didSet { save(weatherFrequency.rawValue, "weatherFrequency") } }
    /// Minutes a spell of snow lasts.
    @Published var weatherMinutes: Double { didSet { save(weatherMinutes, "weatherMinutes") } }
    @Published var weatherSnowDepth: Weather.Level { didSet { save(weatherSnowDepth.rawValue, "weatherSnowDepth") } }
    /// Flakes on a whole monitor at once.
    @Published var weatherSnowCount: Double { didSet { save(weatherSnowCount, "weatherSnowCount") } }
    @Published var weatherFlakeSize: Weather.FlakeSize { didSet { save(weatherFlakeSize.rawValue, "weatherFlakeSize") } }
    @Published var weatherSnowSpeed: Double { didSet { save(weatherSnowSpeed, "weatherSnowSpeed") } }
    @Published var weatherSnowPiles: Bool { didSet { save(weatherSnowPiles, "weatherSnowPiles") } }
    /// The day (yyyy-MM-dd) the snow was paused for; empty when not paused.
    @Published var weatherPausedDay: String { didSet { save(weatherPausedDay, "weatherPausedDay") } }

    /// The winter's light snow (Settings › Snow, "Winter snow"), and how many flakes on a monitor.
    @Published var skyWinterSnow: Bool { didSet { save(skyWinterSnow, "skyWinterSnow") } }
    @Published var skyWinterCount: Double { didSet { save(skyWinterCount, "skyWinterCount") } }

    static let skyCountRange = 2.0...100.0
    static let skyDefaultCount = 10.0

    /// The keys of the weather and the sky taken out in 0.75.0 (rain, wind, storms, leaves, petals, fireflies):
    /// deleted from the preferences once, on load.
    static let removedWeatherKeys = ["weatherSnow", "weatherRain", "weatherWind", "weatherStorm", "weatherRainCount", "weatherRainSpeed",
                                     "weatherPuddles", "weatherUmbrellas", "weatherMenuBarUmbrella", "weatherShareDistance",
                                     "weatherWindStrength", "weatherGustSeconds", "weatherWindPushes",
                                     "skyAutumnLeaves", "skyAutumnCount", "skySpringPetals", "skySpringCount",
                                     "skyFireflies", "skyFirefliesCount", "skyFirefliesFrom"]

    /// Paused for today: no snow comes on its own and the winter snow stays in until tomorrow.
    func weatherPaused(on date: Date = Date()) -> Bool { weatherPausedDay == ChatLog.day(of: date) }
    func pauseWeather(_ on: Bool, at date: Date = Date()) { weatherPausedDay = on ? ChatLog.day(of: date) : "" }
    @Published var weatherFollowSeason: Bool { didSet { save(weatherFollowSeason, "weatherFollowSeason") } }
    @Published var weatherWindowTops: Bool { didSet { save(weatherWindowTops, "weatherWindowTops") } }
    /// Reduce motion: half the flakes. As the system says, or always, or never.
    @Published var weatherReduceMotion: Effects.ReduceMotion { didSet { save(weatherReduceMotion.rawValue, "weatherReduceMotion") } }
    /// The creatures say a line about it now and then.
    @Published var weatherTalk: Bool { didSet { save(weatherTalk, "weatherTalk") } }

    static let weatherQuietRange = 1.0...60.0
    static let weatherMinutesRange = 1.0...20.0

    /// Every weather setting at once, Reduce motion read from the system when it follows it.
    func weatherSwitches(systemReduceMotion: Bool) -> Weather.Switches {
        var s = Weather.Switches()
        s.enabled = weatherEnabled
        s.quietMinutes = weatherQuietMinutes
        s.frequency = weatherFrequency
        s.lastsMinutes = weatherMinutes
        s.snowDepth = weatherSnowDepth
        s.snowCount = weatherSnowCount
        s.flakeSize = weatherFlakeSize
        s.snowSpeed = weatherSnowSpeed
        s.snowPiles = weatherSnowPiles
        s.followSeason = weatherFollowSeason
        s.windowTops = weatherWindowTops
        s.reduceMotion = weatherReduceMotion.isOn(system: systemReduceMotion)
        return s
    }

    private let defaults: UserDefaults
    private let keychain: any SecretStore
    private static let keychainKeyAccount = "openRouterKey"

    init(defaults: UserDefaults = .standard, keychain: any SecretStore = SealedSecrets()) {
        self.defaults = defaults
        self.keychain = keychain
        let count = defaults.object(forKey: "creatureCount") as? Int ?? 3
        // The system's language when the app speaks it, English otherwise; saved once chosen in the menu.
        let language = defaults.string(forKey: "language").flatMap(Language.init(rawValue:)) ?? Language.preferred()
        self.language = language
        // On: the owner asked for windows that stay where they were put.
        rememberWindowPlaces = defaults.object(forKey: "rememberWindowPlaces") as? Bool ?? true
        // A window that is gone (the Weather & Sky window, before 0.75.0) keeps no place.
        windowPlaces = (defaults.dictionary(forKey: "windowPlaces") as? [String: [Double]] ?? [:])
            .filter { $0.value.count == 2 && WindowPlaces.Window(rawValue: $0.key) != nil }
        creatureCount = min(max(count, Self.countRange.lowerBound), Self.countRange.upperBound)
        homeScreen = defaults.string(forKey: "homeScreen") ?? HomeScreen.all
        homeScreenName = defaults.string(forKey: "homeScreenName") ?? ""
        species = defaults.stringArray(forKey: "species") ?? ["blocky"]
        let saved = (defaults.stringArray(forKey: "colors") ?? []).filter { RGB(hex: $0) != nil }
        colors = saved.isEmpty ? Self.defaultColors : saved
        func size(_ key: String, _ fallback: Double) -> Double {
            let value = defaults.object(forKey: key) as? Double ?? fallback
            return min(max(value, Self.sizeRange.lowerBound), Self.sizeRange.upperBound)
        }
        let low = size("minSize", 1.5), high = size("maxSize", 3)
        minSize = min(low, high)
        maxSize = max(low, high)
        dayMinutes = max(0.5, defaults.object(forKey: "dayMinutes") as? Double ?? 3)
        nightMinutes = max(0, defaults.object(forKey: "nightMinutes") as? Double ?? 5)

        complainEnabled = defaults.object(forKey: "complainEnabled") as? Bool ?? true
        // Four: the owner's own number. The fifth chase in a row gets a complaint.
        let patience = defaults.object(forKey: "complainAfter") as? Int ?? 4
        complainAfter = min(max(patience, Self.complainAfterRange.lowerBound), Self.complainAfterRange.upperBound)
        // Twenty seconds: chasing one creature round the screen is a streak; the same thing an hour apart is not.
        let calm = defaults.object(forKey: "complainCalmSeconds") as? Double ?? 20
        complainCalmSeconds = min(max(calm, Self.complainCalmRange.lowerBound), Self.complainCalmRange.upperBound)
        // A menace: how the creatures were first written, so nobody's colony changes its mind unasked.
        cursorMood = defaults.string(forKey: "cursorMood").flatMap(CursorMood.init(rawValue:)) ?? .bad
        huntCountEnabled = defaults.object(forKey: "huntCountEnabled") as? Bool ?? true
        huntTalkEnabled = defaults.object(forKey: "huntTalkEnabled") as? Bool ?? true
        // One moment in four: often enough that the numbers come up every so often, rarely enough that they are not all anyone talks about.
        let huntChance = defaults.object(forKey: "huntTalkChance") as? Double ?? 25
        huntTalkChance = min(max(huntChance, Self.huntTalkChanceRange.lowerBound), Self.huntTalkChanceRange.upperBound)
        huntWary = defaults.object(forKey: "huntWary") as? Bool ?? true
        // Twenty in a day: a creature chased that much has a reason to keep its distance.
        let wary = defaults.object(forKey: "huntWaryAfter") as? Int ?? 20
        huntWaryAfter = min(max(wary, Self.huntWaryAfterRange.lowerBound), Self.huntWaryAfterRange.upperBound)
        // On: the owner asked for it. Ten chases in two minutes is well past the
        // fifth-in-a-row complaint, so it only answers real abuse; ten seconds at
        // ten minutes' peace. It rides along on the pointer rather than holding it
        // still (the owner found a pinned pointer too much) and stays until shaken
        // off, telling the user off again every 15 s; four strokes of 20 points
        // within two seconds shake it off: a wiggle, not a fight.
        revengeEnabled = defaults.object(forKey: "revengeEnabled") as? Bool ?? true
        let revengeAfter = defaults.object(forKey: "revengeAfter") as? Int ?? 10
        self.revengeAfter = min(max(revengeAfter, Self.revengeAfterRange.lowerBound), Self.revengeAfterRange.upperBound)
        let revengeShakes = defaults.object(forKey: "revengeShakes") as? Int ?? 4
        self.revengeShakes = min(max(revengeShakes, Self.revengeShakesRange.lowerBound), Self.revengeShakesRange.upperBound)
        func clampRevenge(_ key: String, _ fallback: Double, _ range: ClosedRange<Double>) -> Double {
            min(max(defaults.object(forKey: key) as? Double ?? fallback, range.lowerBound), range.upperBound)
        }
        revengeWindowSeconds = clampRevenge("revengeWindowSeconds", 120, Self.revengeWindowRange)
        revengeHoldSeconds = clampRevenge("revengeHoldSeconds", 0, Self.revengeHoldRange)
        revengeTauntSeconds = clampRevenge("revengeTauntSeconds", 15, Self.revengeTauntRange)
        revengeCooldownMinutes = clampRevenge("revengeCooldownMinutes", 10, Self.revengeCooldownRange)
        revengeShakeStroke = clampRevenge("revengeShakeStroke", 20, Self.revengeShakeStrokeRange)
        revengeShakeWindowSeconds = clampRevenge("revengeShakeWindowSeconds", 2, Self.revengeShakeWindowRange)
        revengePinsCursor = defaults.object(forKey: "revengePinsCursor") as? Bool ?? false
        teaPartiesEnabled = defaults.object(forKey: "teaPartiesEnabled") as? Bool ?? true
        actionsStayOpen = defaults.object(forKey: "actionsStayOpen") as? Bool ?? true
        shortcutEnabled = defaults.object(forKey: "shortcutEnabled") as? Bool ?? true
        shortcut = Shortcut(savedKeyCode: defaults.object(forKey: "shortcutKeyCode") as? Int,
                            savedModifiers: defaults.object(forKey: "shortcutModifiers") as? Int)
        reopenShowsActions = defaults.object(forKey: "reopenShowsActions") as? Bool ?? true
        // One bump in ten: with a few creatures that is a party every quarter of an hour or so, a treat, not the routine.
        let chance = defaults.object(forKey: "teaPartyChance") as? Double ?? 10
        teaPartyChance = min(max(chance, Self.teaChanceRange.lowerBound), Self.teaChanceRange.upperBound)
        // Three minutes: six or so stories, long enough to learn something about each other.
        let tea = defaults.object(forKey: "teaPartyMinutes") as? Double ?? 3
        teaPartyMinutes = min(max(tea, Self.teaMinutesRange.lowerBound), Self.teaMinutesRange.upperBound)
        // Six seconds: a sip and a look round before the next story, so it reads as a chat, not a recital.
        let sip = defaults.object(forKey: "teaSipSeconds") as? Double ?? 6
        teaSipSeconds = min(max(sip, Self.teaSipRange.lowerBound), Self.teaSipRange.upperBound)
        talkEnabled = defaults.object(forKey: "talkEnabled") as? Bool ?? true
        followGiver = defaults.object(forKey: "followGiver") as? Bool ?? true
        planesEnabled = defaults.object(forKey: "planesEnabled") as? Bool ?? true
        let quiet = defaults.object(forKey: "planeMinutes") as? Double ?? 3
        planeMinutes = min(max(quiet, Self.planeRange.lowerBound), Self.planeRange.upperBound)
        // Before the built-in lines existed the brain was LM Studio; someone who
        // set it up keeps it. Everyone else starts with lines that need no server.
        let setUpAModel = ["talkServer", "talkModel", "openRouterModel"].contains { defaults.object(forKey: $0) != nil }
        brain = defaults.string(forKey: "brainProvider").flatMap(Brain.init(rawValue:)) ?? (setUpAModel ? .lmStudio : .script)
        script = defaults.string(forKey: "script") ?? Script.builtInTexts(language)
        talkServer = defaults.string(forKey: "talkServer") ?? Self.defaultTalkServer
        talkModel = defaults.string(forKey: "talkModel") ?? Self.defaultTalkModel
        openRouterModel = defaults.string(forKey: "openRouterModel") ?? Self.defaultOpenRouterModel
        let bubble = defaults.object(forKey: "bubbleSeconds") as? Double ?? Banter.defaultBubbleSeconds
        bubbleSeconds = min(max(bubble, Self.bubbleRange.lowerBound), Self.bubbleRange.upperBound)
        // Twelve: more than any one character's built-in letters, a few rounds of banter.
        let memory = defaults.object(forKey: "lineMemory") as? Int ?? 12
        lineMemory = min(max(memory, Self.lineMemoryRange.lowerBound), Self.lineMemoryRange.upperBound)
        let room = defaults.object(forKey: "lineTokens") as? Int ?? ChatClient.defaultLineTokens
        lineTokens = min(max(room, Self.lineTokensRange.lowerBound), Self.lineTokensRange.upperBound)
        let flower = defaults.object(forKey: "flowerMinutes") as? Double ?? 2
        flowerMinutes = min(max(flower, Self.flowerRange.lowerBound), Self.flowerRange.upperBound)
        plantFlowers = defaults.object(forKey: "plantFlowers") as? Bool ?? true
        // An hour: long enough to come back to a row of them; Clear Planted Flowers takes them up sooner.
        let planted = defaults.object(forKey: "gardenMinutes") as? Double ?? 60
        gardenMinutes = min(max(planted, Self.gardenMinutesRange.lowerBound), Self.gardenMinutesRange.upperBound)
        let beds = defaults.object(forKey: "gardenSize") as? Int ?? 12
        gardenSize = min(max(beds, Self.gardenSizeRange.lowerBound), Self.gardenSizeRange.upperBound)
        bedsEnabled = defaults.object(forKey: "bedsEnabled") as? Bool ?? true
        // 80 %: after two or three nights in one place they nearly always go back, and still wander now and then.
        let pull = defaults.object(forKey: "bedPull") as? Double ?? 80
        bedPull = min(max(pull, Self.bedPullRange.lowerBound), Self.bedPullRange.upperBound)
        // About a laptop screen's width and a half: across one screen, not round the whole outline.
        let walk = defaults.object(forKey: "bedWalkDistance") as? Double ?? 2000
        bedWalkDistance = min(max(walk, Self.bedWalkRange.lowerBound), Self.bedWalkRange.upperBound)
        bedTalk = defaults.object(forKey: "bedTalk") as? Bool ?? true
        hanukkahEnabled = defaults.object(forKey: "hanukkahEnabled") as? Bool ?? true
        // The Mac's own time zone guesses the city (Asia/Jerusalem → Tel Aviv); the owner sees it and can change it.
        let guess = Holidays.guessCity(timeZone: .current)
        let cityID = defaults.string(forKey: "holidayCity") ?? guess.id
        let chosenCity = cityID == Holidays.customCity || Holidays.city(cityID) != nil ? cityID : guess.id
        holidayCity = chosenCity
        let knownCity = Holidays.city(chosenCity)
        let lat = defaults.object(forKey: "holidayLatitude") as? Double ?? guess.latitude
        holidayLatitude = min(max(knownCity?.latitude ?? lat, Self.latitudeRange.lowerBound), Self.latitudeRange.upperBound)
        let lon = defaults.object(forKey: "holidayLongitude") as? Double ?? guess.longitude
        holidayLongitude = min(max(knownCity?.longitude ?? lon, Self.longitudeRange.lowerBound), Self.longitudeRange.upperBound)
        hanukkahBurn = defaults.string(forKey: "hanukkahBurn").flatMap(Holidays.Burn.init(rawValue:)) ?? .untilHour
        // 23:00: a whole evening of light, out before bed.
        let until = defaults.object(forKey: "hanukkahUntilHour") as? Double ?? 23
        hanukkahUntilHour = min(max(until, Self.hanukkahUntilRange.lowerBound), Self.hanukkahUntilRange.upperBound)
        // An hour, when they burn for a while: twice the custom's half hour.
        let burnMinutes = defaults.object(forKey: "hanukkahMinutes") as? Double ?? 60
        hanukkahMinutes = min(max(burnMinutes, Self.hanukkahMinutesRange.lowerBound), Self.hanukkahMinutesRange.upperBound)
        hanukkahLighter = defaults.string(forKey: "hanukkahLighter") ?? ""
        holidayTalk = defaults.object(forKey: "holidayTalk") as? Bool ?? true
        christmasEnabled = defaults.object(forKey: "christmasEnabled") as? Bool ?? true
        christmasUpMonth = min(max(defaults.object(forKey: "christmasUpMonth") as? Int ?? 12, 1), 12)
        christmasUpDay = min(max(defaults.object(forKey: "christmasUpDay") as? Int ?? 1, 1), 31)
        christmasComesDown = defaults.object(forKey: "christmasComesDown") as? Bool ?? false
        // 7 January, the day after Epiphany, when it is offered.
        christmasDownMonth = min(max(defaults.object(forKey: "christmasDownMonth") as? Int ?? 1, 1), 12)
        christmasDownDay = min(max(defaults.object(forKey: "christmasDownDay") as? Int ?? 7, 1), 31)
        christmasPresents = defaults.object(forKey: "christmasPresents") as? Bool ?? true
        let lights = defaults.object(forKey: "christmasLightsUntilHour") as? Double ?? 23
        christmasLightsUntilHour = min(max(lights, Self.christmasLightsRange.lowerBound), Self.christmasLightsRange.upperBound)
        playEnabled = defaults.object(forKey: "playEnabled") as? Bool ?? true
        playTagEnabled = defaults.object(forKey: "playTagEnabled") as? Bool ?? true
        playRopeEnabled = defaults.object(forKey: "playRopeEnabled") as? Bool ?? true
        playParachuteEnabled = defaults.object(forKey: "playParachuteEnabled") as? Bool ?? true
        playBasketballEnabled = defaults.object(forKey: "playBasketballEnabled") as? Bool ?? true
        // Five minutes: a game now and then in a working hour, not a circus.
        let every = defaults.object(forKey: "playEveryMinutes") as? Double ?? 5
        playEveryMinutes = min(max(every, Self.playEveryRange.lowerBound), Self.playEveryRange.upperBound)
        // 100 %: the closest friends play twice as often as strangers.
        let boost = defaults.object(forKey: "playBondBoost") as? Double ?? 100
        playBondBoost = min(max(boost, Self.playBondBoostRange.lowerBound), Self.playBondBoostRange.upperBound)
        // Long enough for a few touches round a screen, short enough to watch to the end.
        let tag = defaults.object(forKey: "tagSeconds") as? Double ?? 25
        tagSeconds = min(max(tag, Self.tagSecondsRange.lowerBound), Self.tagSecondsRange.upperBound)
        // About ten seconds down a laptop screen: slow enough to sway, quick enough to land.
        let fall = defaults.object(forKey: "parachuteFallSpeed") as? Double ?? 70
        parachuteFallSpeed = min(max(fall, Self.parachuteFallRange.lowerBound), Self.parachuteFallRange.upperBound)
        // 60 %: two or three bounces, then it rolls to a stop.
        let bounce = defaults.object(forKey: "ballBounce") as? Double ?? 60
        ballBounce = min(max(bounce, Self.ballBounceRange.lowerBound), Self.ballBounceRange.upperBound)
        let throwsEach = defaults.object(forKey: "basketballThrows") as? Int ?? 3
        basketballThrows = min(max(throwsEach, Self.basketballThrowsRange.lowerBound), Self.basketballThrowsRange.upperBound)
        playTalk = defaults.object(forKey: "playTalk") as? Bool ?? true
        playSoccerEnabled = defaults.object(forKey: "playSoccerEnabled") as? Bool ?? true
        playBaseballEnabled = defaults.object(forKey: "playBaseballEnabled") as? Bool ?? true
        // 20 minutes: a match is a big event, a few times a working day, not every other game.
        let soccerEvery = defaults.object(forKey: "soccerEveryMinutes") as? Double ?? 20
        soccerEveryMinutes = min(max(soccerEvery, Self.ballGameEveryRange.lowerBound), Self.ballGameEveryRange.upperBound)
        let baseballEvery = defaults.object(forKey: "baseballEveryMinutes") as? Double ?? 20
        baseballEveryMinutes = min(max(baseballEvery, Self.ballGameEveryRange.lowerBound), Self.ballGameEveryRange.upperBound)
        // Two minutes, or first to three: long enough for a few goals, short enough to watch to the end.
        let matchLength = defaults.object(forKey: "soccerMinutes") as? Double ?? 2
        soccerMinutes = min(max(matchLength, Self.soccerMinutesRange.lowerBound), Self.soccerMinutesRange.upperBound)
        let goals = defaults.object(forKey: "soccerGoals") as? Int ?? 3
        soccerGoals = min(max(goals, Self.soccerGoalsRange.lowerBound), Self.soccerGoalsRange.upperBound)
        // Two innings: two to four minutes for a crowd.
        let innings = defaults.object(forKey: "baseballInnings") as? Int ?? 2
        baseballInnings = min(max(innings, Self.baseballInningsRange.lowerBound), Self.baseballInningsRange.upperBound)
        // Six: three a side, a keeper each, and still room to run.
        let soccerJoin = defaults.object(forKey: "soccerPlayers") as? Int ?? 6
        soccerPlayers = min(max(soccerJoin, Self.ballPlayersRange.lowerBound), Self.ballPlayersRange.upperBound)
        let baseballJoin = defaults.object(forKey: "baseballPlayers") as? Int ?? 6
        baseballPlayers = min(max(baseballJoin, Self.ballPlayersRange.lowerBound), Self.ballPlayersRange.upperBound)
        stopActivityShortcutEnabled = defaults.object(forKey: "stopActivityShortcutEnabled") as? Bool ?? true
        // The old ⌃⌥⎋ was only ever the default: it becomes ⌃⌥Q. A key the owner recorded stays.
        stopActivityShortcut = Shortcut.stopActivity(savedKeyCode: defaults.object(forKey: "stopActivityShortcutKeyCode") as? Int,
                                                     savedModifiers: defaults.object(forKey: "stopActivityShortcutModifiers") as? Int)
        // Only the shortcut, the menu and the Stop button stop an activity now; the old switch for a click or key is gone.
        defaults.removeObject(forKey: "stopOnUse")
        stopButtonShown = defaults.object(forKey: "stopButtonShown") as? Bool ?? true
        // A third of the screen, as the owner asked; light enough to read the apps through.
        let share = defaults.object(forKey: "diveWaterShare") as? Double ?? 1.0 / 3
        diveWaterShare = min(max(share, Self.diveWaterShareRange.lowerBound), Self.diveWaterShareRange.upperBound)
        let opacity = defaults.object(forKey: "diveWaterOpacity") as? Double ?? 0.3
        diveWaterOpacity = min(max(opacity, Self.diveWaterOpacityRange.lowerBound), Self.diveWaterOpacityRange.upperBound)
        // Three minutes: long enough to see everything once, short enough to watch to the end.
        let minutes = defaults.object(forKey: "diveMinutes") as? Double ?? 3
        diveMinutes = min(max(minutes, Self.diveMinutesRange.lowerBound), Self.diveMinutesRange.upperBound)
        let divers = defaults.object(forKey: "diveDivers") as? Int ?? 3
        diveDivers = min(max(divers, Self.diveDiversRange.lowerBound), Self.diveDiversRange.upperBound)
        // Twelve fish: three small schools, and everyone else besides.
        let life = defaults.object(forKey: "diveSeaLife") as? Int ?? 12
        diveSeaLife = min(max(life, Self.diveSeaLifeRange.lowerBound), Self.diveSeaLifeRange.upperBound)
        diveAllScreens = defaults.object(forKey: "diveAllScreens") as? Bool ?? false
        diveTalk = defaults.object(forKey: "diveTalk") as? Bool ?? true
        playSurfEnabled = defaults.object(forKey: "playSurfEnabled") as? Bool ?? true
        // 30 minutes: the sea fills the bottom of the screen, so it comes now and then, not with every game.
        let surfEvery = defaults.object(forKey: "surfEveryMinutes") as? Double ?? 30
        surfEveryMinutes = min(max(surfEvery, Self.ballGameEveryRange.lowerBound), Self.ballGameEveryRange.upperBound)
        // Two minutes or five waves: each surfer gets a few rides, and it is over before it is in the way.
        let surfLength = defaults.object(forKey: "surfMinutes") as? Double ?? 2
        surfMinutes = min(max(surfLength, Self.surfMinutesRange.lowerBound), Self.surfMinutesRange.upperBound)
        let waves = defaults.object(forKey: "surfWaves") as? Int ?? 5
        surfWaves = min(max(waves, Self.surfWavesRange.lowerBound), Self.surfWavesRange.upperBound)
        // Two creatures tall: a wave worth riding that still leaves most of the screen clear.
        let waveHeight = defaults.object(forKey: "surfWaveHeight") as? Double ?? 2
        surfWaveHeight = min(max(waveHeight, Self.surfWaveHeightRange.lowerBound), Self.surfWaveHeightRange.upperBound)
        // 55 %: plainly water, and the windows under it stay readable.
        let waterOpacity = defaults.object(forKey: "surfWaterOpacity") as? Double ?? 55
        surfWaterOpacity = min(max(waterOpacity, Self.surfWaterOpacityRange.lowerBound), Self.surfWaterOpacityRange.upperBound)
        // Five: room for everyone to wait for a wave along the floor.
        let surfJoin = defaults.object(forKey: "surfPlayers") as? Int ?? 5
        surfPlayers = min(max(surfJoin, Self.ballPlayersRange.lowerBound), Self.ballPlayersRange.upperBound)
        var casts = defaults.data(forKey: "casts").flatMap { try? JSONDecoder().decode([String: [Character]].self, from: $0) } ?? [:]
        // Before species existed, one cast served everyone: it was blocky's.
        if casts.isEmpty, let old = defaults.data(forKey: "characters").flatMap({ try? JSONDecoder().decode([Character].self, from: $0) }), !old.isEmpty {
            casts["blocky"] = old
        }
        self.casts = casts
        // Empty: nothing is decided until someone types. A colour that is not hex is dropped, the cast kept to three.
        var form = defaults.data(forKey: "spriteKitForm").flatMap { try? JSONDecoder().decode(SpriteKit.Form.self, from: $0) } ?? SpriteKit.Form()
        if form.tint == nil { form.colour = "" }
        form.cast = SpriteKit.Form.three(form.cast)
        spriteKitForm = form
        voiceEnabled = defaults.object(forKey: "voiceEnabled") as? Bool ?? false
        voiceEngine = defaults.string(forKey: "voiceEngine").flatMap(VoiceEngine.init(rawValue:)) ?? .system
        voicePerCharacter = defaults.object(forKey: "voicePerCharacter") as? Bool ?? true
        systemVoice = defaults.string(forKey: "systemVoice") ?? ""
        voiceModel = defaults.string(forKey: "voiceModel") ?? Self.defaultVoiceModel
        openRouterVoice = defaults.string(forKey: "openRouterVoice") ?? ""
        localVoiceServer = defaults.string(forKey: "localVoiceServer") ?? Self.defaultLocalVoiceServer
        localVoiceModel = defaults.string(forKey: "localVoiceModel") ?? Self.defaultLocalVoiceModel
        localVoice = defaults.string(forKey: "localVoice") ?? ""
        func clamp(_ key: String, _ fallback: Double, _ range: ClosedRange<Double>) -> Double {
            min(max(defaults.object(forKey: key) as? Double ?? fallback, range.lowerBound), range.upperBound)
        }
        func clampInt(_ key: String, _ fallback: Int, _ range: ClosedRange<Int>) -> Int {
            min(max(defaults.object(forKey: key) as? Int ?? fallback, range.lowerBound), range.upperBound)
        }
        voiceSpeed = clamp("voiceSpeed", 1, Self.voiceSpeedRange)
        voicePitch = clamp("voicePitch", 1, Self.voicePitchRange)
        voiceVolume = clamp("voiceVolume", 0.8, 0...1)
        characterVoices = defaults.data(forKey: "characterVoices")
            .flatMap { try? JSONDecoder().decode([String: CharacterVoice].self, from: $0) } ?? [:]
        keepVoices = defaults.object(forKey: "keepVoices") as? Bool ?? true
        reuseLineVoices = defaults.object(forKey: "reuseLineVoices") as? Bool ?? true
        speedFollowsPitch = defaults.object(forKey: "speedFollowsPitch") as? Bool ?? true
        castByPersonality = defaults.object(forKey: "castByPersonality") as? Bool ?? true
        voiceTurnPause = clamp("voiceTurnPause", 0.35, Self.voiceTurnPauseRange)
        cartoonVoices = defaults.object(forKey: "cartoonVoices") as? Bool ?? true
        systemPrompt = defaults.string(forKey: "systemPrompt") ?? Banter.systemPrompts(language)
        linePrompt = defaults.string(forKey: "linePrompt") ?? Banter.linePrompts(language)
        replyPrompt = defaults.string(forKey: "replyPrompt") ?? Banter.replyPrompts(language)
        plotsEnabled = defaults.object(forKey: "plotsEnabled") as? Bool ?? true
        // An hour: a colony that runs all day gets its first stories the same morning.
        plotAfterHours = clamp("plotAfterHours", 1, Self.plotAfterRange)
        let length = defaults.object(forKey: "plotLength") as? Int ?? 6
        plotLength = min(max(length, Self.plotLengthRange.lowerBound), Self.plotLengthRange.upperBound)
        // A saved copy of a shipped prompt from before storylines is the shipped one now.
        let savedPlot = defaults.string(forKey: "plotPrompt").flatMap { Bonds.earlierPlotPrompts.contains($0) ? nil : $0 }
        plotPrompt = savedPlot ?? Bonds.plotPrompts(language)
        storylinesEnabled = defaults.object(forKey: "storylinesEnabled") as? Bool ?? true
        // 80 words: a few weeks of a friendship in about 110 tokens.
        let words = defaults.object(forKey: "storyWords") as? Int ?? Bonds.storyWords
        storyWords = min(max(words, Self.storyWordsRange.lowerBound), Self.storyWordsRange.upperBound)
        let moments = defaults.object(forKey: "storyMoments") as? Int ?? Bonds.storyMoments
        storyMoments = min(max(moments, Self.storyMomentsRange.lowerBound), Self.storyMomentsRange.upperBound)
        deedsEnabled = defaults.object(forKey: "deedsEnabled") as? Bool ?? true
        // Four minutes and eight an hour: something happens now and then, not after every line.
        deedGapMinutes = clamp("deedGapMinutes", 4, Self.deedGapRange)
        deedsPerHour = clampInt("deedsPerHour", 8, Self.deedsPerHourRange)
        // Twenty minutes: the same two do not play soccer twice in a row.
        deedPairGapMinutes = clamp("deedPairGapMinutes", 20, Self.deedPairGapRange)
        inviteOpenMinutes = clamp("inviteOpenMinutes", 10, Self.inviteOpenRange)
        deedWaitMinutes = clamp("deedWaitMinutes", 3, Self.deedWaitRange)
        // One built-in letter or talk in five invites; most invitations are taken up.
        builtInInviteShare = clamp("builtInInviteShare", 20, Self.percentRange)
        builtInAcceptChance = clamp("builtInAcceptChance", 65, Self.percentRange)
        followSeconds = clamp("followSeconds", 30, Self.followSecondsRange)
        deedGames = defaults.object(forKey: "deedGames") as? Bool ?? true
        deedTea = defaults.object(forKey: "deedTea") as? Bool ?? true
        deedFlower = defaults.object(forKey: "deedFlower") as? Bool ?? true
        deedLetter = defaults.object(forKey: "deedLetter") as? Bool ?? true
        deedVisit = defaults.object(forKey: "deedVisit") as? Bool ?? true
        deedFollow = defaults.object(forKey: "deedFollow") as? Bool ?? true
        deedSleep = defaults.object(forKey: "deedSleep") as? Bool ?? true
        memoryEnabled = defaults.object(forKey: "memoryEnabled") as? Bool ?? true
        // 600 tokens: the busiest pair's whole story, five facts, today and yesterday, in Russian.
        // The old default, 150, cut the story; a saved 150 moves to the new one once, a value
        // chosen by hand stays.
        if defaults.object(forKey: "memoryTokens") as? Int == Bonds.oldMemoryTokens, !defaults.bool(forKey: "memoryTokensMoved") {
            defaults.set(Bonds.memoryTokens, forKey: "memoryTokens")
        }
        defaults.set(true, forKey: "memoryTokensMoved")
        memoryTokens = clampInt("memoryTokens", Bonds.memoryTokens, Self.memoryTokensRange)
        memoryFacts = clampInt("memoryFacts", Bonds.memoryFacts, Self.memoryFactsRange)
        // Two months of timeline: enough to see a friendship grow, a few KB a pair.
        memoryDays = clampInt("memoryDays", Bonds.memoryDays, Self.memoryDaysRange)
        memoryNotes = defaults.object(forKey: "memoryNotes") as? Bool ?? true
        diaryEnabled = defaults.object(forKey: "diaryEnabled") as? Bool ?? true
        // Eight hours: a pair's memory is written down about twice a working day.
        diaryEveryHours = clamp("diaryEveryHours", 8, Self.diaryEveryRange)
        diaryPairsPerNight = clampInt("diaryPairsPerNight", 8, Self.diaryPairsRange)
        dayContextEnabled = defaults.object(forKey: "dayContextEnabled") as? Bool ?? true
        dayContextItems = clampInt("dayContextItems", 4, Self.dayContextItemsRange)
        // Two weeks, forty lines a pair: about 2 500 tokens a pair, a fraction of a cent.
        seedDays = clampInt("seedDays", 14, Self.seedDaysRange)
        seedLines = clampInt("seedLines", 40, Self.seedLinesRange)
        twistsEnabled = defaults.object(forKey: "twistsEnabled") as? Bool ?? true
        // Three days: long enough to be gossip, short enough to be over by next week.
        twistDays = clampInt("twistDays", 3, Self.twistDaysRange)
        // About one conversation in three on the first day, fading to none by the last.
        twistChance = clamp("twistChance", 35, Self.twistChanceRange)
        twistDepartures = defaults.object(forKey: "twistDepartures") as? Bool ?? true
        knowsTimeOfDay = defaults.object(forKey: "knowsTimeOfDay") as? Bool ?? true
        knowsDate = defaults.object(forKey: "knowsDate") as? Bool ?? true
        jewishHolidays = defaults.object(forKey: "jewishHolidays") as? Bool ?? true
        christianHolidays = defaults.object(forKey: "christianHolidays") as? Bool ?? true
        muslimHolidays = defaults.object(forKey: "muslimHolidays") as? Bool ?? true
        // Three days: enough for "Hanukkah is in 3 days" without talking of it all week.
        let ahead = defaults.object(forKey: "holidayLookAhead") as? Int ?? 3
        holidayLookAhead = min(max(ahead, Self.holidayLookAheadRange.lowerBound), Self.holidayLookAheadRange.upperBound)
        remindersEnabled = defaults.object(forKey: "remindersEnabled") as? Bool ?? true
        // A minute: long enough to read it on your way back to the desk, short enough not to sit there all afternoon.
        reminderLetterSeconds = clamp("reminderLetterSeconds", 60, Self.reminderLetterRange)
        reminderReadAloud = defaults.object(forKey: "reminderReadAloud") as? Bool ?? true
        // On: writing a reminder should feel like the game that delivers it.
        reminderPaperNote = defaults.object(forKey: "reminderPaperNote") as? Bool ?? true
        clipboardEnabled = defaults.object(forKey: "clipboardEnabled") as? Bool ?? true
        clipHistoryEnabled = defaults.object(forKey: "clipHistoryEnabled") as? Bool ?? true
        // 200 copies and a month: a working week's worth to search through, small enough to load at once.
        let clipLimit = defaults.object(forKey: "clipHistoryLimit") as? Int ?? 200
        clipHistoryLimit = min(max(clipLimit, Self.clipHistoryLimitRange.lowerBound), Self.clipHistoryLimitRange.upperBound)
        let keepDays = defaults.object(forKey: "clipKeepDays") as? Int ?? 30
        clipKeepDays = min(max(keepDays, Self.clipKeepDaysRange.lowerBound), Self.clipKeepDaysRange.upperBound)
        clipExcludedApps = defaults.stringArray(forKey: "clipExcludedApps") ?? Clipboard.defaultExcludedMacApps
        clipKeepFormatting = defaults.object(forKey: "clipKeepFormatting") as? Bool ?? true
        clipKeepFiles = defaults.object(forKey: "clipKeepFiles") as? Bool ?? true
        clipKeepImages = defaults.object(forKey: "clipKeepImages") as? Bool ?? true
        let largest = defaults.object(forKey: "clipLargestImageMB") as? Int ?? 20
        clipLargestImageMB = min(max(largest, Self.clipLargestImageRange.lowerBound), Self.clipLargestImageRange.upperBound)
        clipAutoPaste = defaults.object(forKey: "clipAutoPaste") as? Bool ?? true
        clipPlainText = defaults.object(forKey: "clipPlainText") as? Bool ?? false
        // An old switch that let protected snippets skip the check; the check is remembered for a while now (`clipUnlockFor`).
        defaults.removeObject(forKey: "clipProtectedNeedsAuth")
        clipHistoryShortcutEnabled = defaults.object(forKey: "clipHistoryShortcutEnabled") as? Bool ?? true
        clipHistoryShortcut = Shortcut(savedKeyCode: defaults.object(forKey: "clipHistoryShortcutKeyCode") as? Int,
                                       savedModifiers: defaults.object(forKey: "clipHistoryShortcutModifiers") as? Int, standard: .clipHistory)
        clipSnippetsShortcutEnabled = defaults.object(forKey: "clipSnippetsShortcutEnabled") as? Bool ?? true
        clipSnippetsShortcut = Shortcut(savedKeyCode: defaults.object(forKey: "clipSnippetsShortcutKeyCode") as? Int,
                                        savedModifiers: defaults.object(forKey: "clipSnippetsShortcutModifiers") as? Int, standard: .clipSnippets)
        clipSnippetShortcutsEnabled = defaults.object(forKey: "clipSnippetShortcutsEnabled") as? Bool ?? true
        let unlockFor = defaults.object(forKey: "clipUnlockFor") as? Int ?? Self.clipUnlockForDefault
        clipUnlockFor = min(max(unlockFor, Self.clipUnlockForRange.lowerBound), Self.clipUnlockForRange.upperBound)
        clipUnlockCheck = defaults.string(forKey: "clipUnlockCheck").flatMap(UnlockCheck.init(rawValue:)) ?? .touchIDOrPassword
        clipLockOnSleep = defaults.object(forKey: "clipLockOnSleep") as? Bool ?? false
        clipAnimate = defaults.object(forKey: "clipAnimate") as? Bool ?? true
        clipAnimationSpeed = clamp("clipAnimationSpeed", 1, Self.clipAnimationSpeedRange)
        clipHelperEnabled = defaults.object(forKey: "clipHelperEnabled") as? Bool ?? true
        clipHelper = defaults.string(forKey: "clipHelper") ?? ""
        clipHelperTalks = defaults.object(forKey: "clipHelperTalks") as? Bool ?? true
        clipMultiSelect = defaults.object(forKey: "clipMultiSelect") as? Bool ?? true
        clipJoinWith = Clipboard.JoinWith.named(defaults.string(forKey: "clipJoinWith") ?? "")
        clipJoinCustom = defaults.string(forKey: "clipJoinCustom") ?? " | "
        clipClearTicks = defaults.object(forKey: "clipClearTicks") as? Bool ?? true
        snippetSuggestEnabled = defaults.object(forKey: "snippetSuggestEnabled") as? Bool ?? true
        // A month, as long as the history keeps copies; three times is a habit, twice may be chance;
        // ten characters is about where picking becomes quicker than typing.
        let suggestDays = defaults.object(forKey: "snippetSuggestDays") as? Int ?? 30
        snippetSuggestDays = min(max(suggestDays, Self.snippetSuggestDaysRange.lowerBound), Self.snippetSuggestDaysRange.upperBound)
        let suggestCount = defaults.object(forKey: "snippetSuggestMinCount") as? Int ?? 3
        snippetSuggestMinCount = min(max(suggestCount, Self.snippetSuggestMinCountRange.lowerBound), Self.snippetSuggestMinCountRange.upperBound)
        let suggestLength = defaults.object(forKey: "snippetSuggestMinLength") as? Int ?? 10
        snippetSuggestMinLength = min(max(suggestLength, Self.snippetSuggestMinLengthRange.lowerBound), Self.snippetSuggestMinLengthRange.upperBound)
        snippetSuggestModel = defaults.string(forKey: "snippetSuggestModel").flatMap(SnippetSuggest.Model.init(rawValue:)) ?? .apple
        snippetSuggestDaily = defaults.object(forKey: "snippetSuggestDaily") as? Bool ?? true
        shotEnabled = defaults.object(forKey: "shotEnabled") as? Bool ?? true
        shotCaptureShortcutEnabled = defaults.object(forKey: "shotCaptureShortcutEnabled") as? Bool ?? true
        shotCaptureShortcut = Shortcut(savedKeyCode: defaults.object(forKey: "shotCaptureShortcutKeyCode") as? Int,
                                       savedModifiers: defaults.object(forKey: "shotCaptureShortcutModifiers") as? Int, standard: .shotCapture)
        shotFullShortcutEnabled = defaults.object(forKey: "shotFullShortcutEnabled") as? Bool ?? true
        shotFullShortcut = Shortcut(savedKeyCode: defaults.object(forKey: "shotFullShortcutKeyCode") as? Int,
                                    savedModifiers: defaults.object(forKey: "shotFullShortcutModifiers") as? Int, standard: .shotFull)
        shotFullScope = defaults.string(forKey: "shotFullScope").flatMap(Shot.FullScope.init(rawValue:)) ?? .allScreens
        shotLastShortcutEnabled = defaults.object(forKey: "shotLastShortcutEnabled") as? Bool ?? true
        shotLastShortcut = Shortcut(savedKeyCode: defaults.object(forKey: "shotLastShortcutKeyCode") as? Int,
                                    savedModifiers: defaults.object(forKey: "shotLastShortcutModifiers") as? Int, standard: .shotLast)
        shotCopy = defaults.object(forKey: "shotCopy") as? Bool ?? true
        shotSave = defaults.object(forKey: "shotSave") as? Bool ?? false
        shotFolder = defaults.string(forKey: "shotFolder").flatMap { $0.trimmingCharacters(in: .whitespaces).isEmpty ? nil : $0 } ?? Shot.defaultFolder
        shotHideCreatures = defaults.object(forKey: "shotHideCreatures") as? Bool ?? true
        shotCreatureBrings = defaults.object(forKey: "shotCreatureBrings") as? Bool ?? true
        let thickness = defaults.object(forKey: "shotThickness") as? Int ?? Shot.defaultThickness
        shotThickness = min(max(thickness, Shot.thicknessRange.lowerBound), Shot.thicknessRange.upperBound)
        let colour = defaults.object(forKey: "shotColour") as? Int ?? 0
        shotColour = Shot.colourRange.contains(colour) ? colour : 0
        shotLastRect = defaults.string(forKey: "shotLastRect") ?? ""
        shotTextFont = defaults.string(forKey: "shotTextFont").flatMap(Shot.Font.init(rawValue:)) ?? .rounded
        let textSize = defaults.object(forKey: "shotTextSize") as? Int ?? Shot.defaultTextSize
        shotTextSize = min(max(textSize, Shot.textSizeRange.lowerBound), Shot.textSizeRange.upperBound)
        shotTextOutline = defaults.object(forKey: "shotTextOutline") as? Bool ?? true
        let snap = defaults.object(forKey: "shotTextSnap") as? Int ?? Shot.defaultSnap
        shotTextSnap = min(max(snap, Shot.snapRange.lowerBound), Shot.snapRange.upperBound)
        shotHandles = defaults.object(forKey: "shotHandles") as? Bool ?? true
        let handleSize = defaults.object(forKey: "shotHandleSize") as? Int ?? Shot.defaultHandleSize
        shotHandleSize = min(max(handleSize, Shot.handleSizeRange.lowerBound), Shot.handleSizeRange.upperBound)
        dictationEnabled = defaults.object(forKey: "dictationEnabled") as? Bool ?? true
        dictationShortcutEnabled = defaults.object(forKey: "dictationShortcutEnabled") as? Bool ?? true
        dictationShortcut = Shortcut(savedKeyCode: defaults.object(forKey: "dictationShortcutKeyCode") as? Int,
                                     savedModifiers: defaults.object(forKey: "dictationShortcutModifiers") as? Int, standard: .dictation)
        dictationHoldToTalk = defaults.object(forKey: "dictationHoldToTalk") as? Bool ?? false
        dictationEngine = defaults.string(forKey: "dictationEngine").flatMap(Dictation.Engine.init(rawValue:)) ?? .cloud
        dictationDeviceLanguage = defaults.string(forKey: "dictationDeviceLanguage").flatMap(Dictation.DeviceLanguage.init(rawValue:)) ?? .english
        dictationModel = defaults.string(forKey: "dictationModel").flatMap { $0.trimmingCharacters(in: .whitespaces).isEmpty ? nil : $0 } ?? Dictation.defaultModel
        dictationLanguage = defaults.string(forKey: "dictationLanguage").flatMap(Dictation.Spoken.init(rawValue:)) ?? .auto
        dictationCleanUp = defaults.object(forKey: "dictationCleanUp") as? Bool ?? true
        let longest = defaults.object(forKey: "dictationMaxSeconds") as? Int ?? Dictation.defaultMaxSeconds
        dictationMaxSeconds = min(max(longest, Dictation.maxSecondsRange.lowerBound), Dictation.maxSecondsRange.upperBound)
        dictationPaste = defaults.object(forKey: "dictationPaste") as? Bool ?? false
        dictationCreature = defaults.object(forKey: "dictationCreature") as? Bool ?? true
        dictationHelper = defaults.string(forKey: "dictationHelper") ?? ""
        toolsScreenEnabled = defaults.object(forKey: "toolsScreenEnabled") as? Bool ?? true
        toolsScreenShortcutEnabled = defaults.object(forKey: "toolsScreenShortcutEnabled") as? Bool ?? true
        toolsScreenShortcut = Shortcut(savedKeyCode: defaults.object(forKey: "toolsScreenShortcutKeyCode") as? Int,
                                       savedModifiers: defaults.object(forKey: "toolsScreenShortcutModifiers") as? Int, standard: .tools)
        if let saved = defaults.stringArray(forKey: "toolsScreenTools") {
            // A tool added since the list was arranged joins it once; switched off after that, it stays off.
            let tools = Tools.withNew(saved, known: defaults.stringArray(forKey: "toolsScreenKnown"))
            toolsScreenTools = tools
            if tools != saved { defaults.set(tools, forKey: "toolsScreenTools") }
        } else {
            toolsScreenTools = Tools.defaultShown
        }
        if defaults.stringArray(forKey: "toolsScreenKnown") != Tools.defaultShown { defaults.set(Tools.defaultShown, forKey: "toolsScreenKnown") }
        readAloudEnabled = defaults.object(forKey: "readAloudEnabled") as? Bool ?? true
        readAloudShortcutEnabled = defaults.object(forKey: "readAloudShortcutEnabled") as? Bool ?? true
        readAloudShortcut = Shortcut(savedKeyCode: defaults.object(forKey: "readAloudShortcutKeyCode") as? Int,
                                     savedModifiers: defaults.object(forKey: "readAloudShortcutModifiers") as? Int, standard: .readAloud)
        readAloudFromClipboard = defaults.object(forKey: "readAloudFromClipboard") as? Bool ?? true
        readAloudStartAtOnce = defaults.object(forKey: "readAloudStartAtOnce") as? Bool ?? true
        readAloudKeepReading = defaults.object(forKey: "readAloudKeepReading") as? Bool ?? true
        readAloudPickerButton = defaults.object(forKey: "readAloudPickerButton") as? Bool ?? true
        readAloudHelperEnabled = defaults.object(forKey: "readAloudHelperEnabled") as? Bool ?? true
        readAloudHelper = defaults.string(forKey: "readAloudHelper") ?? ""
        let presets = ReadAloud.cleaned(defaults.data(forKey: "readAloudPresets")
            .flatMap { try? JSONDecoder().decode([ReadAloud.Preset].self, from: $0) } ?? ReadAloud.defaultPresets)
        readAloudPresets = presets
        let chosen = defaults.string(forKey: "readAloudDefaultPreset") ?? ReadAloud.defaultPresetID.uuidString
        readAloudDefaultPreset = presets.contains { $0.id.uuidString == chosen } ? chosen : presets[0].id.uuidString
        readAloudFolder = defaults.string(forKey: "readAloudFolder").flatMap { $0.trimmingCharacters(in: .whitespaces).isEmpty ? nil : $0 } ?? Self.defaultReadAloudFolder
        readAloudFormat = defaults.string(forKey: "readAloudFormat").flatMap(ReadAloud.Format.init(rawValue:)) ?? .m4a
        let long = defaults.object(forKey: "readAloudLongLimit") as? Int ?? ReadAloud.defaultLongLimit
        readAloudLongLimit = min(max(long, ReadAloud.longLimitRange.lowerBound), ReadAloud.longLimitRange.upperBound)
        chatEnabled = defaults.object(forKey: "chatEnabled") as? Bool ?? true
        chatShortcutEnabled = defaults.object(forKey: "chatShortcutEnabled") as? Bool ?? true
        chatShortcut = Shortcut(savedKeyCode: defaults.object(forKey: "chatShortcutKeyCode") as? Int,
                                savedModifiers: defaults.object(forKey: "chatShortcutModifiers") as? Int, standard: .chat)
        let everyone = defaults.object(forKey: "chatEveryone") as? Int ?? OwnerChat.defaultEveryone
        chatEveryone = min(max(everyone, OwnerChat.everyoneRange.lowerBound), OwnerChat.everyoneRange.upperBound)
        chatLength = defaults.string(forKey: "chatLength").flatMap(OwnerChat.Length.init(rawValue:)) ?? .short
        chatSpeak = defaults.object(forKey: "chatSpeak") as? Bool ?? true
        chatBubbles = defaults.object(forKey: "chatBubbles") as? Bool ?? true
        chatRemember = defaults.object(forKey: "chatRemember") as? Bool ?? true
        let exchanges = defaults.object(forKey: "chatMemoryExchanges") as? Int ?? OwnerChat.defaultExchanges
        chatMemoryExchanges = min(max(exchanges, OwnerChat.exchangesRange.lowerBound), OwnerChat.exchangesRange.upperBound)
        fatigueEnabled = defaults.object(forKey: "fatigueEnabled") as? Bool ?? true
        fatigueShortcutEnabled = defaults.object(forKey: "fatigueShortcutEnabled") as? Bool ?? false
        fatigueShortcut = Shortcut(savedKeyCode: defaults.object(forKey: "fatigueShortcutKeyCode") as? Int,
                                   savedModifiers: defaults.object(forKey: "fatigueShortcutModifiers") as? Int, standard: .fatigue)
        func clamp(_ key: String, _ standard: Int, _ range: ClosedRange<Int>) -> Int {
            min(max(defaults.object(forKey: key) as? Int ?? standard, range.lowerBound), range.upperBound)
        }
        fatigueMinutes = clamp("fatigueMinutes", Fatigue.defaultMinutes, Fatigue.minutesRange)
        fatigueLapseMs = clamp("fatigueLapseMs", Fatigue.defaultLapseMs, Fatigue.lapseMsRange)
        fatigueReminderEnabled = defaults.object(forKey: "fatigueReminderEnabled") as? Bool ?? false
        fatigueReminderMinute = clamp("fatigueReminderMinute", Fatigue.defaultReminderMinute, 0...(24 * 60 - 1))
        fatigueCalibrationDays = clamp("fatigueCalibrationDays", Fatigue.defaultCalibrationDays, Fatigue.calibrationDaysRange)
        fatigueBaselineSessions = clamp("fatigueBaselineSessions", Fatigue.defaultBaselineSessions, Fatigue.baselineSessionsRange)
        fatigueContext = defaults.object(forKey: "fatigueContext") as? Bool ?? true
        fatigueTags = Fatigue.cleanTags(defaults.stringArray(forKey: "fatigueTags") ?? Fatigue.defaultTags)
        fatigueNoteSeen = defaults.object(forKey: "fatigueNoteSeen") as? Bool ?? false
        fatigueReminderDay = defaults.string(forKey: "fatigueReminderDay") ?? ""
        translateEnabled = defaults.object(forKey: "translateEnabled") as? Bool ?? true
        translateShortcutEnabled = defaults.object(forKey: "translateShortcutEnabled") as? Bool ?? true
        translateShortcut = Shortcut(savedKeyCode: defaults.object(forKey: "translateShortcutKeyCode") as? Int,
                                     savedModifiers: defaults.object(forKey: "translateShortcutModifiers") as? Int, standard: .translate)
        translateClipShortcutEnabled = defaults.object(forKey: "translateClipShortcutEnabled") as? Bool ?? true
        translateClipShortcut = Shortcut(savedKeyCode: defaults.object(forKey: "translateClipShortcutKeyCode") as? Int,
                                         savedModifiers: defaults.object(forKey: "translateClipShortcutModifiers") as? Int, standard: .translateClip)
        // The sheet: a translation you can read before it goes anywhere.
        translateClipMode = defaults.string(forKey: "translateClipMode").flatMap(Translate.ClipMode.init(rawValue:)) ?? .sheet
        translateLanguages = Translate.on(defaults.stringArray(forKey: "translateLanguages") ?? Translate.defaultLanguages).map(\.code)
        let rules = (defaults.dictionary(forKey: "translateTargets") as? [String: String] ?? [:]).filter { Translate.language($0.key) != nil && Translate.language($0.value) != nil && $0.key != $0.value }
        translateTargets = Translate.defaultTargets.merging(rules) { $1 }
        translateModel = defaults.string(forKey: "translateModel").flatMap { $0.trimmingCharacters(in: .whitespaces).isEmpty ? nil : $0 } ?? Translate.defaultModel
        translateAutocomplete = defaults.object(forKey: "translateAutocomplete") as? Bool ?? true
        translateAutocompleteModel = defaults.string(forKey: "translateAutocompleteModel") ?? ""
        let delay = defaults.object(forKey: "translateDelayMs") as? Int ?? Translate.defaultDelay
        translateDelayMs = min(max(delay, Translate.delayRange.lowerBound), Translate.delayRange.upperBound)
        let live = defaults.object(forKey: "translateLiveLimit") as? Int ?? Translate.defaultLiveLimit
        translateLiveLimit = min(max(live, Translate.liveLimitRange.lowerBound), Translate.liveLimitRange.upperBound)
        translatePickerButton = defaults.object(forKey: "translatePickerButton") as? Bool ?? true
        translateKeepInHistory = defaults.object(forKey: "translateKeepInHistory") as? Bool ?? true
        translateHelperEnabled = defaults.object(forKey: "translateHelperEnabled") as? Bool ?? true
        translateHelper = defaults.string(forKey: "translateHelper") ?? ""
        translateSavedEnabled = defaults.object(forKey: "translateSavedEnabled") as? Bool ?? true
        let kept = defaults.object(forKey: "translateSavedLimit") as? Int ?? Translate.defaultSavedLimit
        translateSavedLimit = min(max(kept, Translate.savedLimitRange.lowerBound), Translate.savedLimitRange.upperBound)
        translateSavedOpenDrawer = defaults.object(forKey: "translateSavedOpenDrawer") as? Bool ?? false
        // Effects: everything on, as the owner asked; styles now and then, not all the time.
        effectsEnabled = defaults.object(forKey: "effectsEnabled") as? Bool ?? true
        let known = Set(Effects.Style.allCases.map(\.key) + Effects.Moment.allCases.map(\.key))
        effectsOff = (defaults.stringArray(forKey: "effectsOff") ?? []).filter { known.contains($0) }
        effectsFrequency = defaults.string(forKey: "effectsFrequency").flatMap(Effects.Frequency.init(rawValue:)) ?? .sometimes
        effectsReduceMotion = defaults.string(forKey: "effectsReduceMotion").flatMap(Effects.ReduceMotion.init(rawValue:)) ?? .system
        // Twelve seconds: long enough to notice, short enough not to become the creature's look.
        let wear = defaults.object(forKey: "effectStyleSeconds") as? Double ?? 12
        effectStyleSeconds = min(max(wear, Self.effectStyleSecondsRange.lowerBound), Self.effectStyleSecondsRange.upperBound)
        // A minute of light snow every ten: ambience, not weather.
        let spell = defaults.object(forKey: "effectsAmbientSeconds") as? Double ?? 60
        effectsAmbientSeconds = min(max(spell, Self.effectsAmbientSecondsRange.lowerBound), Self.effectsAmbientSecondsRange.upperBound)
        let ambientEvery = defaults.object(forKey: "effectsAmbientEveryMinutes") as? Double ?? 10
        effectsAmbientEveryMinutes = min(max(ambientEvery, Self.effectsAmbientEveryRange.lowerBound), Self.effectsAmbientEveryRange.upperBound)
        let alone = defaults.object(forKey: "effectsAloneMinutes") as? Double ?? 30
        effectsAloneMinutes = min(max(alone, Self.effectsAloneMinutesRange.lowerBound), Self.effectsAloneMinutesRange.upperBound)
        // About 80 keys a minute for a whole hour: steady, fast typing.
        let keys = defaults.object(forKey: "effectsTypingKeys") as? Int ?? 5000
        effectsTypingKeys = min(max(keys, Self.effectsTypingKeysRange.lowerBound), Self.effectsTypingKeysRange.upperBound)
        let budget = defaults.object(forKey: "effectsDailyBudget") as? Double ?? 1
        effectsDailyBudget = min(max(budget, Self.effectsDailyBudgetRange.lowerBound), Self.effectsDailyBudgetRange.upperBound)
        effectsCalendar = defaults.object(forKey: "effectsCalendar") as? Bool ?? false
        // Snow: on, sometimes, after five quiet minutes, for three. Snow switched off on its own before 0.75.0
        // (`weatherSnow`, when there were other weathers) is snow switched off now.
        weatherEnabled = (defaults.object(forKey: "weatherEnabled") as? Bool ?? true) && (defaults.object(forKey: "weatherSnow") as? Bool ?? true)
        let weatherQuiet = defaults.object(forKey: "weatherQuietMinutes") as? Double ?? 5
        weatherQuietMinutes = min(max(weatherQuiet, Self.weatherQuietRange.lowerBound), Self.weatherQuietRange.upperBound)
        weatherFrequency = defaults.string(forKey: "weatherFrequency").flatMap(Weather.Frequency.init(rawValue:)) ?? .sometimes
        let lasts = defaults.object(forKey: "weatherMinutes") as? Double ?? 3
        weatherMinutes = min(max(lasts, Self.weatherMinutesRange.lowerBound), Self.weatherMinutesRange.upperBound)
        weatherSnowDepth = defaults.string(forKey: "weatherSnowDepth").flatMap(Weather.Level.init(rawValue:)) ?? .medium
        // Very sparse: a couple of dozen flakes on a whole monitor (it was over a thousand).
        func clamped(_ key: String, _ fallback: Double, _ range: ClosedRange<Double>) -> Double {
            min(max(defaults.object(forKey: key) as? Double ?? fallback, range.lowerBound), range.upperBound)
        }
        weatherSnowCount = clamped("weatherSnowCount", Weather.defaultSnowCount, Weather.snowCountRange)
        weatherFlakeSize = defaults.string(forKey: "weatherFlakeSize").flatMap(Weather.FlakeSize.init(rawValue:)) ?? .medium
        weatherSnowSpeed = clamped("weatherSnowSpeed", 1, Weather.speedRange)
        weatherSnowPiles = defaults.object(forKey: "weatherSnowPiles") as? Bool ?? true
        weatherPausedDay = defaults.string(forKey: "weatherPausedDay") ?? ""
        // The winter snow's switch was the Moments page's once: switched off there, it stays off here, and
        // leaves `effectsOff`.
        let wasOff = Set(defaults.stringArray(forKey: "effectsOff") ?? []).contains(Effects.Moment.winter.key)
        skyWinterSnow = defaults.object(forKey: "skyWinterSnow") as? Bool ?? !wasOff
        skyWinterCount = clamped("skyWinterCount", Self.skyDefaultCount, Self.skyCountRange)
        weatherFollowSeason = defaults.object(forKey: "weatherFollowSeason") as? Bool ?? true
        weatherWindowTops = defaults.object(forKey: "weatherWindowTops") as? Bool ?? true
        weatherReduceMotion = defaults.string(forKey: "weatherReduceMotion").flatMap(Effects.ReduceMotion.init(rawValue:)) ?? .system
        weatherTalk = defaults.object(forKey: "weatherTalk") as? Bool ?? true
        if wasOff {
            defaults.set(skyWinterSnow, forKey: "skyWinterSnow")
            effectsOff.removeAll { $0 == Effects.Moment.winter.key }
            defaults.set(effectsOff, forKey: "effectsOff")
        }
        // Snow switched off on its own is kept as the main switch off before its old key goes.
        if defaults.object(forKey: "weatherSnow") as? Bool == false { defaults.set(false, forKey: "weatherEnabled") }
        // The weathers and the sky taken out in 0.75.0 leave nothing behind.
        for key in Self.removedWeatherKeys where defaults.object(forKey: key) != nil { defaults.removeObject(forKey: key) }
        followLanguage()
    }

    func species(forCreature index: Int) -> String {
        species.isEmpty ? "blocky" : species[index % species.count]
    }

    /// Forget species that are no longer in the library (removed, or no longer
    /// built in); blocky steps in when nothing is left.
    func keepSpecies(among names: [String]) {
        let kept = species.filter { names.contains($0) }
        let wanted = kept.isEmpty ? ["blocky"] : kept
        if wanted != species { species = wanted }
    }

    /// Who creature `i` is: the k-th creature wearing its species takes the k-th
    /// character of that species' cast, wrapping round.
    func character(forCreature i: Int, library: SpriteLibrary) -> Character {
        let species = species(forCreature: i)
        let cast = cast(of: species, fallback: library.cast(of: species))
        guard !cast.isEmpty else { return Character(name: "Ledgeling \(i + 1)", persona: "") }
        let k = (0..<i).filter { self.species(forCreature: $0) == species }.count
        return cast[k % cast.count]
    }

    /// The cast of a species: the user's edit if there is one, else `fallback` (the sheet's).
    func cast(of species: String, fallback: [Character]) -> [Character] {
        casts[species].map { $0.isEmpty ? fallback : $0 } ?? fallback
    }

    /// The local speech server's `/v1` root, or nil when the address is not a URL.
    var localVoiceURL: URL? {
        URL(string: localVoiceServer.trimmingCharacters(in: .whitespaces))
            .flatMap { $0.host == nil ? nil : $0.appendingPathComponent("v1") }
    }

    var talkServerURL: URL? {
        URL(string: talkServer.trimmingCharacters(in: .whitespaces)).flatMap { $0.host == nil ? nil : $0 }
    }

    /// The model any feature should ask, or nil with `brainProblem` saying what
    /// is missing. Nil, too, with the built-in lines: there is no model to ask.
    func chatClient() -> ChatClient? {
        var client: ChatClient
        switch brain {
        case .script: return nil
        case .lmStudio:
            guard let url = talkServerURL else { return nil }
            client = .lmStudio(server: url, model: talkModel.trimmingCharacters(in: .whitespaces))
        case .openRouter:
            let key = openRouterKey.trimmingCharacters(in: .whitespaces)
            guard !key.isEmpty else { return nil }
            client = .openRouter(key: key, model: openRouterModel.trimmingCharacters(in: .whitespaces))
        }
        client.lineTokens = lineTokens
        return client
    }

    /// An OpenRouter key is saved and in use, for talk or for voice. Asked about
    /// the brain and the voice first, so the keychain is read only by someone
    /// who uses OpenRouter already.
    var openRouterConnected: Bool {
        (brain == .openRouter || voiceEngine == .openRouter) && !openRouterKey.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// What Settings › Sprites › Refine with AI asks: OpenRouter, with the Talk
    /// tab's OpenRouter model, whichever brain is chosen. Nil without a key.
    func refineClient() -> ChatClient? {
        guard openRouterConnected else { return nil }
        return .openRouter(key: openRouterKey.trimmingCharacters(in: .whitespaces), model: openRouterModel.trimmingCharacters(in: .whitespaces))
    }

    /// A model is chosen as the brain: LM Studio or OpenRouter. Off with the
    /// built-in lines, which is how a fresh install starts; the features that
    /// only a model can do are greyed out then, saying so (`needsModel`).
    var hasModel: Bool { brain != .script }

    /// Beside anything greyed out for want of a model, in the same words everywhere.
    static var needsModel: String { tr("Needs a model: the built-in lines have none. Choose LM Studio or OpenRouter as the Brain in Settings › Talk.") }

    /// Why `chatClient()` came back empty, in words for the menu and the settings window.
    var brainProblem: String {
        switch brain {
        case .script: Self.needsModel
        case .lmStudio: tr("LM Studio server address is not a URL")
        case .openRouter: tr("no OpenRouter API key; add one in Settings › Talk")

        }
    }

    /// Change one character's voice settings; all automatic again forgets them.
    func setVoice(of name: String, _ change: (inout CharacterVoice) -> Void) {
        var own = characterVoices[name] ?? CharacterVoice()
        change(&own)
        characterVoices[name] = own.isAutomatic ? nil : own
    }

    func resetScript() { script = Script.builtInTexts(language) }

    /// The built-in lines and the prompts, when they are one of the shipped
    /// versions (not edited), become the current language's.
    func followLanguage() {
        func follow(_ value: String, _ shipped: Translated<String>) -> String {
            shipped.all.contains(value) ? shipped(language) : value
        }
        let lines = follow(script, Script.builtInTexts)
        if lines != script { script = lines }
        let system = follow(systemPrompt, Banter.systemPrompts)
        if system != systemPrompt { systemPrompt = system }
        let line = follow(linePrompt, Banter.linePrompts)
        if line != linePrompt { linePrompt = line }
        let reply = follow(replyPrompt, Banter.replyPrompts)
        if reply != replyPrompt { replyPrompt = reply }
        let plot = follow(plotPrompt, Bonds.plotPrompts)
        if plot != plotPrompt { plotPrompt = plot }
    }

    func resetPrompts() {
        systemPrompt = Banter.systemPrompts(language)
        linePrompt = Banter.linePrompts(language)
        replyPrompt = Banter.replyPrompts(language)
    }

    func resetPlotPrompt() { plotPrompt = Bonds.plotPrompts(language) }

    /// The size for a creature whose place in the range is `share` (0 = smallest,
    /// 1 = largest), snapped to the step.
    func size(forShare share: Double) -> Double {
        let raw = minSize + (maxSize - minSize) * min(max(share, 0), 1)
        return (raw / Self.sizeStep).rounded() * Self.sizeStep
    }

    func color(forCreature index: Int) -> RGB {
        RGB(hex: colors[index % max(colors.count, 1)]) ?? RGB(hex: Self.defaultColors[0])!
    }

    /// Live on `monitor` only, or on every monitor (nil).
    func liveOn(_ monitor: HomeScreen.Monitor?) {
        homeScreenName = monitor?.name ?? ""
        homeScreen = monitor?.id ?? HomeScreen.all
    }

    /// Where `window` was last moved to, when that is remembered.
    func place(of window: WindowPlaces.Window) -> CGPoint? {
        guard rememberWindowPlaces, window.remembered, let p = windowPlaces[window.rawValue], p.count == 2 else { return nil }
        return CGPoint(x: p[0], y: p[1])
    }

    /// The owner moved `window`: its top-left now, kept for next time.
    func moved(_ window: WindowPlaces.Window, topLeft: CGPoint) {
        guard rememberWindowPlaces, window.remembered else { return }
        windowPlaces[window.rawValue] = [topLeft.x.rounded(), topLeft.y.rounded()]
    }

    private func save(_ value: Any, _ key: String) { defaults.set(value, forKey: key) }
    private func saveJSON(_ value: some Encodable, _ key: String) {
        if let data = try? JSONEncoder().encode(value) { defaults.set(data, forKey: key) }
    }
}
