pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Plugins and the plugin market. All the real work (download, checks, install)
// is done by bin/penrose-plugin; this singleton runs it and keeps the answers.
//
//   Plugins.installed      installed plugins (manifest fields + dir, enabled)
//   Plugins.bar / .desktop enabled ones of each type
//   Plugins.catalog        the market list; Plugins.loadCatalog() refreshes it
//   Plugins.install(id), remove(id), setEnabled(id, on)
//   Plugins.theme          colours and fonts handed to every plugin
//   Plugins.windowOpen     the market window
Singleton {
    id: root

    property bool windowOpen: false

    property var installed: []
    readonly property var bar: installed.filter(p => p.enabled && p.type === "bar")
    readonly property var desktop: installed.filter(p => p.enabled && p.type === "desktop")

    property var catalog: []
    property bool catalogLoading: false
    property string catalogError: ""
    // The plugin being installed or removed, and the last failure ("" = none).
    property string busyId: ""
    property string error: ""

    readonly property string tool: Quickshell.shellPath("bin/penrose-plugin")
    readonly property string configDir: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        return (xdg ? xdg : Quickshell.env("HOME") + "/.config") + "/penrose";
    }

    // What a plugin may read of the shell's look. A plain object, so a plugin
    // needs no imports; it is rebuilt when the colour profile changes.
    readonly property var theme: ({
        "fg": String(Theme.fg), "fgVariant": String(Theme.fgVariant), "textMuted": String(Theme.textMuted),
        "primary": String(Theme.primary), "error": String(Theme.error), "surface": String(Theme.surface),
        "panel": String(Theme.panel), "hover": String(Theme.hover), "outline": String(Theme.outline),
        "fontSans": Theme.fontSans, "fontMono": Theme.fontMono,
        "barHeight": Theme.barHeight, "pixel": Theme.pixel, "motion": Theme.motion
    })

    // Local text of a {ru, en} field.
    function tr(field) {
        return field ? (Strings.ru ? field.ru : field.en) : "";
    }

    function reload() {
        lister.running = true;
    }

    function loadCatalog() {
        if (root.catalogLoading)
            return;
        root.catalogLoading = true;
        catalogProc.running = true;
    }

    function install(id) {
        if (root.busyId !== "")
            return;
        root.busyId = id;
        root.error = "";
        action.command = [root.tool, "install", id];
        action.running = true;
    }

    function remove(id) {
        if (root.busyId !== "")
            return;
        root.busyId = id;
        root.error = "";
        action.command = [root.tool, "remove", id];
        action.running = true;
    }

    function setEnabled(id, on) {
        toggler.command = [root.tool, on ? "enable" : "disable", id];
        toggler.running = true;
    }

    // ---- Settings the plugins offer (plugin.json "settings") ----
    // Kept in ~/.config/penrose/plugin-settings.json as {id: {key: value}}.
    property var _stored: ({})

    // Resolved values of one plugin: stored value, else the default.
    // A stored value of the wrong type falls back to the default.
    function settingsOf(id) {
        const p = root.installed.find(x => x.id === id);
        const res = {};
        if (!p || !p.settings)
            return res;
        const mine = root._stored[id] || {};
        for (const s of p.settings) {
            const v = mine[s.key];
            res[s.key] = (v !== undefined && typeof v === typeof s.default) ? v : s.default;
        }
        return res;
    }

    function setSetting(id, key, value) {
        const p = root.installed.find(x => x.id === id);
        const def = p && p.settings ? p.settings.find(s => s.key === key) : null;
        if (!def || typeof value !== typeof def.default)
            return;
        if (typeof value === "string")
            value = value.trim().substring(0, 200);
        if (def.type === "number")
            value = Math.max(def.min, Math.min(def.max, value));
        const next = Object.assign({}, root._stored);
        next[id] = Object.assign({}, next[id] || {});
        next[id][key] = value;
        root._stored = next;
        settingsFile.setText(JSON.stringify(next, null, 2) + "\n");
    }

    FileView {
        id: settingsFile
        path: root.configDir + "/plugin-settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const v = root._parse(text());
            root._stored = v && !Array.isArray(v) ? v : ({});
        }
    }

    function _parse(text) {
        try {
            const v = JSON.parse(text);
            return v && typeof v === "object" ? v : null;
        } catch (e) {
            return null;
        }
    }

    Component.onCompleted: reload()

    Process {
        id: lister
        command: [root.tool, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = root._parse(text);
                root.installed = v && Array.isArray(v.plugins) ? v.plugins : [];
                root._listedOnce = true;
            }
        }
    }

    Process {
        id: catalogProc
        command: [root.tool, "catalog"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = root._parse(text);
                root.catalog = v && Array.isArray(v.plugins) ? v.plugins : [];
                root.catalogError = v ? (v.error ?? "") : "?";
                root.catalogLoading = false;
            }
        }
    }

    Process {
        id: action
        stdout: StdioCollector {
            onStreamFinished: {
                const v = root._parse(text);
                if (!v || !v.ok)
                    root.error = v && v.error ? v.error : "?";
                root.busyId = "";
                root.reload();
                root.loadCatalog();
            }
        }
    }

    Process {
        id: toggler
        onExited: root.reload()
    }

    // Changes made from a terminal (penrose-plugin enable ...) show up too.
    // Watched only after the first `list` has created the file: a file that
    // does not exist yet cannot be watched.
    property bool _listedOnce: false
    FileView {
        path: root._listedOnce ? root.configDir + "/plugins.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: root.reload()
    }
}
