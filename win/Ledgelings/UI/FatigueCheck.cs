using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Interop;
using System.Windows.Media;
using Ledgelings.Core;
using Ledgelings.Native;
using Microsoft.Win32;

namespace Ledgelings.UI;

/// <summary>
/// The fatigue check (SPEC §7.21), the Mac's <c>FatigueCheck.swift</c>: a dark window over the whole monitor the pointer is
/// on, a sheet of pixel paper in its middle for the questions and the result, and during the reaction test nothing but a
/// counter in a fixed spot. The creatures are hushed (<see cref="Colony.Hush"/>) while it is up.
///
/// Timing on Windows: every frame WPF composes raises <c>CompositionTarget.Rendering</c>; the counter is drawn in that
/// callback and reaches the screen with that frame, so its onset is the callback's time on the <see cref="Stopwatch"/>
/// clock plus one frame (the gap between frames, measured from <c>RenderingEventArgs.RenderingTime</c>). A press is
/// timed on the same clock the moment WPF hands over the key-down or mouse-down. The message's own time
/// (<c>InputEventArgs.Timestamp</c>, <c>GetMessageTime</c>) counts in whole milliseconds of the system tick, which moves
/// in 15.6 ms steps on most PCs, coarser than the frame; so the handler's time is used. Precision: about one frame
/// (16.7 ms at 60 Hz), plus the input's own delay, as on the Mac.
/// </summary>
public sealed class FatigueController
{
    public const double SheetWidth = 760, SheetHeight = 470;
    public static readonly Color Dark = Color.FromRgb(15, 15, 20);
    public static readonly Color Orange = Color.FromRgb(255, 138, 61);

    public enum Step { Note, Context, Kss, Ready, Test, Result, Stopped }

    private readonly AppSettings settings;
    private readonly Func<Colony?> colony;
    public FatigueBook Book { get; }
    private FatigueCheckWindow? window;
    private Fatigue.Run? run;
    private DateTimeOffset started;
    private TimeSpan? lastRendering;
    private readonly List<double> renderGaps = new();
    private static readonly Stopwatch clock = Stopwatch.StartNew();

    public Step Now { get; set; } = Step.Context;
    public Fatigue.Context Context { get; set; } = new();
    public int? Kss { get; set; }
    public Fatigue.Device? Device { get; private set; }
    public string? DeviceWarning { get; private set; }
    public FatigueOutcome? Outcome { get; private set; }
    public Fatigue.Invalid? Stopped { get; private set; }
    public Fatigue.Run.Shown Shown { get; private set; } = new(Fatigue.Run.ShownKind.Blank);
    public IReadOnlyList<string> Tags => settings.FatigueTags;
    public double Minutes => SecondsOverride is { } s ? s / 60 : settings.FatigueMinutes;
    public int LapseMs => settings.FatigueLapseMs;
    public bool IsUp => window is not null;
    public bool IsTesting => run is not null;

    public Action OpenStats { get; set; } = () => { };
    public Action<string>? Trace { get; set; }
    /// <summary>The test's length in seconds instead of the setting's minutes.</summary>
    public double? SecondsOverride { get; set; }

    public FatigueController(AppSettings settings, FatigueBook book, Func<Colony?> colony)
    {
        this.settings = settings;
        Book = book;
        this.colony = colony;
    }

    public void Toggle() { if (IsUp) { if (!IsTesting) Close(); } else Show(); }

    public void Show()
    {
        if (window is not null) { window.Activate(); return; }
        var cursor = Desktop.Cursor();
        var monitors = Desktop.Monitors();
        var monitor = monitors.FirstOrDefault(m => m.Frame.Contains(cursor)) ?? monitors.FirstOrDefault(m => m.IsPrimary) ?? monitors[0];
        Prepare(monitor);
        window = new FatigueCheckWindow(this, monitor);
        window.Closed += (s, _) => { if (ReferenceEquals(window, s)) { window = null; Gone(); } };
        colony()?.Hush(true);
        window.Show();
        window.Activate();
        Trace?.Invoke($"fatigue open on {monitor.Name}, step {Now}");
    }

    /// <summary>The first step, with today's defaults.</summary>
    public void Prepare(Monitor? monitor)
    {
        var last = Book.Sessions.LastOrDefault();
        Now = !settings.FatigueNoteSeen ? Step.Note : settings.FatigueContext ? Step.Context : Step.Kss;
        Context = new Fatigue.Context { HoursSlept = last?.Context.HoursSlept ?? 7.5, SleepQuality = last?.Context.SleepQuality ?? 3, Caffeine = false };
        Kss = null;
        Outcome = null;
        Stopped = null;
        Shown = new Fatigue.Run.Shown(Fatigue.Run.ShownKind.Blank);
        if (monitor is not null) Device = new Fatigue.Device(monitor.Name.Length > 0 ? monitor.Name : "Display", RefreshRate(monitor), null);
        var b = Fatigue.BaselineOf(Book.Sessions, DateTimeOffset.Now, settings.FatigueRules, SecondsOverride ?? settings.FatigueMinutes * 60.0);
        DeviceWarning = Device is null ? null : Fatigue.DeviceWarning(Device, b?.Device);
    }

