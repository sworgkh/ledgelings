import AppKit
import Foundation
import LedgelingsCore
import SwiftUI
import Testing
@testable import Ledgelings

/// Snow's settings and the colony's use of them (SPEC §7.20): the defaults, a change surviving a relaunch,
/// clamping, and each switch turning its part off.
@MainActor
@Suite(.serialized) struct WeatherSettingsTests {
    static let suite = "ledgelings-weather-tests"

    func fresh() -> (UserDefaults, AppSettings) {
        let defaults = UserDefaults(suiteName: Self.suite)!
        defaults.removePersistentDomain(forName: Self.suite)
        return (defaults, AppSettings(defaults: defaults, keychain: SettingsTests.SpyStore()))
    }

    func colony(_ settings: AppSettings) throws -> Colony {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ledgelings-wx-\(UUID().uuidString)")
        settings.creatureCount = 3
        settings.brain = .script
        settings.planesEnabled = false
        settings.teaPartiesEnabled = false
        settings.nightMinutes = 0
        settings.weatherReduceMotion = .off
        let c = try Colony(settings: settings, history: ChatHistory(directory: dir.appendingPathComponent("chats")),
                           library: SpriteLibrary(directory: dir.appendingPathComponent("sprites")),
                           spend: SpendLedger(directory: dir.appendingPathComponent("spend")), bonds: BondBook(directory: dir),
                           stage: Display(frame: CGRect(x: 0, y: 0, width: 1200, height: 800), scale: 1))
        c.meetings = Meetings(gap: -1e6)
        c.weather.fakeWindows = [WeatherWatch.Window(id: 5, frame: CGRect(x: 200, y: 200, width: 500, height: 300))]
        return c
    }

    func run(_ c: Colony, seconds: Double) {
        for _ in 0..<Int(seconds * 30) { c.advance(dt: 1.0 / 30, cursor: CGPoint(x: -500, y: -500), shift: false) }
    }

    @Test func theDefaultsAreChosen() {
        let (_, s) = fresh()
        #expect(s.weatherEnabled)
        #expect(s.weatherQuietMinutes == 5)
        #expect(s.weatherFrequency == .sometimes)
        #expect(s.weatherMinutes == 3)
        #expect(s.weatherSnowDepth == .medium)
        // Very sparse: two dozen flakes on a whole monitor at once.
        #expect(s.weatherSnowCount == 24)
        #expect(s.weatherFlakeSize == .medium && s.weatherSnowSpeed == 1)
        #expect(s.weatherSnowPiles)
        #expect(s.weatherPausedDay.isEmpty && !s.weatherPaused())
        #expect(s.skyWinterSnow && s.skyWinterCount == 10)
        #expect(s.weatherFollowSeason && s.weatherWindowTops && s.weatherTalk)
        #expect(s.weatherReduceMotion == .system)
    }

    @Test func aChangeSurvivesARelaunch() {
        let (defaults, s) = fresh()
        s.weatherEnabled = false
        s.weatherQuietMinutes = 12
        s.weatherFrequency = .often
        s.weatherMinutes = 9
        s.weatherSnowDepth = .high
        s.weatherSnowCount = 80
        s.weatherFlakeSize = .large
        s.weatherSnowSpeed = 1.5
        s.weatherSnowPiles = false
        s.skyWinterSnow = false
        s.skyWinterCount = 30
        s.pauseWeather(true)
        s.weatherFollowSeason = false
        s.weatherWindowTops = false
        s.weatherReduceMotion = .on
        s.weatherTalk = false
        let again = AppSettings(defaults: defaults, keychain: SettingsTests.SpyStore())
        #expect(!again.weatherEnabled)
        #expect(again.weatherQuietMinutes == 12 && again.weatherFrequency == .often && again.weatherMinutes == 9)
        #expect(again.weatherSnowDepth == .high)
        #expect(again.weatherSnowCount == 80 && again.weatherFlakeSize == .large && again.weatherSnowSpeed == 1.5 && !again.weatherSnowPiles)
        #expect(!again.skyWinterSnow && again.skyWinterCount == 30)
        #expect(again.weatherPaused(), "paused for today, still today")
        #expect(!again.weatherFollowSeason && !again.weatherWindowTops)
        #expect(again.weatherReduceMotion == .on && !again.weatherTalk)
        // Out of range on disk is clamped on load.
        defaults.set(500.0, forKey: "weatherQuietMinutes")
        defaults.set(0.0, forKey: "weatherMinutes")
        defaults.set("sideways", forKey: "weatherSnowDepth")
        defaults.set(5000.0, forKey: "weatherSnowCount")
        defaults.set(0.0, forKey: "weatherSnowSpeed")
        let clamped = AppSettings(defaults: defaults, keychain: SettingsTests.SpyStore())
        #expect(clamped.weatherQuietMinutes == AppSettings.weatherQuietRange.upperBound)
        #expect(clamped.weatherMinutes == AppSettings.weatherMinutesRange.lowerBound)
        #expect(clamped.weatherSnowDepth == .medium)
        #expect(clamped.weatherSnowCount == Weather.snowCountRange.upperBound && clamped.weatherSnowSpeed == Weather.speedRange.lowerBound)
        defaults.removePersistentDomain(forName: Self.suite)
    }

