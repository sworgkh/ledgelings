import AppKit
import LedgelingsCore

/// `--paste-check`: does a picked clip really land, not only on the pasteboard? Opens a
/// small window with a text field, puts a line on the pasteboard the way the picker
/// does, presses ⌘V the way the picker does and reads the field. Prints whether
/// Accessibility is granted to this very build, then what landed; puts the pasteboard back.
@MainActor
enum PasteCheck {
    static func run() async -> Bool {
        func log(_ line: String) { FileHandle.standardError.write(Data("paste \(line)\n".utf8)) }
        let trusted = ClipPaster.trusted
        log("accessibility \(trusted ? "granted" : "NOT granted to this build: picking only copies")")
        let before = ClipPaster.saved()
        defer { ClipPaster.restore(before) }
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 360, height: 60), styleMask: [.titled], backing: .buffered, defer: false)
        let field = NSTextField(frame: CGRect(x: 10, y: 15, width: 340, height: 28))
        window.contentView?.addSubview(field)
        window.center()
        // ⌘V reaches a text field through the Edit menu's Paste; a menu-bar app has none of its own.
        let menu = NSMenu(), edit = NSMenuItem(), items = NSMenu(title: "Edit")
        items.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.submenu = items
        menu.addItem(edit)
        let mainMenu = NSApp.mainMenu
        NSApp.mainMenu = menu
        defer { NSApp.mainMenu = mainMenu }
        NSApp.setActivationPolicy(.accessory)
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(field)
        for _ in 0..<20 where !NSApp.isActive { try? await Task.sleep(for: .milliseconds(100)) }
        log("in front: \(NSWorkspace.shared.frontmostApplication?.localizedName ?? "-"), this app active \(NSApp.isActive), field key \(window.isKeyWindow)")
        let line = "Ledgelings paste check \(Int.random(in: 1000...9999))"
        ClipPaster.put(ClipPaster.Item(text: line), plain: true)
        let started = Date()
        let pressed = ClipPaster.pressPaste()
        try? await Task.sleep(for: .milliseconds(300))
        let landed = field.stringValue
        log(String(format: "⌘V %@, field now \"%@\" after %.0f ms", pressed ? "pressed" : "not pressed", landed, Date().timeIntervalSince(started) * 1000))
        window.orderOut(nil)
        let ok = landed == line
        log(ok ? "pasted for real" : "NOT pasted")
        return ok
    }

    /// `--paste-check --ticked`: the picker's own Command + K and Command + Return, for real. Three
    /// entries of a book of its own (a copy, a snippet, a protected snippet, its secret under a keychain
    /// service of its own, removed after) are ticked in a chosen order and pasted with a real ⌘V into a
    /// text box of this app's own; the box must then hold them, joined in that order with the chosen separator.
    static func ticked(settings: AppSettings) async -> Bool {
        func log(_ line: String) { FileHandle.standardError.write(Data("paste \(line)\n".utf8)) }
        log("accessibility \(ClipPaster.trusted ? "granted" : "NOT granted to this build: picking only copies")")
        let before = ClipPaster.saved()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ledgelings-paste-ticked-\(UUID().uuidString)")
        let secrets = Keychain(service: "Ledgelings Snippets paste check")
        let book = ClipBook(directory: folder, secrets: secrets)
        defer {
            for (_, s) in book.snippets.all where s.protected { secrets.set(nil, for: s.secretAccount) }
            try? FileManager.default.removeItem(at: folder)
            ClipPaster.restore(before)
        }
        book.add(Clipboard.Clip(text: "Meeting notes: ship on Friday", copiedAt: Date()), limit: 10, days: 0)
        book.addSnippet(title: "Signature", text: "Best regards, the Ledgelings")
        book.addSnippet(title: "Door code", text: "4821#", protected: true)

        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 420, height: 140), styleMask: [.titled], backing: .buffered, defer: false)
        let box = NSTextView(frame: CGRect(x: 10, y: 10, width: 400, height: 120))
        window.contentView?.addSubview(box)
        window.center()
        let menu = NSMenu(), edit = NSMenuItem(), items = NSMenu(title: "Edit")
        items.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.submenu = items
        menu.addItem(edit)
        let mainMenu = NSApp.mainMenu
        NSApp.mainMenu = menu
        defer { NSApp.mainMenu = mainMenu }
        NSApp.setActivationPolicy(.accessory)
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(box)
        for _ in 0..<20 where !NSApp.isActive { try? await Task.sleep(for: .milliseconds(100)) }

        let picker = ClipPickerController(settings: settings, book: book, watcher: { nil }, editSnippets: {})
        picker.trace = { log("picker: \($0)") }
        picker.askOwner = false          // a script has no finger for Touch ID
        picker.show(.recent)
        picker.model.multiOn = true
        try? await Task.sleep(for: .milliseconds(400))
        let order = ["Door code", "Meeting notes: ship on Friday", "Signature"]
        for name in order {
            guard let row = picker.model.rows.first(where: { ($0.title ?? $0.text) == name }) else { log("no row \(name)"); return false }
            picker.model.selected = row.id
            _ = picker.key(40, [.command])
        }
        _ = picker.key(36, [.command])
        // The picker goes, this window is key again, ⌘V lands 40 ms later.
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(box)
        try? await Task.sleep(for: .milliseconds(600))
        let expected = ["4821#", "Meeting notes: ship on Friday", "Best regards, the Ledgelings"]
            .joined(separator: settings.clipJoinWith.separator(custom: settings.clipJoinCustom))
        let landed = box.string
        log("the box now holds \"\(landed.replacingOccurrences(of: "\n", with: "⏎"))\"")
        window.orderOut(nil)
        try? await Task.sleep(for: .milliseconds(1000))
        let ok = landed == expected
        log(ok ? "ticked ones pasted for real, in turn" : "NOT pasted as expected: \"\(expected.replacingOccurrences(of: "\n", with: "⏎"))\"")
        return ok
    }
}
