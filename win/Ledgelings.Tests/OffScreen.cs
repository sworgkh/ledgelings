using System.Diagnostics;
using System.Reflection;
using System.Runtime.CompilerServices;
using System.Windows;
using Rect = System.Windows.Rect;
using Point = System.Windows.Point;
using Size = System.Windows.Size;

namespace Ledgelings.Tests;

/// <summary>Tests never draw on the owner's screen (CONTRIBUTING.md, "Tests never show on the screen").
///
/// Loaded with this test assembly, the guard watches every WPF window: one that shows on a monitor is moved
/// to <see cref="Origin"/>, far outside every monitor, and its <c>Show()</c> throws, naming the test. A test
/// that opens a window either places it with <see cref="Place"/> before showing it, or, when the app picks the
/// place, runs it in <see cref="Run(Action)"/>: the window is moved out all the same, and that is expected.
/// The Mac's Tests/LedgelingsTests/OffScreen.swift.</summary>
public static class OffScreen
{
    /// <summary>Far left of and above every monitor anyone owns.</summary>
    public static readonly Point Origin = new(-40_000, -40_000);

    /// <summary>A frame of this size where no monitor is.</summary>
    public static Rect Frame(double width, double height) => new(Origin, new Size(width, height));

    /// <summary>Puts <paramref name="window"/> where nobody sees it and has it take no keyboard when shown.</summary>
    public static void Place(Window window)
    {
        window.WindowStartupLocation = WindowStartupLocation.Manual;
        window.Left = Origin.X;
        window.Top = Origin.Y;
        window.ShowActivated = false;
    }

    [ThreadStatic] private static bool expected;

    /// <summary>Runs <paramref name="body"/> where windows the app opens on a monitor are expected: moved out, not a failure.</summary>
    public static void Run(Action body)
    {
        var was = expected;
        expected = true;
        try { body(); } finally { expected = was; }
    }

    [ModuleInitializer]
    internal static void Install() =>
        EventManager.RegisterClassHandler(typeof(Window), FrameworkElement.LoadedEvent, new RoutedEventHandler(Loaded));

    /// <summary>Whether the guard is in place (OffScreenGuardTests).</summary>
    public static bool Installed => true;

    private static void Loaded(object sender, RoutedEventArgs e)
    {
        if (sender is not Window window || !window.IsVisible) return;
        var frame = new Rect(window.Left, window.Top, Math.Max(window.ActualWidth, 1), Math.Max(window.ActualHeight, 1));
        if (!OnAMonitor(frame)) return;
        window.Left = Origin.X;
        window.Top = Origin.Y;
        if (expected) return;
        throw new InvalidOperationException(
            $"A window would have shown on the owner's screen in {TestName()}: {window.GetType().Name} at {frame}. " +
            "Place it with OffScreen.Place(window) or run it in OffScreen.Run (win/Ledgelings.Tests/OffScreen.cs).");
    }

    /// <summary>Whether <paramref name="frame"/> (device-independent units, as Left and Top) touches any monitor.</summary>
    public static bool OnAMonitor(Rect frame) =>
        frame.IntersectsWith(new Rect(SystemParameters.VirtualScreenLeft, SystemParameters.VirtualScreenTop,
                                      SystemParameters.VirtualScreenWidth, SystemParameters.VirtualScreenHeight));

    private static string TestName()
    {
        var test = new StackTrace().GetFrames()
            .Select(f => f.GetMethod())
            .FirstOrDefault(m => m?.GetCustomAttribute<FactAttribute>(inherit: true) is not null);
        return test is null ? "a test (on a thread of its own: see the stack)" : $"{test.DeclaringType?.Name}.{test.Name}";
    }
}
