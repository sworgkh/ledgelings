import LedgelingsCore
import SwiftUI

/// Settings › Snow: the only weather left (rain, wind, storms, the autumn leaves, spring petals and fireflies
/// were taken out in 0.75.0). On the left the whole thing (on, Reduce motion, the talk, Stop now, Pause for
/// today) and when it comes; on the right the flakes and piles, and the winter's light snow apart from it.
struct WeatherPageView: View {
    @ObservedObject var settings: AppSettings
    /// Starts one now by name (`snow`, `winter`, or `stop`, `pause`, `resume`); nil in a snapshot.
    var play: ((String) -> Void)?

    var body: some View {
        TwoColumns {
            general
            when
        } right: {
            snow
            winter
        }
    }

    @ViewBuilder private var general: some View {
        Section {
            HStack(spacing: Look.Space.s) {
                Toggle(tr("Snow on a quiet screen"), isOn: $settings.weatherEnabled).help(Weather.Kind.snow.detail)
                Spacer(minLength: 4)
                if let play {
                    Button(tr("Play now"), action: { play("snow") })
                        .rowAction()
                        .help(tr("Start snow now"))
                }
            }
            Picker(tr("Reduce motion"), selection: $settings.weatherReduceMotion) {
                ForEach(Effects.ReduceMotion.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            Toggle(tr("The creatures talk about it"), isOn: $settings.weatherTalk)
            ButtonRow {
                Button(tr("Stop now")) { play?("stop") }
                    .help(tr("The snow fades out now, and the snow lying goes"))
                let paused = settings.weatherPaused()
                Button(paused ? tr("Resume today") : tr("Pause for today")) { play?(paused ? "resume" : "pause") }
                    .help(tr("No snow until tomorrow; what is falling now stops"))
            }
            .disabled(play == nil)
        } header: {
            SettingsHeader("Snow")
        } footer: {
            Text(tr("Flakes fall from above the top edge, the whole height, a sparse few at a time. Stop activity (⌃⌥Q), the Stop button and Stop Snow in the menu fade it out in a second; nothing is switched off."))
        }
    }

    @ViewBuilder private var when: some View {
        Section {
            SliderRow(tr("How quiet the screen must be"), value: $settings.weatherQuietMinutes, in: AppSettings.weatherQuietRange, step: 1, unit: tr(" min"))
            Picker(tr("How often"), selection: $settings.weatherFrequency) {
                ForEach(Weather.Frequency.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            SliderRow(tr("How long it lasts"), value: $settings.weatherMinutes, in: AppSettings.weatherMinutesRange, step: 1, unit: tr(" min"))
            Toggle(tr("Follow the season"), isOn: $settings.weatherFollowSeason)
        } header: {
            SettingsHeader("When snow comes")
        } footer: {
            Text(tr("Quiet: no typing, the cursor barely moving, nothing full screen, no game and no meeting. When you come back it eases off. Following the season, it snows in winter, now and then in late autumn and early spring, never in summer."))
        }
    }

    @ViewBuilder private var snow: some View {
        Section {
            SliderRow(tr("How many at once"), value: $settings.weatherSnowCount, in: Weather.snowCountRange, step: 1, unit: "")
            Picker(tr("Flake size"), selection: $settings.weatherFlakeSize) {
                ForEach(Weather.FlakeSize.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            SliderRow(tr("Speed"), value: $settings.weatherSnowSpeed, in: Weather.speedRange, step: 0.1, unit: "×")
            Toggle(tr("Piles up"), isOn: $settings.weatherSnowPiles)
            Picker(tr("How deep"), selection: $settings.weatherSnowDepth) {
                ForEach(Weather.Level.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .disabled(!settings.weatherSnowPiles)
            Toggle(tr("On window tops too"), isOn: $settings.weatherWindowTops).disabled(!settings.weatherSnowPiles)
        } header: {
            SettingsHeader("Flakes and piles")
        } footer: {
            Text(tr("Flakes on a whole monitor at once. Piled up, they wade in it and build snowmen."))
        }
    }

    @ViewBuilder private var winter: some View {
        Section {
            HStack(spacing: Look.Space.s) {
                Toggle(tr("Winter snow"), isOn: $settings.skyWinterSnow)
                Spacer(minLength: 4)
                if let play {
                    Button(tr("Play now"), action: { play("winter") })
                        .rowAction()
                        .help(tr("Show winter snow now"))
                }
            }
            SliderRow(tr("How many at once"), value: $settings.skyWinterCount, in: AppSettings.skyCountRange, step: 1, unit: "")
                .disabled(!settings.skyWinterSnow)
            SliderRow(tr("Out for"), value: $settings.effectsAmbientSeconds, in: AppSettings.effectsAmbientSecondsRange, step: 10, unit: tr(" s"))
                .disabled(!settings.skyWinterSnow)
            SliderRow(tr("Once every"), value: $settings.effectsAmbientEveryMinutes, in: AppSettings.effectsAmbientEveryRange, step: 1, unit: tr(" min"))
                .disabled(!settings.skyWinterSnow)
        } header: {
            SettingsHeader("Winter snow")
        } footer: {
            Text(tr("Apart from the snow above, December to February: a few flakes drift down from the top now and then, quiet screen or not, and pile nowhere."))
        }
    }
}
