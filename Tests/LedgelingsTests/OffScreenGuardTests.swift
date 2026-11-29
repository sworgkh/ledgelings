import AppKit
import OffScreenGuard
import Testing

/// The guard that keeps every test off the owner's screen (OffScreen.swift) is loaded and does its job.
@MainActor
struct OffScreenGuardTests {
    /// A monitor is attached (a headless runner has none, and nothing to show a window on).
    nonisolated private static var hasAScreen: Bool {
        var count: UInt32 = 0
        return CGGetActiveDisplayList(0, nil, &count) == .success && count > 0
    }

    private func window(at frame: CGRect) -> NSWindow {
        let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        return window
    }

    private var onAMonitor: CGRect {
        let screen = NSScreen.screens[0].frame
        return CGRect(x: screen.midX - 100, y: screen.midY - 100, width: 200, height: 200)
    }

    @Test func theGuardIsLoadedWithTheTests() {
        #expect(LGOffScreenGuardInstalled())
    }

    @Test(.enabled(if: hasAScreen))
    func aWindowOpenedOnAMonitorFailsItsTestByNameAndShowsNothing() {
        let window = window(at: onAMonitor)
        defer { window.close() }
        withKnownIssue {
            window.orderFront(nil)
        } matching: { issue in
            String(describing: issue).contains("aWindowOpenedOnAMonitorFailsItsTestByNameAndShowsNothing")
        }
        #expect(window.isVisible && window.alphaValue == 0, "see-through before it ever reached the screen")
        withKnownIssue {
            window.alphaValue = 1
        }
        #expect(window.alphaValue == 0, "and it cannot be made opaque there")
    }

    @Test(.enabled(if: hasAScreen))
    func aWindowMovedOntoAMonitorIsCaughtToo() {
        let window = window(at: OffScreen.frame(width: 200, height: 200))
        defer { window.close() }
        window.orderFront(nil)
        #expect(window.alphaValue == 1, "nobody sees it out there")
        withKnownIssue {
            window.setFrame(onAMonitor, display: true)
        }
        #expect(window.alphaValue == 0)
    }

    @Test(.enabled(if: hasAScreen))
    func inOffScreenAWindowOnAMonitorIsExpectedAndStaysSeeThrough() {
        let window = window(at: onAMonitor)
        defer { window.close() }
        OffScreen.run { window.makeKeyAndOrderFront(nil) }
        #expect(window.isVisible && window.alphaValue == 0, "shows nothing")
        #expect(window.frame.intersects(onAMonitor), "and keeps its place: \(window.frame)")
    }

    @Test func aWindowOutsideEveryMonitorDrawsAsUsual() {
        let window = window(at: OffScreen.frame(width: 200, height: 200))
        defer { window.close() }
        window.orderFront(nil)
        #expect(window.isVisible && window.alphaValue == 1)
        #expect(!NSScreen.screens.contains { $0.frame.intersects(window.frame) })
    }

    @Test func activatingTheAppIsLeftUndoneAndFailsItsTest() {
        withKnownIssue {
            NSApplication.shared.activate(ignoringOtherApps: true)
        }
        OffScreen.run { NSApplication.shared.activate() }
    }
}
