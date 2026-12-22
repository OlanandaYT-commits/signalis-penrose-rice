pragma Singleton

import QtQuick
import Quickshell
import qs.services

// UI strings in Russian and English, matching the repo's ru/en profiles.
// Language: $PENROSE_LANG ("ru" or "en"), otherwise the system locale.
// Labels are plain words in sentence case, no abbreviations in caps.
Singleton {
    id: root

    readonly property string lang: {
        const forced = Settings.language;
        if (forced === "ru" || forced === "en")
            return forced;
        return Qt.locale().name.startsWith("ru") ? "ru" : "en";
    }
    readonly property bool ru: lang === "ru"
    // Locale for dates, so month and day names follow the shell language.
    readonly property var locale: Qt.locale(ru ? "ru_RU" : "en_US")

    readonly property string cpu: ru ? "ЦП" : "CPU"
    readonly property string memory: ru ? "Память" : "Memory"
    readonly property string battery: ru ? "Батарея" : "Battery"
    readonly property string charging: ru ? "заряжается" : "charging"
    readonly property string sound: ru ? "Звук" : "Sound"
    readonly property string muted: ru ? "выкл" : "off"

    // Launcher
    readonly property string launcherPrompt: ru ? "Что открыть" : "What to open"
    readonly property string pinned: ru ? "Закреплённые" : "Pinned"
    readonly property string results: ru ? "Приложения" : "Applications"
    readonly property string kindCalc: ru ? "Калькулятор" : "Calculator"
    readonly property string kindEmoji: ru ? "Эмодзи" : "Emoji"
    readonly property string kindWindow: ru ? "Открытое окно" : "Open window"
    readonly property string hintCopy: ru ? "Скопировать" : "Copy"
    readonly property string hintEmoji: ru ? "Только эмодзи" : "Emoji only"
    readonly property string resultsAll: ru ? "Результаты" : "Results"
    readonly property string nothingFound: ru ? "Ничего не найдено" : "Nothing found"
    readonly property string recentFolders: ru ? "Недавние папки" : "Recent folders"
    readonly property string noRecent: ru ? "Пока пусто" : "Nothing yet"
    readonly property string hintPinned: ru ? "Открыть закреплённое" : "Open pinned"
    readonly property string hintSelect: ru ? "Выбрать" : "Select"
    readonly property string hintOpen: ru ? "Открыть" : "Open"
    readonly property string hintClose: ru ? "Закрыть" : "Close"
    readonly property string today: ru ? "сегодня" : "today"
    readonly property string yesterday: ru ? "вчера" : "yesterday"

    // Lock screen card and other SIGNALIS-styled text. The style is
    // decoration (the onboard terminal of the Penrose-512); the user is
    // never given an in-world role. Sources: docs/lore.md. No plot.
    readonly property string vesselName: ru ? "Пенроуз-512" : "Penrose-512"
    readonly property string terminalTitle: ru ? "Бортовой терминал «Пенроуз-512»" : "Penrose-512 onboard terminal"
    readonly property string computer: ru ? "Компьютер" : "Computer"
    readonly property string account: ru ? "Учётная запись" : "Account"
    readonly property string lockedAt: ru ? "Заблокировано" : "Locked"
    readonly property string lockedStamp: ru ? "Заблокировано" : "Locked"
    readonly property string password: ru ? "Пароль" : "Password"
    // The account is named here, so the card itself can stay decoration.
    function passwordFor(user) { return user ? (ru ? "Пароль для " : "Password for ") + user : password; }
    readonly property string checking: ru ? "Проверка…" : "Checking…"
    readonly property string wrongPassword: ru ? "Неверный пароль" : "Wrong password"
    readonly property string plainRole: ru ? "Доступ по паролю" : "Password access"
    readonly property string plainTag: ru ? "ТЕРМ" : "TERM"
    readonly property string cycle: ru ? "Цикл" : "Cycle"
    readonly property string avatarSlot: ru ? "Фото" : "Photo"

    // "Ariane Yeong" card (Profile.arianeCard, the default): the game
    // character's crew pass, premise facts only (signalis.wiki.gg,
    // Penrose-512 page). GUESS: Russian spellings «Ариана Йонг» and
    // «Эльстер» are ours, not from an official translation.
    readonly property string arianeName: ru ? "Ариана Йонг" : "Ariane Yeong"
    readonly property string arianeRole: ru ? "Пилот" : "Pilot"
    readonly property string arianeTag: "512"
    readonly property string arianeInitials: ru ? "АЙ" : "AY"
    readonly property string vessel: ru ? "Корабль" : "Vessel"
    readonly property string crewmate: ru ? "Напарник" : "Crewmate"
    readonly property string elster: ru ? "Эльстер, LSTR-512" : "Elster, LSTR-512"
    function at(time) { return ru ? "в " + time : "at " + time; }

    // On-screen display
    readonly property string brightness: ru ? "Яркость" : "Brightness"

    // Power menu
    readonly property string session: ru ? "Сеанс" : "Session"
    readonly property string actLock: ru ? "Заблокировать" : "Lock"
    readonly property string actSuspend: ru ? "Сон" : "Sleep"
    readonly property string actLogout: ru ? "Выйти из сеанса" : "Log out"
    readonly property string actReboot: ru ? "Перезагрузка" : "Restart"
    readonly property string actPoweroff: ru ? "Выключение" : "Shut down"
    readonly property string confirmQuestion: ru ? "Точно?" : "Are you sure?"
    readonly property string confirmNote: ru ? "Несохранённые данные в открытых окнах пропадут." : "Unsaved work in open windows will be lost."
    readonly property string confirmYes: ru ? "Да" : "Yes"
    readonly property string cancel: ru ? "Отмена" : "Cancel"
    readonly property string hintLetter: ru ? "Буква или стрелки" : "Letter or arrows"

    // Polkit
    readonly property string authTitle: ru ? "Нужен пароль администратора" : "Administrator password required"
    readonly property string authConfirm: ru ? "Подтвердить" : "Authenticate"
    readonly property string authFailed: ru ? "Не подошло, попробуй ещё раз" : "That did not work, try again"
    readonly property string authAs: ru ? "Пользователь" : "User"

    // Login screen (greeter)
    readonly property string signIn: ru ? "Вход" : "Sign in"
    readonly property string signingIn: ru ? "Запуск сеанса…" : "Starting your session…"
    readonly property string switchAccount: ru ? "Сменить учётную запись" : "Switch account"
    readonly property string accountHint: ru ? "Стрелки: другая учётная запись" : "Arrow keys: another account"
    readonly property string noAccounts: ru ? "Нет учётных записей для входа" : "No accounts to sign in"

    // Bar popups
    function t(ruText, enText) { return ru ? ruText : enText; }
    readonly property string powerMode: ru ? "Режим питания" : "Power mode"
    readonly property string modeSaver: ru ? "Экономия" : "Power saver"
    readonly property string modeBalanced: ru ? "Баланс" : "Balanced"
    readonly property string modePerformance: ru ? "Производительность" : "Performance"
    readonly property string runningOnBattery: ru ? "от батареи" : "on battery"
    readonly property string fullyCharged: ru ? "заряжена" : "full"
    readonly property string timeLeft: ru ? "Осталось" : "Time left"
    readonly property string timeToFull: ru ? "До полной" : "Until full"
    readonly property string topCpu: ru ? "Больше всего грузят процессор" : "Top processor use"
    readonly property string topMemory: ru ? "Больше всего занимают память" : "Top memory use"
    readonly property string openMonitor: ru ? "Открыть btop" : "Open btop"
    readonly property string cpuHistory: ru ? "Процессор за 3 минуты" : "Processor, last 3 minutes"
    readonly property string memoryHistory: ru ? "Память за 3 минуты" : "Memory, last 3 minutes"
    readonly property string output: ru ? "Выход" : "Output"
    readonly property string microphone: ru ? "Микрофон" : "Microphone"
    readonly property string mixer: ru ? "Громкость приложений" : "App volume"
    readonly property string noStreams: ru ? "Сейчас ничего не играет" : "Nothing is playing"
    readonly property string hintLeftRight: ru ? "Левый клик: подробно, правый: график" : "Left click: details, right click: graph"
    readonly property string back: ru ? "Назад" : "Back"

    // Key cheatsheet
    readonly property string keysTitle: ru ? "Сочетания клавиш" : "Keyboard shortcuts"
    readonly property string keysHint: ru ? "Наведи на клавишу, чтобы увидеть её действия" : "Point at a key to see what it does"
    readonly property string keysFor: ru ? "Mod + клавиша" : "Mod + key"
    readonly property string keysNone: ru ? "На этой клавише ничего нет" : "Nothing on this key"
    readonly property string keysSource: ru ? "Собрано из настроек niri" : "Read from the niri config"

    // Claude limits
    readonly property string claudeLabel: "Claude"
    readonly property string claudeTitle: ru ? "Лимиты Claude" : "Claude limits"
    readonly property string claudeSession: ru ? "Сессия (5 часов)" : "Session (5 hours)"
    readonly property string claudeWeek: ru ? "Неделя" : "Week"
    readonly property string claudeShortSession: ru ? "5ч" : "5h"
    readonly property string claudeShortWeek: ru ? "нед" : "wk"
    readonly property string claudeResetsIn: ru ? "Сброс через" : "Resets in"
    readonly property string claudeUsed: ru ? "использовано" : "used"
    readonly property string claudeNoData: ru ? "Нет данных" : "No data"
    readonly property string claudeNoDataNote: ru ? "Лимиты есть только у подписчиков Pro и Max. Нужен вход в Claude Code (файл ~/.claude/.credentials.json). Обновляются раз в 5 минут." : "Limits exist only for Pro and Max subscribers. Needs a Claude Code sign-in (~/.claude/.credentials.json). Refreshed every 5 minutes."
    readonly property string claudeStale: ru ? "обновлено %1 мин назад" : "updated %1 min ago"
    readonly property string claudeFresh: ru ? "Обновляется раз в 5 минут" : "Refreshed every 5 minutes"
    readonly property string unitDay: ru ? " д " : " d "
    readonly property string unitHour: ru ? " ч " : " h "
    readonly property string unitMin: ru ? " мин" : " min"
}