    /// <summary>The monitor's refresh rate as Windows reports it; the test measures its own.</summary>
    private static int RefreshRate(Monitor monitor)
    {
        var mode = new Win32Display.DEVMODE { dmSize = (short)System.Runtime.InteropServices.Marshal.SizeOf<Win32Display.DEVMODE>() };
        var info = new Win32Display.MONITORINFOEX { cbSize = System.Runtime.InteropServices.Marshal.SizeOf<Win32Display.MONITORINFOEX>() };
        if (Win32Display.GetMonitorInfo(monitor.Handle, ref info) && Win32Display.EnumDisplaySettings(info.szDevice, -1, ref mode) && mode.dmDisplayFrequency > 1)
            return mode.dmDisplayFrequency;
        return 60;
    }

    public void Close()
    {
        if (window is not { } w) return;
        StopTest();
        window = null;
        if (!w.IsClosing) w.Close();
        Gone();
    }

    private void Gone()
    {
        StopTest();
        colony()?.Hush(false);
        Trace?.Invoke("fatigue close");
    }

    public void Redraw() => window?.Redraw();

    // Steps.

    public void Next()
    {
        switch (Now)
        {
            case Step.Note: settings.FatigueNoteSeen = true; Now = settings.FatigueContext ? Step.Context : Step.Kss; break;
            case Step.Context: Now = Step.Kss; break;
            case Step.Kss: if (Kss is not null) Now = Step.Ready; break;
            case Step.Ready: StartTest(); return;
            case Step.Result or Step.Stopped: Close(); return;
        }
        Redraw();
    }

    public void Back()
    {
        Now = Now switch { Step.Kss when settings.FatigueContext => Step.Context, Step.Ready => Step.Kss, _ => Now };
        Redraw();
    }

    public void StepHours(double by)
    {
        Context = Context with { HoursSlept = Math.Clamp((Context.HoursSlept ?? 7.5) + by, Fatigue.Context.HoursMin, Fatigue.Context.HoursMax) };
        Redraw();
    }

    public void Quality(int q) { Context = Context with { SleepQuality = q }; Redraw(); }
    public void Caffeine(bool yes) { Context = Context with { Caffeine = yes }; Redraw(); }

    public void ToggleTag(string tag)
    {
        Context = Context with { Tags = Context.Tags.Contains(tag) ? Context.Tags.Where(t => t != tag).ToList() : Context.Tags.Append(tag).ToList() };
        Redraw();
    }

    public void ChooseKss(int k) { Kss = k; Now = Step.Ready; Redraw(); }

    public void Again() { Prepare(window?.Monitor); Now = Step.Ready; Redraw(); }

    public void Stats() { Close(); OpenStats(); }

    /// <summary>A key on the window; true when it was taken.</summary>
    internal bool Key(Key key)
    {
        if (run is not null)
        {
            if (key == System.Windows.Input.Key.Escape) Invalidate(Fatigue.Invalid.StoppedEarly);
            else if (key == System.Windows.Input.Key.Space) Press(Fatigue.Input.Keyboard);
            return true;
        }
        switch (key)
        {
            case System.Windows.Input.Key.Escape: Close(); return true;
            case System.Windows.Input.Key.Enter: Next(); return true;
            case System.Windows.Input.Key.Space when Now == Step.Ready: Next(); return true;
            case System.Windows.Input.Key.Left when Now == Step.Context: StepHours(-Fatigue.Context.HoursStep); return true;
            case System.Windows.Input.Key.Right when Now == Step.Context: StepHours(Fatigue.Context.HoursStep); return true;
        }
        var n = key is >= System.Windows.Input.Key.D1 and <= System.Windows.Input.Key.D9 ? key - System.Windows.Input.Key.D1 + 1
            : key is >= System.Windows.Input.Key.NumPad1 and <= System.Windows.Input.Key.NumPad9 ? key - System.Windows.Input.Key.NumPad1 + 1 : 0;
        if (n == 0) return false;
        if (Now == Step.Kss) { ChooseKss(n); return true; }
        if (Now == Step.Context && n <= 5) { Quality(n); return true; }
        return false;
    }

    // The test.

    private static double ClockNow => clock.Elapsed.TotalSeconds;

    public void StartTest()
    {
        if (window is null || run is not null) return;
        Now = Step.Test;
        started = DateTimeOffset.Now;
        var seconds = SecondsOverride ?? settings.FatigueMinutes * 60.0;
        run = new Fatigue.Run(seconds, ClockNow + 0.5);
        renderGaps.Clear();
        lastRendering = null;
        Shown = new Fatigue.Run.Shown(Fatigue.Run.ShownKind.Blank);
        window.Cursor = Cursors.None;
        Watch(true);
        CompositionTarget.Rendering += Frame;
        Redraw();
        Trace?.Invoke($"fatigue test starts: {(int)seconds} s");
    }

