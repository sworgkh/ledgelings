import AppKit
import LedgelingsCore

/// What the holidays keep between frames (`Colony+Holidays`).
@MainActor
final class HolidayState {
    /// Whether the colony looks at the wall clock by itself. Off under the app's tests (the guard sets
    /// `LEDGELINGS_UNDER_TEST`), so a test run in December carries nothing out unless the test turns it on.
    var automatic = getenv("LEDGELINGS_UNDER_TEST") == nil
    /// The owner's time zone, which decides what "today" and "sunset" mean; the film sets its own.
    var timeZone: TimeZone = .current
    /// A creature carrying a prop out to its place, by prop.
    var carrying: [Holidays.Prop: Carry] = [:]
    struct Carry {
        var by: Int
        /// The prop's foot where it goes, and where on the carrier's loop that is.
        var foot: CGPoint
        var targetT: CGFloat
        var since: Double
        var season: Int
    }
    /// The tree being dressed after it is set down: lights a second later, the star a second after.
    var dressedSince: Double?
    /// Someone lighting the candles now.
    var lighting: Lighting?
    struct Lighting {
        var by: Int?
        var night: Int
        var key: String
        var preview: Bool
        var targetT: CGFloat
        var since: Double
        /// -1 walking up; 0 the shamash lit; k > 0, k candles lit.
        var step = -1
        var nextAt = 0.0
    }
    /// After a preview has lit them, the candles burn this long.
    var previewUntil: Double?
    var previewNight = 8
    /// Creatures drifting over to look at the candles, until when.
    var gathering: [Int: Double] = [:]
    /// Whether the first look after launch has been taken: a night already burning is lit at once.
    var looked = false
    var nextLook = 0.0
    /// The night burning now, as of the last look; whether the tree's lights are on; presents today.
    var burning: Holidays.Night?
    var treeLights = false
    var presents = false
    var presentsSaidOn: String?
    /// The prop in the owner's hand, and where on it they grabbed it (from its foot).
    var drag: (prop: Holidays.Prop, grab: CGVector, at: CGPoint)?
    var hovered: Holidays.Prop?
    /// Pictures already made, by what they show.
    var images: [String: CGImage] = [:]
    /// `--holiday-film`: every step, as it happens.
    var trace: ((String) -> Void)?
}

/// Hanukkah and Christmas (SPEC §7.22): the hanukkiah and the tree, carried out, lit, dragged and put away. The
/// date and the sunset come from the owner's wall clock (`now`) and place (Settings › Holidays).
extension Colony {
    /// Screen points per pixel of the props.
    static let holidayScale: CGFloat = 3
    /// How long a carrier or a lighter may take to get there before the prop is simply put down, or lit.
    static let holidayWalkLimit = 40.0
    static let candleGap = 0.8
    static let previewSeconds = 60.0

    var holidayPlace: Holidays.Place {
        Holidays.Place(latitude: settings.holidayLatitude, longitude: settings.holidayLongitude, timeZone: holiday.timeZone)
    }

    func enabled(_ prop: Holidays.Prop) -> Bool { prop == .hanukkiah ? settings.hanukkahEnabled : settings.christmasEnabled }

    func propSize(_ prop: Holidays.Prop) -> CGSize {
        let s = prop == .hanukkiah ? Holidays.hanukkiahSize : Holidays.treeSize
        return CGSize(width: s.w, height: s.h)
    }

    /// Whether the prop stands on the screen now (out and not put away, its feature on), carried or not.
    func propShown(_ prop: Holidays.Prop) -> Bool {
        enabled(prop) && (holidays.book[prop].isShown || (prop == .hanukkiah && holiday.previewUntil != nil && holiday.lighting?.preview != false))
    }

    // MARK: Every frame

    func updateHolidays(dt: Double) {
        if holiday.automatic, elapsed >= holiday.nextLook { lookAtTheCalendar() }
        updateCarrying()
        updateLighting()
        for (i, until) in holiday.gathering where until <= elapsed || !creatures.indices.contains(i) { holiday.gathering.removeValue(forKey: i) }
        for i in holiday.gathering.keys where creatures.indices.contains(i) {
            if let t = besideTarget(.hanukkiah, for: i) { creatures[i].head(toward: t, near: 10) }
        }
        if let until = holiday.previewUntil, until <= elapsed, holiday.lighting == nil {
            holiday.previewUntil = nil
            holiday.trace?("preview over: the candles go dark")
        }
    }

