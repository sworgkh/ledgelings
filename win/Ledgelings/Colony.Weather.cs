using System.Drawing;
using Ledgelings.Core;
using Ledgelings.Core.PixelFX;

namespace Ledgelings;

/// <summary>What the weather keeps between frames, the Mac's <c>WeatherState</c>.</summary>
internal sealed class WeatherState
{
    /// <summary>The sky of one home monitor, its frame and its last picture.</summary>
    public sealed class SkyEntry
    {
        public Rect Display;
        public Weather.Sky Sky = null!;
        public FXFrame Frame = null!;
        public double TopInset;
        public Bitmap? Image;
    }

    public Weather.Switches Switches = new();
    public Weather.Spell? Spell;
    public List<SkyEntry> Skies = new();
    public double NextDraw;
    /// <summary>The cursor's path, for "the cursor barely moved".</summary>
    public readonly Weather.CursorTrail Trail = new();
    public double NextSample, NextCheck;
    /// <summary>When the last spell ended: the next comes a quiet while later, not at once.</summary>
    public double EndedAt = -1e9;
    public List<WeatherWatch.Window> Windows = new();
    public double NextWindows;
    public bool FullScreen;
    /// <summary>The windows were just read again: the ledges follow.</summary>
    public bool WindowsFresh;
    public bool Microphone;
    public double NextMicrophone;
    /// <summary>Each creature's own walking pace, kept while the snow slows it.</summary>
    public Dictionary<int, double> Pace = new();
    /// <summary>Where each walker last left a footprint, by creature.</summary>
    public Dictionary<int, double> PrintedAt = new();
    public HashSet<string> Said = new();
    public List<(Pt At, int Sky, int Column)> Snowmen = new();
    public List<(Pt From, int By, int To, double Age)> Snowballs = new();
    public double NextDeed;
    public double LastLine = -1e9;
    public double Time;
    private Bitmap? snowman, snowball;
    public Bitmap? SnowmanImage => snowman ??= Image(Weather.Snowman());
    public Bitmap? SnowballImage => snowball ??= Image(Weather.Snowball());
    /// <summary><c>--weather</c>: every step, as it happens.</summary>
    public Action<string>? Trace;
    /// <summary>A test says where the windows are rather than Windows.</summary>
    public List<WeatherWatch.Window>? FakeWindows;
    /// <summary>The winter's light snow falling now (Settings › Snow): how much, and until when.</summary>
    public LightState? Light;
    /// <summary>Stopped (Stop activity, Stop Weather, the Stop button) at this time: everything fades out over
    /// <see cref="Weather.Spell.StopFade"/> and is gone, piles and all.</summary>
    public double? StoppingSince;

    public static Bitmap? Image(Weather.Art art) => EffectPlayer.Image(art.Rgba, art.W, art.H);
}

/// <summary>The winter's light snow while it is out: it comes in over a few seconds, and goes the same way.</summary>
internal sealed class LightState
{
    public Effects.Moment Moment;
    public bool ByHand;
    /// <summary>Shown by hand until then.</summary>
    public double? Until;
    public double Intensity;
    public bool Easing;
    public const double Fade = 3;
}

/// <summary>One monitor's weather as a picture: its bottom-left corner in global points and its size there; below 1
/// opacity while it fades out after Stop.</summary>
public sealed record WeatherPicture(Bitmap? Image, Rect Frame, float Opacity = 1);

/// <summary>
/// Snow on a quiet screen (SPEC §7.20), the Mac's <c>Colony+Weather</c>: it comes when nobody has typed or moved
/// the cursor for a while, falls over the creatures' monitors, piles up, and eases off when the owner comes back.
/// The creatures wade, shiver, build snowmen and throw snowballs. Everything is drawn on the click-through overlay. Windows has no calendar to read, so only
/// a microphone in use counts as a meeting.
/// </summary>
public sealed partial class Colony
{
    /// <summary>Screen points per art pixel of the sky, before the monitor's own pixel scale.</summary>
    public const double SkyScale = 2;
    /// <summary>Seconds between two weather lines from anyone.</summary>
    private const double WeatherLineGap = 9;
    private const double SnowballFlight = 0.8;

