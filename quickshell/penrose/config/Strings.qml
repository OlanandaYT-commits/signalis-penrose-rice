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

    // Lock screen
    readonly property string dossier: ru ? "Личное дело" : "Personnel file"
    readonly property string model: ru ? "Модель" : "Model"
    readonly property string unit: ru ? "Приписка" : "Assigned to"
    readonly property string operator: ru ? "Оператор" : "Operator"
    readonly property string lockedAt: ru ? "Заблокировано" : "Locked"
    readonly property string lockedStamp: ru ? "Заблокировано" : "Locked"
    readonly property string password: ru ? "Пароль" : "Password"
    readonly property string checking: ru ? "Проверка…" : "Checking…"
    readonly property string wrongPassword: ru ? "Неверный пароль" : "Wrong password"
    readonly property string avatarSlot: ru ? "Аватар" : "Avatar"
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

    // Key cheatsheet
    readonly property string keysTitle: ru ? "Сочетания клавиш" : "Keyboard shortcuts"
    readonly property string keysHint: ru ? "Наведи на клавишу, чтобы увидеть её действия" : "Point at a key to see what it does"
    readonly property string keysFor: ru ? "Mod + клавиша" : "Mod + key"
    readonly property string keysNone: ru ? "На этой клавише ничего нет" : "Nothing on this key"
    readonly property string keysSource: ru ? "Собрано из настроек niri" : "Read from the niri config"
}
