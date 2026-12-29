extension Strings {
    /// Dictation: the menu, the creature's words, the costs line and Productivity tools › Dictation.
    static let ruDictation: [String: String] = [
        // Menu and costs
        "Dictate": "Диктовать",
        "Stop Dictating": "Закончить диктовку",
        "Dictation": "Диктовка",
        // The creature
        "Copied: %@": "Скопировано: %@",
        "Hmm… writing it down": "Хм… записываю",
        "I need an OpenRouter key to write it down. Add one in Settings › Talk.": "Чтобы записать, нужен ключ OpenRouter. Добавьте его в Настройки › Разговоры.",
        "I can't find a microphone.": "Не могу найти микрофон.",
        "I'm not allowed to listen. Click Allow… in Settings › Productivity tools › Dictation.": "Мне не разрешено слушать. Нажмите «Разрешить…» в Настройки › Инструменты › Диктовка.",
        "Too short, nothing sent.": "Слишком коротко, ничего не отправлено.",
        "I didn't hear any words.": "Я не услышал ни слова.",
        "Couldn't reach OpenRouter: %@": "Не дозвался до OpenRouter: %@",
        "OpenRouter said no: %@": "OpenRouter отказал: %@",
        "Still writing the last one down.": "Ещё записываю предыдущее.",
        "Hmm… writing it down myself": "Хм… записываю сам",
        "I'm fetching the language first, %@. I'll tell you when I can listen.": "Сначала скачаю язык, %@. Скажу, когда смогу слушать.",
        "The language is here. Press again and speak.": "Язык на месте. Нажмите ещё раз и говорите.",
        "This build can't write it down by itself. Choose the cloud model in Settings › Tools › Dictation.": "Эта сборка не умеет записывать сама. Выберите облачную модель в Настройки › Инструменты › Диктовка.",
        "Couldn't fetch the language: %@": "Не удалось скачать язык: %@",
        "I couldn't write it down: %@": "Не получилось записать: %@",
        "%@ is not the file that was published, so it was not kept.": "%@ — не тот файл, что был опубликован, поэтому он не сохранён.",
        // Where a clip came from, in the history
        "Dictation (cloud)": "Диктовка (облако)",
        "Dictation (on device)": "Диктовка (на устройстве)",
        "The microphone would not start: %@": "Микрофон не включился: %@",
        // Models and languages
        "about %@ a minute": "около %@ в минуту",
        "$%.2f per M audio": "$%.2f за M аудио",
        "Any (the model hears it)": "Любой (модель услышит сама)",
        "English": "Английский",
        "Russian": "Русский",
        "Hebrew": "Иврит",
        "Ukrainian": "Украинский",
        "German": "Немецкий",
        "French": "Французский",
        "Spanish": "Испанский",
        "Italian": "Итальянский",
        "Portuguese": "Португальский",
        "Chinese": "Китайский",
        "Japanese": "Японский",
        // Settings
        "Uses the OpenRouter key from Settings › Talk, and none is in use there yet. Without one a creature only says so.":
            "Берёт ключ OpenRouter из Настройки › Разговоры, а там он пока не используется. Без него существо только скажет об этом.",
        "The microphone is not allowed. Allow… opens System Settings on its switch.": "Микрофон не разрешён. «Разрешить…» откроет Системные настройки на его переключателе.",
        "Needs the microphone. macOS asks once; until then nothing is heard.": "Нужен микрофон. macOS спросит один раз; до тех пор ничего не слышно.",
        "Microphone": "Микрофон",
        "none found": "не найден",
        "Press the shortcut and speak; press it again (or ⏎) and the words land on the clipboard and in the clipboard history. ⎋ lets it go and sends nothing. The sound is kept in memory only and never saved.":
            "Нажмите сочетание и говорите; нажмите его ещё раз (или ⏎), и слова окажутся в буфере обмена и в его истории. ⎋ отпускает и ничего не отправляет. Звук хранится только в памяти и никогда не сохраняется.",
        "Start and stop": "Начать и закончить",
        "Hold to talk": "Говорить, удерживая",
        "Longest recording": "Самая длинная запись",
        "It works in every app. Holding to talk, it listens while the keys are down and writes it down when you let go. At the longest length it stops by itself and sends what it heard.":
            "Работает в любом приложении. При удержании слушает, пока клавиши нажаты, и записывает, когда их отпустить. На самой длинной длине останавливается сама и отправляет услышанное.",
        "Written down by": "Кто записывает",
        "Cloud model": "Облачная модель",
        "On device (TinyASR)": "На устройстве (TinyASR)",
        "English and Russian": "Английский и русский",
        "%@ MB": "%@ МБ",
        "Download %@": "Скачать %@",
        "%@ on disk": "%@ на диске",
        "This build has no TinyASR inside: scripts/make-app.sh puts it there.": "В этой сборке нет TinyASR: его добавляет scripts/make-app.sh.",
        "Telegram's TinyASR writes it down on this computer: free, offline, and the sound goes nowhere. It hears one language at a time and is weaker on foreign terms. A language is fetched once from Hugging Face, here or at the first dictation.":
            "Записывает TinyASR от Telegram прямо на этом компьютере: бесплатно, без сети, звук никуда не уходит. Слышит один язык за раз и хуже понимает иностранные термины. Язык скачивается один раз с Hugging Face — здесь или при первой диктовке.",
        // About
        "About Ledgelings": "О Ledgelings",
        "Ledgelings' own source code is under the MIT licence. This app has TinyASR by Telegram inside, so the app as a whole is given to you under the GNU General Public License, version 3 or later, with no warranty: you may use, study, share and change it.":
            "Собственный исходный код Ledgelings распространяется по лицензии MIT. Внутри приложения есть TinyASR от Telegram, поэтому приложение целиком передаётся вам по лицензии GNU GPL версии 3 или новее, без гарантий: его можно использовать, изучать, распространять и изменять.",
        "Source code": "Исходный код",
        "Licences": "Лицензии",
        "Spoken in": "Язык речи",
        "Tidy it up": "Причесать текст",
        "Writing it down": "Как записывать",
        "OpenRouter's models that listen to sound, cheapest first; each recording is priced in Settings › Costs as Dictation. Tidying leaves out um and uh, stutters and false starts, and adds punctuation, in the same call.":
            "Модели OpenRouter, которые слушают звук, сначала самые дешёвые; каждая запись учтена в Настройки › Расходы как «Диктовка». Причёсывание убирает «э-э» и «ммм», запинки и оговорки и расставляет знаки препинания — в том же запросе.",
        "Could not load OpenRouter's models: %@": "Не удалось загрузить модели OpenRouter: %@",
        "Who holds the microphone": "Кто держит микрофон",
        "Anyone free, by chance": "Любой свободный, наугад",
        "Nobody: a note says how it went": "Никто: скажет записка",
        "The words and the creature": "Слова и существо",
        "A creature leaps to the middle of the screen holding a microphone whose bars follow your voice, the clock over its head; it thinks while the words are written, says the first of them and hops home.":
            "Существо прыгает в середину экрана с микрофоном, полоски которого следуют за голосом, над головой — часы; пока слова записываются, оно думает, потом говорит первые из них и прыгает домой.",
    ]
}
