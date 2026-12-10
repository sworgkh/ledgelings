using Ledgelings.Core;

namespace Ledgelings;

/// <summary>The user's hand: clicks, pokes, drags and what the overlay lets through.</summary>
public sealed partial class Colony
{
    /// <summary>The topmost creature whose body is under <paramref name="point"/>.</summary>
    private int? CreatureAt(Pt point)
    {
        for (int i = creatures.Count - 1; i >= 0; i--)
        {
            if (hideout.IsInside(i)) continue;
            var half = atlas.BodyHalfSize * sizes[i] + 4;      // a little forgiveness
            var p = DrawnPosition(i);
            if (Math.Abs(point.X - p.X) <= half && Math.Abs(point.Y - p.Y) <= half) return i;
        }
        return null;
    }

    /// <summary>A plain press on a sleeper picks it up. A Shift-press is a poke if it lets
    /// go where it started, a carry if it moves. Right-click naps or wakes. A press
    /// on a speech bubble closes it.</summary>
    private void Hand(HandEvent e)
    {
        switch (e)
        {
            case HandEvent.Down(var point, var shift):
                if (OnStopButton(point)) { PressStopButton(); break; }
                if (LetterContains(point)) { CloseLetter(); break; }      // a press on a reminder's letter folds it away
                // A press on a sleeper's bed, beside or under it, carries the bed: no chase, no pick-up.
                if (!shift && BedAt(point) is int sleeper && !OnBody(sleeper, point)) { LiftBed(sleeper, point); break; }
                // The hanukkiah or the tree, where no creature stands in front of it: carried by the hand.
                if (CreatureAt(point) is null && HolidayPropAt(point) is Holidays.Prop prop) { GrabProp(prop, point); break; }
                if (CreatureAt(point) is not int i)
                {
                    if (BubbleAt(point) is int spoken) bubbles.Remove(spoken);
                    break;
                }
                if (shift) poke = (i, point);          // decided on release: a poke, or a drag
                else if (creatures[i].PickUp())
                {
                    var p = creatures[i].Position;
                    held = (i, new Vec(p.X - point.X, p.Y - point.Y));
                    Bothered(i);
                }
                break;
            case HandEvent.Dragged(var point):
                if (HoldingProp) { DragProp(point); break; }
                if (poke is { } pending && point.DistanceTo(pending.At) >= DragThreshold)
                {
                    poke = null;
                    if (pending.Index < creatures.Count && creatures[pending.Index].PickUp(evenAwake: true))
                    {
                        var p = creatures[pending.Index].Position;
                        held = (pending.Index, new Vec(p.X - pending.At.X, p.Y - pending.At.Y));
                        Bothered(pending.Index);
                    }
                }
                if (held is not { } h) return;
                creatures[h.Index].Drag(new Pt(point.X + h.Grab.Dx, point.Y + h.Grab.Dy));
                break;
            case HandEvent.Up:
                if (HoldingProp) { DropProp(); break; }
                if (poke is { } tap) { poke = null; TalkNow(tap.Index); }
                LetGo();
                break;
            case HandEvent.SecondaryDown(var point):
                if (CreatureAt(point) is int j) creatures[j].ToggleNap(rng);
                else if (HolidayPropAt(point) is Holidays.Prop shown) PutAway(shown);
                break;
        }
        Render();      // follow the hand at the mouse's rate, not the frame clock's
    }

    private void LetGo()
    {
        if (held is { } h && h.Index < creatures.Count) creatures[h.Index].Drop();
        held = null;
    }

    /// <summary>Make an overlay clickable only while the cursor is on something the user
    /// can act on: any sleeper, any creature at all while Shift is down, or a
    /// speech bubble, or the Stop button. Shift is also how you get close enough to right-click one.</summary>
    private void UpdateClickability(Pt cursor, bool shift)
    {
        StopButtonHovered = OnStopButton(cursor);
        holiday.Hovered = CreatureAt(cursor) is null ? HolidayPropAt(cursor) : null;
        var target = TakesClick(cursor, shift);
        foreach (var overlay in overlays) overlay.SetClickable(target && overlay.Monitor.Frame.Contains(cursor));
    }
}
