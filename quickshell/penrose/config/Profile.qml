pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Personal settings: pinned launcher apps and the lock screen card.
//
// The SIGNALIS look is decoration only: the shell is styled as the onboard
// terminal of the Penrose-512, but you are not a character in it. The lock
// card shows your login name and nothing else about you (see docs/lore.md).
//
// Optional: an "Ariane Yeong" card, styled as the game character's crew
// pass. Off by default. Turn on in ~/.config/penrose/settings.json:
//   { "lock.card": "ariane" }
// The file is read live; missing keys use the defaults below.
Singleton {
    id: root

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

    readonly property var defaults: ({
        "lock.card": "plain"   // "plain" | "ariane"
    })

    property var _data: ({})

    function value(key) {
        const def = root.defaults[key];
        const stored = root._data[key];
        return (stored !== undefined && typeof stored === typeof def) ? stored : def;
    }

    readonly property string user: Quickshell.env("USER") ?? ""
    // Optional avatar image; empty shows a plain slot. Not used on the
    // Ariane card (no game art is shipped).
    readonly property string avatar: Quickshell.env("HOME") + "/.face"
    readonly property bool arianeCard: value("lock.card") === "ariane"
    // Code printed under the barcode: the ship's name, pure decoration.
    readonly property string cardCode: "PENROSE-512"
    property string host: ""

    FileView {
        path: "/etc/hostname"
        printErrors: false
        onLoaded: root.host = text().trim()
    }

    readonly property string _path: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        return (xdg ? xdg : Quickshell.env("HOME") + "/.config") + "/penrose/settings.json";
    }

    FileView {
        path: root._path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const parsed = JSON.parse(text());
                root._data = (parsed && typeof parsed === "object" && !Array.isArray(parsed)) ? parsed : ({});
            } catch (e) {
                root._data = ({});
            }
        }
        onLoadFailed: error => root._data = ({})
    }
}
