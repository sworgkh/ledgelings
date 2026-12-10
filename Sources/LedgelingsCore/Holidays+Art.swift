import Foundation

/// The props' pixels, in Blocky's style (square pixels, flat fill, a 1-pixel dark-tint outline, a light line
/// top-left, a shade line bottom-right, no curves).
extension Holidays {
    public typealias Art = Weather.Art

    // MARK: The hanukkiah

    /// 30 × 26: eight candles in a row, four each side, and the shamash raised in the middle on its own post.
    public static let hanukkiahSize = (w: 30, h: 26)
    /// The left column of each candle, 2 pixels wide, from the RIGHT: candle 0 is the rightmost, as candles are
    /// added from the right.
    public static let candleColumns = [27, 24, 21, 18, 10, 7, 4, 1]
    public static let shamashColumn = 14
    /// The top row of a candle's flame (3 rows), of an ordinary candle and of the shamash.
    static let flameTop = 4, shamashFlameTop = 0

    /// What is drawn on the hanukkiah: whether the shamash burns, which candles burn, and the flicker's step.
    public struct Flames: Equatable, Sendable {
        public var shamash: Bool
        public var candles: Set<Int>
        public var step: Int
        public init(shamash: Bool = false, candles: Set<Int> = [], step: Int = 0) {
            self.shamash = shamash; self.candles = candles; self.step = step
        }
        /// Night `n`'s candles all burning, with the shamash.
        public static func night(_ n: Int, step: Int = 0) -> Flames {
            Flames(shamash: n > 0, candles: Set(0..<max(0, min(8, n))), step: step)
        }
        public static let dark = Flames()
    }

    public static func hanukkiah(_ flames: Flames = .dark) -> Art {
        let gold = FX.hex("#e0a72c"), wax = FX.hex("#cfe3ff"), waxShade = FX.hex("#8fb1e0"), wick = FX.hex("#3a2a1e")
        var a = Art(w: hanukkiahSize.w, h: hanukkiahSize.h)
        func rect(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int, _ c: FXColor) {
            for y in y0...y1 { for x in x0...x1 { a.set(x, y, c) } }
        }
        // The metal: cups, the arm, the shamash's post, the stem and a stepped foot.
        for x in candleColumns { rect(x - 1, 13, x + 2, 13, gold) }
        rect(0, 14, 29, 16, gold)
        rect(shamashColumn - 1, 9, shamashColumn + 2, 9, gold)
        rect(shamashColumn, 10, shamashColumn + 1, 13, gold)
        rect(13, 17, 16, 21, gold)
        rect(9, 22, 20, 23, gold)
        rect(6, 24, 23, 25, gold)
        a.shapeUp(fill: gold)
        // The candles: the left column lit, the right in shade, a dark wick on top.
        func candle(_ x: Int, top: Int, burning: Bool, phase: Int) {
            rect(x, top + 3, x, top + 8, wax)
            rect(x + 1, top + 3, x + 1, top + 8, waxShade)
            if burning { flame(x, top: top, phase: phase) } else { a.set(x, top + 2, wick) }
        }
        func flame(_ x: Int, top: Int, phase: Int) {
            let outer = FX.hex("#f08a24"), inner = FX.hex("#ffe36b"), tip = FX.hex("#fff6c8")
            // Three looks in pixel steps: leaning left, standing tall, ducking low.
            switch phase % 3 {
            case 0:
                a.set(x, top, tip); a.set(x, top + 1, inner); a.set(x + 1, top + 1, outer); a.set(x, top + 2, outer); a.set(x + 1, top + 2, outer)
            case 1:
                a.set(x + 1, top, tip); a.set(x, top + 1, outer); a.set(x + 1, top + 1, inner); a.set(x, top + 2, outer); a.set(x + 1, top + 2, outer)
            default:
                a.set(x, top + 1, tip); a.set(x + 1, top + 1, inner); a.set(x, top + 2, outer); a.set(x + 1, top + 2, outer)
            }
        }
        for (i, x) in candleColumns.enumerated() {
            candle(x, top: flameTop, burning: flames.candles.contains(i), phase: flames.step + i * 2)
        }
        candle(shamashColumn, top: shamashFlameTop, burning: flames.shamash, phase: flames.step + 1)
        return a
    }

    // MARK: The tree

    /// 23 × 30: a star, three stepped tiers of green, a trunk, and room under the branches for presents.
    public static let treeSize = (w: 23, h: 30)
    /// Where the bulbs hang, by colour slot (0 red, 1 yellow, 2 blue, 3 pink).
    static let bulbs: [(x: Int, y: Int, colour: Int)] = [
        (11, 8, 0), (9, 11, 2), (13, 11, 1),
        (7, 14, 1), (11, 15, 3), (15, 14, 0),
        (6, 19, 3), (9, 20, 0), (13, 20, 2), (16, 19, 1),
        (3, 23, 2), (7, 24, 1), (11, 23, 0), (15, 24, 3), (19, 23, 2),
    ]