    /// Once a second: what the date says should be out, lit and twinkling.
    func lookAtTheCalendar() {
        holiday.nextLook = elapsed + 1
        let date = now(), place = holidayPlace
        let first = !holiday.looked
        holiday.looked = true
        guard !hideout.isActive else { return }
        if settings.hanukkahEnabled {
            let season = Holidays.Hanukkah.season(of: date, place: place)
            let kept = holidays.book.hanukkiah
            if Holidays.Hanukkah.isSetUpTime(date, place: place), kept.outSeason != season, kept.hiddenSeason != season {
                if kept.isShown { holidays.change { $0.hanukkiah.outSeason = season } }     // left out since last year: it is already there
                else if holiday.carrying[.hanukkiah] == nil { carryOut(.hanukkiah, season: season) }
            }
            let burning = Holidays.Hanukkah.burning(at: date, place: place, rules: settings.candleRules)
            if burning?.key != holiday.burning?.key {
                holiday.trace?(burning.map { "night \($0.number) burning until \(clock($0.outAt))" } ?? "the candles go out")
            }
            holiday.burning = burning
            if let night = burning, holidays.book.litNight != night.key, holidays.book.hanukkiah.isShown, holiday.carrying[.hanukkiah] == nil,
               holiday.lighting == nil {
                if first {
                    // Sunset came while the app was closed: tonight's candles are simply burning.
                    holidays.change { $0.litNight = night.key }
                    holiday.trace?("launch on night \(night.number): lit at once")
                } else {
                    startLighting(night: night.number, key: night.key, preview: false)
                }
            }
        } else {
            holiday.burning = nil
        }
        if settings.christmasEnabled {
            let rules = settings.treeRules
            let season = Holidays.Christmas.season(of: date, rules: rules, place: place)
            let kept = holidays.book.tree
            if Holidays.Christmas.isTakenDown(date, rules: rules, place: place), kept.isShown {
                holidays.change { $0.tree.outSeason = season; $0.tree.hiddenSeason = season }
                holiday.trace?("tree comes down on its date")
            } else if Holidays.Christmas.isSetUpTime(date, rules: rules, place: place), kept.outSeason != season, kept.hiddenSeason != season {
                if kept.isShown { holidays.change { $0.tree.outSeason = season } }
                else if holiday.carrying[.tree] == nil { carryOut(.tree, season: season) }
            }
            let lights = Holidays.Christmas.lightsOn(date, untilHour: settings.christmasLightsUntilHour, place: place)
            if lights != holiday.treeLights { holiday.trace?(lights ? "tree lights on" : "tree lights off") }
            holiday.treeLights = lights
            holiday.presents = settings.christmasPresents && Holidays.Christmas.isPresentsDay(date, place: place)
            let today = String(describing: place.calendar.dateComponents([.year, .month, .day], from: date))
            if holiday.presents, holidays.book.tree.isShown, holiday.carrying[.tree] == nil, holiday.presentsSaidOn != today,
               let i = freeCreatures().first {
                holiday.presentsSaidOn = today
                holiday.trace?("presents under the tree")
                holidayLine("presents", by: i)
            }
        }
    }

    /// "19:42" in the owner's time zone, for the trace.
    func clock(_ date: Date) -> String {
        let c = holidayPlace.calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }

    // MARK: Carrying out

    /// Creatures free for a holiday errand: awake, at leisure, not talking, carried, hidden, playing or moving.
    func freeCreatures() -> [Int] {
        creatures.indices.filter { i in
            let c = creatures[i]
            return !hideout.isInside(i) && !isMoving(i) && !busy.contains(i) && c.isAtLeisure && !c.looksAsleep && !c.isHeld
                && holiday.carrying.values.allSatisfy { $0.by != i } && holiday.lighting?.by != i
        }
    }

