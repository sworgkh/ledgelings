using System.Drawing;
using Ledgelings.Core;

namespace Ledgelings;

/// <summary>What the holidays keep between frames, the Mac's <c>HolidayState</c>.</summary>
internal sealed class HolidayState
{
    /// <summary>Whether the colony looks at the wall clock by itself. Off under the app's tests (<c>LEDGELINGS_UNDER_TEST</c>),
    /// so a test run in December carries nothing out unless the test turns it on.</summary>
    public bool Automatic = Environment.GetEnvironmentVariable("LEDGELINGS_UNDER_TEST") is null;
    /// <summary>The owner's time zone, which decides what "today" and "sunset" mean.</summary>
    public TimeZoneInfo Zone = TimeZoneInfo.Local;

    /// <summary>A creature carrying a prop out to its place: the prop's foot where it goes, and where on the carrier's
    /// loop that is.</summary>
    public sealed record Carry(int By, Pt Foot, double TargetT, double Since, int Season);
    public readonly Dictionary<Holidays.Prop, Carry> Carrying = new();
    /// <summary>The tree being dressed after it is set down: lights a second later, the star a second after.</summary>
    public double? DressedSince;

    /// <summary>Someone lighting the candles now. <c>Step</c>: -1 walking up; 0 the shamash lit; k &gt; 0, k candles lit.</summary>
    public sealed class Lighting
    {
        public int? By;
        public int Night;
        public string Key = "";
        public bool Preview;
        public double TargetT;
        public double Since;
        public int Step = -1;
        public double NextAt;
    }
    public Lighting? Lit;
    /// <summary>After a preview has lit them, the candles burn this long.</summary>
    public double? PreviewUntil;
    public int PreviewNight = 8;
    /// <summary>Creatures drifting over to look at the candles, until when.</summary>
    public readonly Dictionary<int, double> Gathering = new();
    /// <summary>Whether the first look after launch has been taken: a night already burning is lit at once.</summary>
    public bool Looked;
    public double NextLook;
    /// <summary>The night burning now, as of the last look; whether the tree's lights are on; presents today.</summary>
    public Holidays.Night? Burning;
    public bool TreeLights;
    public bool Presents;
    public string? PresentsSaidOn;
    /// <summary>The prop in the owner's hand, where on it they grabbed it (from its foot), and where it is now.</summary>
    public (Holidays.Prop Prop, Vec Grab, Pt At)? Drag;
    public Holidays.Prop? Hovered;
    /// <summary>Pictures already made, by what they show.</summary>
    public readonly Dictionary<string, Bitmap?> Images = new();
    /// <summary>Every step, as it happens (a test, the console).</summary>
    public Action<string>? Trace;
}

/// <summary>
/// Hanukkah and Christmas (SPEC §7.22), the Mac's <c>Colony+Holidays</c>: the hanukkiah and the tree, carried out by a
/// free creature, lit at sunset, dragged and put away. The date and the sunset come from the owner's wall clock
/// (<see cref="Now"/>) and place (Settings › Holidays). There is no <c>--holiday-film</c> on Windows, as there is no
/// <c>--weather-film</c>: the Mac's films render offscreen with AppKit.
/// </summary>
public sealed partial class Colony
{
    /// <summary>Screen points per pixel of the props, before the monitor's own pixel scale.</summary>
    public const double HolidayScale = 3;
    /// <summary>How long a carrier or a lighter may take to get there before the prop is simply put down, or lit.</summary>
    public const double HolidayWalkLimit = 40;
    public const double CandleGap = 0.8;
    public const double PreviewSeconds = 60;

    private readonly HolidayState holiday = new();
    private HolidayBook? holidayBook;
    /// <summary>Where the hanukkiah and the tree stand, and whether they are out.</summary>
    public HolidayBook HolidayBook => holidayBook ??= new HolidayBook(Spend.Ledger.Directory);

    /// <summary>Screen pixels per art pixel of the props.</summary>
    private double HolidayPixel => HolidayScale * pixelScale;

    private Holidays.Place HolidayPlace => new(Settings.HolidayLatitude, Settings.HolidayLongitude, holiday.Zone);

    private bool HolidayEnabled(Holidays.Prop prop) => prop == Holidays.Prop.Hanukkiah ? Settings.HanukkahEnabled : Settings.ChristmasEnabled;

