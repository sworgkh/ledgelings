import AppKit
import Combine
import LedgelingsCore
import QuartzCore

/// All the creatures, the monitors they live on, and the one clock that moves them.
@MainActor
final class Colony: NSObject {
    /// Cap on one simulation step, so a stalled display link cannot teleport anyone.
    static let maxStep: Double = 1.0 / 10

    let settings: AppSettings
    /// Every conversation, written to disk as it ends.
    let history: ChatHistory
    /// The built-in and imported creature sheets.
    let library: SpriteLibrary
    let spend: SpendLedger
    /// Who has lived beside whom, how they get on, and the story between them.
    let bonds: BondBook
    /// How often the cursor has hunted each character: today, this week, in all.
    let hunts: HuntBook
    /// What the user asked to be reminded of, and when.
    let reminders: ReminderBook
    /// Where each character likes to sleep.
    let beds: BedBook
    /// Where the hanukkiah and the tree stand, and whether they are out (`Colony+Holidays`).
    let holidays: HolidayBook
    /// Pairs whose next plot is being written, by `Bonds.key`.
    var plotting: Set<String> = []
    /// Time together not yet added to the bonds; they are saved every half minute, not every frame.
    var togetherPending = 0.0
    /// The built-in sheet: every sheet shares its cell and body box, so it is the geometry for all.
    let atlas: SpriteAtlas
    let zFrames: SpriteAtlas.Frames
    let zCell: CGSize
    let flowerFrames: SpriteAtlas.Frames
    let flowerCell: CGSize
    let houseFrames: SpriteAtlas.Frames
    let houseCell: CGSize
    /// The paper plane, and the letter it opens into.
    let planeFrames: SpriteAtlas.Frames
    let planeCell: CGSize
    /// The tea party's table, steaming.
    let teaFrames: SpriteAtlas.Frames
    let teaCell: CGSize
    /// Every character's own bed, one picture each.
    let bedFrames: SpriteAtlas.Frames
    let bedCell: CGSize
    /// The games' props: ball, hoop, parachute, hook, rope, a drop of sweat.
    let playFrames: SpriteAtlas.Frames
    let playCell: CGSize

    /// A bigger body walks further from the screen edge, so each size has its
    /// own outline. Sizes come in half steps, so this stays a handful of entries.
    var worlds: [Double: EdgeWorld] = [:]
    var creatures: [Creature] = []
    /// Where each creature sits in the min...max size range, 0...1. Fixed at
    /// birth, so moving the sliders resizes everyone without reshuffling who is big.
    var sizeShares: [Double] = []
    var sizes: [Double] = []
    var asleepFor: [Double] = []
    var frames: [SpriteAtlas.Frames] = []
    var frameCache: [String: SpriteAtlas.Frames] = [:]
    var overlays: [ScreenOverlay] = []
    var rng = SystemRandomNumberGenerator()
    /// The virtual display when rendering offscreen; nil when live on the monitors.
    let stage: [Display]?
    /// Every monitor, each with its overlay: a creature is drawn wherever it is.
    /// The ones they live on are `homeDisplays` (`Colony+Screens`).
    var displays: [Display] { stage ?? Display.attached }
    /// The home monitors' frames when the edges were last traced, to notice a change.
    var homeWas: [CGRect] = []
    /// Creatures moving over to the home monitors, by index.
    var moves: [Int: Move] = [:]

    var link: CADisplayLink?
    /// The fatigue check is running: see `hush`.
    var hushed = false
    var lastTick: CFTimeInterval?
    /// The creature in the user's hand, and where on its body it was grabbed.
    var held: (index: Int, grab: CGVector)?
    var watchers: Set<AnyCancellable> = []