    /// A creature takes the prop out to where it stands (its saved place, or its usual one); with nobody free,
    /// it is simply there.
    func carryOut(_ prop: Holidays.Prop, season: Int) {
        let foot = propFoot(prop)
        let candidates = freeCreatures().compactMap { i -> (Int, CGFloat, CGFloat)? in
            let loop = creatures[i].loop, hit = loop.nearest(to: CGPoint(x: foot.x, y: foot.y + atlas.bodyHalfSize * CGFloat(sizes[i])))
            guard hit.distance < atlas.bodyHalfSize * CGFloat(sizes[i]) + 12 else { return nil }
            let d = loop.wrap(hit.t - creatures[i].t)
            return (i, hit.t, min(d, loop.length - d))
        }
        guard let pick = candidates.min(by: { $0.2 < $1.2 }) else {
            setDown(prop, at: foot, season: season, by: nil)
            return
        }
        holiday.carrying[prop] = HolidayState.Carry(by: pick.0, foot: foot, targetT: pick.1, since: elapsed, season: season)
        holiday.trace?("\(prop.rawValue) carried out by \(character(forCreature: pick.0).name)")
    }

    func updateCarrying() {
        for (prop, carry) in holiday.carrying {
            let i = carry.by
            guard creatures.indices.contains(i), !creatures[i].isHeld, !creatures[i].looksAsleep, !hideout.isInside(i),
                  elapsed - carry.since < Self.holidayWalkLimit else {
                holiday.carrying.removeValue(forKey: prop)
                setDown(prop, at: carry.foot, season: carry.season, by: nil)
                continue
            }
            let loop = creatures[i].loop, d = loop.wrap(carry.targetT - creatures[i].t)
            if min(d, loop.length - d) <= 8 {
                holiday.carrying.removeValue(forKey: prop)
                creatures[i].pause(for: 1.5)
                setDown(prop, at: carry.foot, season: carry.season, by: i)
            } else {
                creatures[i].head(toward: carry.targetT, near: 4)
            }
        }
    }

    /// The prop is out: saved as out this season, at this place. The tree is dressed next.
    func setDown(_ prop: Holidays.Prop, at foot: CGPoint, season: Int, by i: Int?) {
        holidays.change {
            $0[prop].outSeason = season
            $0[prop].hiddenSeason = nil
            $0[prop].x = Double(foot.x); $0[prop].y = Double(foot.y)
        }
        if prop == .tree { holiday.dressedSince = elapsed }
        let who = i.map { character(forCreature: $0).name } ?? "nobody"
        holiday.trace?("\(prop.rawValue) set down at (\(Int(foot.x)), \(Int(foot.y))) by \(who)")
        if let i { holidayLine(prop == .hanukkiah ? "hanukkiah" : "tree", by: i) }
    }

    // MARK: Lighting

    /// Someone walks up and lights the shamash, then tonight's candles one by one, newest first. A preview
    /// (`Light the Candles Now`) does the same and counts for nothing.
    func startLighting(night: Int, key: String, preview: Bool) {
        let preferred = settings.hanukkahLighter
        let free = freeCreatures().filter { besideTarget(.hanukkiah, for: $0) != nil }
        let chosen = free.first { character(forCreature: $0).name == preferred } ?? free.min { a, b in
            let da = abs(creatures[a].position.x - propFoot(.hanukkiah).x), db = abs(creatures[b].position.x - propFoot(.hanukkiah).x)
            return da < db
        }
        holiday.lighting = HolidayState.Lighting(by: chosen, night: night, key: key, preview: preview,
                                                 targetT: chosen.flatMap { besideTarget(.hanukkiah, for: $0) } ?? 0, since: elapsed)
        if preview { holiday.previewNight = night; holiday.previewUntil = elapsed + Self.previewSeconds }
        holiday.trace?("lighting night \(night)\(preview ? " (preview)" : ""): \(chosen.map { character(forCreature: $0).name } ?? "nobody free, lit at once")")
        if chosen == nil { finishLighting() }
    }

