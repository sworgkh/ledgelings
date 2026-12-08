import AppKit
import LedgelingsCore

/// What the weather keeps between frames (`Colony+Weather`).
@MainActor
final class WeatherState {
    var switches = Weather.Switches()
    var spell: Weather.Spell?
    /// The sky of each home monitor, its frame and its last picture, in the order of `homeDisplays`.
    var skies: [(display: CGRect, sky: Weather.Sky, frame: FXFrame, image: CGImage?)] = []
    var nextDraw = 0.0
    /// The cursor's path, for "the cursor barely moved".
    var trail = Weather.CursorTrail()
    var nextSample = 0.0
    var nextCheck = 0.0
    /// When the last spell ended: the next comes a quiet while later, not at once.
    var endedAt = -1e9
    var windows: [WeatherWatch.Window] = []
    var nextWindows = 0.0
    var fullScreen = false
    /// The windows were just read again: the ledges follow.
    var windowsFresh = false
    var microphone = false
    var nextMicrophone = 0.0
    /// Each creature's own walking pace, kept while the snow slows it.
    var pace: [Int: CGFloat] = [:]
    /// Where each walker last left a footprint, by creature.
    var printedAt: [Int: CGFloat] = [:]
    var said: Set<String> = []
    var snowmen: [(at: CGPoint, sky: Int, column: Int)] = []
    var snowballs: [(from: CGPoint, by: Int, to: Int, age: Double)] = []
    var nextDeed = 0.0
    var lastLine = -1e9
    var time = 0.0
    lazy var snowmanImage: CGImage? = WeatherState.image(Weather.snowman())
    lazy var snowballImage: CGImage? = WeatherState.image(Weather.snowball())
    /// The winter's light snow falling now (Settings › Snow): how much, and until when.
    var light: LightState?
    /// Stopped (Stop activity, Stop Weather, the Stop button) at this time: everything fades out over
    /// `Weather.Spell.stopFade` and is gone, piles and all.
    var stoppingSince: Double?
    /// `--weather-film` and `--weather`: every step, as it happens.
    var trace: ((String) -> Void)?
    /// The film says where the windows are rather than the Mac.
    var fakeWindows: [WeatherWatch.Window]?

    static func image(_ art: Weather.Art) -> CGImage? { picture(art.rgba, art.w, art.h) }

    /// RGBA bytes as a picture, premultiplied: pixel art's alpha is all or nothing, so the bytes are the same, and
    /// Core Animation's Metal renderer draws a whole monitor's worth of it (straight alpha that size, it drops the
    /// layer and every layer after it).
    static func picture(_ rgba: [UInt8], _ w: Int, _ h: Int) -> CGImage? {
        guard let provider = CGDataProvider(data: Data(rgba) as CFData) else { return nil }
        return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
                       space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }
}

/// The winter's light snow while it is out: it comes in over a few seconds, and goes the same way.
struct LightState {
    var moment: Effects.Moment
    var byHand: Bool
    /// Shown by hand until then.
    var until: Double?
    var intensity = 0.0
    var easing = false
    static let fade = 3.0
}

/// Snow on a quiet screen (SPEC §7.20): it comes when nobody has typed or moved the cursor for a while, falls
/// over the creatures' monitors, piles up, and eases off when the owner comes back. The creatures wade, shiver,
/// build snowmen and throw snowballs. Everything is drawn on the click-through overlay.
extension Colony {
    /// Screen points per art pixel of the sky.
    static let skyScale: CGFloat = 2
    /// Seconds between two weather lines from anyone.
    static let weatherLineGap = 9.0

    var weatherShowing: Bool { weather.spell != nil }

    /// Anything of the snow on screen that Stop would clear: a spell, the winter's light snow, snow still lying.
    /// Not while it is already fading out.
    var weatherRunning: Bool {
        guard weather.stoppingSince == nil else { return false }
        return weather.spell != nil || weather.light != nil || !weather.skies.isEmpty
    }

