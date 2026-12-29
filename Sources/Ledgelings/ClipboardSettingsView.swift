import AppKit
import LedgelingsCore
import SwiftUI

/// Settings › Tools › Clipboard: the history, the shortcuts and the apps never watched
/// on the left, the snippets and how protected ones unlock on the right. How a pick is
/// pasted is the next page, Clipboard pasting.
struct ClipboardSettingsView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var clips: ClipBook
    let library: SpriteLibrary
    /// Opens Edit Snippets….
    let editSnippets: () -> Void
    /// Texts copied often, offered as snippets; nil in a test.
    var suggester: SnippetSuggester? = nil

    var body: some View {
        TwoColumns {
            Section {
                Toggle(tr("Clipboard manager"), isOn: $settings.clipboardEnabled)
                Toggle(tr("Keep a history of what is copied"), isOn: $settings.clipHistoryEnabled)
                SliderRow(tr("Copies kept"), value: Binding(get: { Double(settings.clipHistoryLimit) }, set: { settings.clipHistoryLimit = Int($0) }),
                          in: Double(AppSettings.clipHistoryLimitRange.lowerBound)...Double(AppSettings.clipHistoryLimitRange.upperBound), step: 10, unit: "")
                SliderRow(tr("Kept for"), value: Binding(get: { Double(settings.clipKeepDays) }, set: { settings.clipKeepDays = Int($0) }),
                          in: Double(AppSettings.clipKeepDaysRange.lowerBound)...Double(AppSettings.clipKeepDaysRange.upperBound), step: 1,
                          unit: tr(" d"), zero: tr("always"))
                Toggle(tr("Keep formatting (rich text)"), isOn: $settings.clipKeepFormatting)
                Toggle(tr("Keep files copied in Finder"), isOn: $settings.clipKeepFiles)
                Toggle(tr("Keep images"), isOn: $settings.clipKeepImages)
                SliderRow(tr("Largest image kept"), value: Binding(get: { Double(settings.clipLargestImageMB) }, set: { settings.clipLargestImageMB = Int($0) }),
                          in: Double(AppSettings.clipLargestImageRange.lowerBound)...Double(AppSettings.clipLargestImageRange.upperBound), step: 1,
                          unit: tr(" MB"))
                    .disabled(!settings.clipKeepImages)
            } header: {
                SettingsHeader("History")
            } footer: {
                Text(tr("Every copy goes into the history, newest first; copying the same thing again moves it to the top. Pinned copies stay whatever the limits say. Pictures count as copies; one bigger than the largest size is left out. Nothing copied ever leaves this Mac on its own."))
            }
            .disabled(!settings.clipboardEnabled)

            Section {
                LabeledContent(tr("History picker")) {
                    HStack {
                        Toggle("", isOn: $settings.clipHistoryShortcutEnabled).labelsHidden()
                        ShortcutRecorder(settings: settings, shortcut: $settings.clipHistoryShortcut)
                    }
                }
                LabeledContent(tr("Snippets picker")) {
                    HStack {
                        Toggle("", isOn: $settings.clipSnippetsShortcutEnabled).labelsHidden()
                        ShortcutRecorder(settings: settings, shortcut: $settings.clipSnippetsShortcut)
                    }
                }
                Toggle(tr("A snippet's own shortcut pastes it at once"), isOn: $settings.clipSnippetShortcutsEnabled)
                if !settings.clipShortcutProblem.isEmpty {
                    Text(settings.clipShortcutProblem).foregroundStyle(.red)
                }
            } header: {
                SettingsHeader("Shortcuts")
            } footer: {
                Text(tr("They work in every app. In the picker: type to search copies and snippets at once, ↑↓ to choose, ⌘1–9 for the first nine, ⇥ between the groups, ⌘P to pin, ⌫ to forget a copy, ⎋ to close."))
            }
            .disabled(!settings.clipboardEnabled)

            Section {
                Text(settings.clipExcludedApps.isEmpty ? tr("No app.") : settings.clipExcludedApps.map(Self.name).joined(separator: ", "))
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button(tr("Add App…"), action: addApp)
                    Menu(tr("Remove")) {
                        ForEach(settings.clipExcludedApps, id: \.self) { app in
                            Button(Self.name(of: app)) { settings.clipExcludedApps.removeAll { $0 == app } }
                        }
                    }
                    .fixedSize()
                    .disabled(settings.clipExcludedApps.isEmpty)
                    Spacer()
                    Button(tr("Clear History (%d)", clips.history.clips.filter { !$0.pinned }.count)) { clips.clearHistory() }
                }
            } header: {
                SettingsHeader("Never kept")
            } footer: {
                Text(tr("Nothing copied in these apps is kept, nor anything a password manager marks as secret. Clear History keeps pinned copies."))
            }
            .disabled(!settings.clipboardEnabled)

        } right: {
            Section {
                HStack {
                    Text(trCount(clips.snippets.all.count, "snippet", "snippets"))
                    Spacer()
                    Button(tr("Edit Snippets…"), action: editSnippets)
                }
                Picker(tr("Protected ones unlock for"), selection: $settings.clipUnlockFor) {
                    ForEach(AppSettings.clipUnlockForChoices, id: \.self) { Text(Self.period($0)).tag($0) }
                }
                Picker(tr("Unlock with"), selection: $settings.clipUnlockCheck) {
                    Text(tr("Touch ID or your password")).tag(UnlockCheck.touchIDOrPassword)
                    Text(tr("Touch ID only")).tag(UnlockCheck.touchID)
                }
                Toggle(tr("Lock again when the Mac locks or sleeps"), isOn: $settings.clipLockOnSleep)
                UnlockRow(owner: clips.owner)
            } header: {
                SettingsHeader("Snippets")
            } footer: {
                Text(tr("A protected snippet is shown as dots, kept out of the history and taken off the clipboard a second after pasting. Its words are sealed by this Mac's Secure Enclave, never in a file as they are. One check unlocks them for the time chosen."))
            }
            .disabled(!settings.clipboardEnabled)

            Section {
                SnippetSuggestRows(settings: settings)
                if let suggester { SnippetSuggestionList(settings: settings, suggester: suggester) }
            } header: {
                SettingsHeader("Suggested snippets")
            } footer: {
                Text(tr("Runs only on this Mac. Passwords, keys, codes and anything a password manager marks as secret are skipped before anything looks at them."))
            }
            .disabled(!settings.clipboardEnabled)
        }
    }

    /// "Every time", "5 minutes", "1 hour", "30 days".
    static func period(_ seconds: Int) -> String {
        switch seconds {
        case 0: tr("Every time")
        case ..<3600: trCount(seconds / 60, "minute", "minutes")
        case ..<86_400: trCount(seconds / 3600, "hour", "hours")
        default: trCount(seconds / 86_400, "day", "days")
        }
    }

    /// Whether protected snippets are unlocked now, until when, and Lock Now.
    private struct UnlockRow: View {
        @ObservedObject var owner: OwnerUnlock

        var body: some View {
            HStack {
                if let until = owner.unlockedUntil {
                    Text(tr("Unlocked until %@", until.formatted(date: .abbreviated, time: .shortened)))
                } else {
                    Text(tr("Locked")).foregroundStyle(.secondary)
                }
                Spacer()
                Button(tr("Lock Now")) { owner.lockNow() }.disabled(!owner.isUnlocked)
            }
        }
    }

    /// The password managers excluded by default, by name, for when they are not installed here.
    static let knownNames = [
        "com.1password.1password": "1Password", "com.agilebits.onepassword7": "1Password 7", "com.bitwarden.desktop": "Bitwarden",
        "org.keepassxc.keepassxc": "KeePassXC", "com.apple.keychainaccess": "Keychain Access", "com.apple.Passwords": "Passwords",
        "com.lastpass.LastPass": "LastPass", "com.dashlane.dashlanephonefinal": "Dashlane", "in.sinew.Enpass-Desktop": "Enpass",
        "com.markmcguill.strongbox.mac": "Strongbox",
    ]

    /// The app's name when it is installed, else its known name, else its bundle id.
    static func name(of bundleID: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return knownNames[bundleID] ?? bundleID }
        return FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
    }

    private func addApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        guard panel.runModal() == .OK, let url = panel.url, let id = Bundle(url: url)?.bundleIdentifier,
              !settings.clipExcludedApps.contains(id) else { return }
        settings.clipExcludedApps.append(id)
    }
}
