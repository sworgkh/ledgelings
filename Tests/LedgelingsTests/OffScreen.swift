import AppKit
import OffScreenGuard
import Testing

/// Tests never draw on the owner's screen.
///
/// The guard (`Tests/OffScreenGuard`) is loaded with this test bundle and watches every window: one
/// about to show on a real monitor is made see-through first (alpha 0, so it still lays out and draws
/// into its backing store but shows nothing and takes no click), and the test that opened it fails,
/// by name. A test that opens a window does one of two things:
///
/// - opens it at `OffScreen.frame(...)`, far outside every monitor, where it draws and nobody sees it;
/// - or, when the app picks the place (a sheet centred on a screen, a window put back where it was
///   left), runs in `.offScreen` (a trait on the suite or test) or `OffScreen.run { }`: the window
///   keeps its place, see-through, and that is expected.
enum OffScreen {
    /// Far left of and below every monitor anyone owns.
    static let origin = CGPoint(x: -40_000, y: -40_000)

    /// A frame of this size where no monitor is.
    static func frame(width: CGFloat, height: CGFloat) -> CGRect {
        CGRect(origin: origin, size: CGSize(width: width, height: height))
    }

    /// Whether a window on a real screen's coordinates is expected here (kept see-through, not a failure).
    @TaskLocal static var expected = false

    /// Runs `body` where windows the app opens on a monitor's coordinates are kept see-through, as expected.
    @MainActor static func run<T>(_ body: () throws -> T) rethrows -> T {
        try $expected.withValue(true, operation: body)
    }
}

/// `@Suite(.offScreen)` / `@Test(.offScreen)`: every window the test opens stays see-through.
struct OffScreenTrait: SuiteTrait, TestTrait, TestScoping {
    var isRecursive: Bool { true }
    func provideScope(for test: Test, testCase: Test.Case?, performing function: @Sendable () async throws -> Void) async throws {
        try await OffScreen.$expected.withValue(true) { try await function() }
    }
}

extension Trait where Self == OffScreenTrait {
    static var offScreen: Self { OffScreenTrait() }
}

/// Called by the guard when a window would have shown on a real monitor.
@objc(LGWindowGuard) final class WindowGuard: NSObject {
    @objc static func windowShown(_ what: String) {
        if OffScreen.expected { return }
        let name = Test.current?.name ?? "a test whose task had ended (shown later, from a queue)"
        FileHandle.standardError.write(Data("offscreen guard: \(name): \(what)\n".utf8))
        Issue.record("""
            A window would have shown on the owner's screen in \(name): \(what). \
            Open it at OffScreen.frame(...) or run it in .offScreen (Tests/LedgelingsTests/OffScreen.swift).
            """)
    }
}
