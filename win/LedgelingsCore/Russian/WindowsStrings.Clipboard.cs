namespace Ledgelings.Core;

public static partial class WindowsStrings
{
    /// <summary>The clipboard manager's Windows wording: Ctrl and Enter where the Mac says ⌘ and ⏎,
    /// Credential Manager for the Keychain, Explorer for Finder, and no fingerprint.</summary>
    private static readonly Dictionary<string, string> RuClipboard = new()
    {
        ["%d more: type to narrow"] = "Ещё %d: набери, чтобы сузить",
        ["Copied. Press Ctrl+V to paste."] = "Скопировано. Нажми Ctrl+V, чтобы вставить.",
        ["ENTER PASTE  ALT+ENTER %@  CTRL+1–9 PICK  TAB GROUP  CTRL+P PIN  DEL FORGET  CTRL+E EDIT  ESC CLOSE"] =
            "ENTER ВСТАВИТЬ  ALT+ENTER %@  CTRL+1–9 ВЫБОР  TAB ГРУППА  CTRL+P ЗАКРЕПИТЬ  DEL ЗАБЫТЬ  CTRL+E ПРАВКА  ESC ЗАКРЫТЬ",
        ["Nothing yet: copy something, or add a snippet (Ctrl+E)."] = "Пока пусто: скопируй что-нибудь или добавь заготовку (Ctrl+E).",
        ["%d snippets"] = "Заготовок: %d",
        ["Programs"] = "Программы",
        ["A protected snippet's words live in Windows Credential Manager, never in a file: shown as dots, kept out of the history and taken off the clipboard a second after pasting."] =
            "Текст защищённой заготовки живёт в диспетчере учётных данных Windows, никогда в файле: показывается точками, не попадает в историю и убирается из буфера через секунду после вставки.",
        ["Enter pastes, Alt+Enter the other way (plain or formatted). A creature brings the sheet and holds its corner; it collapses into the text cursor and the creature leaps back. The paste never waits."] =
            "Enter вставляет, Alt+Enter — наоборот (без оформления или с ним). Существо приносит лист и держит за уголок; лист сворачивается в курсор, существо прыгает обратно. Вставка не ждёт.",
        ["Every copy goes into the history, newest first; copying the same thing again moves it to the top. Pinned copies stay whatever the limits say. Pictures count as copies; one bigger than the largest size is left out. Nothing copied ever leaves this PC on its own."] =
            "Каждая копия попадает в историю, новые сверху; повторное копирование поднимает её наверх. Закреплённые копии остаются, что бы ни говорили ограничения. Картинки считаются копиями; картинка больше самого большого размера не сохраняется. Ничто скопированное не покидает этот компьютер само.",
        ["Keep files copied in Explorer"] = "Сохранять файлы, скопированные в Проводнике",
        ["They work in every app. In the picker: type to search copies and snippets at once, ↑↓ to choose, Ctrl+1–9 for the first nine, Tab between the groups, Ctrl+P to pin, Delete to forget a copy, Esc to close."] =
            "Работают в любой программе. В окне выбора: набирай для поиска сразу по копиям и заготовкам, ↑↓ — выбор, Ctrl+1–9 — первые девять, Tab — между группами, Ctrl+P — закрепить, Delete — забыть копию, Esc — закрыть.",
        ["Paste them from any app with %@: type to search, Enter to paste."] = "Вставляй их из любой программы сочетанием %@: набери для поиска, Enter — вставить.",
        ["Protected: kept in Windows Credential Manager, shown as dots"] = "Защищённая: хранится в диспетчере учётных данных Windows, показывается точками",
        // Suggested snippets: the PC where the Mac says Mac, Ctrl where it says Command.
        ["Runs only on this PC. Passwords, keys, codes and anything a password manager marks as secret are skipped before anything looks at them."] =
            "Работает только на этом компьютере. Пароли, ключи, коды и всё, что менеджер паролей пометил секретным, пропускается раньше, чем на это кто-либо посмотрит.",
        ["Counted, then named by LM Studio on this PC, %@."] = "Подсчёт, названия дала LM Studio на этом компьютере, %@.",
        ["CTRL + S: ADD TO SNIPPETS  DELETE: NEVER SUGGEST  ENTER PASTE  TAB GROUP  ESC CLOSE"] =
            "CTRL + S: В ЗАГОТОВКИ  DELETE: НЕ ПРЕДЛАГАТЬ  ENTER ВСТАВИТЬ  TAB ГРУППА  ESC ЗАКРЫТЬ",
        // Paste several: the keys as Windows names them.
        ["CTRL + K: TICK"] = "CTRL + K: ОТМЕТИТЬ",
        ["CTRL + K: TICK  CTRL + ENTER: PASTE TICKED"] = "CTRL + K: ОТМЕТИТЬ  CTRL + ENTER: ВСТАВИТЬ ОТМЕЧЕННЫЕ",
        ["In the picker, Ctrl+K ticks a row; Ctrl+Enter pastes the ticked ones as one text, in turn. In your own separator, \\n is a new line."] =
            "Ctrl+K отмечает строку, Ctrl+Enter вставляет отмеченные одним текстом по очереди. В своём разделителе \\n — новая строка.",
    };
}
