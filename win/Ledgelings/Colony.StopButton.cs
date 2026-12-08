using System.Drawing;
using Ledgelings.Core;

namespace Ledgelings;

/// <summary>The button for one frame, in GLOBAL coordinates (y up): on overlay <c>Overlay</c>, its picture at
/// <c>Scale</c> screen pixels per pixel, and its tag over it while the pointer rests on it.</summary>
public sealed record StopButtonSnapshot(int Overlay, Bitmap Image, Rect Frame, double Scale, Bitmap? Tag, Rect TagFrame);

/// <summary>The Stop button (SPEC §7.17), drawn on the overlay while an activity runs (<see cref="Activities"/>): a
/// small stop sign in the bottom-right corner of the monitor the activity is on, above a taskbar along the bottom,
/// clear of the creatures walking along the floor and the wall, and clear of a score board. The only part of the
/// overlay a click lands on outside the creatures; the click stops the activity. Hovering it shows its tag over it, drawn in the overlay: a WPF ToolTip has no element to hang on in this layered window. The Mac's
/// <c>Colony+StopButton</c>.</summary>
public sealed partial class Colony
{
    /// <summary>Whether the pointer rests on the button.</summary>
    internal bool StopButtonHovered { get; private set; }
    private (string TagText, Bitmap? Plain, Bitmap? Hovered, Bitmap? Tag)? stopButtonImages;

    /// <summary>Points the tallest creature stands: the button keeps this far in from the floor and the wall.</summary>
    internal double StopButtonClearance => atlas.BodyHalfSize * 2 * (sizes.Count == 0 ? 1 : sizes.Max());

    /// <summary>The shortcut in words, or null while it is off.</summary>
    internal string? StopShortcutSpoken =>
        Settings.StopActivityShortcutEnabled ? ShortcutKeys.Spoken(Settings.StopActivityShortcut) : null;

    /// <summary>The button as it stands now; null while nothing runs or the button is switched off.</summary>
    internal StopButtonSnapshot? StopButtonNow()
    {
        if (!Settings.StopButtonShown || !Activities.Shared.IsRunning || overlays.Count == 0) return null;
        var words = StopButton.Tag(StopShortcutSpoken);
        if (stopButtonImages?.TagText != words)
        {
            if (stopButtonImages is { } old) { old.Plain?.Dispose(); old.Hovered?.Dispose(); old.Tag?.Dispose(); }
            stopButtonImages = (words, StopButtonPainter.Button(hovered: false), StopButtonPainter.Button(hovered: true), StopButtonPainter.Tag(words));
        }
        if (stopButtonImages is not { Plain: Bitmap plain } images) return null;
        var k = ActivityOverlay();
        var monitor = overlays[k].Monitor;
        var scale = Math.Max(2, Math.Round(2 * monitor.DpiScale));
        var boards = PlayProps().Where(p => p.Size is not null).Select(p =>
        {
            double w = p.Size!.Value.Width * p.Scale, h = p.Size!.Value.Height * p.Scale;
            return new Rect(p.Position.X - w / 2, p.Position.Y - h / 2, w, h);
        }).ToList();
        var frame = StopButton.Frame(plain.Width * scale, plain.Height * scale, monitor.Frame, monitor.BottomInset, StopButtonClearance, boards);
        var hovered = StopButtonHovered;
        Bitmap? tag = hovered ? images.Tag : null;
        // Over the button, its right edge with the button's, as the screen's corner leaves no room beside it.
        var tagFrame = tag is null ? default
            : new Rect(Math.Max(monitor.Frame.MinX, frame.MaxX - tag.Width * scale), frame.MaxY + 6, tag.Width * scale, tag.Height * scale);
        return new StopButtonSnapshot(k, hovered && images.Hovered is Bitmap lit ? lit : plain, frame, scale, tag, tagFrame);
    }

    /// <summary>The overlay of the monitor the activity is on: the players' for a game or a surf, the water's for a
    /// dive (its first pool, when it covers every monitor), else the first.</summary>
    private int ActivityOverlay()
    {
        Pt? at = null;
        if (play is { } s && s.Players.Length > 0 && s.Players[0] < creatures.Count) at = creatures[s.Players[0]].Position;
        else if (dive is { } d && d.Model.Pools.Count > 0) at = new Pt(d.Model.Pools[0].X + d.Model.Pools[0].Width / 2, d.Model.Pools[0].Y + d.Model.Pools[0].Height / 2);
        if (at is not Pt p) return 0;
        var k = overlays.FindIndex(o => o.Monitor.Frame.Contains(p));
        return k < 0 ? 0 : k;
    }

    /// <summary>Whether <paramref name="point"/> (global) is on the Stop button.</summary>
    internal bool OnStopButton(Pt point) => StopButtonNow() is { } b && b.Frame.Contains(point);

    /// <summary>A click on the Stop button: whatever runs stops, as the shortcut does.</summary>
    internal void PressStopButton()
    {
        var stopped = Activities.Shared.StopAll("the Stop button");
        Trace?.Invoke($"stop button pressed: {(stopped.Count == 0 ? "nothing running" : string.Join(", ", stopped.Select(k => k.ToString().ToLowerInvariant())))}");
        StopButtonHovered = false;
    }
}

/// <summary>The Stop button and its tag drawn in pixels, in the game's style. The button is the stop sign alone, no
/// plate, a step lighter under the pointer; the tag is a flat plate with a 1-pixel dark outline, a light line along the
/// top and left, a shade line along the bottom and right, and the words. The Mac's <c>StopButtonPainter</c>, the same
/// colours.</summary>
public static class StopButtonPainter
{
    /// <summary>The tag's plate: the score board's dark blue.</summary>
    public static readonly Color Plate = Color.FromArgb(46, 50, 74);
    public static readonly Color Ink = Color.FromArgb(250, 240, 214);
    private static readonly Dictionary<char, Color> SignColours = new()
    {
        ['o'] = Color.FromArgb(70, 16, 20), ['l'] = Color.FromArgb(238, 110, 100), ['r'] = Color.FromArgb(204, 46, 40),
        ['s'] = Color.FromArgb(150, 30, 28), ['w'] = Color.FromArgb(255, 250, 240),
    };
    /// <summary>Under the pointer: the red brighter, the outline and the white as they were.</summary>
    private static readonly Dictionary<char, Color> SignHovered = new()
    {
        ['o'] = Color.FromArgb(70, 16, 20), ['l'] = Color.FromArgb(250, 150, 140), ['r'] = Color.FromArgb(232, 72, 62),
        ['s'] = Color.FromArgb(180, 44, 40), ['w'] = Color.FromArgb(255, 250, 240),
    };

    /// <summary>The stop sign, 12 pixels square, transparent round its stepped corners.</summary>
    public static Bitmap Button(bool hovered)
    {
        var sign = StopButton.Icon;
        int w = sign.Max(r => r.Length), h = sign.Length;
        var colours = hovered ? SignHovered : SignColours;
        var made = new Bitmap(w, h, System.Drawing.Imaging.PixelFormat.Format32bppArgb);
        for (int y = 0; y < h; y++)
            for (int x = 0; x < sign[y].Length; x++)
                if (colours.TryGetValue(sign[y][x], out var c)) made.SetPixel(x, y, c);
        return made;
    }

    /// <summary>The tag: the words on the plate.</summary>
    public static Bitmap? Tag(string text) => PixelText.Image(text, new PixelText.Style(Ink, Plate, 9));
}
