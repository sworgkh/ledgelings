using System.Globalization;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Shapes;
using Ledgelings.Core;
using Microsoft.Win32;

namespace Ledgelings.UI;

/// <summary>
/// The fatigue stats (SPEC §7.21), the Mac's <c>FatigueStats.swift</c>: a sheet of pixel paper with four pages (the trend,
/// every check, the week with its links, how it all works) and Export CSV, Export JSON and Import… in its title line.
/// 1–4 the pages, Up and Down the checks, Esc closes.
/// </summary>
public sealed class FatigueStatsController
{
    public const double SheetWidth = 880, SheetHeight = 580;
    public enum Page { Trend, Sessions, Week, How }

    /// <summary>One session as a row and a point.</summary>
    public sealed record Row(Fatigue.Session Session, Fatigue.Metrics Metrics, string Standing, Fatigue.Level? Level);

    private readonly AppSettings settings;
    public FatigueBook Book { get; }
    private FatigueStatsWindow? window;
    public Page Shown { get; set; } = Page.Trend;
    public IReadOnlyList<Row> Rows { get; private set; } = Array.Empty<Row>();
    public Guid? Chosen { get; set; }
    public Fatigue.Baseline? Baseline { get; private set; }
    public Fatigue.Week? Week { get; private set; }
    public IReadOnlyList<Fatigue.Link> Links { get; private set; } = Array.Empty<Fatigue.Link>();
    public int Streak { get; private set; }
    public string Status { get; set; } = "";
    public int LapseMs => settings.FatigueLapseMs;
    internal AppSettings Settings => settings;
    public bool IsUp => window is not null;

    public FatigueStatsController(AppSettings settings, FatigueBook book)
    {
        this.settings = settings;
        Book = book;
    }

    public IReadOnlyList<Row> Valid => Rows.Where(r => r.Session.IsValid).ToList();
    public Row? ChosenRow => Rows.FirstOrDefault(r => r.Session.Id == Chosen);

    public void Load(DateTimeOffset? at = null)
    {
        var now = at ?? DateTimeOffset.Now;
        var rules = settings.FatigueRules;
        var sessions = Book.Sessions;
        Rows = sessions.Select(s =>
        {
            var st = Fatigue.StandingOf(s, sessions, rules);
            var word = st.Invalid is not null ? L10n.Tr("not counted") : st.Verdict is { } v ? v.Level.Title().ToLower(Languages.Current.Culture()) : L10n.Tr("day %d of %d", st.Day, st.Of);
            return new Row(s, s.MetricsAt(rules.LapseMs), word, st.Verdict?.Level);
        }).ToList();
        if (Chosen is null || Rows.All(r => r.Session.Id != Chosen)) Chosen = Rows.LastOrDefault()?.Session.Id;
        Baseline = Fatigue.BaselineOf(sessions, now.AddSeconds(1), rules, settings.FatigueMinutes * 60.0);
        Week = Fatigue.WeekOf(sessions, now, rules.LapseMs);
        Links = Fatigue.Links(sessions, rules.LapseMs, settings.FatigueTags);
        Streak = Fatigue.Streak(sessions, now);
    }

    public void Toggle() { if (IsUp) Close(); else Show(); }

    public void Show(Page? page = null)
    {
        Load();
        if (page is { } p) Shown = p;
        if (window is not null) { window.Redraw(); window.Activate(); return; }
        window = new FatigueStatsWindow(this);
        window.Closed += (s, _) => { if (ReferenceEquals(window, s)) window = null; };
        window.Show();
        window.Activate();
    }

    public void Close()
    {
        if (window is not { } w) return;
        window = null;
        w.Close();
    }

    public void Redraw() => window?.Redraw();

