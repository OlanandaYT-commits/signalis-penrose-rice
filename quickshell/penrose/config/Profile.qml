pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Personal settings: pinned launcher apps and who is shown on the lock
// screen card.
//
// In-world frame (see docs/lore.md): the shell is the onboard terminal of a
// Penrose-type scout ship of the Eusan Nation. A Penrose ship carries two:
// a Gestalt (human) pilot and an LSTR Replika. By default you are the
// pilot and the LSTR unit is your crewmate; you can choose to be the
// Replika instead.
//
// Change these in ~/.config/penrose/settings.json (the same file the
// settings window uses), for example:
//   { "profile.role": "replika", "profile.unitCode": "LSTR-512",
//     "profile.name": "Аня", "profile.vessel": "512" }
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
        "profile.role": "gestalt",     // "gestalt" (pilot) | "replika"
        "profile.name": "",            // empty = the login name
        "profile.unitCode": "LSTR-512", // the Replika: your crewmate, or you
        "profile.vessel": "512"        // ship number: Penrose-<this>
    })

    property var _data: ({})

    function value(key) {
        const def = root.defaults[key];
        const stored = root._data[key];
        return (stored !== undefined && typeof stored === typeof def) ? stored : def;
    }

    readonly property string user: Quickshell.env("USER") ?? ""
    // Optional avatar image; empty shows a plain slot.
    readonly property string avatar: Quickshell.env("HOME") + "/.face"

    readonly property bool isReplika: value("profile.role") === "replika"
    readonly property string name: {
        const n = String(value("profile.name")).trim();
        return n !== "" ? n.slice(0, 32) : root.user;
    }
    // Upper case, letters, digits and dashes only, at most 16 characters.
    readonly property string unitCode: {
        const c = String(value("profile.unitCode")).toUpperCase().replace(/[^A-Z0-9-]/g, "").slice(0, 16);
        return c !== "" ? c : "LSTR-512";
    }
    // Four-letter model part of the code, e.g. "LSTR" in "LSTR-512".
    readonly property string unitModel: unitCode.split("-")[0]
    readonly property string vessel: {
        const v = String(value("profile.vessel")).replace(/[^0-9A-Za-z]/g, "").slice(0, 8);
        return v !== "" ? v : "512";
    }
    // Code printed under the barcode: your unit code as a Replika, the
    // ship's name as the pilot.
    readonly property string cardCode: isReplika ? unitCode : "PENROSE-" + vessel.toUpperCase()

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