    func updateLighting() {
        guard var l = holiday.lighting else { return }
        guard let i = l.by, creatures.indices.contains(i), !creatures[i].isHeld, !hideout.isInside(i) else { finishLighting(); return }
        if l.step < 0 {
            let loop = creatures[i].loop, d = loop.wrap(l.targetT - creatures[i].t)
            if min(d, loop.length - d) <= 6 {
                creatures[i].face(propFoot(.hanukkiah).x >= creatures[i].position.x ? 1 : -1)
                creatures[i].pause(for: Self.candleGap * Double(l.night + 2) + 1)
                l.step = 0
                l.nextAt = elapsed + Self.candleGap
                holiday.trace?("\(character(forCreature: i).name) lights the shamash")
                holidayLine("light", by: i)
            } else if elapsed - l.since > Self.holidayWalkLimit {
                holiday.lighting = l
                finishLighting()
                return
            } else {
                creatures[i].head(toward: l.targetT, near: 3)
            }
        } else if elapsed >= l.nextAt {
            l.step += 1
            l.nextAt = elapsed + Self.candleGap
            if l.step <= l.night {
                let candle = Holidays.Hanukkah.lightingOrder(night: l.night)[l.step - 1]
                holiday.trace?("candle \(candle) lit (\(l.step) of \(l.night))")
            }
            if l.step >= l.night { holiday.lighting = l; finishLighting(); return }
        }
        holiday.lighting = l
    }

    /// All of tonight's candles burn; the night is remembered as lit (not a preview), and a friend or two
    /// drifts over to look.
    func finishLighting() {
        guard let l = holiday.lighting else { return }
        holiday.lighting = nil
        if !l.preview { holidays.change { $0.litNight = l.key } }
        holiday.trace?("night \(l.night) burning: \(l.night) candles and the shamash")
        let near = freeCreatures().filter { $0 != l.by && besideTarget(.hanukkiah, for: $0) != nil }.prefix(2)
        for (k, i) in near.enumerated() {
            holiday.gathering[i] = elapsed + 8
            if k == 0 { holidayLine("gather", by: i) }
        }
        if !near.isEmpty { holiday.trace?("gathering: \(near.map { character(forCreature: $0).name }.joined(separator: ", "))") }
    }

    /// Where on creature `i`'s loop it stands beside the hanukkiah to light it: just to the side it is on.
    func besideTarget(_ prop: Holidays.Prop, for i: Int) -> CGFloat? {
        let foot = propFoot(prop), half = atlas.bodyHalfSize * CGFloat(sizes[i])
        let side: CGFloat = creatures[i].position.x < foot.x ? -1 : 1
        let stand = CGPoint(x: foot.x + side * (propSize(prop).width * Self.holidayScale / 2 + half + 2), y: foot.y + half)
        let hit = creatures[i].loop.nearest(to: stand)
        return hit.distance < half + 12 ? hit.t : nil
    }

    // MARK: The menu

    /// Light the Candles Now: a creature lights tonight's number (or all eight outside Hanukkah) for a minute.
    func previewCandles() {
        guard settings.hanukkahEnabled else { return }
        holiday.lighting = nil
        let night = holiday.burning?.number ?? 8
        startLighting(night: night, key: "preview", preview: true)
    }

    /// Put Away: it goes, and stays away until next season (or Bring Out).
    func putAway(_ prop: Holidays.Prop) {
        let season = currentSeason(prop)
        holiday.carrying.removeValue(forKey: prop)
        if prop == .hanukkiah { holiday.lighting = nil; holiday.previewUntil = nil; holiday.gathering = [:] }
        holidays.change { $0[prop].outSeason = season; $0[prop].hiddenSeason = season }
        holiday.trace?("\(prop.rawValue) put away")
        render()
    }

    /// Bring Out: a creature carries it out again now, whatever the date.
    func bringOut(_ prop: Holidays.Prop) {
        let season = currentSeason(prop)
        holidays.change { $0[prop].hiddenSeason = nil; if $0[prop].isShown { $0[prop].outSeason = season } }
        if !holidays.book[prop].isShown, holiday.carrying[prop] == nil { carryOut(prop, season: season) }
        holiday.trace?("\(prop.rawValue) brought out")
        holiday.nextLook = 0
    }

    func currentSeason(_ prop: Holidays.Prop) -> Int {
        prop == .hanukkiah ? Holidays.Hanukkah.season(of: now(), place: holidayPlace)
            : Holidays.Christmas.season(of: now(), rules: settings.treeRules, place: holidayPlace)
    }

    // MARK: Where

