import AppKit
import Foundation
import LedgelingsCore
import Testing
@testable import Ledgelings

/// The chosen rectangle resized by its handles and moved with Move, on a session with no windows.
@MainActor
@Suite(.serialized) struct ShotResizeSessionTests {
    let name = "ledgelings-shot-resize-tests"

    final class Secrets: SecretStore, @unchecked Sendable {
        func get(_ account: String) -> String? { nil }
        func set(_ value: String?, for account: String) {}
    }

    func settings() -> (AppSettings, UserDefaults) {
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return (AppSettings(defaults: defaults, keychain: Secrets()), defaults)
    }

    static func flat(_ w: Int, _ h: Int) -> CGImage {
        let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.setFillColor(CGColor(gray: 1, alpha: 1))
        c.fill(CGRect(x: 0, y: 0, width: w, height: h))
        return c.makeImage()!
    }

    /// A 400×300 point 2× screen, a rectangle (50, 50)–(250, 200) dragged on it, a red box near its right edge.
    func session(_ s: AppSettings, done: @escaping (ShotSession.Outcome) -> Void = { _ in }) -> ShotSession {
        let frame = ShotFrame(monitor: Shot.Monitor(frame: CGRect(x: 0, y: 0, width: 400, height: 300), scale: 2), image: Self.flat(800, 600))
        let session = ShotSession(frames: [frame], settings: s, done: done)
        session.startOffscreen(cursor: CGPoint(x: 200, y: 150), toolbar: CGSize(width: 100, height: 40))
        drag(session, CGPoint(x: 50, y: 50), CGPoint(x: 250, y: 200))
        session.act(.tool(.box)); session.act(.colour(0))
        drag(session, CGPoint(x: 200, y: 100), CGPoint(x: 240, y: 150))
        return session
    }