    private static Size PropSize(Holidays.Prop prop) => prop == Holidays.Prop.Hanukkiah
        ? new Size(Holidays.HanukkiahSize.W, Holidays.HanukkiahSize.H) : new Size(Holidays.TreeSize.W, Holidays.TreeSize.H);

    /// <summary>Whether the prop stands on the screen now (out and not put away, its feature on), carried or not.</summary>
    public bool PropShown(Holidays.Prop prop) =>
        HolidayEnabled(prop) && (HolidayBook.Book[prop].IsShown
            || (prop == Holidays.Prop.Hanukkiah && holiday.PreviewUntil is not null && holiday.Lit?.Preview != false));

    // MARK: Every frame

    private void UpdateHolidays()
    {
        if (holiday.Automatic && Elapsed >= holiday.NextLook) LookAtTheCalendar();
        UpdateCarrying();
        UpdateLighting();
        foreach (var i in holiday.Gathering.Where(g => g.Value <= Elapsed || g.Key >= creatures.Count).Select(g => g.Key).ToList()) holiday.Gathering.Remove(i);
        foreach (var i in holiday.Gathering.Keys)
            if (BesideTarget(Holidays.Prop.Hanukkiah, i) is double t) creatures[i].HeadToward(t, 10);
        if (holiday.PreviewUntil is double until && until <= Elapsed && holiday.Lit is null)
        {
            holiday.PreviewUntil = null;
            holiday.Trace?.Invoke("preview over: the candles go dark");
        }
    }

    /// <summary>Once a second: what the date says should be out, lit and twinkling.</summary>
    private void LookAtTheCalendar()
    {
        holiday.NextLook = Elapsed + 1;
        var date = Now();
        var place = HolidayPlace;
        var first = !holiday.Looked;
        holiday.Looked = true;
        if (hideout.IsActive) return;
        var book = HolidayBook;
        if (Settings.HanukkahEnabled)
        {
            var season = Holidays.Hanukkah.Season(date, place);
            var kept = book.Book.Hanukkiah;
            if (Holidays.Hanukkah.IsSetUpTime(date, place) && kept.OutSeason != season && kept.HiddenSeason != season)
            {
                if (kept.IsShown) book.Change(b => b.Hanukkiah.OutSeason = season);       // left out since last year: it is already there
                else if (!holiday.Carrying.ContainsKey(Holidays.Prop.Hanukkiah)) CarryOut(Holidays.Prop.Hanukkiah, season);
            }
            var burning = Holidays.Hanukkah.Burning(date, place, Settings.CandleRules);
            if (burning?.Key != holiday.Burning?.Key)
                holiday.Trace?.Invoke(burning is null ? "the candles go out" : $"night {burning.Number} burning until {HolidayClock(burning.OutAt)}");
            holiday.Burning = burning;
            if (burning is { } night && book.Book.LitNight != night.Key && book.Book.Hanukkiah.IsShown
                && !holiday.Carrying.ContainsKey(Holidays.Prop.Hanukkiah) && holiday.Lit is null)
            {
                if (first)
                {
                    // Sunset came while the app was closed: tonight's candles are simply burning.
                    book.Change(b => b.LitNight = night.Key);
                    holiday.Trace?.Invoke($"launch on night {night.Number}: lit at once");
                }
                else StartLighting(night.Number, night.Key, preview: false);
            }
        }
        else holiday.Burning = null;
        if (Settings.ChristmasEnabled)
        {
            var rules = Settings.TreeRules;
            var season = Holidays.Christmas.Season(date, rules, place);
            var kept = book.Book.Tree;
            if (Holidays.Christmas.IsTakenDown(date, rules, place) && kept.IsShown)
            {
                book.Change(b => { b.Tree.OutSeason = season; b.Tree.HiddenSeason = season; });
                holiday.Trace?.Invoke("tree comes down on its date");
            }
            else if (Holidays.Christmas.IsSetUpTime(date, rules, place) && kept.OutSeason != season && kept.HiddenSeason != season)
            {
                if (kept.IsShown) book.Change(b => b.Tree.OutSeason = season);
                else if (!holiday.Carrying.ContainsKey(Holidays.Prop.Tree)) CarryOut(Holidays.Prop.Tree, season);
            }
            var lights = Holidays.Christmas.LightsOn(date, Settings.ChristmasLightsUntilHour, place);
            if (lights != holiday.TreeLights) holiday.Trace?.Invoke(lights ? "tree lights on" : "tree lights off");
            holiday.TreeLights = lights;
            holiday.Presents = Settings.ChristmasPresents && Holidays.Christmas.IsPresentsDay(date, place);
            var today = place.Local(date).ToString("yyyy-MM-dd");
            if (holiday.Presents && book.Book.Tree.IsShown && !holiday.Carrying.ContainsKey(Holidays.Prop.Tree) && holiday.PresentsSaidOn != today
                && FreeCreatures().FirstOrDefault(-1) is var i && i >= 0)
            {
                holiday.PresentsSaidOn = today;
                holiday.Trace?.Invoke("presents under the tree");
                HolidayLine("presents", i);
            }
        }
    }