    private void Frame(object? sender, EventArgs e)
    {
        if (run is null) return;
        var now = ClockNow;
        if (e is RenderingEventArgs r)
        {
            if (lastRendering is { } last && r.RenderingTime > last) renderGaps.Add((r.RenderingTime - last).TotalSeconds);
            if (lastRendering == r.RenderingTime) return;       // WPF raises it more than once a frame at times
            lastRendering = r.RenderingTime;
        }
        // What is drawn now reaches the screen with the next frame.
        var frame = Fatigue.Median(renderGaps) ?? 1.0 / 60;
        var at = now + frame;
        run.Frame(at);
        Shown = run.ShownAt(at);
        window?.DrawCounter();
        if (run.IsDone) Finish();
    }

    internal void Press(Fatigue.Input input)
    {
        if (run is null) return;
        var trial = run.Press(ClockNow, input);
        if (trial is not null)
            Trace?.Invoke(trial.Rt is { } rt ? $"fatigue press {input} {rt:0} ms{(trial.IsFalseStart ? " (false start)" : "")}" : $"fatigue press {input}: too early");
        Shown = run.ShownAt(ClockNow);
        window?.DrawCounter();
    }

    private void StopTest()
    {
        CompositionTarget.Rendering -= Frame;
        Watch(false);
        if (window is not null) window.Cursor = null;
        run = null;
    }

    private void Finish()
    {
        if (run is null) return;
        var session = MakeSession(run, null);
        StopTest();
        Book.Add(session);
        Outcome = new FatigueOutcome(session, Book.Sessions, settings);
        Now = Step.Result;
        Redraw();
        Trace?.Invoke("fatigue done: " + Outcome.Headline);
    }

    /// <summary>The test cannot count: kept, marked, and the reason shown.</summary>
    public void Invalidate(Fatigue.Invalid why)
    {
        if (run is null) return;
        var session = MakeSession(run, why);
        StopTest();
        Book.Add(session);
        Stopped = why;
        Now = Step.Stopped;
        Redraw();
        Trace?.Invoke($"fatigue invalid: {why.Code()}, {session.Trials.Count} trials kept");
    }

    private Fatigue.Session MakeSession(Fatigue.Run r, Fatigue.Invalid? why) => new()
    {
        Started = started, Seconds = r.Seconds, Context = settings.FatigueContext ? Context : new Fatigue.Context(), Kss = Kss, Trials = r.Trials.ToList(),
        Device = new Fatigue.Device(Device?.Monitor ?? "Display", r.RefreshHz ?? Device?.RefreshHz ?? 60, r.Input), Invalid = why,
    };

    /// <summary>Locking, signing out or sleeping ends the test as invalid; losing the window is seen by the window.</summary>
    private void Watch(bool on)
    {
        if (on)
        {
            SystemEvents.SessionSwitch += SessionSwitched;
            SystemEvents.PowerModeChanged += PowerChanged;
        }
        else
        {
            SystemEvents.SessionSwitch -= SessionSwitched;
            SystemEvents.PowerModeChanged -= PowerChanged;
        }
    }

    private void SessionSwitched(object? sender, SessionSwitchEventArgs e) =>
        window?.Dispatcher.BeginInvoke(() => Invalidate(Fatigue.Invalid.ScreenLocked));

    private void PowerChanged(object? sender, PowerModeChangedEventArgs e)
    {
        if (e.Mode == PowerModes.Suspend) window?.Dispatcher.BeginInvoke(() => Invalidate(Fatigue.Invalid.Asleep));
    }

    /// <summary>The window lost the keyboard: another app in front, or (when ours is still in front) focus lost.</summary>
    internal void Deactivated()
    {
        if (run is null) return;
        var front = Win32Display.GetForegroundWindow();
        Win32Display.GetWindowThreadProcessId(front, out var pid);
        Invalidate(pid == (uint)Environment.ProcessId ? Fatigue.Invalid.FocusLost : Fatigue.Invalid.OtherApp);
    }

    public System.Windows.Media.Imaging.BitmapSource? Picture() => window?.Picture();
}

/// <summary>What the result step says about one session, the Mac's <c>FatigueOutcome</c>.</summary>
public sealed class FatigueOutcome
{
    public Fatigue.Session Session { get; }
    public Fatigue.Metrics Metrics { get; }
    public Fatigue.Standing Standing { get; }
    public Fatigue.Baseline? Baseline { get; }
    public string Headline { get; }
    public IReadOnlyList<string> Lines { get; }
    public int Streak { get; }
    public int LapseMs { get; }

