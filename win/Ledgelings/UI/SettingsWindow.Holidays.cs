using System.Windows;
using System.Windows.Controls;
using Ledgelings.Core;

namespace Ledgelings.UI;

/// <summary>Settings › Holidays (SPEC §7.22), the Mac's <c>HolidaysSettingsView</c>: Hanukkah and where you are on the
/// left, Christmas and the talk on the right. The hours are written as a clock ("23:00", "01:30" past midnight), and
/// the sunset today and the next candles follow the place.</summary>
public sealed partial class SettingsWindow
{
    private sealed record LighterChoice(string Title, string Name);
    private sealed record CityChoice(string Title, string Id);
    private sealed record MonthChoice(string Title, int Number);

    private void InitHolidays()
    {
        FillHolidayLists();
        ShowHolidays();
        settings.PropertyChanged += (_, e) =>
        {
            if (e.PropertyName is nameof(AppSettings.CreatureCount) or nameof(AppSettings.Species) or nameof(AppSettings.Language))
                Dispatcher.BeginInvoke(FillHolidayLists);
            Dispatcher.BeginInvoke(ShowHolidays);
        };
        library.Changed += () => Dispatcher.BeginInvoke(FillHolidayLists);
    }

    /// <summary>The pickers' choices, in the current language: who lights (anyone, then everyone on screen), the
    /// cities, the days and the months.</summary>
    private void FillHolidayLists()
    {
        var lighter = settings.HanukkahLighter;      // a list changing under its selection may write back nothing
        var names = new List<string>();
        for (int i = 0; i < settings.CreatureCount; i++)
        {
            var name = settings.CharacterFor(i, library).Name;
            if (!names.Contains(name)) names.Add(name);
        }
        if (lighter.Length > 0 && !names.Contains(lighter)) names.Add(lighter);
        HanukkahLighterBox.ItemsSource = names.Select(n => new LighterChoice(n, n)).Prepend(new LighterChoice(L10n.Tr("Anyone"), "")).ToList();
        settings.HanukkahLighter = lighter;
        HanukkahLighterBox.SelectedValue = lighter;
        HolidayCityBox.ItemsSource = Holidays.Cities.Select(c => new CityChoice(c.Title, c.Id))
            .Append(new CityChoice(L10n.Tr("Other: latitude and longitude"), Holidays.CustomCity)).ToList();
        HolidayCityBox.SelectedValue = settings.HolidayCity;
        var days = Enumerable.Range(1, 31).ToList();
        ChristmasUpDayBox.ItemsSource = days;
        ChristmasDownDayBox.ItemsSource = days;
        ChristmasUpDayBox.SelectedItem = settings.ChristmasUpDay;
        ChristmasDownDayBox.SelectedItem = settings.ChristmasDownDay;
        var culture = Languages.Current.Culture();
        var months = Enumerable.Range(1, 12).Select(m => new MonthChoice(culture.TextInfo.ToTitleCase(culture.DateTimeFormat.GetMonthName(m)), m)).ToList();
        ChristmasUpMonthBox.ItemsSource = months;
        ChristmasDownMonthBox.ItemsSource = months;
        ChristmasUpMonthBox.SelectedValue = settings.ChristmasUpMonth;
        ChristmasDownMonthBox.SelectedValue = settings.ChristmasDownMonth;
    }

    /// <summary>What follows the settings: the burn switch and its row, the two clocks, the sunset line.</summary>
    private void ShowHolidays()
    {
        var until = settings.HanukkahBurnsUntilHour;
        HanukkahBurnUntil.IsChecked = until;
        HanukkahBurnFor.IsChecked = !until;
        HanukkahUntilRow.Visibility = until ? Visibility.Visible : Visibility.Collapsed;
        HanukkahMinutesRow.Visibility = until ? Visibility.Collapsed : Visibility.Visible;
        HanukkahUntilClock.Text = AppSettings.HourClock(settings.HanukkahUntilHour);
        ChristmasLightsClock.Text = AppSettings.HourClock(settings.ChristmasLightsUntilHour);
        HolidaySunsetToday.Text = SunsetToday(DateTimeOffset.Now);
    }

    /// <summary>"Sunset today 16:36 · next candles: night 7, 10 Dec at 16:36", in the computer's time zone.</summary>
    internal string SunsetToday(DateTimeOffset now)
    {
        var place = new Holidays.Place(settings.HolidayLatitude, settings.HolidayLongitude, TimeZoneInfo.Local);
        var next = Holidays.Hanukkah.Next(now, place, settings.CandleRules);
        var culture = Languages.Current.Culture();
        string Clock(DateTimeOffset d) => place.Local(d).ToString("HH:mm", culture);
        return L10n.Tr("Sunset today %@ · next candles: night %d, %@ at %@", Clock(place.Sunset(now)), next.Number,
                       place.Local(next.LightAt).ToString("d MMM", culture), Clock(next.LightAt));
    }

    private void HanukkahBurn_Checked(object sender, RoutedEventArgs e)
    {
        if (sender is RadioButton { Tag: string tag } && int.TryParse(tag, out var index)) settings.HanukkahBurnIndex = index;
    }
}
