using Ledgelings.Core;
using Ledgelings.UI;

namespace Ledgelings;

/// <summary>The tray's Weather submenu (SPEC §7.20): Snow, ticked while it falls, Clear sky, Pause Snow for Today and
/// Settings › Snow; beside it Stop Snow, only while snow is out. A Windows menu shows no tooltips, so what each does is
/// said on the Snow page and in Creature Actions.</summary>
public sealed partial class App
{
    private void AddWeatherItem(List<TrayIcon.Item> items)
    {
        if (colony is null || settings is null) return;
        var now = colony.WeatherNow;
        var paused = settings.WeatherPausedToday;
        var children = Weather.Kinds
            .Select(kind => new TrayIcon.Item(kind.Title(), () => colony?.PlayWeather(kind.Code()), Checked: now == kind))
            .Append(TrayIcon.Item.Separator)
            .Append(new TrayIcon.Item(L10n.Tr("Clear sky"), () => colony?.PlayWeather("clear"), Checked: now is null))
            .Append(new TrayIcon.Item(L10n.Tr("Pause Snow for Today"), () => colony?.PlayWeather(paused ? "resume" : "pause"), Checked: paused))
            .Append(TrayIcon.Item.Separator)
            .Append(new TrayIcon.Item(L10n.Tr("Snow Settings…"), () => OpenSettings(SettingsPage.Weather)))
            .ToList();
        items.Add(new TrayIcon.Item(L10n.Tr("Weather"), Children: children));
        AddHolidaysItem(items);      // beside it, before Stop Snow, as the Mac's menu has them
        if (colony.WeatherRunning) items.Add(new TrayIcon.Item(L10n.Tr("Stop Snow"), () => colony?.PlayWeather("stop")));
    }
}