    private readonly WeatherState weather = new();

    /// <summary>Screen pixels per art pixel of the sky.</summary>
    private double SkyPixel => SkyScale * pixelScale;

    public bool WeatherShowing => weather.Spell is not null;

    /// <summary>Anything of the snow on screen that Stop would clear: a spell, the winter's light snow, snow still
    /// lying. Not while it is already fading out.</summary>
    public bool WeatherRunning => weather.StoppingSince is null && (weather.Spell is not null || weather.Light is not null || weather.Skies.Count > 0);
    /// <summary>The winter's light snow is out now (a test, the tray).</summary>
    public bool LightNow => weather.Light is not null;
    public bool WeatherStopping => weather.StoppingSince is not null;
    internal IReadOnlyList<Weather.Sky> WeatherSkies => weather.Skies.Select(e => e.Sky).ToList();

    /// <summary>Stop: the snow and the winter's light snow fade out over about a second, and the piles go with them.
    /// Nothing is switched off: the next snow comes when the screen is next quiet, the light snow at its next time out.</summary>
    public void StopWeather(string why = "stop")
    {
        if (!WeatherRunning) return;
        weather.StoppingSince = Elapsed;
        if (weather.Spell is not null) weather.EndedAt = Elapsed;
        weather.Spell?.Ease();
        weather.Light = null;
        fxStoppedPeriod = Effects.AmbientPeriod(Elapsed, Settings.EffectsAmbientSeconds, Settings.EffectsAmbientEveryMinutes);
        weather.Trace?.Invoke($"weather stopped ({why}): fading out");
    }

    // MARK: The winter's light snow

    /// <summary>The winter's light snow starts falling from the top: by hand for half a minute (a preview), or on its
    /// own until the season or its time out ends.</summary>
    public bool StartLight(Effects.Moment moment, bool byHand)
    {
        if (moment != Effects.Moment.Winter) return false;
        weather.StoppingSince = null;
        weather.Light = new LightState { Moment = moment, ByHand = byHand, Until = byHand ? Elapsed + 30 : null };
        LayOutSkies();
        weather.Trace?.Invoke("sky snow starts falling from the top");
        Trace?.Invoke($"fx {Elapsed:F2} moment {moment.Code()} from the top");
        return true;
    }

    /// <summary>Let the light snow go: no more falls, the flakes in the air finish falling.</summary>
    public void EaseLight()
    {
        if (weather.Light is not { Easing: false } l) return;
        l.Easing = true;
        weather.Trace?.Invoke("sky eases off");
    }

    /// <summary>The light snow comes in and goes over a few seconds; shown by hand, it goes when its time is up.</summary>
    private void UpdateLight(double dt)
    {
        if (weather.Light is not { } l) return;
        if (l.Until is double until && Elapsed >= until) l.Easing = true;
        l.Intensity = l.Easing ? Math.Max(0, l.Intensity - dt / LightState.Fade) : Math.Min(1, l.Intensity + dt / LightState.Fade);
        if (l.Easing && l.Intensity <= 0) weather.Light = null;
    }
    /// <summary>The weather now, null when the sky is clear or clearing: the tray's tick.</summary>
    public Weather.Kind? WeatherNow => weather.Spell is { IsEasing: false } s ? s.Kind : null;
    /// <summary><c>--weather</c>: every step, as it happens.</summary>
    internal Action<string>? WeatherTrace { get => weather.Trace; set => weather.Trace = value; }

    // MARK: Starting and stopping