    internal bool Key(Key key)
    {
        switch (key)
        {
            case System.Windows.Input.Key.Escape: Close(); return true;
            case System.Windows.Input.Key.D1: Shown = Page.Trend; break;
            case System.Windows.Input.Key.D2: Shown = Page.Sessions; break;
            case System.Windows.Input.Key.D3: Shown = Page.Week; break;
            case System.Windows.Input.Key.D4: Shown = Page.How; break;
            case System.Windows.Input.Key.Up when Shown == Page.Sessions: Step(-1); break;
            case System.Windows.Input.Key.Down when Shown == Page.Sessions: Step(1); break;
            default: return false;
        }
        Redraw();
        return true;
    }

    /// <summary>The next or previous check in the list, newest first.</summary>
    public void Step(int by)
    {
        var list = Rows.Reverse().ToList();
        var at = list.FindIndex(r => r.Session.Id == Chosen);
        if (list.Count == 0) return;
        Chosen = list[at < 0 ? 0 : Math.Clamp(at + by, 0, list.Count - 1)].Session.Id;
    }

    public void Export(bool csv)
    {
        var dialog = new SaveFileDialog { FileName = $"fatigue-{DateTime.Now:yyyy-MM-dd}.{(csv ? "csv" : "json")}", Filter = csv ? "CSV|*.csv" : "JSON|*.json" };
        if (dialog.ShowDialog() != true) return;
        try
        {
            Book.Export(dialog.FileName);
            Status = L10n.Tr("Saved %@ to %@", L10n.TrCount(Book.Sessions.Count, "check", "checks"), System.IO.Path.GetFileName(dialog.FileName));
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { Status = L10n.Tr("Could not save: %@", e.Message); }
        Redraw();
    }

    public void Import()
    {
        var dialog = new OpenFileDialog { Filter = "CSV, JSON|*.csv;*.json" };
        if (dialog.ShowDialog() != true) return;
        try
        {
            var added = Book.Import(dialog.FileName);
            Load();
            Status = L10n.Tr("Imported %@ from %@", L10n.TrCount(added, "new check", "new checks"), System.IO.Path.GetFileName(dialog.FileName));
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or Fatigue.ImportException or System.Text.Json.JsonException)
        {
            Status = L10n.Tr("Could not import %@: not a fatigue CSV or JSON from Ledgelings.", System.IO.Path.GetFileName(dialog.FileName));
        }
        Redraw();
    }

    public static string Title(Page page) => L10n.Tr(page switch
    {
        Page.Trend => "TREND", Page.Sessions => "EVERY CHECK", Page.Week => "WEEK AND LINKS", _ => "HOW THIS WORKS",
    });

    public static IReadOnlyList<(string Head, string Text)> HowSections => new[]
    {
        (L10n.Tr("WHAT THIS IS"), Fatigue.NotMedical),
        (L10n.Tr("THE REACTION TEST"), L10n.Tr("A brief psychomotor vigilance test, PVT-B (Basner, Mollicone & Dinges, Acta Astronautica 2011): 3 minutes, a counter appearing 1 to 4 seconds apart, a press as fast as you can. It is sensitive to lost sleep while barely improving with practice once the first days are over.")),
        (L10n.Tr("HOW SLEEPY YOU FEEL"), L10n.Tr("The Karolinska Sleepiness Scale (Åkerstedt & Gillberg, International Journal of Neuroscience 1990): 1, extremely alert, to 9, fighting sleep, about the last few minutes.")),
        (L10n.Tr("THE NUMBERS"), L10n.Tr("Median reaction: the middle of your reaction times, untouched by one odd press. Speed: the mean of 1/RT, reactions per second; it sinks when you slow down. Lapses: reactions of 355 ms or slower (as set), the moments attention slips. False starts: a press before the counter, or faster than 100 ms. Slowest 10 %: the mean of your slowest tenth. Lapses plus false starts: PVT-B's own summary.")),
        (L10n.Tr("YOUR USUAL AND THE VERDICT"), L10n.Tr("The first 5 valid days (as set) only learn: people speed up with practice at first. After them, today is compared with the median and spread (median absolute deviation) of your last 14 valid checks. Lapses and speed each become a score of how far from your usual they are; a fifth of the verdict is how sleepy you feel against your own usual. Sharp, Normal for you, Below your usual, Significantly impaired. The raw numbers are always beside it.")),
        (L10n.Tr("WHAT IT CANNOT KNOW"), L10n.Tr("Keyboards, mice, touchpads and screens each add their own delay, from a few to tens of milliseconds, so checks on another screen, refresh rate or input are not comparable; it warns when they change. Your time of day matters: alertness has its own daily rhythm, so a check at the same hour reads best. The counter is timed from the frame it is drawn on and the press from when Windows hands it over, to within about one frame (17 ms at 60 Hz). Practice still helps a little.")),
        (L10n.Tr("WHERE IT IS KEPT"), L10n.Tr("Every check, every reaction with its time, the screen, its refresh rate and the input, in fatigue.json in the app's folder on this computer, the same file the Mac writes. Nothing is sent anywhere. Export writes CSV or JSON; import adds checks back, never twice.")),
    };
}

/// <summary>The stats window: the paper on its own, dragged by any spot a control does not take.</summary>
internal sealed class FatigueStatsWindow : Window
{
    private static readonly Brush ink = Frozen(40, 34, 58), softInk = Frozen(92, 86, 120), faintInk = Frozen(150, 146, 170);
    private static readonly Brush orange = Frozen(255, 138, 61), band = Frozen(255, 217, 179), bars = Frozen(190, 186, 204);
    private static readonly FontFamily mono = new("Consolas");
    private readonly FatigueStatsController controller;
    private readonly ContentControl content = new();

