import AppKit
import SwiftUI
import Testing
@testable import Ledgelings

/// A list on the paper scrolls only to whole screen pixels: SwiftUI stopped it between two
/// (0.2 across, 7.8 down), and the clipboard picker's rows came out soft on a 1× monitor.
@MainActor
struct SharpListTests {
    @Test func aScrollIsRoundedToTheScreensPixels() {
        typealias Snap = PixelScrollSnap.SnapView
        #expect(Snap.snapped(CGPoint(x: 0.2, y: 7.8), scale: 1) == CGPoint(x: 0, y: 8))
        #expect(Snap.snapped(CGPoint(x: 0.2, y: 7.8), scale: 2) == CGPoint(x: 0, y: 8))
        #expect(Snap.snapped(CGPoint(x: 0.3, y: 7.3), scale: 2) == CGPoint(x: 0.5, y: 7.5))
        #expect(Snap.snapped(CGPoint(x: 0, y: 7.5), scale: 2) == nil)
        #expect(Snap.snapped(CGPoint(x: 0, y: 12), scale: 1) == nil)
    }

    /// The real thing: a SwiftUI list in a window, left between two pixels, is on whole ones once at rest.
    @Test func aListLeftBetweenPixelsSettlesOnThem() async throws {
        let list = ScrollView {
            LazyVStack(alignment: .leading, spacing: 2) {
                ForEach(0..<200, id: \.self) { Text("row \($0)").font(Pixel.Font.body).frame(height: 36) }
            }
            .padding(Pixel.px * 2)
            .snapsScrollToPixels()
        }
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 300, height: 300), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let hosting = NSHostingView(rootView: list)
        hosting.frame = CGRect(x: 0, y: 0, width: 300, height: 300)
        window.contentView = hosting
        window.orderBack(nil)
        defer { window.close() }
        try await Task.sleep(for: .seconds(0.3))
        let clip = try #require(Self.clip(in: hosting))
        // `scroll(to:)` is the way SwiftUI scrolls, and the one AppKit does not round.
        clip.scroll(to: CGPoint(x: 0.2, y: 107.8))
        #expect(clip.bounds.origin == CGPoint(x: 0.2, y: 107.8), "left between two pixels")
        try await Task.sleep(for: .seconds(PixelScrollSnap.SnapView.rest + 0.3))
        let scale = window.backingScaleFactor
        let origin = clip.bounds.origin
        #expect((origin.x * scale).rounded() == origin.x * scale, "x \(origin.x) at \(scale)×")
        #expect((origin.y * scale).rounded() == origin.y * scale, "y \(origin.y) at \(scale)×")
        #expect(abs(origin.y - 107.8) <= 0.5, "it moved only to the nearest pixel, not elsewhere: \(origin.y)")
    }

    private static func clip(in view: NSView) -> NSClipView? {
        if let clip = view as? NSClipView { return clip }
        return view.subviews.lazy.compactMap { clip(in: $0) }.first
    }
}
