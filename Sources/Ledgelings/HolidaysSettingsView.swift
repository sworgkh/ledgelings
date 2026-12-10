import LedgelingsCore
import SwiftUI

/// Settings › Holidays: Hanukkah and where you are on the left (the sunset is worked out from it), Christmas and
/// the talk on the right. Putting a prop away or lighting the candles now are menu actions, not settings.
struct HolidaysSettingsView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var library: SpriteLibrary

    var body: some View {
        TwoColumns {
            hanukkah
            place
        } right: {
            christmas
            talk
        }
    }

    /// Everyone on screen, for "Who lights".
    private var names: [String] {
        var seen: [String] = []
        for i in 0..<settings.creatureCount {
            let name = settings.character(forCreature: i, library: library).name
            if !seen.contains(name) { seen.append(name) }
        }
        if !settings.hanukkahLighter.isEmpty, !seen.contains(settings.hanukkahLighter) { seen.append(settings.hanukkahLighter) }
        return seen
    }

    @ViewBuilder private var hanukkah: some View {
        Section {
            Toggle(tr("Light a hanukkiah at sunset"), isOn: $settings.hanukkahEnabled)
            Picker(tr("Who lights"), selection: $settings.hanukkahLighter) {
                Text(tr("Anyone")).tag("")
                ForEach(names, id: \.self) { Text($0).tag($0) }
            }
            .disabled(!settings.hanukkahEnabled)
            Picker(tr("Candles burn"), selection: $settings.hanukkahBurn) {
                ForEach(Holidays.Burn.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .disabled(!settings.hanukkahEnabled)
            if settings.hanukkahBurn == .untilHour {
                HourRow(title: tr("Out at"), hour: $settings.hanukkahUntilHour, range: AppSettings.hanukkahUntilRange)
                    .disabled(!settings.hanukkahEnabled)
            } else {
                SliderRow(tr("Burn for"), value: $settings.hanukkahMinutes, in: AppSettings.hanukkahMinutesRange, step: 15, unit: tr(" min"))
                    .disabled(!settings.hanukkahEnabled)
            }
        } header: {
            SettingsHeader("Hanukkah")
        } footer: {
            Text(tr("They carry a hanukkiah out on the first day. Each of the eight nights, at sunset (Friday a little before, Saturday after dark), a creature lights the shamash and then that night's candles, added from the right and lit newest first. Burnt out, they go dark; the hanukkiah stays until you put it away (the menu, or right-click it), and next year it comes out again. Drag it to move it."))
        }
    }

    @ViewBuilder private var place: some View {
        Section {
            Picker(tr("City"), selection: $settings.holidayCity) {
                ForEach(Holidays.cities) { Text($0.title).tag($0.id) }
                Divider()
                Text(tr("Other: latitude and longitude")).tag(Holidays.customCity)
            }
            HStack(spacing: Look.Space.s) {
                LabeledContent(tr("Latitude")) {
                    TextField("", value: $settings.holidayLatitude, format: .number.precision(.fractionLength(0...4)))
                        .frame(width: 80)
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent(tr("Longitude")) {
                    TextField("", value: $settings.holidayLongitude, format: .number.precision(.fractionLength(0...4)))
                        .frame(width: 80)
                        .multilineTextAlignment(.trailing)
                }
            }
            .disabled(settings.holidayCity != Holidays.customCity)
            Text(sunsetToday).foregroundStyle(.secondary).monospacedDigit()
        } header: {
            SettingsHeader("Where you are")
        } footer: {
            Text(tr("The sunset is worked out on this Mac from where you are, with no network and no Location Services. The first guess comes from the Mac's time zone."))
        }
    }

    private var sunsetToday: String {
        let place = Holidays.Place(latitude: settings.holidayLatitude, longitude: settings.holidayLongitude, timeZone: .current)
        let f = DateFormatter()
        f.timeZone = .current
        f.dateFormat = "HH:mm"
        let next = Holidays.Hanukkah.next(after: Date(), place: place, rules: settings.candleRules)
        let day = DateFormatter()
        day.locale = Locale(identifier: Language.current.code)
        day.timeZone = .current
        day.setLocalizedDateFormatFromTemplate("d MMM")
        return tr("Sunset today %@ · next candles: night %d, %@ at %@", f.string(from: place.sunset(on: Date())), next.number,
                  day.string(from: next.lightAt), f.string(from: next.lightAt))
    }

    @ViewBuilder private var christmas: some View {
        Section {
            Toggle(tr("Put up a Christmas tree"), isOn: $settings.christmasEnabled)
            DayRow(title: tr("Goes up on"), month: $settings.christmasUpMonth, day: $settings.christmasUpDay)
                .disabled(!settings.christmasEnabled)
            HStack(spacing: Look.Space.s) {
                Toggle(tr("Comes down by itself"), isOn: $settings.christmasComesDown)
                Spacer(minLength: 4)
                DayPicker(month: $settings.christmasDownMonth, day: $settings.christmasDownDay)
                    .disabled(!settings.christmasComesDown)
            }
            .disabled(!settings.christmasEnabled)
            HourRow(title: tr("Lights twinkle until"), hour: $settings.christmasLightsUntilHour, range: AppSettings.christmasLightsRange)
                .disabled(!settings.christmasEnabled)
            Toggle(tr("Presents under it on 24 and 25 December"), isOn: $settings.christmasPresents)
                .disabled(!settings.christmasEnabled)
        } header: {
            SettingsHeader("Christmas")
        } footer: {
            Text(tr("On its day they carry a tree out and dress it with lights and a star; from sunset the lights twinkle. It stays until you put it away (the menu, or right-click it), or until the day it comes down, if you choose one. Drag it to move it."))
        }
    }

    @ViewBuilder private var talk: some View {
        Section {
            Toggle(tr("They say something as they do it"), isOn: $settings.holidayTalk)
        } header: {
            SettingsHeader("Holiday words")
        } footer: {
            Text(tr("A line in each one's own voice as it sets things up and lights the candles, and a friend or two drifts over to look. Built-in lines: no model calls."))
        }
    }
}

/// An hour of the evening on a slider, written as a clock: "23:00", "01:30" past midnight.
struct HourRow: View {
    let title: String
    @Binding var hour: Double
    let range: ClosedRange<Double>

    var body: some View {
        LabeledContent(title) {
            HStack {
                Slider(value: $hour, in: range, step: 0.5)
                Text(Self.clock(hour))
                    .monospacedDigit()
                    .lineLimit(1)
                    .frame(minWidth: Look.valueWidth, alignment: .trailing)
                    .fixedSize()
            }
        }
    }

    static func clock(_ hour: Double) -> String {
        let minutes = Int((hour * 60).rounded()) % (24 * 60)
        return String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }
}

/// A day of the year: a month and the day in it.
struct DayRow: View {
    let title: String
    @Binding var month: Int
    @Binding var day: Int

    var body: some View {
        LabeledContent(title) { DayPicker(month: $month, day: $day) }
    }
}

struct DayPicker: View {
    @Binding var month: Int
    @Binding var day: Int

    static func months() -> [String] {
        let f = DateFormatter()
        f.locale = Locale(identifier: Language.current.code)
        return f.standaloneMonthSymbols ?? []
    }

    var body: some View {
        HStack(spacing: Look.Space.xs) {
            Picker("", selection: $day) {
                ForEach(1...31, id: \.self) { Text("\($0)").tag($0) }
            }
            .labelsHidden()
            .fixedSize()
            Picker("", selection: $month) {
                ForEach(Array(Self.months().enumerated()), id: \.offset) { Text($0.element).tag($0.offset + 1) }
            }
            .labelsHidden()
            .fixedSize()
        }
    }
}