    /// <summary>"19:42" in the owner's time zone, for the trace.</summary>
    private string HolidayClock(DateTimeOffset date) => HolidayPlace.Local(date).ToString("HH:mm");

    // MARK: Carrying out

    /// <summary>Creatures free for a holiday errand: awake, at leisure, not talking, carried, hidden, playing or moving.</summary>
    private List<int> FreeCreatures() =>
        Enumerable.Range(0, creatures.Count).Where(i =>
        {
            var c = creatures[i];
            return !hideout.IsInside(i) && !IsMoving(i) && !busy.Contains(i) && c.IsAtLeisure && !c.LooksAsleep && !c.IsHeld
                && holiday.Carrying.Values.All(k => k.By != i) && holiday.Lit?.By != i;
        }).ToList();

    /// <summary>A creature takes the prop out to where it stands (its saved place, or its usual one); with nobody free,
    /// it is simply there.</summary>
    private void CarryOut(Holidays.Prop prop, int season)
    {
        var foot = PropFoot(prop);
        (int I, double T, double Away)? pick = null;
        foreach (var i in FreeCreatures())
        {
            var loop = creatures[i].Loop;
            var half = atlas.BodyHalfSize * sizes[i];
            var hit = loop.Nearest(new Pt(foot.X, foot.Y + half));
            if (hit.Distance >= half + 12) continue;
            var d = loop.Wrap(hit.T - creatures[i].T);
            var away = Math.Min(d, loop.Length - d);
            if (pick is null || away < pick.Value.Away) pick = (i, hit.T, away);
        }
        if (pick is not { } p)
        {
            SetDown(prop, foot, season, null);
            return;
        }
        holiday.Carrying[prop] = new HolidayState.Carry(p.I, foot, p.T, Elapsed, season);
        holiday.Trace?.Invoke($"{prop.Code()} carried out by {CharacterFor(p.I).Name}");
    }

    private void UpdateCarrying()
    {
        foreach (var (prop, carry) in holiday.Carrying.ToList())
        {
            var i = carry.By;
            if (i >= creatures.Count || creatures[i].IsHeld || creatures[i].LooksAsleep || hideout.IsInside(i) || Elapsed - carry.Since >= HolidayWalkLimit)
            {
                holiday.Carrying.Remove(prop);
                SetDown(prop, carry.Foot, carry.Season, null);
                continue;
            }
            var loop = creatures[i].Loop;
            var d = loop.Wrap(carry.TargetT - creatures[i].T);
            if (Math.Min(d, loop.Length - d) <= 8)
            {
                holiday.Carrying.Remove(prop);
                creatures[i].Pause(1.5);
                SetDown(prop, carry.Foot, carry.Season, i);
            }
            else creatures[i].HeadToward(carry.TargetT, 4);
        }
    }

    /// <summary>The prop is out: saved as out this season, at this place. The tree is dressed next.</summary>
    private void SetDown(Holidays.Prop prop, Pt foot, int season, int? by)
    {
        HolidayBook.Change(b =>
        {
            b[prop].OutSeason = season;
            b[prop].HiddenSeason = null;
            b[prop].X = foot.X;
            b[prop].Y = foot.Y;
        });
        if (prop == Holidays.Prop.Tree) holiday.DressedSince = Elapsed;
        var who = by is int w ? CharacterFor(w).Name : "nobody";
        holiday.Trace?.Invoke($"{prop.Code()} set down at ({(int)foot.X}, {(int)foot.Y}) by {who}");
        if (by is int i) HolidayLine(prop == Holidays.Prop.Hanukkiah ? "hanukkiah" : "tree", i);
    }

