pragma Singleton

import QtQuick
import Quickshell

// Personal settings: pinned launcher apps and the lock screen "dossier".
// Edit freely; nothing else reads these values.
Singleton {
    // Desktop entry ids (file names without .desktop), in Alt+1…6 order.
    // GUESS: ids differ between distros; a missing one is skipped.
    readonly property var pinned: [
        ["codium", "vscodium"],
        ["kitty"],
        ["brave-browser", "com.brave.Browser"],
        ["org.kde.dolphin"],
        ["org.telegram.desktop", "telegramdesktop"],
        ["systemsettings", "org.kde.systemsettings"]
    ]

    // Lock screen card.
    readonly property string dossierTitle: "LSTR-512"
    // { ru, en } pairs; the lock screen picks one by Strings.lang.
    readonly property var dossierRole: ({ ru: "Техник корабля", en: "Ship technician" })
    readonly property var dossierModel: ({ ru: "Эльстер", en: "Elster" })
    readonly property var dossierUnit: ({ ru: "Пенроуз-512", en: "Penrose-512" })
    readonly property string dossierCode: "0512-LSTR"
    // Optional avatar image; empty shows a plain slot.
    readonly property string avatar: Quickshell.env("HOME") + "/.face"
    readonly property string user: Quickshell.env("USER") ?? ""
}
