pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Penrose settings, kept in ~/.config/penrose/settings.json.
//
// The file is read live: change it by hand or with the settings window and
// every running part of the shell (bar, lock process) follows at once.
// Missing keys use the defaults below. The old PENROSE_* environment
// variables still work and win over the file; the settings window shows such
// a setting as locked ("set by an environment variable").
//
// Keys are flat strings like "clipboard.enabled". Read a value with
// Settings.value("key") (bindings update on change), write with
// Settings.set("key", value), ask Settings.overridden("key") whether an
// environment variable holds it.
Singleton {
    id: root

    readonly property string dir: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        return (xdg ? xdg : Quickshell.env("HOME") + "/.config") + "/penrose";
    }
    readonly property string path: dir + "/settings.json"

    // Defaults for every key. The type of the default is the type of the key.
    readonly property var defaults: ({
        "appearance.theme": "penrose",        // colour profile: penrose | medbay | amber | poster | frost
        "appearance.themeFromWallpaper": false, // profile picked after the user's own picture
        "appearance.themeBefore": "",         // profile to go back to when that is switched off
        "appearance.themePicked": "",         // profile it picked last
        "appearance.themeSource": "",         // picture it looked at last
        "appearance.lastDark": "penrose",     // what "dark" and "light" switch to
        "appearance.lastLight": "poster",
        "appearance.reduceMotion": false,
        "appearance.language": "auto",        // "auto" | "ru" | "en"

        "wallpaper.style": "penrose",         // see services/Wallpapers.qml, or "custom"
        "wallpaper.custom": "",               // picture path, used when style is "custom"
        "wallpaper.outputs": ({}),            // monitor name -> own choice: a style or "custom:/path"
        "wallpaper.lock": "penrose",          // lock screen: a style, "custom:/path" or "desktop"
        "wallpaper.daytime": false,           // tint the wallpaper by the time of day

        "module.music": true,
        "module.tray": true,
        "module.layout": true,
        "module.wifi": true,
        "module.sound": true,
        "module.cpu": true,
        "module.memory": true,
        "module.battery": true,
        "module.quick": true,
        "module.bell": true,
        "module.claude": true,
        "claude.fetch": false,               // ask Anthropic for the limits (uses the Claude Code token)

        "clipboard.enabled": true,
        "clipboard.limitGb": 2,

        "tray.overflow": true,                // extra icons wait under an arrow
        "tray.pinned": [],                    // app ids always on the bar
        "tray.hidden": [],                    // app ids never on the bar

        "notifications.dnd": false,


        "power.lockAfterMin": 5,              // 0 = never
        "power.screenOffAfterMin": 10,        // 0 = never
        "power.lockOnSleep": true,

        "desktop.enabled": true,              // false = no desktop layer at all
        "desktop.clock": true,                // widgets on the desktop
        "desktop.system": true,
        "desktop.notes": false,
        "desktop.media": false,
        "desktop.claude": false,
        "desktop.locked": false,              // true = widgets cannot be dragged

        "system.osd": true,
        "system.polkit": true,

        "sound.ui": false                     // quiet menu sounds
    })

    // key -> [environment variable, parser]. A parser returns undefined for a
    // value it cannot use, which counts as "variable not set".
    readonly property var envMap: ({
        "appearance.reduceMotion": ["PENROSE_REDUCE_MOTION", v => v === "1"],
        "appearance.language": ["PENROSE_LANG", v => (v === "ru" || v === "en") ? v : undefined],
        "clipboard.enabled": ["PENROSE_CLIPBOARD", v => v !== "off"],
        "clipboard.limitGb": ["PENROSE_CLIPBOARD_LIMIT_GB", v => Number(v) > 0 ? Number(v) : undefined],
        "power.lockAfterMin": ["PENROSE_LOCK_AFTER", v => root._seconds(v)],
        "power.screenOffAfterMin": ["PENROSE_SCREEN_OFF_AFTER", v => root._seconds(v)],
        "power.lockOnSleep": ["PENROSE_LOCK_ON_SLEEP", v => v !== "off"],
        "desktop.enabled": ["PENROSE_WIDGETS", v => v !== "off"],
        "system.osd": ["PENROSE_OSD", v => v !== "off"],
        "system.polkit": ["PENROSE_POLKIT", v => v !== "off"]
    })

    // What the file holds right now.
    property var _data: ({})
    property bool loaded: false

    // Whether the settings window is open. Menus open it with
    // `Settings.windowOpen = true`; the IPC handler in
    // settings/SettingsWindow.qml toggles the same flag.
    property bool windowOpen: false

    // Whether the first-run window is open (welcome/WelcomeWindow.qml).
    property bool welcomeOpen: false

    // A page the window should show next (its id, like "plugins" or
    // "sound"); the window takes it and sets it back to "".
    property string requestedPage: ""

    // Seconds in the old variables, minutes in the file.
    function _seconds(v) {
        const n = Number(v);
        return (isNaN(n) || n < 0) ? undefined : n / 60;
    }

    function _env(key) {
        const entry = root.envMap[key];
        if (!entry)
            return undefined;
        const raw = Quickshell.env(entry[0]);
        if (raw === undefined || raw === null || raw === "")
            return undefined;
        return entry[1](raw);
    }

    // True when an environment variable decides this setting.
    function overridden(key) {
        return root._env(key) !== undefined;
    }

    // Name of the variable that holds the setting, or "".
    function overrideName(key) {
        return root.overridden(key) ? root.envMap[key][0] : "";
    }

    // The value in force: environment variable, else file, else default.
    // A file value of the wrong type falls back to the default.
    function value(key) {
        const fromEnv = root._env(key);
        if (fromEnv !== undefined)
            return fromEnv;
        const def = root.defaults[key];
        const stored = root._data[key];
        if (stored !== undefined && typeof stored === typeof def)
            return stored;
        return def;
    }

    // Saves one setting. Writes the whole file; other keys stay as they are.
    function set(key, newValue) {
        if (root.defaults[key] === undefined || typeof newValue !== typeof root.defaults[key])
            return;
        if (root._data[key] === newValue)
            return;
        const next = Object.assign({}, root._data);
        next[key] = newValue;
        root._data = next;
        root._save();
    }

    // Saves several settings with one write.
    function setMany(values) {
        const next = Object.assign({}, root._data);
        let changed = false;
        for (const key in values) {
            const v = values[key];
            if (root.defaults[key] === undefined || typeof v !== typeof root.defaults[key] || next[key] === v)
                continue;
            next[key] = v;
            changed = true;
        }
        if (!changed)
            return;
        root._data = next;
        root._save();
    }

    // Puts every setting back to its default (the file is emptied).
    function resetAll() {
        root._data = ({});
        root._save();
    }

    function _save() {
        file.setText(JSON.stringify(root._data, null, 2) + "\n");
    }

    // Named shortcuts for the places that read settings.
    readonly property bool dnd: root.value("notifications.dnd")
    readonly property bool clipboardEnabled: root.value("clipboard.enabled")
    readonly property bool osdEnabled: root.value("system.osd")
    readonly property bool polkitEnabled: root.value("system.polkit")
    readonly property bool lockOnSleep: root.value("power.lockOnSleep")
    readonly property bool reduceMotion: root.value("appearance.reduceMotion")
    readonly property string language: root.value("appearance.language")
    readonly property real lockAfterSeconds: Math.round(root.value("power.lockAfterMin") * 60)
    readonly property real screenOffAfterSeconds: Math.round(root.value("power.screenOffAfterMin") * 60)

    function moduleOn(name) {
        return root.value("module." + name);
    }

    // The folder must exist before the first write.
    Process {
        running: true
        command: ["mkdir", "-p", root.dir]
    }

    FileView {
        id: file
        path: root.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const parsed = JSON.parse(text());
                root._data = (parsed && typeof parsed === "object" && !Array.isArray(parsed)) ? parsed : ({});
            } catch (e) {
                console.warn("Penrose: cannot parse settings.json, using defaults:", e);
                root._data = ({});
            }
            root.loaded = true;
        }
        onLoadFailed: error => {
            // No file yet is normal: everything stays at its default.
            root.loaded = true;
        }
    }
}