    public FatigueStatsWindow(FatigueStatsController controller)
    {
        this.controller = controller;
        Title = L10n.Tr("FATIGUE STATS");
        WindowStyle = WindowStyle.None;
        AllowsTransparency = true;
        Background = Brushes.Transparent;
        ResizeMode = ResizeMode.NoResize;
        ShowInTaskbar = false;
        Width = FatigueStatsController.SheetWidth;
        Height = FatigueStatsController.SheetHeight;
        UseLayoutRounding = true;
        SnapsToDevicePixels = true;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        var image = new Image
        {
            Source = Bitmaps.ToSource(ScreenOverlay.PaperImage((int)(FatigueStatsController.SheetWidth / ReminderNote.Pixel), (int)(FatigueStatsController.SheetHeight / ReminderNote.Pixel))),
            Stretch = Stretch.Fill,
        };
        RenderOptions.SetBitmapScalingMode(image, BitmapScalingMode.NearestNeighbor);
        Content = new Grid { Children = { image, content } };
        MouseLeftButtonDown += (_, e) => { if (e.ButtonState == MouseButtonState.Pressed) DragMove(); };
        PreviewKeyDown += (_, e) => { if (controller.Key(e.Key)) e.Handled = true; };
        Loaded += (_, _) => Redraw();
    }

    private static SolidColorBrush Frozen(byte r, byte g, byte b)
    {
        var brush = new SolidColorBrush(Color.FromRgb(r, g, b));
        brush.Freeze();
        return brush;
    }

    private TextBlock Words(string text, double size, Brush brush, FontWeight? weight = null) =>
        new() { Text = text, FontFamily = mono, FontSize = size, FontWeight = weight ?? FontWeights.Heavy, Foreground = brush, TextWrapping = TextWrapping.Wrap };

    private PixelBox Button(string words, bool chosen, Action act, string? tip = null, double size = Pixel.SmallButton)
    {
        var text = Words(words, size, PixelBox.Rim);
        text.TextWrapping = TextWrapping.NoWrap;
        text.Margin = new Thickness(9, 5, 9, 5);
        var face = new PixelBox { Look = chosen ? PixelBox.Finish.Chosen : PixelBox.Finish.Raised, Cursor = Cursors.Hand, Margin = new Thickness(0, 0, Look.S, 0), Child = text };
        if (tip is not null) { face.ToolTip = tip; System.Windows.Automation.AutomationProperties.SetName(face, tip); }
        face.MouseLeftButtonUp += (_, e) => { e.Handled = true; act(); };
        return face;
    }