    public FatigueOutcome(Fatigue.Session session, IReadOnlyList<Fatigue.Session> book, AppSettings settings, DateTimeOffset? now = null)
    {
        var rules = settings.FatigueRules;
        var culture = Languages.Current.Culture();
        LapseMs = settings.FatigueLapseMs;
        Session = session;
        Metrics = session.MetricsAt(rules.LapseMs);
        Standing = Fatigue.StandingOf(session, book, rules);
        var lines = new List<string>();
        if (Standing.Invalid is { } why)
        {
            Headline = L10n.Tr("NOT COUNTED");
            lines.Add(L10n.Tr("Stopped: %@. Kept and marked invalid; it never counts toward your baseline.", why.Title()));
        }
        else if (Standing.Verdict is { } v)
        {
            Headline = v.Level.Title().ToUpper(culture);
            if (v.Mismatch is { } m) lines.Add(m);
            Baseline = Standing.Baseline;
        }
        else
        {
            Headline = L10n.Tr("DAY %d OF %d", Standing.Day, Standing.Of);
            lines.Add(Fatigue.CalibrationLine(Standing.Day, Standing.Of));
        }
        var b = Baseline ?? Fatigue.BaselineOf(book.Where(s => s.Id != session.Id), session.Started, rules, session.Seconds);
        if (Fatigue.DeviceWarning(session.Device, b?.Device) is { } warning) lines.Add(warning);
        if (Fatigue.SuggestsDoctor(book, rules)) lines.Add(Fatigue.DoctorLine);
        Lines = lines;
        Streak = Fatigue.Streak(book, now ?? DateTimeOffset.Now);
    }

    /// <summary>The numbers, each with the usual beside it once there is a baseline.</summary>
    public IReadOnlyList<(string Label, string Value, string? Usual)> Rows
    {
        get
        {
            var m = Metrics;
            var b = Baseline;
            var c = System.Globalization.CultureInfo.InvariantCulture;
            string Ms(double? v) => v is { } x ? L10n.Tr("%d ms", (int)Math.Round(x)) : "—";
            string Speed(double? v) => v is { } x ? x.ToString("0.00", c) + L10n.Tr(" /s") : "—";
            return new (string, string, string?)[]
            {
                (L10n.Tr("MEDIAN REACTION"), Ms(m.MedianRt), b is null ? null : Ms(b.MedianRt.Median)),
                (L10n.Tr("SPEED (MEAN 1/RT)"), Speed(m.Speed), b is null ? null : Speed(b.Speed.Median)),
                (L10n.Tr("LAPSES (%d MS OR SLOWER)", LapseMs), m.Lapses.ToString(c), b?.Lapses.Median.ToString("0.#", c)),
                (L10n.Tr("FALSE STARTS"), m.FalseStarts.ToString(c), null),
                (L10n.Tr("LAPSES + FALSE STARTS"), m.LapsesAndFalseStarts.ToString(c), null),
                (L10n.Tr("SLOWEST 10 %"), Ms(m.Slowest10), null),
                (L10n.Tr("REACTIONS"), m.Responses.ToString(c), null),
                (L10n.Tr("SLEEPINESS (KSS 1–9)"), Session.Kss?.ToString(c) ?? "—", b?.Kss?.Median.ToString("0.#", c)),
            };
        }
    }
}

/// <summary>The check's window: dark over the whole monitor, the paper in its middle, the counter in a fixed spot.</summary>
internal sealed class FatigueCheckWindow : Window
{
    private static readonly Brush ink = Frozen(40, 34, 58), softInk = Frozen(92, 86, 120), faintInk = Frozen(150, 146, 170);
    private static readonly Brush orange = Frozen(FatigueController.Orange.R, FatigueController.Orange.G, FatigueController.Orange.B);
    private static readonly FontFamily mono = new("Consolas");
    public static readonly IReadOnlyList<string> ArrowLeft = new[] { "...........", "......#....", ".....##....", "....###....", "...####....", "..#####....", "...####....", "....###....", ".....##....", "......#....", "..........." };
    public static readonly IReadOnlyList<string> ArrowRight = ArrowLeft.Select(r => new string(r.Reverse().ToArray())).ToList();

    private readonly FatigueController controller;
    private readonly Grid paper = new() { Width = FatigueController.SheetWidth, Height = FatigueController.SheetHeight };
    private readonly ContentControl content = new();
    private readonly TextBlock counter = new() { FontFamily = mono, FontSize = 72, FontWeight = FontWeights.Heavy, HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Center };
    public Monitor Monitor { get; }
    public bool IsClosing { get; private set; }

