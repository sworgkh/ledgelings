import AppKit
import LedgelingsCore
import SwiftUI
import Testing
@testable import Ledgelings

/// The clipboard picker opens with its list at the top, the first group's heading in full.
/// The unfold (a scale from 6% to 100%) once left the list 1 to 9 points down, cutting the heading.
/// Drawn in a window far off every screen: nothing opens in front of the owner.
@MainActor
struct ClipPickerOpeningTests {
    final class Secrets: SecretStore, @unchecked Sendable {
        func get(_ account: String) -> String? { nil }
        func set(_ value: String?, for account: String) {}
    }

    @Test func theListOpensAtItsTopAfterTheUnfold() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("picker-opening-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let clips = ClipBook(directory: dir, secrets: Secrets())
        let now = Date()
        for i in 0..<120 { clips.add(Clipboard.Clip(text: "copy number \(i) with some words", copiedAt: now.addingTimeInterval(Double(i))), limit: 500, days: 0) }
        let folder = clips.addFolder("Git")
        for i in 0..<30 { clips.addSnippet(title: "#snippet\(i)", text: "#snippet\(i)", to: folder) }

        let size = CGSize(width: 1000, height: 800)
        let model = ClipPickerModel()
        model.source = { (clips.history, clips.snippets) }
        model.first = .snippets
        model.paper = CGRect(x: 200, y: 150, width: ClipPickerController.size.width, height: ClipPickerController.size.height)
        model.room = size
        model.refresh(selectFirst: true)
        model.unfolded = false

        let window = NSWindow(contentRect: CGRect(origin: CGPoint(x: -30_000, y: -30_000), size: size), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let hosting = NSHostingView(rootView: ClipPickerView(model: model))
        hosting.frame = CGRect(origin: .zero, size: size)
        window.contentView = hosting
        window.orderFrontRegardless()
        defer { window.close() }
        #expect(!NSScreen.screens.contains { $0.frame.intersects(window.frame) }, "off every screen")

        try await Task.sleep(for: .seconds(0.3))
        model.unfold(seconds: 0.25)
        // Not a fixed wait: with the whole suite running the main thread is starved and the unfold ends
        // late, a layout pass seconds apart. The list must reach its top, on whole pixels, and stay there
        // half a second; without the fix it comes to rest scrolled down and never does.
        let deadline = Date().addingTimeInterval(30)
        while model.settled == 0, Date() < deadline { try await Task.sleep(for: .seconds(0.05)) }
        #expect(model.settled > 0, "the unfold ended")
        var list = try #require(PixelTrace.scrolls(in: hosting).first)
        var held: Date?
        while Date() < deadline {
            list = try #require(PixelTrace.scrolls(in: hosting).first)
            if list.topHidden == 0 && list.sharp {
                if Date().timeIntervalSince(held ?? Date()) >= 0.5 { break }
                held = held ?? Date()
            } else { held = nil }
            try await Task.sleep(for: .seconds(0.05))
        }
        #expect(list.topHidden == 0, "\(list.text)")
        #expect(list.sharp, "\(list.text)")
    }
}
