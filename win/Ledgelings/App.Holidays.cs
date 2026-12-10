using Ledgelings.Core;

namespace Ledgelings;

/// <summary>The tray's Holidays submenu (SPEC §7.22), the Mac's <c>retitleHolidays</c>: each prop put away or brought
/// out, the candles lit now as a preview (Light the Candles Now), and Settings › Holidays. A Windows menu shows no
/// tooltips, so what each does is said on the Holidays page.</summary>
public sealed partial class App
{
    private void AddHolidaysItem(List<TrayIcon.Item> items)
    {
        if (colony is null || settings is null) return;
        var children = new List<TrayIcon.Item>();
        if (settings.HanukkahEnabled)
        {
            children.Add(colony.PropShown(Holidays.Prop.Hanukkiah)
                ? new TrayIcon.Item(L10n.Tr("Put the Hanukkiah Away"), () => colony?.PlayHoliday("hide hanukkiah"))
                : new TrayIcon.Item(L10n.Tr("Bring Out the Hanukkiah"), () => colony?.PlayHoliday("show hanukkiah")));
            children.Add(new TrayIcon.Item(L10n.Tr("Light the Candles Now"), () => colony?.PlayHoliday("light")));
        }
        if (settings.ChristmasEnabled)
            children.Add(colony.PropShown(Holidays.Prop.Tree)
                ? new TrayIcon.Item(L10n.Tr("Put the Tree Away"), () => colony?.PlayHoliday("hide tree"))
                : new TrayIcon.Item(L10n.Tr("Bring Out the Tree"), () => colony?.PlayHoliday("show tree")));
        if (children.Count > 0) children.Add(TrayIcon.Item.Separator);
        children.Add(new TrayIcon.Item(L10n.Tr("Holiday Settings…"), () => OpenSettings(SettingsPage.Holidays)));
        items.Add(new TrayIcon.Item(L10n.Tr("Holidays"), Children: children));
    }
}
