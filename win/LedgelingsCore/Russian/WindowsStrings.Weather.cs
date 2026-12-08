namespace Ledgelings.Core;

public static partial class WindowsStrings
{
    /// <summary>The Snow page's Windows wording: the tray instead of the menu, Ctrl + Alt + Q instead of ⌃⌥Q, and a
    /// microphone in use as the only meeting (Windows gives no calendar).</summary>
    private static readonly Dictionary<string, string> RuWeather = new()
    {
        ["Flakes fall from above the top edge, the whole height, a sparse few at a time. Stop activity (Ctrl + Alt + Q), the Stop button and Stop Snow in the tray fade it out in a second; nothing is switched off."] =
            "Снежинки падают из-за верхнего края через весь экран, понемногу и редко. «Остановить занятие» (Ctrl + Alt + Q), кнопка «Стоп» и «Остановить снег» в трее гасят его за секунду; ничего не выключается.",
        ["Quiet: no typing, the cursor barely moving, nothing full screen, no game and no call (an app using the microphone). When you come back it eases off. Following the season, it snows in winter, now and then in late autumn and early spring, never in summer."] =
            "Тихо — это когда никто не печатает, курсор почти не движется, ничего не развёрнуто на весь экран, нет игры и звонка (приложение пользуется микрофоном). Когда вы возвращаетесь, снег стихает. По времени года снег идёт зимой, изредка поздней осенью и ранней весной, летом никогда.",
    };
}
