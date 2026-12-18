pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Where each desktop widget sits, kept in ~/.config/penrose/widgets.json as
// { "id": [x, y] } in pixels from the top-left corner of the first screen.
// A widget with no entry is placed automatically (see DesktopLayer).
Singleton {
    id: root

    readonly property string path: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        return (xdg ? xdg : Quickshell.env("HOME") + "/.config") + "/penrose/widgets.json";
    }

    property var positions: ({})

    function pos(id) {
        const p = root.positions[id];
        return Array.isArray(p) && p.length === 2 && isFinite(p[0]) && isFinite(p[1]) ? p : null;
    }

    function setPos(id, x, y) {
        const next = Object.assign({}, root.positions);
        next[id] = [Math.round(x), Math.round(y)];
        root.positions = next;
        root._save();
    }

    // Every widget goes back to its automatic place.
    function resetAll() {
        root.positions = ({});
        root._save();
    }

    function _save() {
        file.setText(JSON.stringify(root.positions, null, 2) + "\n");
    }

    FileView {
        id: file
        path: root.path
        watchChanges: true
        printErrors: false
        onLoaded: {
            try {
                const v = JSON.parse(text());
                root.positions = v && typeof v === "object" && !Array.isArray(v) ? v : ({});
            } catch (e) {
                root.positions = ({});
            }
        }
        onFileChanged: reload()
    }
}