    // MARK: Lighting

    /// <summary>Someone walks up and lights the shamash, then tonight's candles one by one, newest first. A preview
    /// (Light the Candles Now) does the same and counts for nothing.</summary>
    private void StartLighting(int night, string key, bool preview)
    {
        var preferred = Settings.HanukkahLighter;
        var free = FreeCreatures().Where(i => BesideTarget(Holidays.Prop.Hanukkiah, i) is not null).ToList();
        var footX = PropFoot(Holidays.Prop.Hanukkiah).X;
        int? chosen = free.Cast<int?>().FirstOrDefault(i => CharacterFor(i!.Value).Name == preferred)
            ?? (free.Count == 0 ? null : free.MinBy(i => Math.Abs(creatures[i].Position.X - footX)));
        holiday.Lit = new HolidayState.Lighting
        {
            By = chosen, Night = night, Key = key, Preview = preview,
            TargetT = chosen is int c ? BesideTarget(Holidays.Prop.Hanukkiah, c) ?? 0 : 0, Since = Elapsed,
        };
        if (preview) { holiday.PreviewNight = night; holiday.PreviewUntil = Elapsed + PreviewSeconds; }
        holiday.Trace?.Invoke($"lighting night {night}{(preview ? " (preview)" : "")}: {(chosen is int who ? CharacterFor(who).Name : "nobody free, lit at once")}");
        if (chosen is null) FinishLighting();
    }

    private void UpdateLighting()
    {
        if (holiday.Lit is not { } l) return;
        if (l.By is not int i || i >= creatures.Count || creatures[i].IsHeld || hideout.IsInside(i)) { FinishLighting(); return; }
        if (l.Step < 0)
        {
            var loop = creatures[i].Loop;
            var d = loop.Wrap(l.TargetT - creatures[i].T);
            if (Math.Min(d, loop.Length - d) <= 6)
            {
                creatures[i].Face(PropFoot(Holidays.Prop.Hanukkiah).X >= creatures[i].Position.X ? 1 : -1);
                creatures[i].Pause(CandleGap * (l.Night + 2) + 1);
                l.Step = 0;
                l.NextAt = Elapsed + CandleGap;
                holiday.Trace?.Invoke($"{CharacterFor(i).Name} lights the shamash");
                HolidayLine("light", i);
            }
            else if (Elapsed - l.Since > HolidayWalkLimit) FinishLighting();
            else creatures[i].HeadToward(l.TargetT, 3);
        }
        else if (Elapsed >= l.NextAt)
        {
            l.Step += 1;
            l.NextAt = Elapsed + CandleGap;
            if (l.Step <= l.Night)
            {
                var candle = Holidays.Hanukkah.LightingOrder(l.Night)[l.Step - 1];
                holiday.Trace?.Invoke($"candle {candle} lit ({l.Step} of {l.Night})");
            }
            if (l.Step >= l.Night) FinishLighting();
        }
    }

    /// <summary>All of tonight's candles burn; the night is remembered as lit (not a preview), and a friend or two
    /// drifts over to look.</summary>
    private void FinishLighting()
    {
        if (holiday.Lit is not { } l) return;
        holiday.Lit = null;
        if (!l.Preview) HolidayBook.Change(b => b.LitNight = l.Key);
        holiday.Trace?.Invoke($"night {l.Night} burning: {l.Night} candles and the shamash");
        var near = FreeCreatures().Where(i => i != l.By && BesideTarget(Holidays.Prop.Hanukkiah, i) is not null).Take(2).ToList();
        for (int k = 0; k < near.Count; k++)
        {
            holiday.Gathering[near[k]] = Elapsed + 8;
            if (k == 0) HolidayLine("gather", near[k]);
        }
        if (near.Count > 0) holiday.Trace?.Invoke("gathering: " + string.Join(", ", near.Select(i => CharacterFor(i).Name)));
    }