    public void Redraw()
    {
        var c = controller;
        var dock = new DockPanel { Margin = new Thickness(33, 24, 33, 20) };
        var hints = Words(c.Status.Length > 0 ? c.Status : L10n.Tr("1–4 PAGES  ↑↓ CHECKS  ESC CLOSE"), Pixel.Hint, faintInk);
        Pixel.AsHints(hints);
        DockPanel.SetDock(hints, Dock.Bottom);
        dock.Children.Add(hints);
        var top = new DockPanel { Margin = new Thickness(0, 0, 0, Look.S) };
        var actions = new StackPanel { Orientation = Orientation.Horizontal };
        actions.Children.Add(Button(L10n.Tr("EXPORT CSV"), false, () => c.Export(true), L10n.Tr("Every check and every reaction as CSV, for a spreadsheet"), Pixel.Hint));
        actions.Children.Add(Button(L10n.Tr("EXPORT JSON"), false, () => c.Export(false), L10n.Tr("Every check as JSON, to keep or move to another computer"), Pixel.Hint));
        actions.Children.Add(Button(L10n.Tr("IMPORT…"), false, c.Import, L10n.Tr("Add checks from a CSV or JSON this app exported"), Pixel.Hint));
        actions.Children.Add(Button(L10n.Tr("CLOSE"), false, c.Close, L10n.Tr("Close the stats (Esc)"), Pixel.Hint));
        DockPanel.SetDock(actions, Dock.Right);
        top.Children.Add(actions);
        top.Children.Add(Words(L10n.Tr("FATIGUE STATS"), Pixel.Title, faintInk, FontWeights.Bold));
        DockPanel.SetDock(top, Dock.Top);
        dock.Children.Add(top);
        var tabs = new DockPanel { Margin = new Thickness(0, 0, 0, Look.S) };
        if (c.Streak > 1) { var s = Words(L10n.Tr("%d DAYS IN A ROW", c.Streak), Pixel.Hint, softInk); s.VerticalAlignment = VerticalAlignment.Center; DockPanel.SetDock(s, Dock.Right); tabs.Children.Add(s); }
        var row = new StackPanel { Orientation = Orientation.Horizontal };
        var pages = Enum.GetValues<FatigueStatsController.Page>();
        for (var i = 0; i < pages.Length; i++)
        {
            var p = pages[i];
            row.Children.Add(Button(FatigueStatsController.Title(p), c.Shown == p, () => { c.Shown = p; Redraw(); }, L10n.Tr("%@ (%d)", FatigueStatsController.Title(p), i + 1)));
        }
        tabs.Children.Add(row);
        DockPanel.SetDock(tabs, Dock.Top);
        dock.Children.Add(tabs);
        dock.Children.Add(c.Shown switch
        {
            FatigueStatsController.Page.Trend => Trend(),
            FatigueStatsController.Page.Sessions => Sessions(),
            FatigueStatsController.Page.Week => WeekPage(),
            _ => How(),
        });
        content.Content = dock;
    }

