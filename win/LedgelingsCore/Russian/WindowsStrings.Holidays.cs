namespace Ledgelings.Core;

public static partial class WindowsStrings
{
    /// <summary>The Holidays page's Windows wording: the tray instead of the menu, this computer and Windows' time zone
    /// instead of the Mac's.</summary>
    private static readonly Dictionary<string, string> RuHolidays = new()
    {
        ["They carry a hanukkiah out on the first day. Each of the eight nights, at sunset (Friday a little before, Saturday after dark), a creature lights the shamash and then that night's candles, added from the right and lit newest first. Burnt out, they go dark; the hanukkiah stays until you put it away (the tray, or right-click it), and next year it comes out again. Drag it to move it."] =
            "В первый день существа выносят ханукию. Каждый из восьми вечеров на закате (в пятницу чуть раньше, в субботу после темноты) кто-то зажигает шамаш, а от него свечи этого вечера: их добавляют справа, а зажигают начиная с новой. Догорев, свечи гаснут; ханукия стоит, пока вы её не уберёте (в трее или правым щелчком по ней), а на следующий год её вынесут снова. Её можно перетащить.",
        ["On its day they carry a tree out and dress it with lights and a star; from sunset the lights twinkle. It stays until you put it away (the tray, or right-click it), or until the day it comes down, if you choose one. Drag it to move it."] =
            "В свой день существа выносят ёлку и наряжают её огоньками и звездой; с заката огоньки мигают. Она стоит, пока вы её не уберёте (в трее или правым щелчком), или до дня, когда её убирают, если вы его выбрали. Её можно перетащить.",
        ["The sunset is worked out on this computer from where you are, with no network and no location service. The first guess comes from Windows' time zone."] =
            "Закат считается на этом компьютере по тому, где вы: без сети и без службы геолокации. Первая догадка — по часовому поясу Windows.",
    };
}