    /// <summary>Weather starts now: from the menu, Play now, Creature Actions, or the quiet screen. False when it is off.</summary>
    public bool StartWeather(Weather.Kind kind, bool byHand = true)
    {
        RefreshWeatherSwitches();
        if (!byHand && !weather.Switches.Allows(kind)) return false;
        if (weather.StoppingSince is not null) ResetWeather();
        weather.Spell = new Weather.Spell(kind, weather.Switches.LastsMinutes * 60, byHand);
        weather.Time = 0;
        weather.Said = new();
        weather.NextDeed = Elapsed + 12;
        LayOutSkies();
        weather.Trace?.Invoke($"weather {kind.Name()} starts");
        // The light snow gives way to the heavier.
        if (weather.Light is { ByHand: false }) weather.Light = null;
        WeatherLine("snow", WeatherSpeaker());
        return true;
    }

    /// <summary>Clear: the snow eases off; what lies on the ground melts slowly.</summary>
    public void ClearWeather()
    {
        if (weather.Spell is null) return;
        weather.Spell.Ease();
        weather.Trace?.Invoke("weather eases off");
    }

    /// <summary>Snow by name now (<c>snow</c>), <c>clear</c> (ease off), <c>stop</c> (fade out at once), <c>pause</c> (for
    /// today) or <c>resume</c>; the winter's light snow (<c>winter</c>): from the tray, the Snow page and Creature Actions.</summary>
    public bool PlayWeather(string code)
    {
        switch (code)
        {
            case "clear": ClearWeather(); return true;
            case "stop": StopWeather("Stop Snow"); return true;
            case "pause": Settings.PauseWeather(true, Now().LocalDateTime); StopWeather("paused for today"); return true;
            case "resume": Settings.PauseWeather(false, Now().LocalDateTime); return true;
        }
        if (Weather.KindNamed(code) is { } kind) return StartWeather(kind);
        if (Effects.Moments.FirstOrDefault(m => m.Code() == code) is var moment && moment.Code() == code && moment.Ambient())
            return StartLight(moment, byHand: true);
        return false;
    }

    /// <summary>Everything gone at once (the monitors changed, a test).</summary>
    public void ResetWeather()
    {
        weather.Spell = null;
        weather.Light = null;
        weather.StoppingSince = null;
        RestorePaces();
        foreach (var e in weather.Skies) e.Image?.Dispose();
        weather.Skies = new();
        weather.Snowmen = new();
        weather.Snowballs = new();
    }

    private void RefreshWeatherSwitches()
    {
        var s = Settings.WeatherSwitches(ReduceMotionFromSystem);
        if (s == weather.Switches) return;
        if (s.SnowDepth != weather.Switches.SnowDepth) foreach (var e in weather.Skies) e.Sky.SetDepth(s.SnowDepth);
        weather.Switches = s;
    }

    /// <summary>One sky per home monitor, made afresh when the monitors change (the snow lying there goes with them).</summary>
    private void LayOutSkies()
    {
        var home = HomeMonitors;
        if (weather.Skies.Select(e => e.Display).SequenceEqual(home.Select(m => m.Frame))) return;
        foreach (var e in weather.Skies) e.Image?.Dispose();
        var scale = SkyPixel;
        weather.Skies = home.Select((m, k) =>
        {
            int w = (int)(m.Frame.Width / scale), h = (int)(m.Frame.Height / scale);
            var sky = new Weather.Sky(w, h, weather.Switches.SnowDepth, seed: 7 + k * 13);
            sky.OnShower = (x, n) => weather.Trace?.Invoke($"snow falls off a window at {x}: {n} flakes");
            return new WeatherState.SkyEntry { Display = m.Frame, Sky = sky, Frame = new FXFrame(w, h), TopInset = m.TopInset };
        }).ToList();
    }

    // MARK: Every frame