    /// Stop: the snow and the winter's light snow fade out over about a second, and the piles go with them.
    /// Nothing is switched off: the next snow comes when the screen is next quiet, the light snow at its next
    /// time out.
    func stopWeather(why: String = "stop") {
        guard weatherRunning else { return }
        weather.stoppingSince = elapsed
        if weather.spell != nil { weather.endedAt = elapsed }
        weather.spell?.ease()
        weather.light = nil
        fx.stoppedPeriod = Effects.ambientPeriod(at: elapsed, seconds: settings.effectsAmbientSeconds, everyMinutes: settings.effectsAmbientEveryMinutes)
        weather.trace?("weather stopped (\(why)): fading out")
    }

    // MARK: The winter's light snow

    /// The winter's light snow starts falling from the top: by hand for half a minute (a preview), or on its own
    /// until the season or its time out ends.
    @discardableResult
    func startLight(_ moment: Effects.Moment, byHand: Bool) -> Bool {
        guard moment == .winter else { return false }
        weather.stoppingSince = nil
        weather.light = LightState(moment: moment, byHand: byHand, until: byHand ? elapsed + 30 : nil)
        layOutSkies()
        weather.trace?("sky snow starts falling from the top")
        fx.trace?(String(format: "fx %.2f moment %@ from the top", elapsed, moment.rawValue))
        return true
    }

    /// Let the light snow go: no more falls, the flakes in the air finish falling.
    func easeLight() {
        guard weather.light?.easing == false else { return }
        weather.light?.easing = true
        weather.trace?("sky eases off")
    }

    // MARK: Starting and stopping

    /// Weather starts now: from the menu, Play now, the film, or the quiet screen. False when it is off.
    @discardableResult
    func startWeather(_ kind: Weather.Kind, byHand: Bool = true) -> Bool {
        refreshWeatherSwitches()
        guard byHand || weather.switches.allows(kind) else { return false }
        if weather.stoppingSince != nil { resetWeather() }
        weather.spell = Weather.Spell(kind: kind, lasts: weather.switches.lastsMinutes * 60, byHand: byHand)
        weather.time = 0
        weather.said = []
        weather.nextDeed = elapsed + 12
        layOutSkies()
        weather.trace?("weather \(kind.name) starts")
        // The light snow gives way to the heavier.
        if weather.light?.byHand == false { weather.light = nil }
        weatherLine("snow", by: weatherSpeaker())
        return true
    }

    /// Clear: the snow eases off; what lies on the ground melts slowly.
    func clearWeather() {
        guard weather.spell != nil else { return }
        weather.spell?.ease()
        weather.trace?("weather eases off")
    }

    /// Everything gone at once (the film between kinds, a test).
    func resetWeather() {
        weather.spell = nil
        weather.light = nil
        weather.stoppingSince = nil
        restorePaces()
        weather.skies = []
        weather.snowmen = []
        weather.snowballs = []
    }

    func refreshWeatherSwitches() {
        let s = settings.weatherSwitches(systemReduceMotion: reduceMotionFromSystem)
        if s != weather.switches {
            if s.snowDepth != weather.switches.snowDepth { weather.skies.forEach { $0.sky.setDepth(s.snowDepth) } }
            weather.switches = s
        }
    }

    /// One sky per home monitor, made afresh when the monitors change (the snow lying there goes with them).
    func layOutSkies() {
        let frames = homeFrames
        if weather.skies.map(\.display) == frames { return }
        weather.skies = frames.enumerated().map { k, f in
            let w = Int(f.width / Self.skyScale), h = Int(f.height / Self.skyScale)
            let sky = Weather.Sky(width: w, height: h, depth: weather.switches.snowDepth, seed: 7 + Double(k) * 13)
            sky.onShower = { [weak self] x, n in self?.weather.trace?("snow falls off a window at \(x): \(n) flakes") }
            return (f, sky, FXFrame(w, h), nil)
        }
    }