    public FatigueCheckWindow(FatigueController controller, Monitor monitor)
    {
        this.controller = controller;
        Monitor = monitor;
        Title = L10n.Tr("FATIGUE CHECK");
        WindowStyle = WindowStyle.None;
        ResizeMode = ResizeMode.NoResize;
        Topmost = true;
        ShowInTaskbar = false;
        Background = new SolidColorBrush(FatigueController.Dark);
        UseLayoutRounding = true;
        SnapsToDevicePixels = true;
        counter.Foreground = orange;
        paper.HorizontalAlignment = HorizontalAlignment.Center;
        paper.VerticalAlignment = VerticalAlignment.Center;
        var image = new Image
        {
            Source = Bitmaps.ToSource(ScreenOverlay.PaperImage((int)(FatigueController.SheetWidth / ReminderNote.Pixel), (int)(FatigueController.SheetHeight / ReminderNote.Pixel))),
            Stretch = Stretch.Fill,
        };
        RenderOptions.SetBitmapScalingMode(image, BitmapScalingMode.NearestNeighbor);
        paper.Children.Add(image);
        paper.Children.Add(content);
        Content = new Grid { Children = { paper, counter } };
        PreviewKeyDown += (_, e) =>
        {
            var key = e.Key == System.Windows.Input.Key.System ? e.SystemKey : e.Key;
            if (e.IsRepeat && controller.IsTesting) { e.Handled = true; return; }
            if (controller.Key(key)) e.Handled = true;
        };
        // During the test a click or a tap anywhere is a press; a touch or pen tap arrives with a stylus device.
        PreviewMouseDown += (_, e) =>
        {
            if (!controller.IsTesting) return;
            controller.Press(e.StylusDevice is not null ? Fatigue.Input.Trackpad : Fatigue.Input.Mouse);
            e.Handled = true;
        };
        SourceInitialized += (_, _) =>
        {
            var hwnd = new WindowInteropHelper(this).Handle;
            Win32.SetWindowPos(hwnd, IntPtr.Zero, monitor.Left, monitor.Top, monitor.Width, monitor.Height, 0x0004 /* SWP_NOZORDER */);
        };
        Loaded += (_, _) => Redraw();
        Closing += (_, _) => IsClosing = true;
        Deactivated += (_, _) => { if (IsVisible && !IsClosing) controller.Deactivated(); };
    }

    private static SolidColorBrush Frozen(byte r, byte g, byte b)
    {
        var brush = new SolidColorBrush(Color.FromRgb(r, g, b));
        brush.Freeze();
        return brush;
    }

    public System.Windows.Media.Imaging.BitmapSource Picture()
    {
        var dpi = VisualTreeHelper.GetDpi(this);
        var bitmap = new System.Windows.Media.Imaging.RenderTargetBitmap((int)Math.Round(paper.ActualWidth * dpi.DpiScaleX), (int)Math.Round(paper.ActualHeight * dpi.DpiScaleY),
                                                                          dpi.PixelsPerInchX, dpi.PixelsPerInchY, PixelFormats.Pbgra32);
        bitmap.Render(paper);
        bitmap.Freeze();
        return bitmap;
    }

    public void DrawCounter()
    {
        var s = controller.Shown;
        counter.Text = s.Kind switch
        {
            Fatigue.Run.ShownKind.Counter or Fatigue.Run.ShownKind.Result => s.Ms.ToString("000", System.Globalization.CultureInfo.InvariantCulture),
            Fatigue.Run.ShownKind.TooEarly => L10n.Tr("TOO EARLY"),
            _ => "",
        };
    }

    private TextBlock Words(string text, double size, Brush brush, FontWeight? weight = null) =>
        new() { Text = text, FontFamily = mono, FontSize = size, FontWeight = weight ?? FontWeights.Heavy, Foreground = brush, TextWrapping = TextWrapping.Wrap };

    private PixelBox WordButton(string words, bool chosen, Action act, string? tip = null, bool small = true)
    {
        var face = new PixelBox
        {
            Look = chosen ? PixelBox.Finish.Chosen : PixelBox.Finish.Raised, Cursor = Cursors.Hand, Margin = new Thickness(0, 0, Look.S, 0),
            Child = Words(words, small ? Pixel.SmallButton : Pixel.Button, PixelBox.Rim),
        };
        var text = (TextBlock)face.Child;
        text.TextWrapping = TextWrapping.NoWrap;
        text.Margin = small ? new Thickness(9, 6, 9, 6) : new Thickness(14, 10, 14, 10);
        if (tip is not null) { face.ToolTip = tip; System.Windows.Automation.AutomationProperties.SetName(face, tip); }
        face.MouseLeftButtonUp += (_, e) => { e.Handled = true; act(); };
        return face;
    }

    private PixelBox PictureButton(IReadOnlyList<string> rows, string tip, Action act)
    {
        var face = new PixelBox { Look = PixelBox.Finish.Raised, Cursor = Cursors.Hand, Margin = new Thickness(0, 0, Look.S, 0),
                                  Child = new Border { Margin = new Thickness(6), Child = PixelGlyph.Image(rows, Color.FromRgb(40, 34, 58), 2) } };
        face.ToolTip = tip;
        System.Windows.Automation.AutomationProperties.SetName(face, tip);
        face.MouseLeftButtonUp += (_, e) => { e.Handled = true; act(); };
        return face;
    }

