pragma Singleton

import QtQuick
import Quickshell

// UI strings in Russian and English, matching the repo's ru/en profiles.
// Language: $PENROSE_LANG ("ru" or "en"), otherwise the system locale.
// Labels are plain words in sentence case, no abbreviations in caps.
Singleton {
    id: root

    readonly property string lang: {
        const forced = Quickshell.env("PENROSE_LANG");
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
    readonly property string nothingFound: ru ? "Ничего не найдено" : "Nothing found"
    readonly property string recentFolders: ru ? "Недавние папки" : "Recent folders"
    readonly property string noRecent: ru ? "Пока пусто" : "Nothing yet"
    readonly property string hintPinned: ru ? "Открыть закреплённое" : "Open pinned"
    readonly property string hintSelect: ru ? "Выбрать" : "Select"
    readonly property string hintOpen: ru ? "Открыть" : "Open"
    readonly property string hintClose: ru ? "Закрыть" : "Close"
    readonly property string today: ru ? "сегодня" : "today"
    readonly property string yesterday: ru ? "вчера" : "yesterday"

    // Lock screen card and other in-world text.
    // Frame: the shell is the onboard terminal of a Penrose-type scout ship
    // of the Eusan Nation (two crew: a Gestalt pilot and an LSTR Replika).
    // Sources and reasons: docs/lore.md. Only premise-level facts, no plot.
    function vesselName(number) { return (ru ? "Пенроуз-" : "Penrose-") + number; }
    function terminalTitle(number) {
        return ru ? "Бортовой терминал «" + vesselName(number) + "»" : vesselName(number) + " onboard terminal";
    }
    readonly property string crewPass: ru ? "Допуск экипажа" : "Crew pass"
    readonly property string rolePilot: ru ? "Пилот, гештальт" : "Pilot, Gestalt"
    readonly property string vessel: ru ? "Корабль" : "Vessel"
    readonly property string crewmate: ru ? "Напарник" : "Crewmate"
    readonly property string model: ru ? "Модель" : "Model"
    readonly property string account: ru ? "Учётная запись" : "Account"
    readonly property string lockedAt: ru ? "Заблокировано" : "Locked"
    readonly property string lockedStamp: ru ? "Заблокировано" : "Locked"
    readonly property string password: ru ? "Пароль" : "Password"
    readonly property string checking: ru ? "Проверка…" : "Checking…"
    readonly property string wrongPassword: ru ? "Неверный пароль" : "Wrong password"
    readonly property string avatarSlot: ru ? "Фото" : "Photo"

    // Replika models by their four-letter code: [ru name, en name, ru role,
    // en role]. Codes and English names/roles follow the game (Replika
    // Units page of signalis.wiki.gg). GUESS: Russian spellings are ours,
    // not taken from an official translation.
    readonly property var replikaModels: ({
        "LSTR": ["Эльстер", "Elster", "Разведка местности и техник корабля", "Land survey and ship technician"],
        "STAR": ["Штар", "Star", "Охрана", "Security guard"],
        "STCR": ["Шторх", "Storch", "Командир охраны", "Security controller"],
        "KLBR": ["Колибри", "Kolibri", "Управление, биорезонанс", "Command, bioresonance"],
        "FKLR": ["Фальке", "Falke", "Оперативное управление", "Operational command"],
        "EULR": ["Ойле", "Eule", "Универсальная лёгкая модель", "Light general purpose"],
        "ARAR": ["Ара", "Ara", "Ремонтные работы", "Repair worker"],
        "MNHR": ["Майна", "Mynah", "Добыча и ядерная техника", "Mining and nuclear tech"],
        "ADLR": ["Адлер", "Adler", "Администрация и логистика", "Administration and logistics"]
    })
    function replikaName(modelCode) {
        const m = replikaModels[modelCode];
        return m ? m[ru ? 0 : 1] : "";
    }
    function replikaRole(modelCode) {
        const m = replikaModels[modelCode];
        return m ? m[ru ? 2 : 3] : (ru ? "Реплика" : "Replika");
    }
    // "Эльстер, LSTR-512", or just the code for an unknown model.
    function unitLabel(code, modelCode) {
        const n = replikaName(modelCode);
        return n !== "" ? n + ", " + code : code;
    }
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

    // Bar popups
    function t(ruText, enText) { return ru ? ruText : enText; }
    readonly property string powerMode: ru ? "Режим питания" : "Power mode"
    readonly property string modeSaver: ru ? "Экономия" : "Power saver"
    readonly property string modeBalanced: ru ? "Баланс" : "Balanced"
    readonly property string modePerformance: ru ? "Производительность" : "Performance"
    readonly property string onBattery: ru ? "от батареи" : "on battery"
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
}
