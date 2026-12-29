import LedgelingsCore
import SwiftUI

/// The switches of Suggested snippets on Settings › Tools › Clipboard (§7.11.2).
struct SnippetSuggestRows: View {
    @ObservedObject var settings: AppSettings

    var body: some View {
        Toggle(tr("Suggest snippets from what I copy often"), isOn: $settings.snippetSuggestEnabled)
        Group {
            SliderRow(tr("Copied in the last"), value: number(\.snippetSuggestDays), in: range(AppSettings.snippetSuggestDaysRange), step: 1, unit: tr(" d"))
            SliderRow(tr("At least this many times"), value: number(\.snippetSuggestMinCount), in: range(AppSettings.snippetSuggestMinCountRange), step: 1, unit: "")
            SliderRow(tr("Shortest, in characters"), value: number(\.snippetSuggestMinLength), in: range(AppSettings.snippetSuggestMinLengthRange), step: 1, unit: "")
            Picker(tr("Named by"), selection: $settings.snippetSuggestModel) {
                ForEach(SnippetSuggest.Model.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            Toggle(tr("Look once a day, while I am away"), isOn: $settings.snippetSuggestDaily)
        }
        .disabled(!settings.snippetSuggestEnabled)
    }

    private func number(_ path: ReferenceWritableKeyPath<AppSettings, Int>) -> Binding<Double> {
        Binding(get: { Double(settings[keyPath: path]) }, set: { settings[keyPath: path] = Int($0) })
    }

    private func range(_ r: ClosedRange<Int>) -> ClosedRange<Double> { Double(r.lowerBound)...Double(r.upperBound) }
}

/// The first suggestions with why each is there, Add and Dismiss; the rest are in the picker.
/// Under them, when it last looked and who named them, and the two buttons.
struct SnippetSuggestionList: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var suggester: SnippetSuggester
    /// As many as fit the page without scrolling.
    static let shown = 2

    var body: some View {
        let all = suggester.suggestions
        ForEach(all.prefix(Self.shown)) { s in
            HStack(spacing: Look.Space.s) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(s.title).lineLimit(1)
                    Text(s.why).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                .help(String(s.text.prefix(600)))
                Spacer(minLength: Look.Space.s)
                Button(tr("Add")) { suggester.accept(s.id) }.rowAction().help(tr("Add it to my snippets"))
                Button(tr("Dismiss")) { suggester.dismiss(s.id) }.rowAction().help(tr("Never suggest this again"))
            }
        }
        VStack(alignment: .leading, spacing: Look.Space.s) {
            Text(status(all.count)).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            ButtonRow {
                Button(tr("Find snippets now")) { Task { await suggester.find() } }
                    .disabled(suggester.isLooking || !settings.snippetSuggestEnabled)
            } trailing: {
                Button(tr("Forget dismissed (%d)", suggester.memory.dismissed.count)) { suggester.forgetDismissed() }
                    .disabled(suggester.memory.dismissed.isEmpty)
            }
        }
    }

    private func status(_ count: Int) -> String {
        if suggester.isLooking { return tr("Looking…") }
        let more = count > Self.shown ? tr("%d more in the snippets picker.", count - Self.shown) + " " : ""
        let none = count == 0 && suggester.memory.lastRun != nil ? tr("Nothing copied often enough yet.") + " " : ""
        return more + none + suggester.status
    }
}