    private void UpdateWeather(double dt)
    {
        RefreshWeatherSwitches();
        if (weather.StoppingSince is double since)
        {
            // Stopped: the picture fades for a second, then everything is gone, the snow lying there too.
            WatchTheScreen();
            if (Elapsed - since < Weather.Spell.StopFade) return;
            ResetWeather();
            weather.Trace?.Invoke("weather stopped: snow and flakes gone");
            return;
        }
        var s = weather.Switches;
        if (!s.Enabled && weather.Spell is { ByHand: false }) weather.Spell.Ease();
        WatchTheScreen();
        if (weather.Spell is { } spell)
        {
            weather.Time += dt;
            if (!spell.ByHand && !spell.IsEasing && Weather.IsBack(WeatherWatch.KeyIdle(keyCounter), weather.Trail.Travel(Elapsed - 2) / pixelScale))
            {
                spell.Ease();
                weather.Trace?.Invoke("weather eases off: someone is back");
            }
            var was = spell.IsEasing;
            spell.Update(dt);
            if (spell.IsEasing && !was) weather.Trace?.Invoke("weather eases off");
            if (spell.IsOver)
            {
                weather.Spell = null;
                weather.EndedAt = Elapsed;
                RestorePaces();
                weather.Trace?.Invoke($"weather {spell.Kind.Name()} over");
            }
        }
        UpdateLight(dt);
        if (weather.Skies.Count == 0 && weather.Spell is null && weather.Light is null) return;
        LayOutSkies();
        UpdateSkies(dt);
        UpdateWeatherCreatures(dt);
        if (weather.Spell is null && weather.Light is null && weather.Skies.All(e => e.Sky.IsEmpty))
        {
            foreach (var e in weather.Skies) e.Image?.Dispose();
            weather.Skies = new();
            weather.Snowmen = new();
            weather.Trace?.Invoke("weather all melted");
        }
    }

    /// <summary>The cursor, the keys, a full-screen app and the microphone: whether the screen is quiet, and weather may come.</summary>
    private void WatchTheScreen()
    {
        if (Elapsed >= weather.NextSample)
        {
            weather.NextSample = Elapsed + 0.5;
            weather.Trail.Add(Desktop.Cursor(), Elapsed, Math.Max(60, weather.Switches.QuietMinutes * 60));
        }
        if (Elapsed >= weather.NextWindows)
        {
            weather.NextWindows = Elapsed + 0.5;
            weather.Windows = weather.FakeWindows ?? WeatherWatch.Windows();
            weather.FullScreen = weather.FakeWindows is null && WeatherWatch.FullScreen(weather.Windows, monitors.Select(m => m.Frame).ToList());
            weather.WindowsFresh = true;
        }
        if (weather.Spell is not null || Elapsed < weather.NextCheck) return;
        const double step = 10;
        weather.NextCheck = Elapsed + step;
        var s = weather.Switches;
        if (!s.Enabled || Settings.WeatherPaused(Now().LocalDateTime)) return;
        // Typing starts the keyboard counter, which the quiet rule reads too.
        keyCounter ??= Native.KeyCounter.Start();
        if (Elapsed >= weather.NextMicrophone)
        {
            weather.NextMicrophone = Elapsed + 30;
            weather.Microphone = WeatherWatch.MicrophoneInUse;
        }
        // The cursor's travel in points, as the Mac counts it, whatever the monitor's pixel scale.
        var screen = new Weather.Screen(WeatherWatch.KeyIdle(keyCounter), weather.Trail.Travel(Elapsed - s.QuietMinutes * 60) / pixelScale,
                                        weather.FullScreen, Activities.Shared.IsRunningBesides(Activities.Kind.Weather), weather.Microphone);
        // A whole quiet stretch watched, and one since the last spell ended.
        if (weather.Trail.Span < Math.Min(s.QuietMinutes * 60, 60) - 1 || Elapsed - weather.EndedAt < s.QuietMinutes * 60
            || !Weather.IsQuiet(screen, s.QuietMinutes)) return;
        if (rng.NextDouble() >= Weather.Chance(step, s.Frequency)) return;
        if (Weather.Pick(Effects.SeasonOf(Now().LocalDateTime), s, rng.NextDouble()) is not { } kind) return;
        StartWeather(kind, byHand: false);
    }