    public static string MinutesText(double m) =>
        m >= 1 && m == Math.Round(m) ? L10n.TrCount((int)m, "minute", "minutes") : L10n.TrCount((int)Math.Round(m * 60), "second", "seconds");

    public static IReadOnlyList<string> Qualities => new[] { L10n.Tr("POOR"), L10n.Tr("FAIR"), L10n.Tr("AVERAGE"), L10n.Tr("GOOD"), L10n.Tr("VERY GOOD") };

    /// <summary>The paper for the current step; during the test the paper goes and only the counter stays.</summary>
    public void Redraw()
    {
        var c = controller;
        paper.Visibility = c.Now == FatigueController.Step.Test ? Visibility.Collapsed : Visibility.Visible;
        counter.Visibility = c.Now == FatigueController.Step.Test ? Visibility.Visible : Visibility.Collapsed;
        DrawCounter();
        if (c.Now == FatigueController.Step.Test) return;
        var culture = Languages.Current.Culture();
        var dock = new DockPanel { Margin = new Thickness(33, 24, 33, 20), LastChildFill = true };
        var hints = Words(c.Now switch
        {
            FatigueController.Step.Note => L10n.Tr("ENTER GO ON  ESC CLOSE"),
            FatigueController.Step.Context => L10n.Tr("←→ HOURS  1–5 QUALITY  ENTER NEXT  ESC CLOSE"),
            FatigueController.Step.Kss => L10n.Tr("1–9 CHOOSE  ESC CLOSE"),
            FatigueController.Step.Ready => L10n.Tr("SPACE OR ENTER START  ESC CLOSE"),
            FatigueController.Step.Result => L10n.Tr("ENTER DONE  ESC CLOSE"),
            _ => L10n.Tr("ENTER OR ESC CLOSE"),
        }, Pixel.Hint, faintInk);
        Pixel.AsHints(hints);
        DockPanel.SetDock(hints, Dock.Bottom);
        dock.Children.Add(hints);
        var title = new DockPanel { Margin = new Thickness(0, 0, 0, Look.M) };
        var count = Words(c.Now switch { FatigueController.Step.Context => L10n.Tr("1 OF 3"), FatigueController.Step.Kss => L10n.Tr("2 OF 3"), FatigueController.Step.Ready => L10n.Tr("3 OF 3"), _ => "" }, Pixel.Hint, faintInk);
        DockPanel.SetDock(count, Dock.Right);
        title.Children.Add(count);
        title.Children.Add(Words(c.Now switch
        {
            FatigueController.Step.Note => L10n.Tr("FATIGUE CHECK · BEFORE THE FIRST ONE"),
            FatigueController.Step.Context => L10n.Tr("FATIGUE CHECK · LAST NIGHT AND TODAY"),
            FatigueController.Step.Kss => L10n.Tr("FATIGUE CHECK · HOW SLEEPY YOU FEEL"),
            FatigueController.Step.Ready => L10n.Tr("FATIGUE CHECK · THE REACTION TEST"),
            FatigueController.Step.Result => L10n.Tr("FATIGUE CHECK · TODAY"),
            _ => L10n.Tr("FATIGUE CHECK · STOPPED"),
        }, Pixel.Title, faintInk, FontWeights.Bold));
        DockPanel.SetDock(title, Dock.Top);
        dock.Children.Add(title);
        var body = new StackPanel();
        void Para(string text) { var t = Words(text, Pixel.Body, ink, FontWeights.SemiBold); t.Margin = new Thickness(0, 0, 0, Look.M); body.Children.Add(t); }
        void Label(string text) => body.Children.Add(Words(text, Pixel.Label, softInk));
        StackPanel Row(string label, double labelWidth)
        {
            var row = new StackPanel { Orientation = Orientation.Horizontal, Margin = new Thickness(0, 0, 0, Look.M) };
            var l = Words(label, Pixel.Label, softInk);
            l.Width = labelWidth;
            l.VerticalAlignment = VerticalAlignment.Center;
            row.Children.Add(l);
            body.Children.Add(row);
            return row;
        }
        StackPanel Buttons()
        {
            var row = new StackPanel { Orientation = Orientation.Horizontal, HorizontalAlignment = HorizontalAlignment.Right, Margin = new Thickness(0, Look.S, 24, 0) };
            body.Children.Add(row);
            return row;
        }
        switch (c.Now)
        {
            case FatigueController.Step.Note:
                Para(Fatigue.NotMedical);
                Para(L10n.Tr("Each day: a few questions, how sleepy you feel, then %@ of pressing as soon as a counter appears. The first days only learn your usual; after them, each check is compared with it.", MinutesText(c.Minutes)));
                Para(L10n.Tr("Nothing is sent anywhere. Every check stays on this computer."));
                Buttons().Children.Add(WordButton(L10n.Tr("I UNDERSTAND"), true, c.Next, small: false));
                break;
            case FatigueController.Step.Context:
                var hours = Row(L10n.Tr("HOURS SLEPT"), 150);
                hours.Children.Add(PictureButton(ArrowLeft, L10n.Tr("Half an hour less (←)"), () => c.StepHours(-Fatigue.Context.HoursStep)));
                hours.Children.Add(new PixelBox { Look = PixelBox.Finish.Well, Width = 90, Margin = new Thickness(0, 0, Look.S, 0),
                    Child = new TextBlock { Text = (c.Context.HoursSlept ?? 7.5).ToString("0.#", culture) + L10n.Tr(" h"), FontFamily = mono, FontSize = Pixel.Value, FontWeight = FontWeights.Heavy,
                                            Foreground = ink, HorizontalAlignment = HorizontalAlignment.Center, Margin = new Thickness(0, 5, 0, 5) } });
                hours.Children.Add(PictureButton(ArrowRight, L10n.Tr("Half an hour more (→)"), () => c.StepHours(Fatigue.Context.HoursStep)));
                var quality = Row(L10n.Tr("SLEEP QUALITY"), 150);
                for (var i = 0; i < 5; i++)
                {
                    var q = i + 1;
                    quality.Children.Add(WordButton(Qualities[i], c.Context.SleepQuality == q, () => c.Quality(q), L10n.Tr("%@ (%d)", Qualities[i].ToLower(culture), q)));
                }
                var coffee = Row(L10n.Tr("CAFFEINE IN THE LAST 4 HOURS"), 250);
                coffee.Children.Add(WordButton(L10n.Tr("YES"), c.Context.Caffeine == true, () => c.Caffeine(true)));
                coffee.Children.Add(WordButton(L10n.Tr("NO"), c.Context.Caffeine == false, () => c.Caffeine(false)));
                if (c.Tags.Count > 0)
                {
                    Label(L10n.Tr("ANYTHING ELSE"));
                    var tags = new WrapPanel { Margin = new Thickness(0, Look.S, 0, 0) };
                    foreach (var tag in c.Tags)
                    {
                        var b = WordButton(L10n.Tr(tag).ToUpper(culture), c.Context.Tags.Contains(tag), () => c.ToggleTag(tag));
                        b.Margin = new Thickness(0, 0, Look.S, Look.S);
                        tags.Children.Add(b);
                    }
                    body.Children.Add(tags);
                }
                Buttons().Children.Add(WordButton(L10n.Tr("NEXT"), true, c.Next, small: false));
                break;
            case FatigueController.Step.Kss:
                Label(L10n.Tr("HOW SLEEPY DO YOU FEEL RIGHT NOW?"));
                for (var k = 1; k <= 9; k++)
                {
                    var kk = k;
                    var row = new DockPanel { Margin = new Thickness(10, 4, 10, 4) };
                    var n = Words(k.ToString(System.Globalization.CultureInfo.InvariantCulture), Pixel.Body, PixelBox.Rim);
                    n.Width = 22;
                    row.Children.Add(n);
                    row.Children.Add(Words(Fatigue.KssAnchor(k)?.ToUpper(culture) ?? "", Pixel.SmallButton, PixelBox.Rim));
                    var face = new PixelBox { Look = c.Kss == k ? PixelBox.Finish.Chosen : PixelBox.Finish.Raised, Width = 520, Cursor = Cursors.Hand,
                                              HorizontalAlignment = HorizontalAlignment.Left, Margin = new Thickness(0, 4, 0, 0), Child = row };
                    face.MouseLeftButtonUp += (_, e) => { e.Handled = true; c.ChooseKss(kk); };
                    body.Children.Add(face);
                }
                break;
            case FatigueController.Step.Ready:
                Para(L10n.Tr("A counter will start in the middle of the dark screen at random moments. Press Space, click or tap the moment you see it; never before. It goes on for %@.", MinutesText(c.Minutes)));
                Para(L10n.Tr("Everything else stays still: the creatures wait, and switching away stops the test (it is kept, marked invalid)."));
                if (c.Device is { } d) Label(L10n.Tr("ON %@", d.Title.ToUpper(culture)));
                if (c.DeviceWarning is { } w) { var t = Words(w, Pixel.Body, orange, FontWeights.SemiBold); t.Margin = new Thickness(0, Look.S, 0, 0); body.Children.Add(t); }
                var go = Buttons();
                go.Children.Add(WordButton(L10n.Tr("BACK"), false, c.Back));
                go.Children.Add(WordButton(L10n.Tr("START"), true, c.StartTest, small: false));
                break;
            case FatigueController.Step.Result when c.Outcome is { } o:
                var head = new DockPanel { Margin = new Thickness(0, 0, 0, Look.S) };
                if (o.Streak > 1) { var st = Words(L10n.Tr("%d DAYS IN A ROW", o.Streak), Pixel.Hint, softInk); DockPanel.SetDock(st, Dock.Right); head.Children.Add(st); }
                head.Children.Add(Words(o.Headline, Pixel.Field, ink));
                body.Children.Add(head);
                var grid = new Grid { Margin = new Thickness(12, 8, 12, 8) };
                for (var i = 0; i < 3; i++) grid.ColumnDefinitions.Add(new ColumnDefinition { Width = i == 0 ? GridLength.Auto : new GridLength(110) });
                void Cell(string text, int r, int col, double size, Brush brush, FontWeight weight)
                {
                    var t = Words(text, size, brush, weight);
                    t.TextAlignment = col == 0 ? TextAlignment.Left : TextAlignment.Right;
                    Grid.SetRow(t, r); Grid.SetColumn(t, col);
                    grid.Children.Add(t);
                }
                grid.RowDefinitions.Add(new RowDefinition());
                Cell(L10n.Tr("TODAY"), 0, 1, Pixel.Hint, faintInk, FontWeights.Heavy);
                Cell(L10n.Tr("YOUR USUAL"), 0, 2, Pixel.Hint, faintInk, FontWeights.Heavy);
                var rows = o.Rows;
                for (var i = 0; i < rows.Count; i++)
                {
                    grid.RowDefinitions.Add(new RowDefinition());
                    Cell(rows[i].Label, i + 1, 0, Pixel.Label, softInk, FontWeights.Heavy);
                    Cell(rows[i].Value, i + 1, 1, Pixel.Body, ink, FontWeights.Heavy);
                    Cell(rows[i].Usual ?? "", i + 1, 2, Pixel.Body, softInk, FontWeights.Normal);
                }
                body.Children.Add(new PixelBox { Look = PixelBox.Finish.Well, HorizontalAlignment = HorizontalAlignment.Left, Child = grid, Margin = new Thickness(0, 0, 0, Look.S) });
                foreach (var line in o.Lines) Para(line);
                var done = Buttons();
                done.Children.Add(WordButton(L10n.Tr("STATS"), false, c.Stats));
                done.Children.Add(WordButton(L10n.Tr("DONE"), true, c.Close, small: false));
                break;
            default:
                body.Children.Add(Words(L10n.Tr("NOT COUNTED"), Pixel.Field, ink));
                Para(L10n.Tr("Stopped: %@. Kept and marked invalid; it never counts toward your baseline.", c.Stopped?.Title() ?? ""));
                var again = Buttons();
                again.Children.Add(WordButton(L10n.Tr("CLOSE"), false, c.Close));
                again.Children.Add(WordButton(L10n.Tr("TRY AGAIN"), true, c.Again, small: false));
                break;
        }
        dock.Children.Add(body);
        content.Content = dock;
    }
}