    private UIElement Trend()
    {
        var c = controller;
        var stack = new StackPanel();
        var rows = c.Valid.TakeLast(60).ToList();
        if (rows.Count == 0)
        {
            stack.Children.Add(Words(L10n.Tr("No checks yet. Fatigue Check… in the tray, or the Tools screen, starts the first."), Pixel.Body, softInk));
            return stack;
        }
        stack.Children.Add(new PixelBox { Look = PixelBox.Finish.Well, Height = 300, Child = Chart(rows, c.Baseline, 808, 300) });
        var legend = new WrapPanel { Margin = new Thickness(0, Look.S, 0, Look.S) };
        foreach (var (brush, words) in new[] { (ink, L10n.Tr("MEDIAN REACTION (LEFT, MS)")), (bars, L10n.Tr("LAPSES (BARS)")), (orange, L10n.Tr("SLEEPINESS, KSS (RIGHT)")), (band, L10n.Tr("YOUR USUAL ± SPREAD")) })
        {
            legend.Children.Add(new Rectangle { Width = 9, Height = 9, Fill = brush, Margin = new Thickness(0, 0, Look.Xs, 0), VerticalAlignment = VerticalAlignment.Center });
            var w = Words(words, Pixel.Hint, softInk);
            w.Margin = new Thickness(0, 0, Look.L, 0);
            legend.Children.Add(w);
        }
        stack.Children.Add(legend);
        var summary = L10n.Tr("%@, %d valid.", L10n.TrCount(c.Rows.Count, "check", "checks"), c.Valid.Count);
        if (c.Baseline is { } b)
            summary += " " + L10n.Tr("Your usual: a median reaction of %d ms (give or take %d), %@ lapses, from the last %d valid checks.",
                (int)Math.Round(b.MedianRt.Median), (int)Math.Round(b.MedianRt.Mad), b.Lapses.Median.ToString("0.#", CultureInfo.InvariantCulture), b.Sessions);
        stack.Children.Add(Words(summary, Pixel.Body, softInk, FontWeights.SemiBold));
        return stack;
    }

    /// <summary>The trend in the game's style: square points and flat bars, no curves.</summary>
    private Canvas Chart(IReadOnlyList<FatigueStatsController.Row> rows, Fatigue.Baseline? b, double width, double height)
    {
        const double p = 3;
        var canvas = new Canvas { Width = width, Height = height, ClipToBounds = true };
        double left = 50, top = 14, right = width - 40, bottom = height - 24;
        var rts = rows.Where(r => r.Metrics.MedianRt.HasValue).Select(r => r.Metrics.MedianRt!.Value).ToList();
        if (b is not null) rts.Add(b.MedianRt.Median + b.MedianRt.Mad);
        var lo = Math.Floor(((rts.Count > 0 ? rts.Min() : 200) - 20) / 50) * 50;
        var hi = Math.Ceiling(((rts.Count > 0 ? rts.Max() : 400) + 20) / 50) * 50;
        double Y(double ms) => Math.Round((bottom - (ms - lo) / Math.Max(hi - lo, 1) * (bottom - top)) / p) * p;
        void Box(double x, double y, double w, double h, Brush fill)
        {
            var r = new Rectangle { Width = Math.Max(w, 0), Height = Math.Max(h, 0), Fill = fill };
            Canvas.SetLeft(r, x); Canvas.SetTop(r, y);
            canvas.Children.Add(r);
        }
        void Text(string text, double x, double y, Brush brush, bool rightAligned = false)
        {
            var t = Words(text, Pixel.Hint, brush);
            t.TextWrapping = TextWrapping.NoWrap;
            t.Measure(new Size(double.PositiveInfinity, double.PositiveInfinity));
            Canvas.SetLeft(t, rightAligned ? x - t.DesiredSize.Width : x);
            Canvas.SetTop(t, y - t.DesiredSize.Height / 2);
            canvas.Children.Add(t);
        }
        if (b is not null) Box(left, Y(b.MedianRt.Median + b.MedianRt.Mad), right - left, Math.Max(p, Y(b.MedianRt.Median - b.MedianRt.Mad) - Y(b.MedianRt.Median + b.MedianRt.Mad)), band);
        Box(left - p, top, p, bottom - top, softInk);
        Box(left - p, bottom, right - left + p, p, softInk);
        foreach (var ms in new[] { lo, (lo + hi) / 2, hi }) Text(((int)ms).ToString(CultureInfo.InvariantCulture), left - 8, Y(ms), softInk, true);
        foreach (var k in new[] { 1, 5, 9 }) Text(k.ToString(CultureInfo.InvariantCulture), right + 10, bottom - (k - 1) / 8.0 * (bottom - top), orange);
        var step = rows.Count > 1 ? (right - left) / (rows.Count - 1) : 0;
        double X(int i) => Math.Round((rows.Count > 1 ? left + i * step : (left + right) / 2) / p) * p;
        var maxLapses = Math.Max(5, rows.Max(r => r.Metrics.Lapses));
        var barW = Math.Max(p, Math.Round(Math.Min(step * 0.5, 4 * p) / p) * p);
        for (var i = 0; i < rows.Count; i++)
        {
            if (rows[i].Metrics.Lapses == 0) continue;
            var h = Math.Round(rows[i].Metrics.Lapses / (double)maxLapses * (bottom - top) * 0.4 / p) * p;
            Box(X(i) - barW / 2, bottom - h, barW, h, bars);
        }
        Point? last = null;
        for (var i = 0; i < rows.Count; i++)
        {
            if (rows[i].Metrics.MedianRt is not { } rt) continue;
            var pt = new Point(X(i), Y(rt));
            if (last is { } l)
            {
                Box(l.X, l.Y, pt.X - l.X, p, softInk);
                Box(pt.X, Math.Min(l.Y, pt.Y), p, Math.Abs(pt.Y - l.Y) + p, softInk);
            }
            Box(pt.X - p, pt.Y - p, 3 * p, 3 * p, ink);
            last = pt;
        }
        for (var i = 0; i < rows.Count; i++)
            if (rows[i].Session.Kss is { } k) Box(X(i) - p, Math.Round((bottom - (k - 1) / 8.0 * (bottom - top)) / p) * p - p, 2 * p, 2 * p, orange);
        var culture = Languages.Current.Culture();
        Text(rows[0].Session.Started.ToLocalTime().ToString("d MMM", culture), left, bottom + 12, faintInk);
        Text(rows[^1].Session.Started.ToLocalTime().ToString("d MMM", culture), right, bottom + 12, faintInk, true);
        return canvas;
    }