    private void UpdateSkies(double dt)
    {
        var s = weather.Switches;
        var spell = weather.Spell;
        Weather.Light? light = weather.Light is { } l ? new Weather.Light(Settings.SkyWinterCount, l.Easing ? 0 : l.Intensity) : null;
        foreach (var e in weather.Skies)
        {
            if (s.WindowTops && weather.WindowsFresh)
                e.Sky.SetLedges(WeatherWatch.Ledges(weather.Windows, e.Display, SkyPixel, e.TopInset), s.SnowDepth);
            e.Sky.Update(dt, spell?.Kind, spell?.Intensity ?? 0, s, light);
        }
        weather.WindowsFresh = false;
    }

    /// <summary>The sky under <paramref name="point"/>, and the column there.</summary>
    private (int Index, int Column)? SkyAt(Pt point)
    {
        var k = weather.Skies.FindIndex(e => e.Display.InsetBy(-1, -1).Contains(point));
        if (k < 0) return null;
        return (k, (int)((point.X - weather.Skies[k].Display.MinX) / SkyPixel));
    }

    // MARK: The creatures in it

    /// <summary>On the floor (the bottom edge), where the snow lies.</summary>
    private bool InTheSnow(int i)
    {
        var c = creatures[i];
        if (c.IsPlaying || c.IsHeld || c.IsJumping) return false;
        return c.Loop.Inward(c.Segment).Dy > 0.9;
    }

    private bool Outside(int i) => !hideout.IsInside(i) && !IsMoving(i);

    private void UpdateWeatherCreatures(double dt)
    {
        var spell = weather.Spell;
        var intensity = spell?.Intensity ?? 0;
        for (int i = 0; i < creatures.Count; i++)
        {
            if (!Outside(i)) continue;
            var c = creatures[i];
            var floor = InTheSnow(i);
            // Wading: a slower pace in deep snow.
            if (c.IsAtLeisure)
            {
                var basePace = weather.Pace.TryGetValue(i, out var kept) ? kept : c.Settings.WalkSpeed;
                weather.Pace[i] = basePace;
                var pace = 1.0;
                if (floor && SkyAt(c.Position) is { } at)
                {
                    var d = weather.Skies[at.Index].Sky.Depth(at.Column);
                    pace *= Weather.Wading(d.Depth, d.Cap);
                }
                c.Settings.WalkSpeed = basePace * pace;
            }
            // Footprints in the snow along the bottom.
            if (floor && c.Animation == "walk" && SkyAt(c.Position) is { } print)
            {
                if (!weather.PrintedAt.TryGetValue(i, out var last)) weather.PrintedAt[i] = c.Position.X;
                else if (Math.Abs(c.Position.X - last) >= 6 * SkyPixel)
                {
                    weather.PrintedAt[i] = c.Position.X;
                    if (weather.Skies[print.Index].Sky.Depth(print.Column).Depth >= 2) weather.Skies[print.Index].Sky.Footprint(print.Column);
                }
            }
        }
        UpdateSnowballs(dt);
        if (spell is not null && intensity > 0.6 && Elapsed >= weather.NextDeed) SnowDeed();
        // Snowmen melt with the snow they stand in.
        weather.Snowmen.RemoveAll(m => m.Sky >= weather.Skies.Count || weather.Skies[m.Sky].Sky.Depth(m.Column).Depth < 1);
    }

    /// <summary>Everyone walks at their own pace again.</summary>
    private void RestorePaces()
    {
        foreach (var (i, pace) in weather.Pace)
            if (i < creatures.Count) creatures[i].Settings.WalkSpeed = pace;
        weather.Pace = new();
    }

