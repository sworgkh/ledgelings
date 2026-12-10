using System.Windows.Threading;
using Ledgelings.Core;

namespace Ledgelings;

/// <summary>Reacting to change, and the frame itself.</summary>
public sealed partial class Colony
{
    private bool applying;

    private void ApplySettings()
    {
        if (applying) return;      // KeepSpecies below may fire Changed; the outer pass reads the result anyway
        applying = true;
        try
        {
            dayNight = new DayNight(Settings.DayMinutes * 60, Settings.NightMinutes * 60);
            Settings.KeepSpecies(Library.AllSpecies.Select(s => s.Name).ToList());
            History.Remember(Settings.LineMemory);

            if (held is { } h && h.Index >= Settings.CreatureCount) LetGo();
            while (creatures.Count > Settings.CreatureCount)
            {
                var last = creatures.Count - 1;
                EffectsPoof(last);
                creatures.RemoveAt(last); asleepFor.RemoveAt(last); sizeShares.RemoveAt(last); sizes.RemoveAt(last);
            }
            gifts.Forget(creatures.Count);
            ForgetBeds(creatures.Count);
            ForgetAnnoyance();
            if (!Settings.TeaPartiesEnabled) BreakUpTea();
            if (play is { } game && (!Settings.PlayEnabled || game.Players.Any(p => p >= Settings.CreatureCount))) EndPlay(false);
            if (dive is { } diving && diving.Model.Divers.Any(d => d.Index >= Settings.CreatureCount)) EndDive(false);
            while (creatures.Count < Settings.CreatureCount)
            {
                var share = rng.NextDouble();
                var size = Settings.SizeForShare(share) * pixelScale;
                creatures.Add(Spawn(size)); asleepFor.Add(0); sizeShares.Add(share); sizes.Add(size);
            }
            for (int i = 0; i < creatures.Count; i++)
            {
                var size = Settings.SizeForShare(sizeShares[i]) * pixelScale;
                if (size == sizes[i]) continue;
                sizes[i] = size;
                if (!IsMoving(i)) creatures[i].Rehome(World(size));
            }
            ApplyWariness();
            ApplyRevenge();

            frames.Clear();
            for (int i = 0; i < creatures.Count; i++)
            {
                var name = Settings.SpeciesFor(i);
                var colour = Library.BodyColour(name, Settings.ColorFor(i));
                var key = name + " " + colour.Hex;
                if (!frameCache.TryGetValue(key, out var made))
                {
                    made = (Library.Atlas(name) ?? atlas).MakeFrames(colour);
                    frameCache[key] = made;
                }
                frames.Add(made);
            }
        }
        finally { applying = false; }
        EffectsNoticeSpecies();
        // Another monitor chosen: everyone not on it moves over.
        HomeMayHaveChanged();
        Render();
    }

    /// <summary>A monitor came or went, or moved: the edges are traced afresh, and whoever is left off them
    /// (a monitor unplugged, the chosen one back) comes down by parachute.</summary>
    private void ScreensChanged()
    {
        RebuildOverlays();
        homeWas = HomeFrames;
        MoveHome();
        ApplySettings();      // the pixel scale may have changed with the primary monitor
    }

    private EdgeWorld World(double size)
    {
        if (worlds.TryGetValue(size, out var made)) return made;
        made = new EdgeWorld(HomeFrames, atlas.BodyHalfSize * size);
        worlds[size] = made;
        return made;
    }

    /// <summary>Measured from the creature's centre, so a big one needs a bigger bubble
    /// to feel equally skittish.</summary>
    private double FleeRadius(double size) => atlas.BodyHalfSize * size + 68;

    private void RebuildOverlays()
    {
        clock?.Dispose();
        clock = null;
        foreach (var o in overlays) o.Dispose();
        overlays.Clear();
        monitors = Desktop.Monitors();
        pixelScale = Desktop.PixelScale;
        foreach (var m in monitors)
        {
            var overlay = new ScreenOverlay(m);
            overlay.Hand += Hand;
            overlays.Add(overlay);
        }
        LetGo();
        lastTick = null;
        if (overlays.Count == 0) return;
        clock = new FrameClock(Dispatcher.CurrentDispatcher, Tick);
        SetFrameRate(false);
        if (Hushed) foreach (var o in overlays) o.SetHidden(true);
    }

    /// <summary>The fatigue check is running (SPEC §7.21): nothing moves, nothing is said, nobody is drawn.</summary>
    public bool Hushed { get; private set; }

    /// <summary>The world stops rather than running on unseen, and picks up where it was after.</summary>
    public void Hush(bool on)
    {
        if (Hushed == on) return;
        Hushed = on;
        foreach (var o in overlays) o.SetHidden(on);
        lastTick = null;
        if (on) Voice?.Stop();
    }

