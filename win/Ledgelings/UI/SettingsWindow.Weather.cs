using System.Windows;
using Ledgelings.Core;

namespace Ledgelings.UI;

/// <summary>Settings › Snow (SPEC §7.20), the Mac's <c>WeatherPageView</c>: snow, the only weather since 0.75.0, every
/// control of it on the page (the Weather &amp; Sky window is gone).</summary>
public sealed partial class SettingsWindow
{
    private sealed record WeatherChoice(string Title, int Index);

    /// <summary>Starts snow by its code (<c>snow</c>, <c>winter</c>), or <c>stop</c>, <c>pause</c>, <c>resume</c>;
    /// false when it could not.</summary>
    public Func<string, bool>? PlayWeather { get; set; }

    private void InitWeather()
    {
        WeatherReduceMotionBox.ItemsSource = Enum.GetValues<Effects.ReduceMotion>().Select(r => new WeatherChoice(r.Title(), (int)r)).ToList();
        WeatherFrequencyBox.ItemsSource = Weather.Frequencies.Select(f => new WeatherChoice(f.Title(), (int)f)).ToList();
        WeatherFlakeSizeBox.ItemsSource = Weather.FlakeSizes.Select(f => new WeatherChoice(f.Title(), (int)f)).ToList();
        WeatherSnowDepthBox.ItemsSource = Weather.Levels.Select(l => new WeatherChoice(l.Title(), (int)l)).ToList();
        WeatherSnowBox.ToolTip = Weather.Kind.Snow.Detail();
        WeatherPlaySnow.ToolTip = L10n.Tr("Start snow now");
        WeatherPlayWinter.ToolTip = L10n.Tr("Show winter snow now");
        WeatherStopNow.ToolTip = L10n.Tr("The snow fades out now, and the snow lying goes");
        WeatherPauseToday.ToolTip = L10n.Tr("No snow until tomorrow; what is falling now stops");
        ShowWeatherPaused();
        settings.PropertyChanged += (_, e) =>
        {
            if (e.PropertyName == nameof(AppSettings.WeatherPausedDay)) Dispatcher.BeginInvoke(ShowWeatherPaused);
        };
    }

    private void ShowWeatherPaused() =>
        WeatherPauseToday.Content = settings.WeatherPausedToday ? L10n.Tr("Resume today") : L10n.Tr("Pause for today");

    private void WeatherPlay_Click(object sender, RoutedEventArgs e)
    {
        if (sender is FrameworkElement { Tag: string code } && PlayWeather?.Invoke(code) == true) return;
        System.Media.SystemSounds.Beep.Play();
    }

    private void WeatherPause_Click(object sender, RoutedEventArgs e)
    {
        var code = settings.WeatherPausedToday ? "resume" : "pause";
        if (PlayWeather?.Invoke(code) != true) settings.PauseWeather(code == "pause", DateTime.Now);
        ShowWeatherPaused();
    }
}