    /// <summary>Where on creature <paramref name="i"/>'s loop it stands beside the prop: just to the side it is on.</summary>
    private double? BesideTarget(Holidays.Prop prop, int i)
    {
        var foot = PropFoot(prop);
        var half = atlas.BodyHalfSize * sizes[i];
        var side = creatures[i].Position.X < foot.X ? -1 : 1;
        var stand = new Pt(foot.X + side * (PropSize(prop).Width * HolidayPixel / 2 + half + 2), foot.Y + half);
        var hit = creatures[i].Loop.Nearest(stand);
        return hit.Distance < half + 12 ? hit.T : null;
    }

    // MARK: The tray

    /// <summary>Light the Candles Now: a creature lights tonight's number (or all eight outside Hanukkah) for a minute.</summary>
    public void PreviewCandles()
    {
        if (!Settings.HanukkahEnabled) return;
        holiday.Lit = null;
        StartLighting(holiday.Burning?.Number ?? 8, "preview", preview: true);
    }

    /// <summary>Put Away: it goes, and stays away until next season (or Bring Out).</summary>
    public void PutAway(Holidays.Prop prop)
    {
        var season = CurrentSeason(prop);
        holiday.Carrying.Remove(prop);
        if (prop == Holidays.Prop.Hanukkiah) { holiday.Lit = null; holiday.PreviewUntil = null; holiday.Gathering.Clear(); }
        HolidayBook.Change(b => { b[prop].OutSeason = season; b[prop].HiddenSeason = season; });
        holiday.Trace?.Invoke($"{prop.Code()} put away");
        Render();
    }

    /// <summary>Bring Out: a creature carries it out again now, whatever the date.</summary>
    public void BringOut(Holidays.Prop prop)
    {
        var season = CurrentSeason(prop);
        HolidayBook.Change(b => { b[prop].HiddenSeason = null; if (b[prop].IsShown) b[prop].OutSeason = season; });
        if (!HolidayBook.Book[prop].IsShown && !holiday.Carrying.ContainsKey(prop)) CarryOut(prop, season);
        holiday.Trace?.Invoke($"{prop.Code()} brought out");
        holiday.NextLook = 0;
    }

    /// <summary>The tray's Holidays: <c>hide hanukkiah</c>, <c>show hanukkiah</c>, <c>hide tree</c>, <c>show tree</c>,
    /// <c>light</c>, as the Mac's <c>playHoliday</c>.</summary>
    public void PlayHoliday(string name)
    {
        switch (name)
        {
            case "hide hanukkiah": PutAway(Holidays.Prop.Hanukkiah); break;
            case "show hanukkiah": BringOut(Holidays.Prop.Hanukkiah); break;
            case "hide tree": PutAway(Holidays.Prop.Tree); break;
            case "show tree": BringOut(Holidays.Prop.Tree); break;
            case "light": PreviewCandles(); break;
        }
    }

    private int CurrentSeason(Holidays.Prop prop) => prop == Holidays.Prop.Hanukkiah
        ? Holidays.Hanukkah.Season(Now(), HolidayPlace)
        : Holidays.Christmas.Season(Now(), Settings.TreeRules, HolidayPlace);

    // MARK: Where

    /// <summary>The prop's foot: where it was left, if that is still on a floor, else its usual place on the home
    /// monitor's bottom edge (the hanukkiah a third of the way along, the tree two thirds).</summary>
    internal Pt PropFoot(Holidays.Prop prop)
    {
        var kept = HolidayBook.Book[prop];
        if (kept.X is double x && kept.Y is double y && FloorPoint(new Pt(x, y), prop) is Pt on && on.DistanceTo(new Pt(x, y)) < 2) return on;
        var frames = HomeFrames;
        var screen = frames.Count > 0 ? frames[0] : monitors.Count > 0 ? monitors[0].Frame : new Rect(0, 0, 1440, 900);
        var usual = screen.MinX + screen.Width * (prop == Holidays.Prop.Hanukkiah ? 0.3 : 0.7);
        return FloorPoint(new Pt(usual, screen.MinY), prop) ?? new Pt(usual, screen.MinY);
    }