    var clock: DayNight
    /// The user's wall clock, for what the creatures know of the day (`Almanac`); tests set it.
    var now: () -> Date = Date.init
    /// One line per talking creature: what it says, when it stops showing, and
    /// how much of it is on show while it is being said out loud.
    struct Bubble {
        var text: String
        var until: Double
        var reveal: SpeechReveal = .all
        /// Which `say` put it up, so a late word from the voice about an older line is ignored.
        var serial = 0
    }
    var bubbles: [Int: Bubble] = [:]
    var bubbleSerial = 0
    /// Lines being said out loud, by serial, and what waits for each to end.
    var voicedLines: Set<Int> = []
    var afterLine: [Int: [() -> Void]] = [:]
    /// Conversations being said out loud right now. There is one voice to go
    /// round, so out loud there is one conversation at a time.
    var voicedDialogues = 0
    /// `--converse`: every line and voice cue, as it happens.
    var trace: ((String) -> Void)?
    /// Creatures in a running conversation: a bump or a poke involving them waits.
    var busy: Set<Int> = []
    /// Who has walked into whom, and how often.
    var meetings = Meetings()
    /// Flowers in the air and on heads.
    var gifts = Gifts()
    /// Flowers planted in the edge.
    var garden = Garden()
    /// Creatures walking to their favourite place for the night, and where on their loop it is.
    var bedTrips: [Int: CGFloat] = [:]
    /// Sleepers whose bed is out, by when it came out.
    var bedSince: [Int: Double] = [:]
    /// Beds fading away under someone who just woke up: how they last looked, and when they are gone.
    var bedFades: [Int: (snapshot: PlantedSnapshot, until: Double)] = [:]
    /// Who was asleep last frame, so a creature nodding off is noticed once.
    var wasAsleep: Set<Int> = []
    /// The sleeper whose bed the user is carrying, until it lands.
    var bedCarry: Int?
    /// Flower wearers done wearing theirs and looking for a place to plant it; they no longer trail their giver.
    var gardeners: Set<Int> = []
    /// A Shift-press on a creature that has not moved yet: a poke if it lets go, a carry if it drags.
    var poke: (index: Int, at: CGPoint)?
    static let dragThreshold: CGFloat = 4
    /// Every pair stopped face to face right now. `releaseAt` is nil while the words are still coming.
    var chats: [Conversation] = []
    /// How often each creature has been chased or carried lately; too often and it complains.
    var annoyance = Annoyance()
    /// Creatures whose complaint the model is writing.
    var complaining: Set<Int> = []
    /// Hunts in the last few minutes per creature: too many and one grabs the cursor.
    var revengeFuse = Revenge.Fuse()
    /// The creature hanging on to the cursor right now, if any.
    var grab: Grab?
    /// The creature bringing the clipboard picker, while it is on its way, holding it or going back.
    var clipHelp: ClipHelp?
    /// The creature carrying a screenshot's tiny picture home, while it hops there and back.
    var shotCarry: ShotCarry?
    /// The creature holding the dictation microphone, while it leaps there, listens, thinks, tells and goes back.
    var dictationHelp: DictationHelp?
    /// Counts grabs, so a model's late line finds whether its grab is still on.
    var grabCount = 0
    /// The real pointer, for a grab. Nil offscreen and in tests that don't set one.
    var pointer: PointerHold?
    /// Whether a mouse button is down: nobody grabs the cursor mid-drag.
    var mouseIsDown: () -> Bool = { NSEvent.pressedMouseButtons != 0 }
    /// Where the pointer is; tests set it.
    var pointerLocation: () -> CGPoint = { NSEvent.mouseLocation }
    /// Pixel stars from the last bump, and the colours they wear.
    var sparks = Sparks()
    /// Whether the pointer rests on the Stop button (`Colony+StopButton`), and its pictures for the words it carries.
    var stopButtonHovered = false
    var stopButtonImages: (tagText: String, plain: CGImage?, hovered: CGImage?, tag: CGImage?)?
    var sparkPalette: [CGColor] = []
    /// The one tea party going on, if any, and the table it is laid on.
    var teaParty: TeaParty?
    var teaTable: (floor: CGPoint, rotation: Double, scale: CGFloat)?
    /// What has been said at it so far, and the built-in stories already told there.
    var teaLines: [ChatLog.Line] = []
    var teaTold: Set<String> = []
    /// Counts parties, so a round finishing late knows whether its party is still on.
    var teaCount = 0
    /// When the built-in round being said silently is over, on the colony's clock.
    var teaRoundEnds: Double?
    /// "Have a Tea Party" from the menu, when nobody shares an edge: the guest jumping over to the host.
    var teaInvite: (host: Int, guest: Int, until: Double)?
    /// The game going on, if any (`Colony+Play`), and when the next one is due.
    var play: PlaySession?
    var nextPlayAt: Double?
    /// The "how often" setting the next game was timed with; a change times it afresh.
    var playEveryWas = 0.0
    /// Counts games, so a model's late line finds whether its game is still on.
    var playCount = 0
    /// When each ball game last ended, on the colony's clock: each may start only every so often.
    var ballGameEnded: [Plays.Kind: Double] = [:]
    /// The scoreboard of the ball game just over, fading out until `until`.
    var fadingBoard: (prop: PropSnapshot, until: Double)?
    /// When the last line of a ball game was said: small moments keep quiet if one was just said.
    var lastBallLine = -100.0
    /// The dive going on, if any (`Colony+Dive`): started by hand only.
    var dive: DiveSession?
    /// Divers just out of the water, dripping until then.
    var dripping: [Int: Double] = [:]
    /// The sea life's and the gear's sheet.
    let seaFrames: SpriteAtlas.Frames
    let seaCell: CGSize
    /// Pixel text drawn once per wording (`PixelText`).
    var pixelTexts: [String: CGImage] = [:]
    /// The house they hide in when asked to go away for a while.
    var hideout = Hideout()
    /// Creatures shrinking into the doorway, and creatures growing out of it, by when they started.
    var entering: [Int: Double] = [:]
    var leaving: [Int: Double] = [:]
    /// Lines from the built-in script still to be said, by when.
    var scheduled: [ScheduledLine] = []
    /// The script conversations used lately, oldest first, so the same one is not heard twice running.
    var recentLines: [Int] = []
    /// Invitations waiting for their answer (`Deeds`).
    var invitations: [Deeds.Invitation] = []
    /// Deeds agreed on, waiting for both to be free.
    var agreed: [AgreedDeed] = []
    /// The deeds done lately, against the owner's limits.
    var deedLedger = Deeds.Ledger()
    /// Who follows whom, until when; who is walking over to whom.
    var following: [Int: (leader: Int, until: Double)] = [:]
    var visiting: [Int: (host: Int, until: Double)] = [:]
    /// The next conversation or letter opens with this invitation (`--converse --invite`, the film).
    var forcedOffer: Deeds.Offer?
    /// The next built-in answer to an invitation is this, whatever chance says (the film).
    var forcedAnswer: Bool?
    /// Whether each pair's conversation brings up the gang's news, until when (`Colony+Gang`).
    var newsRolls: [String: (until: Double, brings: Bool)] = [:]
    /// Every conversation brings the news up while it is fresh (`--twist`).
    var forceNews = false
    /// Pairs whose memory the model is writing now.
    var writingMemory: Set<String> = []
    var nextMemoryCheck = 0.0
    var wasNight = false
    /// The paper plane in the air, or being read; one at a time.
    var airmail: Airmail?
    /// How many planes have gone up, so a late model answer finds the right one.
    var planeCount = 0
    /// Counts the time since the last plane, to know when the next is due.
    var post = Post(quietFor: 0)
    /// An answer owed once a letter has been read.
    var replyDue: ReplyDue?
    /// Creatures holding an open letter.
    var letters: [Int: Bool] = [:]
    /// The reminder on its way to the user, or open on the screen; one at a time.
    var delivery: Delivery?
    /// Reminders that came due while another was being delivered, oldest first.
    var deliveryQueue: [Reminders.Reminder] = []
    /// How many reminders have gone up, so a late model answer finds the right one.
    var deliveryCount = 0
    /// Reminders are looked at once a second, not every frame.
    var nextReminderCheck = 0.0
    /// Seconds since the user last touched the mouse or keyboard; an open letter waits for them.
    var userIdleSeconds: () -> Double = {
        CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
    }
    /// Reads every line out loud when voice is on. Nil offscreen (the promo).
    var voice: Voice? {
        didSet {
            voice?.cast = { [weak self] in self.map { c in c.creatures.indices.map { c.character(forCreature: $0).name } } ?? [] }
            voice?.describe = { [weak self] name in
                guard let c = self, let i = c.creatures.indices.first(where: { c.character(forCreature: $0).name == name }) else { return nil }
                return (c.character(forCreature: i).persona, c.kind(ofCreature: i))
            }
        }
    }
    /// What each creature remembers of chatting with the owner (`Colony+OwnerChat`); nil keeps nothing.
    var ownerChats: OwnerChatBook?
    /// Creatures writing an answer to the owner, by when they started: dots over them.
    var chatThinking: [Int: Double] = [:]
    /// Creatures turned to face the chat window while they answer, and the ones the chat made busy.
    var chatFacing: Set<Int> = []
    var chatBusy: Set<Int> = []
    /// The styles the creatures wear and the moments they mark (`Colony+Effects`).
    let fx = EffectsState()
    /// Snow on a quiet screen (`Colony+Weather`).
    let weather = WeatherState()
    /// Hanukkah and Christmas (`Colony+Holidays`).
    let holiday = HolidayState()
    /// The last thing that happened with the model, for the menu.
    var talkStatus = tr("not tried yet")

