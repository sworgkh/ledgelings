import AppKit
import LedgelingsCore

/// The user's hand: clicks, pokes, drags and what the overlay lets through.
extension Colony {

    /// The topmost creature whose body is under `point`.
    /// Whether a click at `point` is the creatures' to take; anywhere else (the
    /// dive's water too) it goes through to the app below.
    func takesClick(at cursor: CGPoint, shift: Bool) -> Bool {
        held != nil || creature(at: cursor).map { shift || creatures[$0].isSleeping } == true
            || bubble(at: cursor) != nil || letterContains(cursor) || bed(at: cursor) != nil || onStopButton(cursor)
            || holiday.drag != nil || (creature(at: cursor) == nil && holidayProp(at: cursor) != nil)
    }

    func creature(at point: CGPoint) -> Int? {
        creatures.indices.reversed().first { i in
            guard !hideout.isInside(i) else { return false }
            let half = atlas.bodyHalfSize * CGFloat(sizes[i]) + 4      // a little forgiveness
            let p = drawnPosition(of: i)
            return abs(point.x - p.x) <= half && abs(point.y - p.y) <= half
        }
    }

    /// A plain press on a sleeper picks it up. A Shift-press is a poke if it lets
    /// go where it started, a carry if it moves. Right-click naps or wakes. A press
    /// on a speech bubble closes it. A press on a reminder's letter folds it away.
    func hand(_ event: HandEvent) {
        switch event {
        case .down(let point, let shift):
            if onStopButton(point) { pressStopButton(); break }
            if letterContains(point) { closeLetter(); break }
            // A press on a sleeper's bed, beside or under it, carries the bed: no chase, no pick-up.
            if !shift, let i = bed(at: point), !onBody(i, point) { liftBed(i, at: point); break }
            // The hanukkiah or the tree, where no creature stands in front of it: carried by the hand.
            if creature(at: point) == nil, let prop = holidayProp(at: point) { grabProp(prop, at: point); break }
            guard let i = creature(at: point) else {
                if let spoken = bubble(at: point) { bubbles.removeValue(forKey: spoken) }
                break
            }
            if shift {
                poke = (i, point)          // decided on release: a poke, or a drag
            } else if creatures[i].pickUp() {
                let p = creatures[i].position
                held = (i, CGVector(dx: p.x - point.x, dy: p.y - point.y))
                bothered(i)
            }
        case .dragged(let point):
            if holiday.drag != nil { dragProp(to: point); break }
            if let poke, hypot(point.x - poke.at.x, point.y - poke.at.y) >= Self.dragThreshold {
                self.poke = nil
                if creatures.indices.contains(poke.index), creatures[poke.index].pickUp(evenAwake: true) {
                    let p = creatures[poke.index].position
                    held = (poke.index, CGVector(dx: p.x - poke.at.x, dy: p.y - poke.at.y))
                    bothered(poke.index)
                }
            }
            guard let held else { return }
            creatures[held.index].drag(to: CGPoint(x: point.x + held.grab.dx, y: point.y + held.grab.dy))
        case .up:
            if holiday.drag != nil { dropProp(); break }
            if let poke { self.poke = nil; talkNow(from: poke.index) }
            letGo()
        case .secondaryDown(let point):
            if let i = creature(at: point) { creatures[i].toggleNap(using: &rng) }
            else if let prop = holidayProp(at: point) { putAway(prop) }
        }
        render()      // follow the hand at the mouse's rate, not the display link's
    }

    /// Whether `point` is on creature `i`'s body itself, without the forgiveness `creature(at:)` allows.
    func onBody(_ i: Int, _ point: CGPoint) -> Bool {
        let half = atlas.bodyHalfSize * CGFloat(sizes[i]), p = drawnPosition(of: i)
        return abs(point.x - p.x) <= half && abs(point.y - p.y) <= half
    }

    func letGo() {
        if let held, creatures.indices.contains(held.index) { creatures[held.index].drop() }
        held = nil
    }

    /// Make an overlay clickable only while the cursor is on something the user
    /// can act on: any sleeper, any creature at all while Shift is down, or a
    /// speech bubble, or a reminder's open letter, or the Stop button. Shift is also how you get close enough to right-click one.
    func updateClickability(cursor: CGPoint, shift: Bool) {
        stopButtonHovered = onStopButton(cursor)
        holiday.hovered = creature(at: cursor) == nil ? holidayProp(at: cursor) : nil
        let target = takesClick(at: cursor, shift: shift)
        for overlay in overlays { overlay.setClickable(target && overlay.display.frame.contains(cursor)) }
    }
}