    /// <summary>The nearest place on a floor of the home monitors (a bottom edge) where the whole prop fits.</summary>
    private Pt? FloorPoint(Pt p, Holidays.Prop prop)
    {
        var half = PropSize(prop).Width * HolidayPixel / 2;
        var floors = new EdgeWorld(HomeFrames, 0).Floors.Where(f => f.To - f.From > half * 2);
        Pt? best = null;
        foreach (var f in floors)
        {
            var at = new Pt(Math.Min(Math.Max(p.X, f.From + half), f.To - half), f.Y);
            if (best is not Pt b || at.DistanceTo(p) < b.DistanceTo(p)) best = at;
        }
        return best;
    }

    /// <summary>How far up a prop standing at <paramref name="foot"/> is drawn: on top of the taskbar when it runs along
    /// that monitor's bottom, so it never sits over the taskbar and takes its clicks. Its saved foot stays on the floor.</summary>
    private double TaskbarLift(Pt foot) =>
        HomeMonitors.FirstOrDefault(m => m.Frame.MinX <= foot.X && foot.X <= m.Frame.MaxX && Math.Abs(foot.Y - m.Frame.MinY) < 1)?.BottomInset ?? 0;

    /// <summary>Where the prop's base is drawn: its foot, lifted over the taskbar; under the hand, where the hand has it.</summary>
    private Pt PropBase(Holidays.Prop prop)
    {
        if (holiday.Drag is { } d && d.Prop == prop) return d.At;
        var foot = PropFoot(prop);
        return new Pt(foot.X, foot.Y + TaskbarLift(foot));
    }

    /// <summary>The prop under <paramref name="point"/>, if it stands there (not while carried).</summary>
    internal Holidays.Prop? HolidayPropAt(Pt point)
    {
        foreach (var prop in Holidays.Props)
        {
            if (!PropShown(prop) || holiday.Carrying.ContainsKey(prop)) continue;
            var foot = PropBase(prop);
            var size = PropSize(prop);
            double w = size.Width * HolidayPixel / 2 + 2, h = size.Height * HolidayPixel + 2;
            if (Math.Abs(point.X - foot.X) <= w && point.Y >= foot.Y - 2 && point.Y <= foot.Y + h) return prop;
        }
        return null;
    }

    // MARK: The hand

    private bool HoldingProp => holiday.Drag is not null;

    private void GrabProp(Holidays.Prop prop, Pt point)
    {
        var foot = PropBase(prop);
        holiday.Drag = (prop, new Vec(foot.X - point.X, foot.Y - point.Y), foot);
        holiday.Trace?.Invoke($"{prop.Code()} lifted");
    }

    private void DragProp(Pt point)
    {
        if (holiday.Drag is not { } d) return;
        holiday.Drag = (d.Prop, d.Grab, new Pt(point.X + d.Grab.Dx, point.Y + d.Grab.Dy));
    }

    /// <summary>Let go: it lands on the nearest floor, and that is its place now.</summary>
    private void DropProp()
    {
        if (holiday.Drag is not { } d) return;
        holiday.Drag = null;
        var foot = FloorPoint(d.At, d.Prop) ?? PropFoot(d.Prop);
        HolidayBook.Change(b => { b[d.Prop].X = foot.X; b[d.Prop].Y = foot.Y; });
        holiday.Trace?.Invoke($"{d.Prop.Code()} moved to ({(int)foot.X}, {(int)foot.Y})");
    }

    // MARK: Words

    private void HolidayLine(string kind, int i)
    {
        if (!Settings.HolidayTalk || !Settings.TalkEnabled || i >= creatures.Count || bubbles.ContainsKey(i) || VoiceIsTakenNow) return;
        var name = CharacterFor(i).Name;
        var text = Holidays.Line(name, kind, rng);
        if (text.Length == 0) return;
        Say(text, i, builtIn: true);
        holiday.Trace?.Invoke($"say {name}: {text}");
        History.Record(new ChatLog.Exchange
        {
            Time = DateTimeOffset.Now,
            Situation = string.Join(" ", new[] { AlmanacSentence, TimeOfDay, Describe(i) + "." }.Where(s => s.Length > 0)),
            Provider = AppSettings.BrainTitle(BrainKind.Script), Model = "",
            Lines = new List<ChatLog.Line> { new(name, text) },
        });
    }

    // MARK: Drawing

