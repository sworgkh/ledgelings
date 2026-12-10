namespace Ledgelings.Core;

/// <summary>The fatigue meter's words that only Windows says: its keys (Enter, Esc), the tray, this PC.</summary>
public static partial class WindowsStrings
{
    private static readonly Dictionary<string, string> RuFatigue = new()
    {
        ["←→ HOURS  1–5 QUALITY  ENTER NEXT  ESC CLOSE"] = "←→ ЧАСЫ  1–5 КАЧЕСТВО  ENTER ДАЛЬШЕ  ESC ЗАКРЫТЬ",
        ["1–9 CHOOSE  ESC CLOSE"] = "1–9 ВЫБРАТЬ  ESC ЗАКРЫТЬ",
        ["ENTER DONE  ESC CLOSE"] = "ENTER ГОТОВО  ESC ЗАКРЫТЬ",
        ["ENTER GO ON  ESC CLOSE"] = "ENTER ДАЛЬШЕ  ESC ЗАКРЫТЬ",
        ["ENTER OR ESC CLOSE"] = "ENTER ИЛИ ESC ЗАКРЫТЬ",
        ["SPACE OR ENTER START  ESC CLOSE"] = "ПРОБЕЛ ИЛИ ENTER НАЧАТЬ  ESC ЗАКРЫТЬ",
        ["1–4 PAGES  ↑↓ CHECKS  ESC CLOSE"] = "1–4 СТРАНИЦЫ  ↑↓ ПРОВЕРКИ  ESC ЗАКРЫТЬ",
        ["Close the stats (Esc)"] = "Закрыть статистику (Esc)",
        ["Nothing is sent anywhere. Every check stays on this computer."] = "Ничего никуда не отправляется. Все проверки остаются на этом компьютере.",
        ["Every check as JSON, to keep or move to another computer"] = "Все проверки в JSON, чтобы хранить или перенести на другой компьютер",
        ["No checks yet. Fatigue Check… in the tray, or the Tools screen, starts the first."] = "Проверок пока нет. Первую начинает «Проверка усталости…» в области уведомлений или экран «Инструменты».",
        ["Every check, every reaction with its time, the screen, its refresh rate and the input, in fatigue.json in the app's folder on this computer, the same file the Mac writes. Nothing is sent anywhere. Export writes CSV or JSON; import adds checks back, never twice."] =
            "Каждая проверка, каждая реакция со временем, экран, его частота и устройство ввода — в fatigue.json в папке приложения на этом компьютере, в том же файле, что пишет Mac. Ничего никуда не отправляется. Выгрузка пишет CSV или JSON; загрузка добавляет проверки обратно, никогда дважды.",
        ["Keyboards, mice, touchpads and screens each add their own delay, from a few to tens of milliseconds, so checks on another screen, refresh rate or input are not comparable; it warns when they change. Your time of day matters: alertness has its own daily rhythm, so a check at the same hour reads best. The counter is timed from the frame it is drawn on and the press from when Windows hands it over, to within about one frame (17 ms at 60 Hz). Practice still helps a little."] =
            "Клавиатуры, мыши, тачпады и экраны добавляют свою задержку, от нескольких до десятков миллисекунд, поэтому проверки на другом экране, частоте или устройстве ввода несравнимы; при смене будет предупреждение. Важно время суток: у бодрости свой суточный ритм, поэтому лучше проверяться в один и тот же час. Счётчик отсчитывается от кадра, на котором он нарисован, а нажатие — от момента, когда Windows его передала, с точностью примерно до кадра (17 мс при 60 Гц). Практика всё же немного помогает.",
        ["A check of about four minutes against your own usual: a few questions, how sleepy you feel, and a reaction test. From the Tools screen, the tray (Fatigue Check…, Fatigue Stats…) or the shortcut once switched on. Nothing is sent anywhere: every check stays in fatigue.json on this PC."] =
            "Проверка минуты на четыре по сравнению с вашим обычным: несколько вопросов, насколько вы сонны, и тест реакции. С экрана «Инструменты», из области уведомлений («Проверка усталости…», «Статистика усталости…») или по сочетанию, если включено. Ничего никуда не отправляется: все проверки остаются в fatigue.json на этом компьютере.",
    };
}