    /// The prop's foot: where it was left, if that is still on a floor, else its usual place on the home
    /// monitor's bottom edge (the hanukkiah a third of the way along, the tree two thirds).
    func propFoot(_ prop: Holidays.Prop) -> CGPoint {
        let kept = holidays.book[prop]
        if let x = kept.x, let y = kept.y, let on = floorPoint(near: CGPoint(x: x, y: y), prop: prop),
           hypot(on.x - CGFloat(x), on.y - CGFloat(y)) < 2 { return on }
        let screen = homeFrames.first ?? displays.first?.frame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        let x = screen.minX + screen.width * (prop == .hanukkiah ? 0.3 : 0.7)
        return floorPoint(near: CGPoint(x: x, y: screen.minY), prop: prop) ?? CGPoint(x: x, y: screen.minY)
    }

    /// The nearest place on a floor of the home monitors (a bottom edge) where the whole prop fits.
    func floorPoint(near p: CGPoint, prop: Holidays.Prop) -> CGPoint? {
        let half = propSize(prop).width * Self.holidayScale / 2
        let floors = EdgeWorld(screens: homeFrames, inset: 0).floors.filter { $0.span.upperBound - $0.span.lowerBound > half * 2 }
        return floors.map { f in CGPoint(x: min(max(p.x, f.span.lowerBound + half), f.span.upperBound - half), y: f.y) }
            .min { hypot($0.x - p.x, $0.y - p.y) < hypot($1.x - p.x, $1.y - p.y) }
    }

    /// How far up a prop standing at `foot` is drawn: on top of the Dock when the Dock shows along that monitor's
    /// bottom, so it never sits over the Dock and takes its clicks. Its saved foot stays on the floor itself.
    func dockLift(at foot: CGPoint) -> CGFloat {
        homeDisplays.first { $0.frame.minX <= foot.x && foot.x <= $0.frame.maxX && abs(foot.y - $0.frame.minY) < 1 }?.bottomInset ?? 0
    }

    /// Where the prop's base is drawn: its foot, lifted over the Dock; under the hand, where the hand has it.
    func propBase(_ prop: Holidays.Prop) -> CGPoint {
        if let d = holiday.drag, d.prop == prop { return d.at }
        let foot = propFoot(prop)
        return CGPoint(x: foot.x, y: foot.y + dockLift(at: foot))
    }

    /// The prop under `point`, if it stands there (not while carried).
    func holidayProp(at point: CGPoint) -> Holidays.Prop? {
        Holidays.Prop.allCases.first { prop in
            guard propShown(prop), holiday.carrying[prop] == nil else { return false }
            let foot = propBase(prop), size = propSize(prop)
            let w = size.width * Self.holidayScale / 2 + 2, h = size.height * Self.holidayScale + 2
            return abs(point.x - foot.x) <= w && point.y >= foot.y - 2 && point.y <= foot.y + h
        }
    }

    // MARK: The hand

    func grabProp(_ prop: Holidays.Prop, at point: CGPoint) {
        let foot = propBase(prop)
        holiday.drag = (prop, CGVector(dx: foot.x - point.x, dy: foot.y - point.y), foot)
        holiday.trace?("\(prop.rawValue) lifted")
    }

    func dragProp(to point: CGPoint) {
        guard let d = holiday.drag else { return }
        holiday.drag?.at = CGPoint(x: point.x + d.grab.dx, y: point.y + d.grab.dy)
    }

    /// Let go: it lands on the nearest floor, and that is its place now.
    func dropProp() {
        guard let d = holiday.drag else { return }
        holiday.drag = nil
        let foot = floorPoint(near: d.at, prop: d.prop) ?? propFoot(d.prop)
        holidays.change { $0[d.prop].x = Double(foot.x); $0[d.prop].y = Double(foot.y) }
        holiday.trace?("\(d.prop.rawValue) moved to (\(Int(foot.x)), \(Int(foot.y)))")
    }

    // MARK: Words