    // MARK: Snow

    /// <summary>Now and then in deep enough snow: someone shivers, builds a snowman, or throws a snowball at a friend.</summary>
    private void SnowDeed()
    {
        weather.NextDeed = Elapsed + rng.Range(14, 26);
        var onFloor = Enumerable.Range(0, creatures.Count)
            .Where(j => Outside(j) && InTheSnow(j) && creatures[j].IsAtLeisure && !creatures[j].LooksAsleep).ToList();
        if (onFloor.Count == 0) return;
        var i = rng.Pick(onFloor);
        if (SkyAt(creatures[i].Position) is not { } at) return;
        var name = CharacterFor(i).Name;
        var roll = rng.NextDouble();
        var friends = onFloor.Where(j => j != i && Bonds.Bond(name, CharacterFor(j).Name) is not null
                                         && Math.Abs(creatures[j].Position.X - creatures[i].Position.X) < 500 * pixelScale).ToList();
        if (roll < 0.35 && friends.Count > 0)
            ThrowSnowball(i, rng.Pick(friends));
        else if (roll < 0.7 && weather.Snowmen.Count < 3 && weather.Skies[at.Index].Sky.CanBuildSnowman(at.Column))
        {
            creatures[i].Pause(3);
            var x = creatures[i].Position.X + (creatures[i].IsMirrored ? -1 : 1) * atlas.BodyHalfSize * sizes[i] * 2.2;
            var d = weather.Skies[at.Index].Display;
            weather.Snowmen.Add((new Pt(x, d.MinY), at.Index, (int)((x - d.MinX) / SkyPixel)));
            weather.Trace?.Invoke($"snow {name} builds a snowman");
            WeatherLine("snowman", i, force: true);
        }
        else
        {
            StyleTrigger(Effects.Trigger.Winter, i);
            if (!fxOn.ContainsKey(i)) Wear(Effects.Style.Frost, i);
            weather.Trace?.Invoke($"snow {name} shivers");
            WeatherLine("cold", i);
        }
    }

    internal void ThrowSnowball(int i, int j)
    {
        var c = creatures[i];
        var dx = c.Loop.Direction(c.Segment).Dx;
        c.Face(creatures[j].Position.X > c.Position.X ? dx : -dx);
        c.Pause(1.5);
        var p = DrawnPosition(i);
        weather.Snowballs.Add((new Pt(p.X, p.Y + atlas.BodyHalfSize * sizes[i]), i, j, 0));
        weather.Trace?.Invoke($"snow {CharacterFor(i).Name} throws a snowball at {CharacterFor(j).Name}");
        WeatherLine("throw", i, friend: j, force: true);
    }

    /// <summary>Snowballs fly in an arc for most of a second; the one hit gets a puff of snow and says so.</summary>
    private void UpdateSnowballs(double dt)
    {
        for (int k = weather.Snowballs.Count - 1; k >= 0; k--)
        {
            var b = weather.Snowballs[k];
            b.Age += dt;
            weather.Snowballs[k] = b;
            if (b.Age < SnowballFlight) continue;
            weather.Snowballs.RemoveAt(k);
            if (b.To >= creatures.Count) continue;
            var p = DrawnPosition(b.To);
            if (SkyAt(p) is { } at)
            {
                var d = weather.Skies[at.Index].Display;
                weather.Skies[at.Index].Sky.Puff((p.X - d.MinX) / SkyPixel, (d.MaxY - p.Y) / SkyPixel);
            }
            weather.Trace?.Invoke($"snow {CharacterFor(b.To).Name} is hit");
            weather.LastLine = Elapsed - WeatherLineGap;
            WeatherLine("hit", b.To, friend: b.By, force: true);
        }
    }

    // MARK: Words