    // MARK: Every frame

    func updateWeather(dt: Double) {
        refreshWeatherSwitches()
        if let since = weather.stoppingSince {
            // Stopped: the picture fades for a second, then everything is gone, the snow lying there too.
            watchTheScreen()
            guard elapsed - since >= Weather.Spell.stopFade else { return }
            resetWeather()
            weather.trace?("weather stopped: snow and flakes gone")
            return
        }
        let s = weather.switches
        if !s.enabled, weather.spell?.byHand == false { weather.spell?.ease() }
        watchTheScreen()
        if var spell = weather.spell {
            weather.time += dt
            if !spell.byHand, Weather.isBack(keyIdle: WeatherWatch.keyIdle, recentTravel: weather.trail.travel(since: elapsed - 2)), !spell.isEasing {
                spell.ease()
                weather.trace?("weather eases off: someone is back")
            }
            let was = spell.isEasing
            spell.update(dt)
            if spell.isEasing && !was { weather.trace?("weather eases off") }
            weather.spell = spell
            if spell.isOver {
                weather.spell = nil
                weather.endedAt = elapsed
                restorePaces()
                weather.trace?("weather \(spell.kind.name) over")
            }
        }
        updateLight(dt: dt)
        guard !weather.skies.isEmpty || weather.spell != nil || weather.light != nil else { return }
        layOutSkies()
        updateSkies(dt: dt)
        updateWeatherCreatures(dt: dt)
        if weather.spell == nil, weather.light == nil, weather.skies.allSatisfy({ $0.sky.isEmpty }) {
            weather.skies = []
            weather.snowmen = []
            weather.trace?("weather all melted")
        }
    }

    /// The light snow comes in and goes over a few seconds; shown by hand, it goes when its time is up.
    private func updateLight(dt: Double) {
        guard var l = weather.light else { return }
        if let until = l.until, elapsed >= until { l.easing = true }
        l.intensity = l.easing ? max(0, l.intensity - dt / LightState.fade) : min(1, l.intensity + dt / LightState.fade)
        weather.light = l.easing && l.intensity <= 0 ? nil : l
    }

    /// The cursor, the keys, full-screen apps and the microphone: whether the screen is quiet, and weather may come.
    private func watchTheScreen() {
        if elapsed >= weather.nextSample {
            weather.nextSample = elapsed + 0.5
            weather.trail.add(NSEvent.mouseLocation, at: elapsed, keep: max(60, weather.switches.quietMinutes * 60))
        }
        // Read only while weather can come or is falling: nobody else needs the windows.
        if elapsed >= weather.nextWindows, weather.switches.enabled || weather.spell != nil {
            weather.nextWindows = elapsed + 0.5
            weather.windows = weather.fakeWindows ?? (stage == nil ? WeatherWatch.windows() : [])
            weather.fullScreen = WeatherWatch.fullScreen(weather.windows, screens: displays.map(\.frame))
            weather.windowsFresh = true
        }
        guard weather.spell == nil, elapsed >= weather.nextCheck else { return }
        let step = 10.0
        weather.nextCheck = elapsed + step
        let s = weather.switches
        guard s.enabled, stage == nil, !settings.weatherPaused(on: now()) else { return }
        if elapsed >= weather.nextMicrophone {
            weather.nextMicrophone = elapsed + 30
            weather.microphone = WeatherWatch.microphoneInUse
        }
        let meeting = weather.microphone || (settings.effectsCalendar && fx.meetings.inMeetingNow(at: now()))
        let screen = Weather.Screen(keyIdle: WeatherWatch.keyIdle, cursorTravel: weather.trail.travel(since: elapsed - s.quietMinutes * 60),
                                    fullScreen: weather.fullScreen, activity: Activities.shared.isRunning(besides: .weather), meeting: meeting)
        // A whole quiet stretch watched, and one since the last spell ended.
        guard weather.trail.span >= min(s.quietMinutes * 60, 60) - 1, elapsed - weather.endedAt >= s.quietMinutes * 60,
              Weather.isQuiet(screen, minutes: s.quietMinutes) else { return }
        guard Double.random(in: 0..<1, using: &rng) < Weather.chance(step: step, frequency: s.frequency),
              let kind = Weather.pick(Effects.Season.of(now()), switches: s, roll: Double.random(in: 0..<1, using: &rng)) else { return }
        startWeather(kind, byHand: false)
    }

