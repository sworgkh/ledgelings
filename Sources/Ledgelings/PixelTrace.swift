import AppKit

/// Prints every view and layer under `root` whose frame lands between two pixels of its screen,
/// and every layer drawn at another scale than its screen's: the causes of soft text.
@MainActor
enum PixelTrace {
    static func report(_ root: NSView, print: (String) -> Void) {
        let scale = root.window?.backingScaleFactor ?? 1
        print("pixel window \(root.window?.frame ?? .zero) scale \(scale) on \(root.window?.screen?.localizedName ?? "?")")
        walk(root, depth: 0, scale: scale, print: print)
    }

    /// Every scroll view under `root`: where it is scrolled to, on which screen, and whether that is a whole pixel.
    static func scrolls(in root: NSView) -> [(text: String, sharp: Bool, topHidden: CGFloat)] {
        let scale = root.window?.backingScaleFactor ?? 1
        let screen = root.window?.screen?.localizedName ?? "no screen"
        var found: [(String, Bool, CGFloat)] = []
        func walk(_ view: NSView) {
            if let scroll = view as? NSScrollView, let doc = scroll.documentView {
                let o = scroll.contentView.bounds.origin
                let sharp = !off(o.x, scale) && !off(o.y, scale)
                // How much of the list's top is scrolled out of sight.
                let visible = scroll.documentVisibleRect
                let hidden = doc.isFlipped ? visible.minY - doc.bounds.minY : doc.bounds.maxY - visible.maxY
                found.append((String(format: "list %.0f×%.0f scrolled to (%.2f, %.2f) on %@ at %.0f×: %@, top hidden %.2f", scroll.frame.width, scroll.frame.height,
                                     o.x, o.y, screen, scale, sharp ? "whole pixels" : "BETWEEN PIXELS (rows soft)", hidden), sharp, hidden))
            }
            view.subviews.forEach(walk)
        }
        walk(root)
        return found
    }

    private static func off(_ v: CGFloat, _ scale: CGFloat) -> Bool { abs(v * scale - (v * scale).rounded()) > 0.01 }

    private static func walk(_ view: NSView, depth: Int, scale: CGFloat, print: (String) -> Void) {
        let inWindow = view.convert(view.bounds, to: nil)
        let name = String(describing: type(of: view))
        var notes: [String] = []
        if off(inWindow.minX, scale) || off(inWindow.minY, scale) { notes.append("FRACTIONAL origin") }
        if let clip = view as? NSClipView { notes.append("scroll \(clip.bounds.origin)") }
        if let layer = view.layer {
            if layer.contentsScale != scale { notes.append("LAYER SCALE \(layer.contentsScale)") }
            if layer.shouldRasterize { notes.append("RASTERIZED at \(layer.rasterizationScale)") }
            if !layer.affineTransform().isIdentity || !CATransform3DIsIdentity(layer.transform) { notes.append("TRANSFORM \(layer.affineTransform())") }
            sublayers(layer, depth: depth + 1, scale: scale, view: view, print: print)
        }
        print(String(repeating: "  ", count: depth) + "\(name) \(fmt(inWindow)) \(notes.joined(separator: ", "))")
        for sub in view.subviews { walk(sub, depth: depth + 1, scale: scale, print: print) }
    }

    private static func sublayers(_ layer: CALayer, depth: Int, scale: CGFloat, view: NSView, print: (String) -> Void) {
        for sub in layer.sublayers ?? [] where sub.delegate as? NSView == nil {
            let inWindow = view.convert(sub.convert(sub.bounds, to: view.layer), to: nil)
            var notes: [String] = []
            if off(inWindow.minX, scale) || off(inWindow.minY, scale) { notes.append("FRACTIONAL origin") }
            if sub.contentsScale != scale { notes.append("LAYER SCALE \(sub.contentsScale)") }
            if sub.shouldRasterize { notes.append("RASTERIZED at \(sub.rasterizationScale)") }
            if !notes.isEmpty || depth < 12 {
                print(String(repeating: "  ", count: depth) + "· \(type(of: sub)) \(fmt(inWindow)) \(notes.joined(separator: ", "))")
            }
            sublayers(sub, depth: depth + 1, scale: scale, view: view, print: print)
        }
    }

    private static func fmt(_ r: CGRect) -> String {
        String(format: "(%.2f, %.2f, %.2f×%.2f)", r.minX, r.minY, r.width, r.height)
    }

    /// Draws the live layer tree of `view` (each layer at its real position, fractions and all, as the
    /// window server would) cut to `rect` (window points, y up) at the window's scale, into a PNG.
    static func renderLayers(_ view: NSView, rect: CGRect, to url: URL) {
        guard let layer = view.layer else { return }
        let scale = view.window?.backingScaleFactor ?? 1
        let w = Int(rect.width * scale), h = Int(rect.height * scale)
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        ctx.scaleBy(x: scale, y: scale)
        ctx.translateBy(x: -rect.minX, y: -rect.minY)
        if view.isFlipped { ctx.translateBy(x: 0, y: view.bounds.height); ctx.scaleBy(x: 1, y: -1) }
        layer.render(in: ctx)
        guard let image = ctx.makeImage() else { return }
        let rep = NSBitmapImageRep(cgImage: image)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }
}