    func drag(_ s: ShotSession, _ a: CGPoint, _ b: CGPoint, shift: Bool = false, option: Bool = false) {
        s.down(a, shift: shift, option: option)
        s.dragged(CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2), shift: shift, option: option)
        s.up(b, shift: shift, option: option)
    }

    /// How many pixels of the picture are the palette's red.
    func reds(_ s: ShotSession) -> Int {
        guard let (image, _) = s.picture(), let data = image.dataProvider?.data, let bytes = CFDataGetBytePtr(data) else { return -1 }
        var n = 0
        for y in 0..<image.height {
            for x in 0..<image.width {
                let at = y * image.bytesPerRow + x * 4
                if bytes[at] == 232, bytes[at + 1] == 59, bytes[at + 2] == 59 { n += 1 }
            }
        }
        return n
    }

    @Test func theSettingsHaveDefaultsSurviveARelaunchAndAreClamped() {
        let (s, defaults) = settings()
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(s.shotHandles && s.shotHandleSize == 10)
        s.shotHandles = false; s.shotHandleSize = 14
        let again = AppSettings(defaults: defaults, keychain: Secrets())
        #expect(!again.shotHandles && again.shotHandleSize == 14)
        defaults.set(99, forKey: "shotHandleSize")
        #expect(AppSettings(defaults: defaults, keychain: Secrets()).shotHandleSize == 16)
        defaults.set(1, forKey: "shotHandleSize")
        #expect(AppSettings(defaults: defaults, keychain: Secrets()).shotHandleSize == 6)
    }

    @Test func aCornerShrinksItTheMarkOutsideIsLeftOutAndComesBack() {
        let (s, defaults) = settings()
        defer { defaults.removePersistentDomain(forName: name) }
        let shot = session(s)
        #expect(shot.model.rect == CGRect(x: 50, y: 50, width: 200, height: 150))
        let marks = shot.model.marks
        #expect(marks.count == 1 && reds(shot) > 0)
        // The bottom-right corner in to (150, 120): the box at x 200–240 falls outside.
        drag(shot, CGPoint(x: 250, y: 50), CGPoint(x: 150, y: 120))
        #expect(shot.model.rect == CGRect(x: 50, y: 120, width: 100, height: 80))
        #expect(shot.model.marks == marks, "the box is kept, where it was")
        #expect(shot.picture()?.0.width == 200 && shot.picture()?.0.height == 160, "the picture is the new area at 2×")
        #expect(reds(shot) == 0, "the box is left out of the picture")
        // The right edge out again, then the bottom one: the box comes back whole.
        drag(shot, CGPoint(x: 150, y: 160), CGPoint(x: 260, y: 160))
        drag(shot, CGPoint(x: 155, y: 120), CGPoint(x: 155, y: 60))
        #expect(shot.model.rect == CGRect(x: 50, y: 60, width: 210, height: 140))
        #expect(reds(shot) > 0)
    }

    @Test func undoAndRedoTakeTheAreaBackAndForth() {
        let (s, defaults) = settings()
        defer { defaults.removePersistentDomain(forName: name) }
        let shot = session(s)
        let first = shot.model.rect
        drag(shot, CGPoint(x: 150, y: 200), CGPoint(x: 150, y: 260))
        #expect(shot.model.rect == CGRect(x: 50, y: 50, width: 200, height: 210), "the top edge up")
        shot.act(.undo)
        #expect(shot.model.rect == first && shot.model.marks.count == 1, "the resize undone, the mark kept")
        shot.act(.redo)
        #expect(shot.model.rect?.height == 210)
        shot.act(.undo); shot.act(.undo)
        #expect(shot.model.marks.isEmpty && shot.model.rect == first, "then the mark")
    }

    @Test func aHandleComesBeforeTheToolAndMoveDragsTheArea() {
        let (s, defaults) = settings()
        defer { defaults.removePersistentDomain(forName: name) }
        let shot = session(s)
        // With the Box tool, a press on a handle resizes: no new box.
        drag(shot, CGPoint(x: 50, y: 125), CGPoint(x: 20, y: 125))
        #expect(shot.model.rect?.minX == 20 && shot.model.marks.count == 1)
        // Move: inside the area it moves it, kept on the screen; outside it does nothing.
        shot.act(.tool(.move))
        let toolbar = shot.toolbarOrigin
        drag(shot, CGPoint(x: 100, y: 100), CGPoint(x: 130, y: 90))
        #expect(shot.model.rect == CGRect(x: 50, y: 40, width: 230, height: 150))
        #expect(shot.toolbarOrigin.x == toolbar.x + 30 && shot.toolbarOrigin.y == toolbar.y, "the toolbar follows along the top")
        drag(shot, CGPoint(x: 100, y: 100), CGPoint(x: 900, y: -900))
        #expect(shot.model.rect == CGRect(x: 170, y: 0, width: 230, height: 150), "kept on its monitor")
        drag(shot, CGPoint(x: 10, y: 290), CGPoint(x: 60, y: 250))
        #expect(shot.model.rect?.minX == 170 && shot.model.marks.count == 1, "outside the area Move does nothing")
        #expect(shot.pointer(at: CGPoint(x: 200, y: 50)) == .hand(grabbing: false))
        #expect(shot.pointer(at: CGPoint(x: 170, y: 150)) == .resize(.topLeft))
        #expect(shot.pointer(at: CGPoint(x: 20, y: 280)) == .crosshair)
    }

    @Test func shiftKeepsTheShapeAndOptionResizesFromTheMiddle() {
        let (s, defaults) = settings()
        defer { defaults.removePersistentDomain(forName: name) }
        let shot = session(s)
        drag(shot, CGPoint(x: 250, y: 50), CGPoint(x: 290, y: 50), shift: true)
        let r = shot.model.rect ?? .zero
        #expect(abs(r.width / r.height - 200.0 / 150.0) < 0.001 && r.width == 240)
        shot.act(.undo)
        drag(shot, CGPoint(x: 250, y: 125), CGPoint(x: 260, y: 125), option: true)
        #expect(shot.model.rect == CGRect(x: 40, y: 50, width: 220, height: 150))
    }

    @Test func withTheHandlesOffAPressOnOneDraws() {
        let (s, defaults) = settings()
        defer { defaults.removePersistentDomain(forName: name) }
        s.shotHandles = false
        let shot = session(s)
        drag(shot, CGPoint(x: 250, y: 50), CGPoint(x: 150, y: 120))
        #expect(shot.model.rect == CGRect(x: 50, y: 50, width: 200, height: 150) && shot.model.marks.count == 2)
        #expect(shot.pointer(at: CGPoint(x: 250, y: 50)) == .crosshair)
    }

    @Test func theResizedAreaIsWhatIsTakenAndRememberedAsTheLastRectangle() throws {
        let (s, defaults) = settings()
        defer { defaults.removePersistentDomain(forName: name) }
        var taken: CGRect?
        let shot = session(s) { outcome in
            if case .taken(_, .rect(let r, _), _, _) = outcome { taken = r }
        }
        drag(shot, CGPoint(x: 50, y: 200), CGPoint(x: 80, y: 180))
        shot.act(.finish(.enter))
        #expect(taken == CGRect(x: 80, y: 50, width: 170, height: 130))
        #expect(Shot.lastArea(Shot.save(try #require(taken)), on: [Shot.Monitor(frame: CGRect(x: 0, y: 0, width: 400, height: 300), scale: 2)]) == taken)
    }

    @Test func noHandlesOnALassoOrAllScreens() {
        let (s, defaults) = settings()
        defer { defaults.removePersistentDomain(forName: name) }
        let shot = session(s)
        shot.act(.mode(.all))
        #expect(!shot.model.canReshape && shot.pointer(at: CGPoint(x: 0, y: 0)) == .crosshair)
    }
}