    private func updateSkies(dt: Double) {
        let s = weather.switches, spell = weather.spell
        let light = weather.light.map { Weather.Light(count: settings.skyWinterCount, intensity: $0.easing ? 0 : $0.intensity) }
        for k in weather.skies.indices {
            let entry = weather.skies[k]
            if s.windowTops && weather.windowsFresh {
                entry.sky.setLedges(WeatherWatch.ledges(weather.windows, on: entry.display, scale: Self.skyScale, topInset: topInset(of: entry.display)),
                                    depth: s.snowDepth)
            }
            entry.sky.update(dt, kind: spell?.kind, intensity: spell?.intensity ?? 0, switches: s, light: light)
        }
        weather.windowsFresh = false
    }

    private func topInset(of frame: CGRect) -> CGFloat { displays.first { $0.frame == frame }?.topInset ?? 0 }

    /// The sky under `point`, and the column there.
    func sky(at point: CGPoint) -> (index: Int, column: Int)? {
        guard let k = weather.skies.firstIndex(where: { $0.display.insetBy(dx: -1, dy: -1).contains(point) }) else { return nil }
        return (k, Int((point.x - weather.skies[k].display.minX) / Self.skyScale))
    }

    // MARK: The creatures in it

    /// On the floor (the bottom edge), where the snow lies.
    private func onFloor(_ i: Int) -> Bool {
        let c = creatures[i]
        guard !c.isPlaying, !c.isHeld, !c.isJumping else { return false }
        return c.loop.inward(ofSegment: c.segment).dy > 0.9
    }

    private func outside(_ i: Int) -> Bool { !hideout.isInside(i) && !isMoving(i) }

    private func updateWeatherCreatures(dt: Double) {
        let spell = weather.spell
        let intensity = spell?.intensity ?? 0
        for i in creatures.indices where outside(i) {
            let c = creatures[i]
            let floor = onFloor(i)
            // Wading: a slower pace in deep snow.
            if c.isAtLeisure {
                let base = weather.pace[i] ?? c.config.walkSpeed
                weather.pace[i] = base
                var pace = 1.0
                if floor, let at = sky(at: c.position) {
                    let d = weather.skies[at.index].sky.depth(at: at.column)
                    pace *= Weather.wading(depth: d.depth, cap: d.cap)
                }
                creatures[i].config.walkSpeed = base * CGFloat(pace)
            }
            // Footprints in the snow along the bottom.
            if floor, c.animation == "walk", let at = sky(at: c.position) {
                let last = weather.printedAt[i] ?? c.position.x
                if abs(c.position.x - last) >= 6 * Self.skyScale {
                    weather.printedAt[i] = c.position.x
                    if weather.skies[at.index].sky.depth(at: at.column).depth >= 2 { weather.skies[at.index].sky.footprint(at: at.column) }
                } else if weather.printedAt[i] == nil { weather.printedAt[i] = c.position.x }
            }
        }
        updateSnowballs(dt: dt)
        if spell != nil, intensity > 0.6, elapsed >= weather.nextDeed { snowDeed() }
        // Snowmen melt with the snow they stand in.
        weather.snowmen.removeAll { m in
            guard weather.skies.indices.contains(m.sky) else { return true }
            return weather.skies[m.sky].sky.depth(at: m.column).depth < 1
        }
    }