    /// What the tree wears: how dressed it is (0 bare, 1 lights, 2 lights and the star), whether the lights are
    /// on, the twinkle's step, and presents.
    public struct Dress: Equatable, Sendable {
        public var stage: Int
        public var lightsOn: Bool
        public var step: Int
        public var presents: Bool
        public init(stage: Int = 2, lightsOn: Bool = false, step: Int = 0, presents: Bool = false) {
            self.stage = stage; self.lightsOn = lightsOn; self.step = step; self.presents = presents
        }
    }

    public static func tree(_ dress: Dress = Dress()) -> Art {
        let green = FX.hex("#2f9e4a"), trunk = FX.hex("#8a5a32"), star = FX.hex("#ffd84a")
        var a = Art(w: treeSize.w, h: treeSize.h)
        let c = 11
        // Three tiers, each a stack of rows growing a pixel each side per row: steps, never a slope.
        func tier(_ top: Int, _ rows: Int, _ startHalf: Int) {
            for r in 0..<rows { let half = startHalf + r; for x in (c - half)...(c + half) { a.set(x, top + r, green) } }
        }
        tier(5, 6, 0)
        tier(10, 7, 2)
        tier(16, 9, 3)
        a.shapeUp(fill: green)
        var t = Art(w: a.w, h: a.h)
        for y in 25..<29 { for x in (c - 1)...(c + 1) { t.set(x, y, trunk) } }
        t.shapeUp(fill: trunk)
        for i in t.pixels.indices where t.pixels[i] != 0 { a.pixels[i] = t.pixels[i] }
        if dress.stage >= 1 {
            let lit: [FXColor] = [FX.hex("#ff4a4a"), FX.hex("#ffe14a"), FX.hex("#4ab4ff"), FX.hex("#ff7ad9")]
            for (k, b) in bulbs.enumerated() {
                // Twinkling: each bulb skips one step in three, at its own place in the round.
                let on = dress.lightsOn && (k + dress.step) % 3 != 0
                a.set(b.x, b.y, on ? lit[b.colour] : FX.scale(lit[b.colour], 0.45))
            }
        }
        if dress.stage >= 2 {
            var s = Art(w: a.w, h: a.h)
            s.set(c, 0, star)
            for x in (c - 1)...(c + 1) { s.set(x, 1, star) }
            for x in (c - 2)...(c + 2) { s.set(x, 2, star) }
            for x in (c - 1)...(c + 1) { s.set(x, 3, star) }
            s.set(c - 1, 4, star); s.set(c + 1, 4, star)
            let shine = dress.lightsOn && dress.step % 2 == 0 ? FX.hex("#fff6c8") : FX.hex("#ffeb8a")
            for i in s.pixels.indices where s.pixels[i] != 0 { a.pixels[i] = s.pixels[i] }
            a.set(c, 2, shine)
        }
        if dress.presents {
            present(&a, x: 3, y: 25, w: 5, h: 5, box: FX.hex("#d8343a"), ribbon: FX.hex("#ffd84a"))
            present(&a, x: 15, y: 26, w: 4, h: 4, box: FX.hex("#3a7bd8"), ribbon: FX.hex("#f4f8ff"))
            present(&a, x: 19, y: 27, w: 3, h: 3, box: FX.hex("#9a4ad8"), ribbon: FX.hex("#ffd84a"))
        }
        return a
    }

    /// A present: a box with a ribbon cross, outlined like everything else.
    static func present(_ a: inout Art, x: Int, y: Int, w: Int, h: Int, box: FXColor, ribbon: FXColor) {
        var p = Art(w: a.w, h: a.h)
        for yy in y..<(y + h) { for xx in x..<(x + w) { p.set(xx, yy, box) } }
        p.shapeUp(fill: box)
        for i in p.pixels.indices where p.pixels[i] != 0 { a.pixels[i] = p.pixels[i] }
        let mx = x + w / 2
        for yy in y..<(y + h) { a.set(mx, yy, ribbon) }
        if h > 3 { for xx in (x + 1)..<(x + w - 1) { a.set(xx, y + h / 2, ribbon) } }
    }

    /// A prop's picture for a menu or a page.
    public static func icon(_ prop: Prop) -> Art {
        prop == .hanukkiah ? hanukkiah(.night(8)) : tree(Dress(lightsOn: true))
    }
}