/// <summary>The monitor's mode, for its refresh rate.</summary>
internal static class Win32Display
{
    [System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Sequential, CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
    public struct MONITORINFOEX
    {
        public int cbSize;
        public RECT rcMonitor, rcWork;
        public uint dwFlags;
        [System.Runtime.InteropServices.MarshalAs(System.Runtime.InteropServices.UnmanagedType.ByValTStr, SizeConst = 32)] public string szDevice;
    }

    [System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }

    [System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Sequential, CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
    public struct DEVMODE
    {
        [System.Runtime.InteropServices.MarshalAs(System.Runtime.InteropServices.UnmanagedType.ByValTStr, SizeConst = 32)] public string dmDeviceName;
        public short dmSpecVersion, dmDriverVersion, dmSize, dmDriverExtra;
        public int dmFields, dmPositionX, dmPositionY, dmDisplayOrientation, dmDisplayFixedOutput;
        public short dmColor, dmDuplex, dmYResolution, dmTTOption, dmCollate;
        [System.Runtime.InteropServices.MarshalAs(System.Runtime.InteropServices.UnmanagedType.ByValTStr, SizeConst = 32)] public string dmFormName;
        public short dmLogPixels;
        public int dmBitsPerPel, dmPelsWidth, dmPelsHeight, dmDisplayFlags, dmDisplayFrequency;
        public int dmICMMethod, dmICMIntent, dmMediaType, dmDitherType, dmReserved1, dmReserved2, dmPanningWidth, dmPanningHeight;
    }

    [System.Runtime.InteropServices.DllImport("user32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode, EntryPoint = "GetMonitorInfoW")]
    public static extern bool GetMonitorInfo(IntPtr monitor, ref MONITORINFOEX info);

    [System.Runtime.InteropServices.DllImport("user32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode, EntryPoint = "EnumDisplaySettingsW")]
    public static extern bool EnumDisplaySettings(string device, int mode, ref DEVMODE devMode);

    [System.Runtime.InteropServices.DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [System.Runtime.InteropServices.DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
}
