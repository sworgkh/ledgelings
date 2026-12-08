import AppKit
import LedgelingsCore

/// The Stop button, drawn on the overlay while an activity runs (`Activities`):
/// a small stop sign in the bottom-right corner of the monitor the activity is on,
/// above the Dock, clear of the creatures walking along the floor and the wall, and
/// clear of a score board. The only part of the overlay a click lands on outside the
/// creatures; the click stops the activity. Hovering it shows its tag over it, drawn
/// here: the system's tooltips open under the overlay.
extension Colony {
    /// Screen points per pixel of the button, as the score board's letters: the 12-pixel sign is 24 points.
    static let stopButtonScale: CGFloat = 2

    /// The shortcut in words, or nil while it is off.
    var stopShortcutSpoken: String? {
        settings.stopActivityShortcutEnabled ? GlobalShortcut.spoken(settings.stopActivityShortcut) : nil
    }

    /// Points the tallest creature stands: the button keeps this far in from the floor and the wall.
    var stopButtonClearance: CGFloat { atlas.bodyHalfSize * 2 * CGFloat(sizes.max() ?? 1) }

    /// The button as it stands now: where (global points), on which overlay, and whether the
    /// pointer is on it. Nil while nothing runs or the button is switched off.
    func stopButton() -> StopButtonSnapshot? {
        guard settings.stopButtonShown, Activities.shared.isRunning, !overlays.isEmpty else { return nil }
        let words = StopButton.tag(spokenShortcut: stopShortcutSpoken)
        if stopButtonImages?.tagText != words {
            stopButtonImages = (words, StopButtonPainter.button(hovered: false), StopButtonPainter.button(hovered: true), StopButtonPainter.tag(words))
        }
        guard let images = stopButtonImages, let plain = images.plain else { return nil }
        let k = activityOverlay()
        let display = overlays[k].display
        let scale = Self.stopButtonScale
        let size = CGSize(width: CGFloat(plain.width) * scale, height: CGFloat(plain.height) * scale)
        let boards = playProps().compactMap { prop -> CGRect? in
            guard let s = prop.size else { return nil }
            let w = s.width * prop.scale, h = s.height * prop.scale
            return CGRect(x: prop.position.x - w / 2, y: prop.position.y - h / 2, width: w, height: h)
        }
        let frame = StopButton.frame(size: size, on: display.frame, bottomInset: display.bottomInset, clearance: stopButtonClearance, avoiding: boards)
        let hovered = stopButtonHovered
        var tag: (image: CGImage, frame: CGRect)?
        if hovered, let t = images.tag {
            // Over the button, its right edge with the button's, as the screen's corner leaves no room beside it.
            let w = CGFloat(t.width) * scale, h = CGFloat(t.height) * scale
            tag = (t, CGRect(x: max(display.frame.minX, frame.maxX - w), y: frame.maxY + 6, width: w, height: h))
        }
        return StopButtonSnapshot(overlay: k, image: hovered ? images.hovered : plain, frame: frame, tag: tag)
    }

    /// The overlay of the monitor the activity is on: the players' for a game or a surf,
    /// the water's for a dive (its first pool, when it covers every monitor), else the first.
    func activityOverlay() -> Int {
        var at: CGPoint?
        if let play, let first = play.players.first, creatures.indices.contains(first) { at = creatures[first].position }
        else if let pool = dive?.model.pools.first { at = CGPoint(x: pool.midX, y: pool.midY) }
        guard let at else { return 0 }
        return overlays.firstIndex { $0.display.frame.contains(at) } ?? 0
    }

    /// Whether `point` (global) is on the Stop button.
    func onStopButton(_ point: CGPoint) -> Bool { stopButton()?.frame.contains(point) == true }

    /// A click on the Stop button: whatever runs stops, as the shortcut does.
    func pressStopButton() {
        let stopped = Activities.shared.stopAll(why: "the Stop button")
        trace?("stop button pressed: \(stopped.isEmpty ? "nothing running" : stopped.map(\.rawValue).joined(separator: ", "))")
        stopButtonHovered = false
    }
}

/// The button for one frame, in global points.
struct StopButtonSnapshot {
    var overlay: Int
    var image: CGImage?
    var frame: CGRect
    var tag: (image: CGImage, frame: CGRect)?
}

/// The Stop button and its tag drawn in pixels, in the game's style. The button is the
/// stop sign alone, no plate, a step lighter under the pointer; the tag is a flat plate
/// with a 1-pixel dark outline, a light line along the top and left, a shade line along
/// the bottom and right, and the words.
enum StopButtonPainter {
    typealias RGB = (UInt8, UInt8, UInt8)
    /// The tag's plate: the score board's dark blue.
    static let plate: RGB = (46, 50, 74)
    static let ink: RGB = (250, 240, 214)
    static let signColours: [Swift.Character: RGB] = [
        "o": (70, 16, 20), "l": (238, 110, 100), "r": (204, 46, 40), "s": (150, 30, 28), "w": (255, 250, 240),
    ]
    /// Under the pointer: the red brighter, the outline and the white as they were.
    static let signHovered: [Swift.Character: RGB] = [
        "o": (70, 16, 20), "l": (250, 150, 140), "r": (232, 72, 62), "s": (180, 44, 40), "w": (255, 250, 240),
    ]

    /// The stop sign, 12 pixels square, transparent round its stepped corners.
    static func button(hovered: Bool) -> CGImage? {
        let sign = StopButton.icon, w = sign.map(\.count).max() ?? 0, h = sign.count
        guard w > 0, let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                         space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.interpolationQuality = .none
        ctx.setShouldAntialias(false)
        let colours = hovered ? signHovered : signColours
        for (row, line) in sign.enumerated() {
            for (x, c) in line.enumerated() {
                guard let colour = colours[c] else { continue }
                fill(ctx, x: x, y: row, h: h, colour)
            }
        }
        return ctx.makeImage()
    }

    /// The tag: the words on the plate.
    static func tag(_ text: String) -> CGImage? {
        PixelText.image(text, PixelText.Style(ink: ink, plate: plate, size: 9))
    }

    private static func fill(_ ctx: CGContext, x: Int, y: Int, h: Int, _ c: RGB) {
        ctx.setFillColor(CGColor(srgbRed: CGFloat(c.0) / 255, green: CGFloat(c.1) / 255, blue: CGFloat(c.2) / 255, alpha: 1))
        ctx.fill(CGRect(x: x, y: h - 1 - y, width: 1, height: 1))
    }
}
