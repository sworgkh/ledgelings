import AppKit
import LedgelingsCore
import SwiftUI

/// Settings › Tools › Clipboard pasting: how a pick from the clipboard picker is pasted
/// and who brings the sheet on the left, ticking several to paste as one on the right.
/// Split from the Clipboard page once the protected snippets' unlock filled it.
struct ClipboardPastingSettingsView: View {
    @ObservedObject var settings: AppSettings
    /// For the names of the creatures on screen, who could bring the picker.
    let library: SpriteLibrary
    @State private var trusted = ClipPaster.trusted

    var body: some View {
        TwoColumns {
            Section {
                Toggle(tr("Paste into the app I was in"), isOn: $settings.clipAutoPaste)
                if settings.clipAutoPaste && !trusted {
                    HStack {
                        Text(tr("Needs Accessibility, to press ⌘V for you. Until then it only copies.")).foregroundStyle(.orange)
                        Spacer()
                        Button(tr("Allow…")) { ClipPaster.askForTrust() }
                    }
                }
                Toggle(tr("Paste as plain text"), isOn: $settings.clipPlainText)
                Toggle(tr("Unfold and collapse the picker"), isOn: $settings.clipAnimate)
                SliderRow(tr("Animation speed"), value: $settings.clipAnimationSpeed, in: AppSettings.clipAnimationSpeedRange, step: 0.25, unit: "×")
                    .disabled(!settings.clipAnimate)
                Picker(tr("Who brings it"), selection: Binding(
                    get: { settings.clipHelperEnabled ? settings.clipHelper : Self.nobody },
                    set: { who in
                        settings.clipHelperEnabled = who != Self.nobody
                        if who != Self.nobody { settings.clipHelper = who }
                    })) {
                    Text(tr("Whoever is nearest the middle")).tag("")
                    ForEach(names, id: \.self) { Text($0).tag($0) }
                    Text(tr("Nobody: it unfolds by itself")).tag(Self.nobody)
                }
                .disabled(!settings.clipAnimate)
                Toggle(tr("It says a line as the sheet unfolds"), isOn: $settings.clipHelperTalks)
                    .disabled(!settings.clipAnimate || !settings.clipHelperEnabled)
            } header: {
                SettingsHeader("Pasting")
            } footer: {
                Text(tr("⏎ pastes, ⌥⏎ the other way (plain or formatted). A creature brings the sheet and holds its corner; it collapses into the text cursor and the creature leaps back. The paste never waits."))
            }
            .disabled(!settings.clipboardEnabled)
        } right: {
            Section {
                Toggle(tr("Tick several and paste them as one"), isOn: $settings.clipMultiSelect)
                LabeledContent(tr("Between them")) {
                    HStack(spacing: Look.Space.s) {
                        if settings.clipJoinWith == .custom {
                            // \n in it is a new line, \t a tab: said in its placeholder and its tag.
                            TextField(tr("My own separator"), text: $settings.clipJoinCustom, prompt: Text(tr("\\n is a new line")))
                                .labelsHidden().textFieldStyle(.roundedBorder).frame(width: 120).help(tr("My own separator: \\n is a new line, \\t a tab"))
                        }
                        Picker(tr("Between them"), selection: $settings.clipJoinWith) {
                            ForEach(Clipboard.JoinWith.allCases, id: \.self) { Text($0.title).tag($0) }
                        }
                        .labelsHidden().fixedSize()
                    }
                }
                .disabled(!settings.clipMultiSelect)
                Toggle(tr("Untick them once pasted"), isOn: $settings.clipClearTicks)
                    .disabled(!settings.clipMultiSelect)
            } header: {
                SettingsHeader("Paste several")
            } footer: {
                Text(tr("In the picker, Command + K ticks a row; Command + Return pastes the ticked ones as one text, in turn."))
            }
            .disabled(!settings.clipboardEnabled)
        }
        .onAppear { trusted = ClipPaster.trusted }
    }

    /// The picker's tag for no creature at all: not a name anyone can have.
    private static let nobody = "\u{0}nobody"

    /// Everyone on screen, by name, each once; a chosen one no longer there is kept in the list.
    private var names: [String] {
        var all: [String] = []
        for i in 0..<settings.creatureCount {
            let name = settings.character(forCreature: i, library: library).name
            if !all.contains(name) { all.append(name) }
        }
        if !settings.clipHelper.isEmpty, !all.contains(settings.clipHelper) { all.append(settings.clipHelper) }
        return all
    }
}