    /// <summary>Someone awake and outside to say the weather's first line.</summary>
    private int? WeatherSpeaker()
    {
        var awake = Enumerable.Range(0, creatures.Count).Where(i => Outside(i) && !creatures[i].LooksAsleep && !bubbles.ContainsKey(i)).ToList();
        return awake.Count == 0 ? null : rng.Pick(awake);
    }

    /// <summary><paramref name="i"/> says its line for <paramref name="kind"/> (<paramref name="friend"/> fills
    /// <c>{friend}</c>), unless someone said one just now.</summary>
    private void WeatherLine(string kind, int? i, int? friend = null, bool force = false)
    {
        if (i is not int who || !Settings.WeatherTalk || !Settings.TalkEnabled || VoiceIsTakenNow || who >= creatures.Count || !Outside(who)) return;
        if (!force && Elapsed - weather.LastLine < WeatherLineGap) return;
        weather.LastLine = Elapsed;
        var name = CharacterFor(who).Name;
        var text = Weather.Line(name, kind, friend is int f ? CharacterFor(f).Name : "", rng);
        if (text.Length == 0) return;
        Say(text, who, builtIn: true);
        weather.Trace?.Invoke($"say {name}: {text}");
        History.Record(new ChatLog.Exchange
        {
            Time = DateTimeOffset.Now,
            Situation = L10n.Tr("The weather: %@.", weather.Spell?.Kind.Title().ToLowerInvariant() ?? "") + " " + Describe(who) + ".",
            Provider = AppSettings.BrainTitle(BrainKind.Script), Model = "",
            Lines = new List<ChatLog.Line> { new(name, text) },
        });
    }

    // MARK: Drawing

    /// <summary>Each home monitor's sky as one picture: redrawn fifteen times a second.</summary>
    private List<WeatherPicture> WeatherPictures()
    {
        if (weather.Skies.Count == 0) return new();
        if (Elapsed >= weather.NextDraw)
        {
            weather.NextDraw = Elapsed + 1.0 / 15;
            foreach (var e in weather.Skies)
            {
                e.Sky.Draw(e.Frame);
                e.Image?.Dispose();
                e.Image = EffectPlayer.Image(FXComposite.Rgba(e.Frame), e.Frame.W, e.Frame.H);
            }
        }
        var scale = SkyPixel;
        var opacity = weather.StoppingSince is double since ? (float)Math.Max(0, 1 - (Elapsed - since) / Weather.Spell.StopFade) : 1f;
        return weather.Skies.Select(e => new WeatherPicture(e.Image,
            new Rect(e.Display.MinX, e.Display.MaxY - e.Frame.H * scale, e.Frame.W * scale, e.Frame.H * scale), opacity)).ToList();
    }

    /// <summary>The snowmen and the snowballs in the air.</summary>
    private List<PropSnapshot> WeatherProps()
    {
        var props = new List<PropSnapshot>();
        if (weather.StoppingSince is not null) return props;
        var scale = SkyPixel;
        foreach (var m in weather.Snowmen)
        {
            if (m.Sky >= weather.Skies.Count) continue;
            var e = weather.Skies[m.Sky];
            var ground = e.Sky.Depth(m.Column).Depth * scale;
            props.Add(new PropSnapshot(weather.SnowmanImage, new Pt(m.At.X, e.Display.MinY + Math.Max(0, ground - scale * 2) + 15 * scale / 2), 0, scale,
                                       Size: new Size(11, 15)));
        }
        foreach (var b in weather.Snowballs)
        {
            if (b.To >= creatures.Count) continue;
            var to = DrawnPosition(b.To);
            var k = b.Age / SnowballFlight;
            var x = b.From.X + (to.X - b.From.X) * k;
            var y = b.From.Y + (to.Y - b.From.Y) * k + Math.Sin(Math.PI * k) * 70 * pixelScale;
            props.Add(new PropSnapshot(weather.SnowballImage, new Pt(x, y), 0, scale, InFront: true, Size: new Size(4, 4)));
        }
        return props;
    }
}
