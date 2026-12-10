import CoreGraphics
import Testing
@testable import LedgelingsCore

/// The chosen rectangle's eight handles: where they are, what a pull does, and its limits.
@Suite struct ShotResizeTests {
    let rect = CGRect(x: 100, y: 100, width: 200, height: 100)
    let screen = CGRect(x: 0, y: 0, width: 600, height: 400)

    @Test func eightHandlesOnTheCornersAndTheEdgesMiddles() {
        #expect(Shot.Handle.allCases.count == 8)
        #expect(Shot.Handle.allCases.filter(\.isCorner).count == 4)
        #expect(Shot.Handle.topLeft.point(on: rect) == CGPoint(x: 100, y: 200))
        #expect(Shot.Handle.top.point(on: rect) == CGPoint(x: 200, y: 200))
        #expect(Shot.Handle.right.point(on: rect) == CGPoint(x: 300, y: 150))
        #expect(Shot.Handle.bottomLeft.point(on: rect) == CGPoint(x: 100, y: 100))
        #expect(Shot.Handle.bottom.square(on: rect, size: 10) == CGRect(x: 195, y: 95, width: 10, height: 10))
    }

    @Test func thePointerFindsTheNearestHandleWithinReach() {
        #expect(Shot.Handle.at(CGPoint(x: 302, y: 98), on: rect, size: 10) == .bottomRight)
        #expect(Shot.Handle.at(CGPoint(x: 200, y: 208), on: rect, size: 10) == .top, "within half the size and 4 points")
        #expect(Shot.Handle.at(CGPoint(x: 200, y: 211), on: rect, size: 10) == nil)
        #expect(Shot.Handle.at(CGPoint(x: 200, y: 150), on: rect, size: 10) == nil, "the middle is no handle")
        // A tiny area: the nearest wins.
        let tiny = CGRect(x: 0, y: 0, width: 8, height: 8)
        #expect(Shot.Handle.at(CGPoint(x: 9, y: 9), on: tiny, size: 10) == .topRight)
    }

    @Test func aCornerResizesBothWaysAndAnEdgeOneWay() {
        #expect(Shot.resized(rect, handle: .bottomRight, by: CGVector(dx: 50, dy: -20), within: screen) == CGRect(x: 100, y: 80, width: 250, height: 120))
        #expect(Shot.resized(rect, handle: .topLeft, by: CGVector(dx: 30, dy: -10), within: screen) == CGRect(x: 130, y: 100, width: 170, height: 90))
        #expect(Shot.resized(rect, handle: .right, by: CGVector(dx: 40, dy: 70), within: screen) == CGRect(x: 100, y: 100, width: 240, height: 100))
        #expect(Shot.resized(rect, handle: .top, by: CGVector(dx: 90, dy: 30), within: screen) == CGRect(x: 100, y: 100, width: 200, height: 130))
    }

    @Test func pastTheOppositeEdgeItStopsAtTheSmallest() {
        let r = Shot.resized(rect, handle: .right, by: CGVector(dx: -500, dy: 0), within: screen)
        #expect(r == CGRect(x: 100, y: 100, width: Shot.minimumSelection, height: 100), "it stops; it never flips")
        let c = Shot.resized(rect, handle: .bottomLeft, by: CGVector(dx: 900, dy: 900), within: screen)
        #expect(c == CGRect(x: 300 - Shot.minimumSelection, y: 200 - Shot.minimumSelection, width: Shot.minimumSelection, height: Shot.minimumSelection))
    }

    @Test func itStaysOnItsMonitor() {
        #expect(Shot.resized(rect, handle: .topRight, by: CGVector(dx: 900, dy: 900), within: screen) == CGRect(x: 100, y: 100, width: 500, height: 300))
        #expect(Shot.resized(rect, handle: .left, by: CGVector(dx: -900, dy: 0), within: screen) == CGRect(x: 0, y: 100, width: 300, height: 100))
        #expect(Shot.moved(rect, by: CGVector(dx: 1000, dy: -1000), within: screen) == CGRect(x: 400, y: 0, width: 200, height: 100))
        #expect(Shot.moved(rect, by: CGVector(dx: 10, dy: 5), within: screen) == CGRect(x: 110, y: 105, width: 200, height: 100))
    }

    @Test func shiftKeepsTheShape() {
        // Pulled further across than down: the width leads, the height follows.
        let r = Shot.resized(rect, handle: .bottomRight, by: CGVector(dx: 100, dy: -10), keepRatio: true, within: screen)
        #expect(r == CGRect(x: 100, y: 50, width: 300, height: 150))
        // An edge handle with ⇧ grows the other side from its middle.
        let e = Shot.resized(rect, handle: .right, by: CGVector(dx: 200, dy: 0), keepRatio: true, within: screen)
        #expect(e == CGRect(x: 100, y: 50, width: 400, height: 200))
        // Kept on the screen: as big as both sides allow, still the same shape.
        let big = Shot.resized(rect, handle: .topRight, by: CGVector(dx: 900, dy: 0), keepRatio: true, within: screen)
        #expect(big.width / big.height == 2 && big.maxX <= 600 && big.maxY <= 400)
    }

    @Test func optionResizesFromTheMiddle() {
        let r = Shot.resized(rect, handle: .right, by: CGVector(dx: 20, dy: 0), fromCentre: true, within: screen)
        #expect(r == CGRect(x: 80, y: 100, width: 240, height: 100))
        let c = Shot.resized(rect, handle: .topLeft, by: CGVector(dx: -10, dy: 10), fromCentre: true, within: screen)
        #expect(c == CGRect(x: 90, y: 90, width: 220, height: 120))
        // The middle stays put even at the screen's edge: it grows only as far as the nearer side allows.
        let edge = Shot.resized(rect, handle: .right, by: CGVector(dx: 900, dy: 0), fromCentre: true, within: screen)
        #expect(edge == CGRect(x: 0, y: 100, width: 400, height: 100))
    }

    @Test func theToolbarSlidesWithTheArea() {
        let origin = CGPoint(x: 100, y: 340)
        let moved = Shot.toolbarFollowing(origin, from: rect, to: rect.offsetBy(dx: 60, dy: -30), screen: screen, width: 200)
        #expect(moved == CGPoint(x: 160, y: 340), "along the top only")
        let far = Shot.toolbarFollowing(origin, from: rect, to: rect.offsetBy(dx: 900, dy: 0), screen: screen, width: 200)
        #expect(far == CGPoint(x: 392, y: 340), "kept on the screen, 8 points in")
    }

    @Test func undoTakesAnyState() {
        struct Step: Equatable, Sendable { var n: Int }
        var history = Shot.History<Step>()
        history.record(Step(n: 1))
        #expect(history.undo(Step(n: 2)) == Step(n: 1))
        #expect(history.redo(Step(n: 1)) == Step(n: 2))
    }

    @Test func theMoveToolHasItsKeyAndADrawnPicture() {
        #expect(Shot.Tool.move.key == "M")
        #expect(Shot.Button(.move) == .move)
        #expect(Shot.Button.move.tooltip().contains("(M)"))
        #expect(!Shot.handleTooltip.isEmpty)
    }
}
