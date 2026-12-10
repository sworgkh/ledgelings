import LedgelingsCore
import SwiftUI

/// Settings › Tools › Fatigue meter: the check and its test on the left, the
/// baseline, the reminder and the tags on the right.
struct FatigueSettingsView: View {
    @ObservedObject var settings: AppSettings
    /// Opens the check, and the stats window.
    var start: () -> Void = {}
    var openStats: () -> Void = {}
    @State private var tags = ""

    var body: some View {
        TwoColumns {
            Section {
                Toggle(tr("Fatigue meter"), isOn: $settings.fatigueEnabled)
                LabeledContent(tr("Start the check")) {
                    HStack {
                        Toggle("", isOn: $settings.fatigueShortcutEnabled).labelsHidden()
                        ShortcutRecorder(settings: settings, shortcut: $settings.fatigueShortcut)
                    }
                }
                if !settings.fatigueShortcutProblem.isEmpty {
                    Text(settings.fatigueShortcutProblem).foregroundStyle(.red)
                }
                ButtonRow {
                    Button(tr("Check Now"), action: start).settingsButton().disabled(!settings.fatigueEnabled)
                    Button(tr("Open the Stats"), action: openStats).settingsButton()
                } trailing: { EmptyView() }
            } header: {
                SettingsHeader("Fatigue meter")
            } footer: {
                Text(tr("A check of about four minutes against your own usual: a few questions, how sleepy you feel, and a reaction test. From the Tools screen, the menu (Fatigue Check…, Fatigue Stats…) or %@ once switched on. Nothing is sent anywhere: every check stays in fatigue.json on this Mac.", GlobalShortcut.spoken(settings.fatigueShortcut)))
            }

            Section {
                SliderRow(tr("Test length"), value: Binding(get: { Double(settings.fatigueMinutes) }, set: { settings.fatigueMinutes = Int($0) }),
                          in: Double(Fatigue.minutesRange.lowerBound)...Double(Fatigue.minutesRange.upperBound), step: 1, unit: tr(" min"))
                SliderRow(tr("A lapse is a reaction of"), value: Binding(get: { Double(settings.fatigueLapseMs) }, set: { settings.fatigueLapseMs = Int($0) }),
                          in: Double(Fatigue.lapseMsRange.lowerBound)...Double(Fatigue.lapseMsRange.upperBound), step: 5, unit: tr(" ms"))
                Toggle(tr("Ask about sleep and caffeine first"), isOn: $settings.fatigueContext)
            } header: {
                SettingsHeader("The test")
            } footer: {
                Text(tr("The reaction test after PVT-B: a counter starts at random moments, 1 to 4 seconds apart, and a press stops it. 3 minutes is the published version; a longer test finds more, a shorter one less. A reaction this slow or slower is a lapse (355 ms in PVT-B); changing it recounts every past check from its raw times."))
            }
        } right: {
            Section {
                SliderRow(tr("Days before a verdict"), value: Binding(get: { Double(settings.fatigueCalibrationDays) }, set: { settings.fatigueCalibrationDays = Int($0) }),
                          in: Double(Fatigue.calibrationDaysRange.lowerBound)...Double(Fatigue.calibrationDaysRange.upperBound), step: 1, unit: "")
                SliderRow(tr("Baseline from the last"), value: Binding(get: { Double(settings.fatigueBaselineSessions) }, set: { settings.fatigueBaselineSessions = Int($0) }),
                          in: Double(Fatigue.baselineSessionsRange.lowerBound)...Double(Fatigue.baselineSessionsRange.upperBound), step: 1, unit: "")
            } header: {
                SettingsHeader("Your baseline")
            } footer: {
                Text(tr("The first days show the numbers but no verdict: people get faster with practice at first. After them, each check is compared with the middle and spread of your last valid checks. A check where the window lost focus, the screen locked or another app came to the front is kept, marked invalid, and never counts."))
            }

            Section {
                Toggle(tr("Remind me each day"), isOn: $settings.fatigueReminderEnabled)
                DatePicker(tr("At"), selection: reminderTime, displayedComponents: [.hourAndMinute])
                    .disabled(!settings.fatigueReminderEnabled)
            } header: {
                SettingsHeader("Reminder")
            } footer: {
                Text(tr("A paper plane at this time on each day with no check yet. Once a day; nothing if the check is done."))
            }

            Section {
                TextField(tr("Tags"), text: $tags)
                    .onSubmit { settings.fatigueTags = Fatigue.cleanTags(tags.components(separatedBy: ",")); tags = settings.fatigueTags.joined(separator: ", ") }
                ButtonRow { EmptyView() } trailing: {
                    Button(tr("Reset tags")) { settings.fatigueTags = Fatigue.defaultTags; tags = settings.fatigueTags.joined(separator: ", ") }.settingsButton()
                }
            } header: {
                SettingsHeader("Tags")
            } footer: {
                Text(tr("Ticked before the test, when anything else may matter: alcohol last night, a hard workout. Separated by commas, at most 12. With 20 checks or more the stats compare checks with and without each tag."))
            }
        }
        .onAppear { tags = settings.fatigueTags.joined(separator: ", ") }
    }

    /// The minutes after midnight as a time of day, today.
    private var reminderTime: Binding<Date> {
        Binding(get: {
            Calendar.current.date(bySettingHour: settings.fatigueReminderMinute / 60, minute: settings.fatigueReminderMinute % 60, second: 0, of: Date()) ?? Date()
        }, set: { date in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            settings.fatigueReminderMinute = (parts.hour ?? 9) * 60 + (parts.minute ?? 0)
        })
    }
}
