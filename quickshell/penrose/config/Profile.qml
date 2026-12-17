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
// The card is the "Ariane Yeong" pass by default (the game character's
// crew pass, the user asked for it). Settings in ~/.config/penrose/settings.json:
//   { "lock.card": "plain" }                     your login name instead
//   { "lock.picture": "~/Pictures/ariane.png" }  your own picture for the
//                                                photo window (stays on your
//                                                computer, never in the repo)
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
        "lock.card": "ariane",   // "ariane" | "plain"
        "lock.picture": ""       // path to a picture; empty = drawn silhouette
    })

    property var _data: ({})

    function value(key) {
        const def = root.defaults[key];
        const stored = root._data[key];
        return (stored !== undefined && typeof stored === typeof def) ? stored : def;
    }

    readonly property string user: Quickshell.env("USER") ?? ""
    readonly property bool arianeCard: value("lock.card") !== "plain"
    // Picture for the photo window: lock.picture, else ~/.face on the plain
    // card. The Ariane card has no default picture (no game art is shipped);
    // a drawn silhouette fills the window instead.
    readonly property string avatar: {
        let p = String(value("lock.picture")).trim();
        if (p.startsWith("~/"))
            p = Quickshell.env("HOME") + p.slice(1);
        if (p !== "")
            return p;
        return arianeCard ? "" : Quickshell.env("HOME") + "/.face";
    }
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