    /// <summary>Which flames burn now: the ones lit so far while someone lights them, a preview's, or tonight's once lit.</summary>
    internal Holidays.Flames HanukkiahFlames()
    {
        var step = (int)(Elapsed * 6);
        if (holiday.Lit is { } l)
        {
            if (l.Step < 0) return new Holidays.Flames(Step: step);
            var order = Holidays.Hanukkah.LightingOrder(l.Night);
            return new Holidays.Flames(true, order.Take(Math.Max(0, l.Step)).ToHashSet(), step);
        }
        if (holiday.PreviewUntil is not null) return Holidays.Flames.Night(holiday.PreviewNight, step);
        if (holiday.Burning is { } night && HolidayBook.Book.LitNight == night.Key) return Holidays.Flames.Night(night.Number, step);
        return new Holidays.Flames(Step: step);
    }

    private Holidays.Dress TreeDress()
    {
        var stage = holiday.DressedSince is double since ? Math.Min(2, (int)((Elapsed - since) / 1.2)) : 2;
        if (stage >= 2) holiday.DressedSince = null;
        return new Holidays.Dress(stage, holiday.TreeLights, (int)(Elapsed * 2), holiday.Presents);
    }

    private Bitmap? HolidayImage(string key, Func<Weather.Art> art)
    {
        if (holiday.Images.TryGetValue(key, out var made)) return made;
        made = WeatherState.Image(art());
        holiday.Images[key] = made;
        return made;
    }

    /// <summary>The words on the hover tag: what the hand can do with it.</summary>
    internal static string PropTip(Holidays.Prop prop) => prop == Holidays.Prop.Hanukkiah
        ? L10n.Tr("Drag to move the hanukkiah · right-click to put it away")
        : L10n.Tr("Drag to move the tree · right-click to put it away");

    private List<PropSnapshot> HolidayProps()
    {
        var props = new List<PropSnapshot>();
        // The cache is let go of before this frame's pictures are taken from it, never while one is on screen.
        if (holiday.Images.Count > 200)
        {
            foreach (var b in holiday.Images.Values) b?.Dispose();
            holiday.Images.Clear();
        }
        var s = HolidayPixel;
        foreach (var prop in Holidays.Props)
        {
            holiday.Carrying.TryGetValue(prop, out var carried);
            if (carried is null && !PropShown(prop)) continue;
            var size = PropSize(prop);
            Bitmap? image;
            if (prop == Holidays.Prop.Hanukkiah)
            {
                var f = carried is null ? HanukkiahFlames() : Holidays.Flames.Dark;
                image = HolidayImage(f.Key, () => Holidays.Hanukkiah(f));
            }
            else
            {
                var d = carried is null ? TreeDress() : new Holidays.Dress(Stage: 0);
                image = HolidayImage(d.Key, () => Holidays.Tree(d));
            }
            if (carried is not null && carried.By < creatures.Count)
            {
                // Held up over the carrier's head, turning with it.
                var i = carried.By;
                var p = DrawnPosition(i);
                var r = creatures[i].Rotation;
                double upX = -Math.Sin(r), upY = Math.Cos(r);
                var lift = atlas.BodyHalfSize * sizes[i] + size.Height * s / 2;
                props.Add(new PropSnapshot(image, new Pt(p.X + upX * lift, p.Y + upY * lift), r, s, InFront: true, Size: size));
                continue;
            }
            var foot = PropBase(prop);
            props.Add(new PropSnapshot(image, new Pt(foot.X, foot.Y + size.Height * s / 2), 0, s, Size: size));
            if (holiday.Hovered == prop && holiday.Drag is null)
            {
                var words = PropTip(prop);
                var key = "tag " + words;
                if (!holiday.Images.TryGetValue(key, out var tag)) holiday.Images[key] = tag = PixelText.Image(words, PixelText.Board);
                if (tag is null) continue;
                var tagScale = Math.Max(2, Math.Round(2 * pixelScale));
                props.Add(new PropSnapshot(tag, new Pt(foot.X, foot.Y + size.Height * s + tag.Height * tagScale / 2 + 6), 0, tagScale,
                                           InFront: true, Size: new Size(tag.Width, tag.Height)));
            }
        }
        return props;
    }
}
