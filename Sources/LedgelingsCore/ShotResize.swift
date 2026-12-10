import Foundation

extension Shot {
    /// The smallest a selection can be resized to, either way, in points. A handle
    /// dragged past the opposite edge stops here: the selection never turns inside out.
    public static let minimumSelection: CGFloat = 8
    /// The handles' side, in points.
    public static let handleSizeRange = 6...16
    public static let defaultHandleSize = 10

    /// What resting on a handle says.
    public static var handleTooltip: String { tr("Drag to resize (⇧ keeps its shape, ⌥ from the middle)") }

    /// The eight handles on a chosen rectangle: four corners and the middle of each edge.
    public enum Handle: String, CaseIterable, Sendable {
        case topLeft, top, topRight, right, bottomRight, bottom, bottomLeft, left

        /// Which way it pulls across: -1 the left edge, 1 the right one, 0 neither.
        public var x: Int {
            switch self {
            case .topLeft, .left, .bottomLeft: -1
            case .top, .bottom: 0
            case .topRight, .right, .bottomRight: 1
            }
        }

        /// Which way it pulls up and down (y up): 1 the top edge, -1 the bottom one, 0 neither.
        public var y: Int {
            switch self {
            case .topLeft, .top, .topRight: 1
            case .left, .right: 0
            case .bottomLeft, .bottom, .bottomRight: -1
            }
        }

        public var isCorner: Bool { x != 0 && y != 0 }

        /// Where it sits on `rect`.
        public func point(on rect: CGRect) -> CGPoint {
            CGPoint(x: x < 0 ? rect.minX : x > 0 ? rect.maxX : rect.midX,
                    y: y < 0 ? rect.minY : y > 0 ? rect.maxY : rect.midY)
        }

        /// Its square on `rect`, `size` points a side, on whole points.
        public func square(on rect: CGRect, size: CGFloat) -> CGRect {
            let p = point(on: rect)
            return CGRect(x: (p.x - size / 2).rounded(), y: (p.y - size / 2).rounded(), width: size, height: size)
        }

        /// The handle under `p`: within `size / 2 + 4` points of one either way, the nearest.
        public static func at(_ p: CGPoint, on rect: CGRect, size: CGFloat) -> Handle? {
            let reach = size / 2 + 4
            func gap(_ h: Handle) -> CGFloat {
                let q = h.point(on: rect)
                return max(abs(q.x - p.x), abs(q.y - p.y))
            }
            return allCases.filter { gap($0) <= reach }.min { gap($0) < gap($1) }
        }
    }

    /// `rect` with `handle` pulled `by` points, kept inside `bounds` and no smaller than
    /// `minimum` either way. `keepRatio` (⇧) keeps its shape; `fromCentre` (⌥) moves
    /// the opposite edges as well, its middle staying put. Past the opposite edge it stops.
    public static func resized(_ rect: CGRect, handle: Handle, by delta: CGVector, keepRatio: Bool = false, fromCentre: Bool = false,
                               within bounds: CGRect, minimum: CGFloat = minimumSelection) -> CGRect {
        guard rect.width > 0, rect.height > 0 else { return rect }
        // Each side: the factor the pull asks for, and the most and least it can be.
        struct Axis { var pull: Int; var low: CGFloat; var high: CGFloat; var size: CGFloat; var ask: CGFloat; var lo: CGFloat; var hi: CGFloat }
        func axis(pull: Int, low: CGFloat, high: CGFloat, delta: CGFloat, boundLow: CGFloat, boundHigh: CGFloat, centred: Bool) -> Axis {
            let size = high - low
            let grow = CGFloat(pull) * delta * (fromCentre ? 2 : 1)
            let room: CGFloat
            if centred {
                let middle = (low + high) / 2
                room = 2 * min(middle - boundLow, boundHigh - middle)
            } else {
                room = pull > 0 ? boundHigh - low : high - boundLow
            }
            let lo = min(minimum, size) / size, hi = max(room, minimum) / size
            return Axis(pull: pull, low: low, high: high, size: size, ask: (size + grow) / size, lo: lo, hi: max(hi, lo))
        }
        // An edge handle with ⇧ grows the other side from its middle.
        let xCentred = fromCentre || handle.x == 0, yCentred = fromCentre || handle.y == 0
        let ax = axis(pull: handle.x, low: rect.minX, high: rect.maxX, delta: delta.dx, boundLow: bounds.minX, boundHigh: bounds.maxX, centred: xCentred)
        let ay = axis(pull: handle.y, low: rect.minY, high: rect.maxY, delta: delta.dy, boundLow: bounds.minY, boundHigh: bounds.maxY, centred: yCentred)
        var kx: CGFloat, ky: CGFloat
        if keepRatio {
            // The side pulled further leads; an edge handle leads with its own side.
            var k: CGFloat
            if handle.x == 0 { k = ay.ask } else if handle.y == 0 { k = ax.ask } else {
                k = abs(ax.ask - 1) >= abs(ay.ask - 1) ? ax.ask : ay.ask
            }
            k = min(max(k, max(ax.lo, ay.lo)), min(ax.hi, ay.hi))
            kx = k; ky = k
        } else {
            kx = handle.x == 0 ? 1 : min(max(ax.ask, ax.lo), ax.hi)
            ky = handle.y == 0 ? 1 : min(max(ay.ask, ay.lo), ay.hi)
        }
        func span(_ a: Axis, _ k: CGFloat, centred: Bool) -> (CGFloat, CGFloat) {
            let size = a.size * k
            if a.pull == 0 && !keepRatio { return (a.low, a.high) }
            if centred { let middle = (a.low + a.high) / 2; return (middle - size / 2, middle + size / 2) }
            return a.pull > 0 ? (a.low, a.low + size) : (a.high - size, a.high)
        }
        // On a 64th of a point: no float dust from the factors (a 2× screen's half points stay).
        func even(_ v: CGFloat) -> CGFloat { (v * 64).rounded() / 64 }
        let (x0, x1) = span(ax, kx, centred: xCentred), (y0, y1) = span(ay, ky, centred: yCentred)
        return CGRect(x: even(x0), y: even(y0), width: even(x1) - even(x0), height: even(y1) - even(y0))
    }

    /// `rect` moved `by` points, kept wholly inside `bounds`.
    public static func moved(_ rect: CGRect, by delta: CGVector, within bounds: CGRect) -> CGRect {
        let x = min(max(rect.minX + delta.dx, bounds.minX), bounds.maxX - rect.width)
        let y = min(max(rect.minY + delta.dy, bounds.minY), bounds.maxY - rect.height)
        return CGRect(x: x, y: y, width: rect.width, height: rect.height)
    }

    /// Where the toolbar goes once the selection has moved from `old` to `new`: as far
    /// along the top of `screen` as the selection's middle went, kept on the screen.
    public static func toolbarFollowing(_ origin: CGPoint, from old: CGRect, to new: CGRect, screen: CGRect, width: CGFloat) -> CGPoint {
        let x = min(max(origin.x + new.midX - old.midX, screen.minX + 8), screen.maxX - width - 8)
        return CGPoint(x: x.rounded(), y: origin.y)
    }
}
