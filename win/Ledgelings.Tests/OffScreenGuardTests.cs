using System.Windows;
using Rect = System.Windows.Rect;
using Point = System.Windows.Point;
using Size = System.Windows.Size;

namespace Ledgelings.Tests;

/// <summary>The guard that keeps every test off the owner's screen (OffScreen.cs) is loaded and does its job.
/// The Mac's OffScreenGuardTests.</summary>
public class OffScreenGuardTests
{
    [Fact]
    public void TheGuardIsLoadedWithTheTests() => Assert.True(OffScreen.Installed);

    [Fact]
    public void AWindowShownOnAMonitorFailsItsTestAndIsMovedOut() => OnSta(() =>
    {
        var window = Small();
        window.Left = SystemParameters.WorkArea.Left + 100;
        window.Top = SystemParameters.WorkArea.Top + 100;
        try
        {
            var failure = Assert.Throws<InvalidOperationException>(window.Show);
            Assert.Contains("would have shown on the owner's screen", failure.Message);
            Assert.False(OffScreen.OnAMonitor(new Rect(window.Left, window.Top, window.Width, window.Height)));
        }
        finally { window.Close(); }
    });

    [Fact]
    public void InOffScreenRunAWindowOnAMonitorIsExpectedAndMovedOut() => OnSta(() =>
    {
        var window = Small();
        window.Left = SystemParameters.WorkArea.Left + 100;
        window.Top = SystemParameters.WorkArea.Top + 100;
        try
        {
            OffScreen.Run(window.Show);
            Assert.False(OffScreen.OnAMonitor(new Rect(window.Left, window.Top, window.Width, window.Height)));
        }
        finally { window.Close(); }
    });

    [Fact]
    public void APlacedWindowShowsOutsideEveryMonitor() => OnSta(() =>
    {
        var window = Small();
        OffScreen.Place(window);
        try
        {
            window.Show();
            Assert.True(window.IsVisible);
            Assert.Equal(OffScreen.Origin, new Point(window.Left, window.Top));
        }
        finally { window.Close(); }
    });

    private static Window Small() => new()
    {
        Width = 200, Height = 200, WindowStyle = WindowStyle.None, ShowInTaskbar = false, ShowActivated = false,
        WindowStartupLocation = WindowStartupLocation.Manual,
    };

    private static void OnSta(Action body)
    {
        Exception? failed = null;
        var thread = new Thread(() => { try { body(); } catch (Exception e) { failed = e; } });
        thread.SetApartmentState(ApartmentState.STA);
        thread.Start();
        thread.Join();
        if (failed is not null) throw new Xunit.Sdk.XunitException(failed.ToString());
    }
}
