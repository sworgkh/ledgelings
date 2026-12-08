import CoreGraphics

/// The Stop button: while a surf, a dive or a game runs, a small stop sign in the
/// bottom-right corner of the monitor it runs on, nothing else on it. Hovering it shows
/// its tag, "Stop the activity (Control + Option + Q)". It is the only part of the overlay
/// a click lands on; the click stops the activity, as the shortcut and the menu do. What
/// it says and where it sits, worked out here; the colony draws it.
public enum StopButton {
    /// The tag hovering shows over it: what it does and its key, written out so nobody has to
    /// know the symbols. Only what it does while the shortcut is off.
    public static func tag(spokenShortcut: String?) -> String {
        guard let key = spokenShortcut, !key.isEmpty else { return tr("Stop the activity") }
        return tr("Stop the activity (%@)", key)
    }

    /// Points between it and whatever it keeps clear of: the screen's edges, the Dock, a board.
    public static let margin: CGFloat = 12

    /// Where a button of `size` sits on a monitor whose frame is `screen` (global points, y up):
    /// its bottom-right corner, above the Dock (`bottomInset`, the points the Dock keeps at the
    /// bottom) and `clearance` in from the bottom and the right edge (the tallest creature, so
    /// none walking along the floor or up the wall stands on it), and above anything in
    /// `avoiding` it would cover there (the surfing score board).
    public static func frame(size: CGSize, on screen: CGRect, bottomInset: CGFloat = 0, clearance: CGFloat = 0,
                             avoiding: [CGRect] = []) -> CGRect {
        var place = CGRect(x: screen.maxX - clearance - margin - size.width, y: screen.minY + Swift.max(bottomInset, clearance) + margin,
                           width: size.width, height: size.height)
        // Each in the way pushes it up above itself; checked again, as moving up may meet another.
        for _ in 0..<avoiding.count {
            guard let hit = avoiding.first(where: { $0.intersects(place) }) else { break }
            place.origin.y = hit.maxY + margin
        }
        return place
    }

    /// The stop sign, in the game's style: an eight-sided red plate made of steps (no curves), a
    /// 1-pixel dark outline, a light line top-left, a shade line bottom-right, a white bar across.
    /// `o` outline, `l` light, `r` red, `s` shade, `w` white, `.` nothing.
    public static let icon: [String] = [
        "...oooooo...",
        "..olllllro..",
        ".olrrrrrrso.",
        "olrrrrrrrrso",
        "olrrrrrrrrso",
        "olwwwwwwwwso",
        "olwwwwwwwwso",
        "olrrrrrrrrso",
        "olrrrrrrrrso",
        ".orrrrrrrso.",
        "..osssssso..",
        "...oooooo...",
    ]
}