    var elapsed: Double = 0

    var isNight: Bool { clock.isNight(at: elapsed) }
    var secondsLeftInPhase: Double { clock.remaining(at: elapsed) }

    /// `stage`: draw for this one virtual display, offscreen, stepped by hand
    /// (the promo); `stages` for several side by side (`--screens-film`). Nil
    /// means the attached monitors, live.
    init(settings: AppSettings, history: ChatHistory, library: SpriteLibrary, spend: SpendLedger,
         bonds: BondBook? = nil, reminders: ReminderBook? = nil, hunts: HuntBook? = nil, beds: BedBook? = nil,
         holidays: HolidayBook? = nil, stage: Display? = nil, stages: [Display]? = nil) throws {
        self.settings = settings
        self.history = history
        self.library = library
        self.spend = spend
        self.bonds = bonds ?? BondBook(directory: spend.ledger.directory)
        self.reminders = reminders ?? ReminderBook(directory: spend.ledger.directory)
        self.hunts = hunts ?? HuntBook(directory: spend.ledger.directory)
        self.beds = beds ?? BedBook(directory: spend.ledger.directory)
        self.holidays = holidays ?? HolidayBook(directory: spend.ledger.directory)
        self.stage = stages ?? stage.map { [$0] }
        atlas = try SpriteAtlas(named: "blocky")
        let zzz = try SpriteAtlas(named: "zzz")
        zFrames = zzz.frames()
        zCell = zzz.cellSize
        let flowers = try SpriteAtlas(named: "flowers")
        flowerFrames = flowers.frames()
        flowerCell = flowers.cellSize
        let house = try SpriteAtlas(named: "house")
        houseFrames = house.frames()
        houseCell = house.cellSize
        let plane = try SpriteAtlas(named: "plane")
        planeFrames = plane.frames()
        planeCell = plane.cellSize
        let tea = try SpriteAtlas(named: "tea")
        teaFrames = tea.frames()
        teaCell = tea.cellSize
        let bedSheet = try SpriteAtlas(named: "beds")
        bedFrames = bedSheet.frames()
        bedCell = bedSheet.cellSize
        let props = try SpriteAtlas(named: "play")
        playFrames = props.frames()
        playCell = props.cellSize
        let sea = try SpriteAtlas(named: "sea")
        seaFrames = sea.frames()
        seaCell = sea.cellSize
        clock = DayNight(day: settings.dayMinutes * 60, night: settings.nightMinutes * 60)
        super.init()

        rebuildOverlays()
        homeWas = homeFrames
        applySettings()
        // `objectWillChange` fires BEFORE the value lands, so read it a turn later.
        settings.objectWillChange.receive(on: RunLoop.main)
            .sink { [weak self] in self?.applySettings() }
            .store(in: &watchers)
        library.objectWillChange.receive(on: RunLoop.main)
            .sink { [weak self] in self?.frameCache.removeAll(); self?.applySettings() }
            .store(in: &watchers)
        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil
        )
    }

    // MARK: Commands

    func startleEveryone() {
        for i in creatures.indices { creatures[i].startle(using: &rng) }
    }

    /// Jump the clock to the next dusk or dawn.
    func skipPhase() { elapsed = clock.skippingToNextPhase(from: elapsed) }

    // MARK: Reacting to change

    func applySettings() {
        clock = DayNight(day: settings.dayMinutes * 60, night: settings.nightMinutes * 60)
        settings.keepSpecies(among: library.species.map(\.name))
        history.remember(settings.lineMemory)

        if let held, held.index >= settings.creatureCount { letGo() }
        while creatures.count > settings.creatureCount {
            effectsPoof(creatures.count - 1)
            creatures.removeLast(); asleepFor.removeLast(); sizeShares.removeLast(); sizes.removeLast()
        }
        gifts.forget(creaturesFrom: creatures.count)
        forgetBeds(creaturesFrom: creatures.count)
        annoyance.forget(creaturesFrom: creatures.count)
        annoyance.limit = settings.complainAfter
        annoyance.calmAfter = settings.complainCalmSeconds
        revengeFuse.after = settings.revengeAfter
        revengeFuse.window = settings.revengeWindowSeconds
        revengeFuse.cooldown = settings.revengeCooldownMinutes * 60
        revengeFuse.forget(creaturesFrom: creatures.count)
        if let grab, !settings.revengeEnabled || grab.index >= settings.creatureCount { letGoOfCursor(.escape) }
        if !settings.teaPartiesEnabled { breakUpTea() }
        if let play, !settings.playEnabled || play.players.contains(where: { $0 >= settings.creatureCount }) { endPlay(completed: false) }
        while creatures.count < settings.creatureCount {
            let share = Double.random(in: 0...1, using: &rng), size = settings.size(forShare: share)
            creatures.append(spawn(size: size)); asleepFor.append(0); sizeShares.append(share); sizes.append(size)
        }
        for i in creatures.indices {
            let size = settings.size(forShare: sizeShares[i])
            guard size != sizes[i] else { continue }
            sizes[i] = size
            if !isMoving(i) { creatures[i].rehome(to: world(forSize: size)) }
        }
        // Another monitor chosen: everyone not on it moves over.
        homeMayHaveChanged()
        // Size, mood and the Chases tab all set how far off a creature jumps.
        for i in creatures.indices { beWary(i) }

        frames = creatures.indices.map { index in
            let name = settings.species(forCreature: index)
            let colour = library.bodyColour(of: name, slot: settings.color(forCreature: index))
            let key = "\(name) \(colour.hex)"
            if let cached = frameCache[key] { return cached }
            let made = (library.atlas(named: name) ?? atlas).frames(body: colour)
            frameCache[key] = made
            return made
        }
        effectsNoticeSpecies()
        render()
    }

    /// A monitor came or went, or moved: the edges are traced afresh, and whoever
    /// is left off them (a monitor unplugged, the chosen one back) comes down by parachute.
    @objc func screensChanged() {
        rebuildOverlays()
        homeWas = homeFrames
        moveHome()
    }

    func world(forSize size: Double) -> EdgeWorld {
        if let made = worlds[size] { return made }
        let made = EdgeWorld(screens: homeFrames, inset: atlas.bodyHalfSize * CGFloat(size))
        worlds[size] = made
        return made
    }

    /// Measured from the creature's centre, so a big one needs a bigger bubble
    /// to feel equally skittish.
    func fleeRadius(forSize size: Double) -> CGFloat {
        atlas.bodyHalfSize * CGFloat(size) + 68
    }

    func rebuildOverlays() {
        link?.invalidate()
        overlays.forEach { $0.close() }
        let hosted = stage == nil
        overlays = displays.map { ScreenOverlay(display: $0, hosted: hosted) }
        overlays.forEach { $0.view?.onHand = { [weak self] in self?.hand($0) } }
        letGo()
        lastTick = nil
        guard let view = overlays.first?.view else { link = nil; return }
        let link = view.displayLink(target: self, selector: #selector(tick(_:)))
        link.add(to: .main, forMode: .common)
        self.link = link
        setFrameRate(asleep: false)
        if hushed { overlays.forEach { $0.setHidden(true) }; link.isPaused = true }
    }

    /// The fatigue check is on (§7.21): nothing moves, nothing is said, nobody is
    /// drawn, so nothing passes in front of the test or tempts the eye. The world
    /// stops rather than running on unseen, and picks up where it was after.
    func hush(_ on: Bool) {
        guard hushed != on else { return }
        hushed = on
        overlays.forEach { $0.setHidden(on) }
        link?.isPaused = on
        lastTick = nil
        if on { voice?.stop() }
        trace?(on ? "hushed for the fatigue check" : "awake again after the fatigue check")
    }

    func spawn(size: Double) -> Creature {
        let world = world(forSize: size)
        let places = world.segments
        let place = places.randomElement(using: &rng)!
        let t = world.loops[place.loop].t(onSegment: place.segment, fraction: .random(in: 0.1...0.9, using: &rng))
        var config = Creature.Config()
        config.walkSpeed = .random(in: 38...72, using: &rng)      // no two walk in lockstep
        config.fleeRadius = fleeRadius(forSize: size)
        return Creature(world: world, spot: .init(loop: place.loop, t: t),
                        facingForwards: .random(using: &rng), config: config)
    }

    // MARK: The frame

    @objc func tick(_ link: CADisplayLink) {
        let now = link.timestamp
        defer { lastTick = now }
        guard let last = lastTick else { return }
        // Holding Shift calms them: nobody flees, so you can get close enough to click.
        advance(dt: min(now - last, Self.maxStep), cursor: NSEvent.mouseLocation, shift: NSEvent.modifierFlags.contains(.shift))
    }

    /// One step of the world: `dt` seconds with the cursor at `cursor` (global points).
    func advance(dt: Double, cursor: CGPoint, shift: Bool) {
        elapsed += dt
        let night = isNight
        for i in creatures.indices where !hideout.isInside(i) {
            if creatures[i].update(dt: dt, cursor: shift || hideout.isActive || grab != nil ? nil : cursor, isNight: night, using: &rng) {
                bothered(i)
            }
            asleepFor[i] = creatures[i].looksAsleep ? asleepFor[i] + dt : 0
        }
        updateHideout()
        updateBeds()
        updateGrab(cursor: cursor)
        updateClickability(cursor: cursor, shift: shift)

        for (i, bubble) in bubbles where bubble.until <= elapsed || i >= creatures.count {
            bubbles.removeValue(forKey: i)
            trace?("bubble #\(bubble.serial) gone")
            // A voiced line that gave up waiting for its sound still ends its turn.
            if voicedLines.contains(bubble.serial) { endLine(bubble.serial) }
        }
        gifts.update(at: elapsed, wearFor: settings.flowerMinutes * 60)
        updateGarden()
        if settings.followGiver { followGivers() }
        sparks.update(dt: dt)
        sayScheduledLines()
        updateTeaParty()
        updatePlay(dt: dt)
        updateDive(dt: dt)
        updateMoves(dt: dt)
        updateClipHelp(dt: dt)
        updateShotCarry(dt: dt)
        updateDictationHelp(dt: dt)
        updateOwnerChat()
        releaseChatIfOver()
        for bump in meetings.update(parties(), at: elapsed) { bumped(bump) }
        updatePost(dt: dt)
        updateDeeds()
        updateMemory()
        updateReminders(dt: dt)
        liveTogether(dt: dt)
        updateEffects(dt: dt)
        updateWeather(dt: dt)
        updateHolidays(dt: dt)
        render()
        setFrameRate(asleep: hideout.phase == .hidden || (held == nil && grab == nil && clipHelp == nil && shotCarry == nil && dictationHelp == nil && !creatures.isEmpty && creatures.allSatisfy(\.isSleeping)))
    }

    /// A sleeping colony only breathes and floats Zs: 12 fps is plenty.
    func setFrameRate(asleep: Bool) {
        let top: Float = asleep ? 12 : 30
        let wanted = CAFrameRateRange(minimum: min(10, top), maximum: top, preferred: top)
        if link?.preferredFrameRateRange != wanted { link?.preferredFrameRateRange = wanted }
    }

    func render() {
        let snapshots = creatures.indices.map { i in
            let c = creatures[i]
            let shrink = doorShrink(of: i)
            let inward = c.isHeld || c.isPlaying ? CGVector(dx: 0, dy: 1) : c.loop.inward(ofSegment: c.segment)
            // Shrinking, it keeps its feet on the floor: the centre sinks as the body gets smaller.
            let sink = atlas.bodyHalfSize * CGFloat(sizes[i]) * (1 - shrink)
            let shown = bubbles[i].map { $0.reveal.shown($0.text, at: elapsed) }
            let p = drawnPosition(of: i)       // lying in its bed, a sleeper is raised onto the mattress
            let image = frames[i].frame(animation: c.animation, time: c.animationTime, eyes: c.eyes)
            return CreatureSnapshot(
                position: CGPoint(x: p.x - inward.dx * sink, y: p.y - inward.dy * sink),
                rotation: c.rotation, isMirrored: c.isMirrored,
                image: image,
                scale: CGFloat(sizes[i]),
                asleepFor: c.looksAsleep ? asleepFor[i] : nil,
                inward: c.isHeld || c.isPlaying ? CGVector(dx: 0, dy: 1) : c.loop.inward(ofSegment: c.segment),
                bubble: shown?.text,
                bubbleShare: shown?.share ?? 1,
                hat: gifts.hat(of: i).flatMap { flowerFrames.frame(animation: $0, time: 0) },
                hidden: hideout.isInside(i),
                shrink: shrink,
                letter: letterImage(for: i) ?? shotThumbnail(for: i) ?? dictationMicrophone(for: i),
                bubbleLift: playBubbleLift(of: i),
                effect: hideout.isInside(i) ? nil : effectSnapshot(of: i, image: image)
            )
        }
        let z = zFrames.frame(animation: "float", time: 0)
        let inFlight = flightSnapshot(), stars = sparkSnapshots(), home = houseSnapshot(), plane = planeSnapshot()
        let water = waterSnapshots()
        let reminder = reminderSnapshot(), table = teaTableSnapshot(), planted = gardenSnapshots(), sleepers = bedSnapshots()
        let props = holidayProps() + playProps() + moveProps() + diveProps() + weatherProps()
        let stop = stopButton()
        let loose = looseEffectSnapshots(), skies = weatherPictures()
        for (k, overlay) in overlays.enumerated() {
            overlay.renderStopButton(stop?.overlay == k ? stop : nil)
            overlay.render(snapshots, z: z, cell: atlas.cellSize, zCell: zCell, flowerCell: flowerCell,
                           flight: inFlight, sparks: stars, house: home, houseCell: houseCell,
                           plane: plane, planeCell: planeCell, reminder: reminder, tea: table, teaCell: teaCell,
                           garden: planted, beds: sleepers, bedCell: bedCell, props: props, propCell: playCell,
                           water: water, loose: loose, weather: skies)
        }
    }
}