    func holidayLine(_ kind: String, by i: Int) {
        guard settings.holidayTalk, settings.talkEnabled, creatures.indices.contains(i), bubbles[i] == nil, !voiceIsTaken else { return }
        let name = character(forCreature: i).name
        let text = Holidays.line(by: name, kind, using: &rng)
        guard !text.isEmpty else { return }
        say(text, from: i, builtIn: true)
        holiday.trace?("say \(name): \(text)")
        history.record(ChatLog.Exchange(time: Date(), situation: [almanac, timeOfDay, "\(describe(i))."].filter { !$0.isEmpty }.joined(separator: " "),
                                        provider: AppSettings.Brain.script.title, model: "",
                                        lines: [ChatLog.Line(speaker: name, text: text)]))
    }

    // MARK: Drawing

    func hanukkiahFlames() -> Holidays.Flames {
        let step = Int(elapsed * 6)
        if let l = holiday.lighting {
            guard l.step >= 0 else { return Holidays.Flames(step: step) }
            let order = Holidays.Hanukkah.lightingOrder(night: l.night)
            return Holidays.Flames(shamash: true, candles: Set(order.prefix(max(0, l.step))), step: step)
        }
        if holiday.previewUntil != nil { return .night(holiday.previewNight, step: step) }
        if let night = holiday.burning, holidays.book.litNight == night.key { return .night(night.number, step: step) }
        return Holidays.Flames(step: step)
    }

    func treeDress() -> Holidays.Dress {
        let stage = holiday.dressedSince.map { min(2, Int((elapsed - $0) / 1.2)) } ?? 2
        if stage >= 2 { holiday.dressedSince = nil }
        return Holidays.Dress(stage: stage, lightsOn: holiday.treeLights, step: Int(elapsed * 2), presents: holiday.presents)
    }

    func holidayImage(_ key: String, _ art: () -> Holidays.Art) -> CGImage? {
        if let made = holiday.images[key] { return made }
        let made = WeatherState.image(art())
        if holiday.images.count > 200 { holiday.images.removeAll() }
        holiday.images[key] = made
        return made
    }

    func holidayProps() -> [PropSnapshot] {
        var props: [PropSnapshot] = []
        let s = Self.holidayScale
        for prop in Holidays.Prop.allCases {
            let carried = holiday.carrying[prop]
            guard carried != nil || propShown(prop) else { continue }
            let size = propSize(prop)
            let image: CGImage?
            if prop == .hanukkiah {
                let f = carried == nil ? hanukkiahFlames() : .dark
                image = holidayImage("h \(f.shamash) \(f.candles.sorted()) \(f.candles.isEmpty && !f.shamash ? 0 : f.step % 3)") { Holidays.hanukkiah(f) }
            } else {
                let d = carried == nil ? treeDress() : Holidays.Dress(stage: 0)
                image = holidayImage("t \(d.stage) \(d.lightsOn) \(d.lightsOn ? d.step % 6 : 0) \(d.presents)") { Holidays.tree(d) }
            }
            if let c = carried, creatures.indices.contains(c.by) {
                // Held up over the carrier's head, turning with it.
                let i = c.by, p = drawnPosition(of: i), r = creatures[i].rotation
                let up = CGVector(dx: -sin(r), dy: cos(r)), lift = atlas.bodyHalfSize * CGFloat(sizes[i]) + size.height * s / 2
                props.append(PropSnapshot(image: image, position: CGPoint(x: p.x + up.dx * lift, y: p.y + up.dy * lift), rotation: r,
                                          scale: s, inFront: true, size: size))
                continue
            }
            let foot = propBase(prop)
            props.append(PropSnapshot(image: image, position: CGPoint(x: foot.x, y: foot.y + size.height * s / 2), rotation: 0, scale: s, size: size))
            if holiday.hovered == prop, holiday.drag == nil, let tag = pixelText(Self.propTip(prop), PixelText.board) {
                let tagSize = CGSize(width: tag.width, height: tag.height)
                props.append(PropSnapshot(image: tag, position: CGPoint(x: foot.x, y: foot.y + size.height * s + tagSize.height + 6), rotation: 0,
                                          scale: 2, inFront: true, size: tagSize))
            }
        }
        return props
    }

    /// The words on the hover tag: what the hand can do with it.
    static func propTip(_ prop: Holidays.Prop) -> String {
        prop == .hanukkiah ? tr("Drag to move the hanukkiah · right-click to put it away")
            : tr("Drag to move the tree · right-click to put it away")
    }
}