    /// Rain, wind, storms, the leaves, petals and fireflies were taken out in 0.75.0: what an older version saved
    /// for them is read past without a crash and deleted once. Snow switched off on its own then is off now.
    @Test func theRemovedWeathersLeaveNothingBehind() {
        let defaults = UserDefaults(suiteName: Self.suite)!
        defaults.removePersistentDomain(forName: Self.suite)
        defer { defaults.removePersistentDomain(forName: Self.suite) }
        for key in AppSettings.removedWeatherKeys { defaults.set(key.hasSuffix("Count") || key.hasSuffix("Seconds") ? 7.0 : false, forKey: key) }
        defaults.set("high", forKey: "weatherWindStrength")
        defaults.set(21, forKey: "skyFirefliesFrom")
        defaults.set(["effectMoment.night", "effectMoment.autumn", "effectMoment.spring", "effectStyle.frost"], forKey: "effectsOff")
        defaults.set(["weather": [100.0, 700.0], "settings": [10.0, 800.0]], forKey: "windowPlaces")
        let s = AppSettings(defaults: defaults, keychain: SettingsTests.SpyStore())
        for key in AppSettings.removedWeatherKeys { #expect(defaults.object(forKey: key) == nil, "\(key) is deleted") }
        #expect(!s.weatherEnabled, "snow was switched off on its own (weatherSnow = false): it stays off")
        #expect(s.effectsOff == ["effectStyle.frost"], "the moments that are gone leave the list")
        #expect(s.skyWinterSnow)
        #expect(s.windowPlaces.keys.sorted() == ["settings"], "the Weather & Sky window is gone, and its place with it")
        #expect(!s.effectSwitches(systemReduceMotion: false).moments.contains { $0.ambient && $0 != .winter })
        let again = AppSettings(defaults: defaults, keychain: SettingsTests.SpyStore())
        #expect(!again.weatherEnabled, "and stays off")
    }

    /// The winter snow's switch was on the Moments page once: switched off there, it is off here.
    @Test func theWinterMomentSwitchMovesToTheSnowPage() {
        let defaults = UserDefaults(suiteName: Self.suite)!
        defaults.removePersistentDomain(forName: Self.suite)
        defer { defaults.removePersistentDomain(forName: Self.suite) }
        defaults.set(["effectMoment.winter", "effectStyle.frost"], forKey: "effectsOff")
        let s = AppSettings(defaults: defaults, keychain: SettingsTests.SpyStore())
        #expect(!s.skyWinterSnow && s.effectsOff == ["effectStyle.frost"])
        #expect(defaults.object(forKey: "skyWinterSnow") as? Bool == false)
        #expect(!s.effectSwitches(systemReduceMotion: false).allows(.winter))
    }

    @Test func theSwitchesReachTheRules() {
        let (_, s) = fresh()
        s.weatherReduceMotion = .system
        let w = s.weatherSwitches(systemReduceMotion: true)
        #expect(w.allows(.snow) && w.reduceMotion)
        s.weatherEnabled = false
        #expect(!s.weatherSwitches(systemReduceMotion: false).allows(.snow), "the one switch")
    }

    @Test func snowPilesOnTheBottomAndTheWindowTopsAndMelts() throws {
        let (_, s) = fresh()
        let c = try colony(s)
        #expect(c.startWeather(.snow))
        run(c, seconds: 40)
        let sky = try #require(c.weather.skies.first?.sky)
        #expect(sky.bottom.average > 1)
        #expect((sky.ledgePile(5)?.average ?? 0) > 0.5)
        #expect(!c.weatherPictures().isEmpty)
        c.clearWeather()
        run(c, seconds: Weather.Spell.easeOff + 1)
        #expect(!c.weatherShowing, "it eased off")
        #expect(!c.weather.skies.isEmpty, "the snow lying there stays a while to melt")
        // Snow on window tops off: the window's snow goes.
        s.weatherWindowTops = false
        c.startWeather(.snow)
        run(c, seconds: 2)
        #expect(c.weather.skies.first?.sky.ledgePile(5)?.isEmpty ?? true)
        c.resetWeather()
    }

    @Test func theMainSwitchEasesOffWhatCameByItself() throws {
        let (_, s) = fresh()
        let c = try colony(s)
        #expect(c.startWeather(.snow, byHand: false))
        run(c, seconds: 2)
        s.weatherEnabled = false
        run(c, seconds: Weather.Spell.easeOff + 1)
        #expect(!c.weatherShowing)
        // Off, it never comes by itself; by hand (the menu, Play now) it still does.
        #expect(!c.startWeather(.snow, byHand: false))
        #expect(c.startWeather(.snow))
        c.resetWeather()
    }

    @Test func whileItSnowsTheWinterSnowPauses() throws {
        let (_, s) = fresh()
        let c = try colony(s)
        c.startLight(.winter, byHand: false)
        #expect(c.weather.light != nil, "the winter's snow falls over the whole monitor, from the top")
        #expect(!c.startLight(.goal, byHand: false), "only winter has light snow")
        c.startWeather(.snow)
        run(c, seconds: 3)
        #expect(c.weather.light == nil)
        c.resetWeather()
    }

    @Test func theWinterSnowFallsFromTheTopSparsely() throws {
        let (_, s) = fresh()
        let c = try colony(s)
        #expect(c.startLight(.winter, byHand: true))
        run(c, seconds: 20)
        let sky = try #require(c.weather.skies.first?.sky)
        #expect(sky.spawnTop < 0, "born above the top edge")
        #expect(sky.falling > 0 && sky.falling < 20, "a few: \(sky.falling)")
        #expect(sky.bottom.isEmpty, "light snow never piles")
        c.resetWeather()
    }

    @Test func eachSwitchTurnsItsPartOff() throws {
        let (_, s) = fresh()
        let c = try colony(s)
        s.weatherSnowPiles = false
        c.startWeather(.snow)
        run(c, seconds: 30)
        #expect(c.weather.skies.first?.sky.bottom.isEmpty == true, "snow that does not pile")
        c.resetWeather()
        s.skyWinterSnow = false
        #expect(!s.effectSwitches(systemReduceMotion: false).allows(.winter))
    }

    @Test func stopClearsTheWeatherAndThePilesInASecond() throws {
        let (_, s) = fresh()
        let c = try colony(s)
        let activities = Activities.shared
        activities.register(.weather, isRunning: { c.weatherRunning }, stop: { c.stopWeather(why: "test") })
        defer { activities.unregister(.weather) }
        #expect(!activities.isRunning(.weather))
        c.startWeather(.snow)
        run(c, seconds: 30)
        #expect(c.weather.skies.first?.sky.bottom.average ?? 0 > 0.5, "snow lying")
        #expect(activities.isRunning(.weather))
        #expect(!activities.isRunning(besides: .weather), "weather does not keep weather away")
        #expect(activities.stopAll(why: "test") == [.weather])
        run(c, seconds: 0.5)
        let fading = try #require(c.weatherPictures().first)
        #expect(fading.opacity > 0 && fading.opacity < 1, "it eases out, not all at once")
        #expect(c.weatherProps().isEmpty)
        run(c, seconds: 0.7)
        #expect(!c.weatherShowing && c.weather.skies.isEmpty, "gone, piles and all, in about a second")
        #expect(!c.weatherRunning)
        #expect(s.weatherEnabled, "Stop switches nothing off")
        // The winter's light snow stops the same way, and stays away until its next time out.
        c.startLight(.winter, byHand: false)
        run(c, seconds: 1)
        activities.stopAll(why: "test")
        run(c, seconds: 1.2)
        #expect(c.weather.light == nil && c.weather.skies.isEmpty)
    }

    @Test func pausedForTodayNothingComesUntilTomorrow() throws {
        let (_, s) = fresh()
        let c = try colony(s)
        let today = Date(timeIntervalSince1970: 1_799_000_000)      // January 2027
        c.now = { today }
        s.effectsAmbientEveryMinutes = 1
        s.effectsAmbientSeconds = 60
        c.elapsed = 60 * 7 + 1                                       // a time out of the winter's light snow
        run(c, seconds: 1)
        #expect(c.weather.light != nil, "not paused: the winter snow comes out")
        s.pauseWeather(true, at: today)
        c.stopWeather()
        run(c, seconds: 2)
        #expect(c.weather.light == nil, "paused: it went, and stays away")
        #expect(s.weatherPaused(on: today) && !s.weatherPaused(on: today.addingTimeInterval(86_400)), "only today")
        c.now = { today.addingTimeInterval(86_400) }
        c.elapsed = 60 * 9 + 1
        run(c, seconds: 1)
        #expect(c.weather.light != nil, "tomorrow it comes again")
        c.resetWeather()
    }

    @Test func theSnowPageIsInTheSearch() {
        Language.$override.withValue(.english) {
            #expect(SettingsIndex.search("winter snow").first?.page == .weather)
            #expect(SettingsIndex.search("pause for today").first?.page == .weather)
            #expect(SettingsIndex.search("flake size").first?.page == .weather)
            #expect(SettingsIndex.search("umbrella").isEmpty && SettingsIndex.search("fireflies").isEmpty, "the weathers that are gone are not found")
        }
        #expect(SettingsPage.named("weather") == .weather && SettingsPage.named("snow") == .weather)
        #expect(SettingsPage.weather.title == tr("Snow"))
    }
}

/// The Snow page fits a laptop screen without scrolling, in English and in Russian: drawn in a window
/// at `OffScreen.frame`, its two columns measured as `--layout-check` measures them.
@MainActor
@Suite(.serialized) struct SnowPageLayoutTests {
    func overflow(_ language: Language) -> [CGFloat] {
        let defaults = UserDefaults(suiteName: "ledgelings-snow-page-tests")!
        defaults.removePersistentDomain(forName: "ledgelings-snow-page-tests")
        defer { defaults.removePersistentDomain(forName: "ledgelings-snow-page-tests") }
        let settings = AppSettings(defaults: defaults, keychain: SettingsTests.SpyStore())
        settings.language = language
        let size = CGSize(width: Look.settingsSize.width - SettingsSidebar.width, height: Look.settingsSize.height)
        let window = NSWindow(contentRect: OffScreen.frame(width: size.width, height: size.height), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        return Language.$override.withValue(language) {
            let host = NSHostingView(rootView: WeatherPageView(settings: settings, play: { _ in })
                .environment(\.locale, Locale(identifier: language.code)).frame(width: size.width, height: size.height))
            window.contentView = host
            window.orderFront(nil)
            host.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.5))
            host.layoutSubtreeIfNeeded()
            var columns: [CGFloat] = []
            func walk(_ v: NSView) {
                if let s = v as? NSScrollView, let doc = s.documentView, s.frame.height > size.height / 2 {
                    columns.append(max(0, doc.frame.height - s.contentView.frame.height))
                }
                v.subviews.forEach(walk)
            }
            walk(host)
            // `LEDGELINGS_SNOW_PAGE_PNG=<folder>` writes the page as drawn, to look at.
            if let folder = ProcessInfo.processInfo.environment["LEDGELINGS_SNOW_PAGE_PNG"],
               let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
                host.cacheDisplay(in: host.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: folder).appendingPathComponent("snow-page-\(language.code).png"))
            }
            return columns
        }
    }

    @Test func theSnowPageFitsInBothLanguages() {
        for language in [Language.english, .russian] {
            let columns = overflow(language)
            #expect(columns.count == 2, "\(language): two columns, found \(columns.count)")
            #expect(columns.allSatisfy { $0 <= 1 }, "\(language): a column scrolls by \(columns)")
        }
    }
}