    /// Everyone walks at their own pace again.
    func restorePaces() {
        for (i, pace) in weather.pace where creatures.indices.contains(i) { creatures[i].config.walkSpeed = pace }
        weather.pace = [:]
    }

    // MARK: Snow

    /// Now and then in deep enough snow: someone shivers, builds a snowman, or throws a snowball at a friend.
    private func snowDeed() {
        weather.nextDeed = elapsed + Double.random(in: 14...26, using: &rng)
        let onFloor = creatures.indices.filter { outside($0) && self.onFloor($0) && creatures[$0].isAtLeisure && !creatures[$0].looksAsleep }
        guard let i = onFloor.randomElement(using: &rng), let at = sky(at: creatures[i].position) else { return }
        let name = character(forCreature: i).name
        let roll = Double.random(in: 0..<1, using: &rng)
        let friends = onFloor.filter { j in
            j != i && bonds.bond(name, character(forCreature: j).name) != nil && abs(creatures[j].position.x - creatures[i].position.x) < 500
        }
        if roll < 0.35, let j = friends.randomElement(using: &rng) {
            throwSnowball(from: i, at: j)
        } else if roll < 0.7, weather.snowmen.count < 3, weather.skies[at.index].sky.canBuildSnowman(at: at.column) {
            creatures[i].pause(for: 3)
            let x = creatures[i].position.x + (creatures[i].isMirrored ? -1 : 1) * atlas.bodyHalfSize * CGFloat(sizes[i]) * 2.2
            let d = weather.skies[at.index].display
            let column = Int((x - d.minX) / Self.skyScale)
            weather.snowmen.append((CGPoint(x: x, y: d.minY), at.index, column))
            weather.trace?("snow \(name) builds a snowman")
            weatherLine("snowman", by: i, force: true)
        } else {
            styleTrigger(.winter, on: i)
            if fx.on[i] == nil { wear(.frost, on: i) }
            weather.trace?("snow \(name) shivers")
            weatherLine("cold", by: i)
        }
    }

    func throwSnowball(from i: Int, at j: Int) {
        creatures[i].face(creatures[j].position.x > creatures[i].position.x ? creatures[i].loop.direction(ofSegment: creatures[i].segment).dx : -creatures[i].loop.direction(ofSegment: creatures[i].segment).dx)
        creatures[i].pause(for: 1.5)
        let p = drawnPosition(of: i)
        weather.snowballs.append((CGPoint(x: p.x, y: p.y + atlas.bodyHalfSize * CGFloat(sizes[i])), i, j, 0))
        weather.trace?("snow \(character(forCreature: i).name) throws a snowball at \(character(forCreature: j).name)")
        weatherLine("throw", by: i, friend: j, force: true)
    }

    /// Snowballs fly in an arc for most of a second; the one hit gets a puff of snow and says so.
    private func updateSnowballs(dt: Double) {
        for k in weather.snowballs.indices.reversed() {
            weather.snowballs[k].age += dt
            let b = weather.snowballs[k]
            guard b.age >= Self.snowballFlight else { continue }
            weather.snowballs.remove(at: k)
            guard creatures.indices.contains(b.to) else { continue }
            let p = drawnPosition(of: b.to)
            if let at = sky(at: p) {
                let d = weather.skies[at.index].display
                weather.skies[at.index].sky.puff(Double((p.x - d.minX) / Self.skyScale), Double((d.maxY - p.y) / Self.skyScale))
            }
            weather.trace?("snow \(character(forCreature: b.to).name) is hit")
            lastWeatherLineAt(elapsed - Self.weatherLineGap)
            weatherLine("hit", by: b.to, friend: b.by, force: true)
        }
    }

    static let snowballFlight = 0.8

    private func lastWeatherLineAt(_ t: Double) { weather.lastLine = t }

    // MARK: Words

