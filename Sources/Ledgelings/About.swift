import AppKit
import LedgelingsCore

/// About Ledgelings, from the menu: the version, whose work is inside and under
/// which licences. The app ships with TinyASR in it, which is under the GPL, and
/// the GPL asks that whoever has the app is told so, with the way to the source.
@MainActor
enum About {
    static let source = URL(string: "https://github.com/sworgkh/ledgelings")!

    /// The licences' texts inside the app: MIT, GPL v3, TinyASR's exception and the third-party notices.
    static var licences: URL? {
        guard let url = Bundle.main.resourceURL?.appendingPathComponent("licences", isDirectory: true),
              FileManager.default.fileExists(atPath: url.path) else { return nil }
        return url
    }

    static var credits: NSAttributedString {
        let centred = NSMutableParagraphStyle()
        centred.alignment = .center
        centred.paragraphSpacing = 6
        let plain: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize), .foregroundColor: NSColor.labelColor, .paragraphStyle: centred]
        let text = NSMutableAttributedString()
        func add(_ words: String, link: URL? = nil) {
            var look = plain
            if let link { look[.link] = link }
            text.append(NSAttributedString(string: words, attributes: look))
        }
        add(tr("Ledgelings' own source code is under the MIT licence. This app has TinyASR by Telegram inside, so the app as a whole is given to you under the GNU General Public License, version 3 or later, with no warranty: you may use, study, share and change it.") + "\n")
        add(tr("Source code"), link: source)
        if let licences { add("  ·  "); add(tr("Licences"), link: licences) }
        add("  ·  "); add("TinyASR", link: URL(string: "https://github.com/dkaraush/tinyasr")!)
        add("  ·  "); add("pixelfx (MIT)", link: URL(string: "https://github.com/patch-gg/pixelfx")!)
        return text
    }

    static func show() {
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
    }
}