    private Creature Spawn(double size)
    {
        var world = World(size);
        var place = rng.Pick(world.Segments);
        var t = world.Loops[place.Loop].T(place.Segment, rng.Range(0.1, 0.9));
        var config = new Creature.Config { WalkSpeed = rng.Range(38, 72), FleeRadius = FleeRadius(size) };      // no two walk in lockstep
        return new Creature(world, new EdgeWorld.Spot(place.Loop, t), rng.Coin(), config);
    }

    // MARK: The frame

    private void Tick()
    {
        if (Hushed) { lastTick = null; return; }
        var now = stopwatch.Elapsed.TotalSeconds;
        if (lastTick is not double last) { lastTick = now; return; }
        var dt = Math.Min(now - last, MaxStep);
        lastTick = now;
        // Holding Shift calms them: nobody flees, so you can get close enough to click.
        Advance(dt, Desktop.Cursor(), Desktop.IsShiftDown);      // the cursor is global, and needs no permission
    }

    /// <summary>One step of the world: <paramref name="dt"/> seconds with the cursor at <paramref name="cursor"/>
    /// (global points, y up). The same order as the Mac's <c>advance(dt:cursor:shift:)</c>; each feature's
    /// step lives in its own partial file and is a no-op until that file implements it.</summary>
    private void Advance(double dt, Pt cursor, bool shift)
    {
        Elapsed += dt;
        var night = IsNight;
        for (int i = 0; i < creatures.Count; i++)
        {
            if (hideout.IsInside(i)) continue;
            if (creatures[i].Update(dt, shift || hideout.IsActive || CurrentGrab is not null ? null : cursor, night, rng)) Bothered(i);
            asleepFor[i] = creatures[i].LooksAsleep ? asleepFor[i] + dt : 0;
        }
        UpdateHideout();
        UpdateBeds();
        UpdateGrab(cursor);
        UpdateClickability(cursor, shift);

        foreach (var i in bubbles.Where(b => b.Value.Until <= Elapsed || b.Key >= creatures.Count).Select(b => b.Key).ToList())
        {
            BubbleGone(i);
            bubbles.Remove(i);
        }
        gifts.Update(Elapsed, Settings.FlowerMinutes * 60);
        UpdateGarden();
        if (Settings.FollowGiver) FollowGivers();
        sparks.Update(dt);
        SayScheduledLines();
        UpdateTeaParty();
        UpdatePlay(dt);
        UpdateDive(dt);
        UpdateMoves(dt);
        UpdateClipHelp(dt);
        UpdateDictationHelp(dt);
        UpdateOwnerChat();
        ReleaseChatIfOver();
        foreach (var bump in meetings.Update(Parties(), Elapsed)) Bumped(bump);
        UpdatePost(dt);
        UpdateDeeds();
        UpdateMemory();
        UpdateReminders(dt);
        LiveTogether(dt);
        UpdateEffects(dt);
        UpdateWeather(dt);
        UpdateHolidays();
        Render();
        SetFrameRate(hideout.CurrentPhase == Hideout.Phase.Hidden || (held is null && CurrentGrab is null && clipHelp is null && dictationHelp is null && creatures.Count > 0 && creatures.All(c => c.IsSleeping)));
    }

    // Feature steps, each implemented in its own partial file (Colony.Complaints, .Garden, .TeaParty,
    // .Planes, .Reminders, .Bonds). Unimplemented, the compiler drops the call.
    /// <summary>Creature <paramref name="i"/> was chased off by the cursor this frame, or picked up (Complaints).</summary>
    partial void Bothered(int i);
    /// <summary>The colony changed size, or its patience did (Complaints).</summary>
    partial void ForgetAnnoyance();
    /// <summary>How far off each creature jumps from the cursor: its size, and how hunted it is (Hunts).</summary>
    partial void ApplyWariness();
    /// <summary>How the revenge fuse counts, and a grab the settings no longer allow (Revenge).</summary>
    partial void ApplyRevenge();
    /// <summary>A creature holding the cursor: the struggle, and the longest hold (Revenge).</summary>
    partial void UpdateGrab(Pt cursor);
    /// <summary>Creature <paramref name="i"/>'s bubble is about to be taken down (Voice: a voiced line ends its turn).</summary>
    partial void BubbleGone(int i);
    partial void UpdateGarden();
    partial void UpdateTeaParty();
    /// <summary>Paper planes: count the quiet, send one when due, fly the one in the air.</summary>
    partial void UpdatePost(double dt);
    partial void UpdateReminders(double dt);
    /// <summary>Bonds: add time on screen together.</summary>
    partial void LiveTogether(double dt);

    /// <summary>A sleeping colony only breathes and floats Zs: 12 fps is plenty.</summary>
    private void SetFrameRate(bool asleep)
    {
        if (clock is not null) clock.Fps = asleep ? 12 : 30;
    }
}