    /// Someone awake and outside to say the weather's first line.
    private func weatherSpeaker() -> Int? {
        creatures.indices.filter { outside($0) && !creatures[$0].looksAsleep && bubbles[$0] == nil }.randomElement(using: &rng)
    }

    /// `i` says its line for `kind` (`friend` fills `{friend}`), unless someone said one just now.
    func weatherLine(_ kind: String, by i: Int?, friend: Int? = nil, force: Bool = false) {
        guard let i, settings.weatherTalk, settings.talkEnabled, !voiceIsTaken, creatures.indices.contains(i), outside(i) else { return }
        guard force || elapsed - weather.lastLine >= Self.weatherLineGap else { return }
        weather.lastLine = elapsed
        let name = character(forCreature: i).name
        let text = Weather.line(by: name, kind, friend: friend.map { character(forCreature: $0).name } ?? "", using: &rng)
        guard !text.isEmpty else { return }
        say(text, from: i, builtIn: true)
        weather.trace?("say \(name): \(text)")
        history.record(ChatLog.Exchange(time: Date(), situation: tr("The weather: %@.", weather.spell?.kind.title.lowercased() ?? "") + " " + describe(i) + ".",
                                        provider: AppSettings.Brain.script.title, model: "",
                                        lines: [ChatLog.Line(speaker: name, text: text)], cost: nil, tokens: nil))
    }

    // MARK: Drawing

    /// Each home monitor's sky as one picture, in global points: redrawn fifteen times a second.
    func weatherPictures() -> [WeatherPicture] {
        guard !weather.skies.isEmpty else { return [] }
        if elapsed >= weather.nextDraw {
            weather.nextDraw = elapsed + 1.0 / 15
            for k in weather.skies.indices {
                let e = weather.skies[k]
                e.sky.draw(into: e.frame)
                weather.skies[k].image = WeatherState.picture(FXComposite.rgba(e.frame), e.frame.w, e.frame.h)
            }
        }
        let opacity = weather.stoppingSince.map { Float(max(0, 1 - (elapsed - $0) / Weather.Spell.stopFade)) } ?? 1
        return weather.skies.map { e in
            WeatherPicture(image: e.image, frame: CGRect(x: e.display.minX, y: e.display.maxY - CGFloat(e.frame.h) * Self.skyScale,
                                                         width: CGFloat(e.frame.w) * Self.skyScale, height: CGFloat(e.frame.h) * Self.skyScale),
                           opacity: opacity)
        }
    }

    /// The snowmen and the snowballs in the air.
    func weatherProps() -> [PropSnapshot] {
        var props: [PropSnapshot] = []
        guard weather.stoppingSince == nil else { return props }
        for m in weather.snowmen where weather.skies.indices.contains(m.sky) {
            let sky = weather.skies[m.sky]
            let ground = CGFloat(sky.sky.depth(at: m.column).depth) * Self.skyScale
            props.append(PropSnapshot(image: weather.snowmanImage, position: CGPoint(x: m.at.x, y: sky.display.minY + max(0, ground - Self.skyScale * 2) + 15 * Self.skyScale / 2),
                                      rotation: 0, scale: Self.skyScale, size: CGSize(width: 11, height: 15)))
        }
        for b in weather.snowballs where creatures.indices.contains(b.to) {
            let to = drawnPosition(of: b.to), k = CGFloat(b.age / Self.snowballFlight)
            let x = b.from.x + (to.x - b.from.x) * k, y = b.from.y + (to.y - b.from.y) * k + sin(.pi * k) * 70
            props.append(PropSnapshot(image: weather.snowballImage, position: CGPoint(x: x, y: y), rotation: 0, scale: Self.skyScale,
                                      inFront: true, size: CGSize(width: 4, height: 4)))
        }
        return props
    }
}

/// One monitor's weather as a picture, in global points.
struct WeatherPicture {
    var image: CGImage?
    var frame: CGRect
    /// Below 1 while it fades out after Stop.
    var opacity: Float = 1
}