    private UIElement Sessions()
    {
        var c = controller;
        var culture = Languages.Current.Culture();
        var grid = new Grid();
        grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(300) });
        grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(Look.M) });
        grid.ColumnDefinitions.Add(new ColumnDefinition());
        var list = new StackPanel { Margin = new Thickness(6) };
        if (c.Rows.Count == 0) list.Children.Add(Words(L10n.Tr("No checks yet."), Pixel.Body, softInk));
        foreach (var r in c.Rows.Reverse())
        {
            var chosen = r.Session.Id == c.Chosen;
            var item = new StackPanel { Margin = new Thickness(8, 4, 8, 4) };
            item.Children.Add(Words(r.Session.Started.ToLocalTime().ToString("d MMM yyyy HH:mm", culture), Pixel.Body, r.Session.IsValid || chosen ? ink : faintInk));
            var rt = r.Metrics.MedianRt is { } m ? L10n.Tr("%d ms", (int)Math.Round(m)) : "—";
            item.Children.Add(Words(L10n.Tr("%@ · %@ · %@", rt, L10n.TrCount(r.Metrics.Lapses, "lapse", "lapses"), r.Standing), Pixel.Hint, softInk));
            var face = new PixelBox { Look = chosen ? PixelBox.Finish.Chosen : PixelBox.Finish.Well, Child = item, Cursor = Cursors.Hand };
            var id = r.Session.Id;
            face.MouseLeftButtonUp += (_, e) => { e.Handled = true; c.Chosen = id; Redraw(); };
            list.Children.Add(face);
        }
        var scroll = new PixelBox { Look = PixelBox.Finish.Well, Child = new ScrollViewer { VerticalScrollBarVisibility = ScrollBarVisibility.Auto, Content = list } };
        grid.Children.Add(scroll);
        if (c.ChosenRow is { } row)
        {
            var detail = Detail(row);
            Grid.SetColumn(detail, 2);
            grid.Children.Add(detail);
        }
        return grid;
    }

    private UIElement Detail(FatigueStatsController.Row row)
    {
        var c = controller;
        var m = row.Metrics;
        var s = row.Session;
        var inv = CultureInfo.InvariantCulture;
        var culture = Languages.Current.Culture();
        string Ms(double? v) => v is { } x ? L10n.Tr("%d ms", (int)Math.Round(x)) : "—";
        var stack = new StackPanel();
        stack.Children.Add(Words((s.Invalid is { } why ? L10n.Tr("not counted: %@", why.Title()) : row.Standing).ToUpper(culture), Pixel.Label, softInk));
        stack.Children.Add(new PixelBox { Look = PixelBox.Finish.Well, Height = 150, Margin = new Thickness(0, Look.S, 0, Look.S), Child = Histogram(s.Trials, c.LapseMs, 494, 150) });
        foreach (var (a, av, b, bv) in new[]
        {
            (L10n.Tr("MEDIAN REACTION"), Ms(m.MedianRt), L10n.Tr("SPEED (MEAN 1/RT)"), m.Speed is { } sp ? sp.ToString("0.00", inv) + L10n.Tr(" /s") : "—"),
            (L10n.Tr("LAPSES (%d MS OR SLOWER)", c.LapseMs), m.Lapses.ToString(inv), L10n.Tr("FALSE STARTS"), m.FalseStarts.ToString(inv)),
            (L10n.Tr("SLOWEST 10 %"), Ms(m.Slowest10), L10n.Tr("REACTIONS"), m.Responses.ToString(inv)),
            (L10n.Tr("SLEEPINESS (KSS 1–9)"), s.Kss?.ToString(inv) ?? "—", L10n.Tr("LAPSES + FALSE STARTS"), m.LapsesAndFalseStarts.ToString(inv)),
        })
        {
            var line = new Grid();
            foreach (var w in new[] { 160.0, 80, 160, 80 }) line.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(w) });
            var cells = new[] { Words(a, Pixel.Hint, softInk), Words(av, Pixel.Body, ink), Words(b, Pixel.Hint, softInk), Words(bv, Pixel.Body, ink) };
            for (var i = 0; i < 4; i++) { Grid.SetColumn(cells[i], i); line.Children.Add(cells[i]); }
            stack.Children.Add(line);
        }
        var parts = new List<string>();
        if (s.Context.HoursSlept is { } h) parts.Add(L10n.Tr("slept %@ h", h.ToString("0.#", culture)));
        if (s.Context.SleepQuality is { } q && q is >= 1 and <= 5) parts.Add(L10n.Tr("sleep %@", FatigueCheckWindow.Qualities[q - 1].ToLower(culture)));
        if (s.Context.Caffeine is { } coffee) parts.Add(coffee ? L10n.Tr("caffeine") : L10n.Tr("no caffeine"));
        parts.AddRange(s.Context.Tags.Select(t => L10n.Tr(t)));
        var context = Words(parts.Count == 0 ? L10n.Tr("No context asked.") : string.Join(" · ", parts), Pixel.Body, softInk, FontWeights.SemiBold);
        context.Margin = new Thickness(0, Look.S, 0, Look.Xs);
        stack.Children.Add(context);
        stack.Children.Add(Words(L10n.Tr("On %@.", s.Device.Title), Pixel.Hint, softInk));
        return stack;
    }

    /// <summary>One check's reaction times in 25 ms bins, the lapse threshold marked.</summary>
    private Canvas Histogram(IReadOnlyList<Fatigue.Trial> trials, double lapseMs, double width, double height)
    {
        const double p = 3;
        var canvas = new Canvas { Width = width, Height = height, ClipToBounds = true };
        var bins = Fatigue.Histogram(trials, upTo: Math.Max(600, lapseMs + 100));
        double left = 12, top = 10, w = Math.Floor((width - 24) / bins.Count / p) * p, h = height - 32;
        var max = Math.Max(1, bins.Max(x => x.Count));
        for (var i = 0; i < bins.Count; i++)
        {
            if (bins[i].Count == 0) continue;
            var bh = Math.Max(p, Math.Round(bins[i].Count / (double)max * h / p) * p);
            var r = new Rectangle { Width = w - p, Height = bh, Fill = bins[i].From >= lapseMs ? orange : ink };
            Canvas.SetLeft(r, left + i * w); Canvas.SetTop(r, top + h - bh);
            canvas.Children.Add(r);
        }
        var lx = left + (lapseMs - Fatigue.FalseStartBelow) / 25 * w;
        var line = new Rectangle { Width = p, Height = h, Fill = softInk };
        Canvas.SetLeft(line, lx); Canvas.SetTop(line, top);
        canvas.Children.Add(line);
        var tag = Words(L10n.Tr("%d MS: LAPSE", (int)lapseMs), Pixel.Hint, softInk);
        Canvas.SetLeft(tag, lx + 4); Canvas.SetTop(tag, top);
        canvas.Children.Add(tag);
        return canvas;
    }

    private UIElement WeekPage()
    {
        var c = controller;
        var culture = Languages.Current.Culture();
        var stack = new StackPanel();
        TextBlock Line(string text, double size, Brush brush) { var t = Words(text, size, brush, FontWeights.SemiBold); t.Margin = new Thickness(0, 0, 0, Look.S); stack.Children.Add(t); return t; }
        Line(L10n.Tr("THE LAST 7 DAYS"), Pixel.Label, softInk);
        if (c.Week is { Sessions: > 0 } w)
        {
            Line(L10n.Tr("%@ this week; median reaction %@.", L10n.TrCount(w.Sessions, "valid check", "valid checks"), w.Direction), Pixel.Body, ink);
            if (w.Best is { } best) Line(L10n.Tr("Best day: %@, a median reaction of %d ms.", best.Day.ToString("dddd, d MMM", culture), (int)Math.Round(best.MedianRt)), Pixel.Body, ink);
            if (w.Worst is { } worst && w.Sessions > 1) Line(L10n.Tr("Worst day: %@, %d ms.", worst.Day.ToString("dddd, d MMM", culture), (int)Math.Round(worst.MedianRt)), Pixel.Body, ink);
        }
        else Line(L10n.Tr("No valid check in the last 7 days."), Pixel.Body, softInk);
        Line(L10n.Tr("WHAT GOES TOGETHER"), Pixel.Label, softInk).Margin = new Thickness(0, Look.M, 0, Look.S);
        if (c.Links.Count == 0)
            Line(c.Valid.Count < Fatigue.LinksAfter
                ? L10n.Tr("With %d valid checks this page compares sleep, caffeine and tags with your results: %d so far.", Fatigue.LinksAfter, c.Valid.Count)
                : L10n.Tr("No group is big enough to compare yet: each side needs 3 checks or more."), Pixel.Body, softInk);
        else
        {
            foreach (var link in c.Links) Line("· " + link.Text, Pixel.Body, ink);
            Line(Fatigue.LinksCaveat, Pixel.Hint, softInk);
        }
        return stack;
    }

    private UIElement How()
    {
        var stack = new StackPanel { Margin = new Thickness(Look.M) };
        foreach (var (head, text) in FatigueStatsController.HowSections)
        {
            var h = Words(head, Pixel.Label, softInk);
            h.Margin = new Thickness(0, Look.Xs, 0, Look.Xs);
            stack.Children.Add(h);
            stack.Children.Add(Words(text, Pixel.Body, ink, FontWeights.SemiBold));
        }
        return new PixelBox { Look = PixelBox.Finish.Well, Child = new ScrollViewer { VerticalScrollBarVisibility = ScrollBarVisibility.Auto, Content = stack } };
    }
}
