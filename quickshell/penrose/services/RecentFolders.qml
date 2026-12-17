pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Recently used folders, derived from the freedesktop recent files list
// (~/.local/share/recently-used.xbel, written by GTK and KDE apps).
// Each item: { path, display, modified (Date) }.
Singleton {
    id: root

    property var folders: []
    readonly property string home: Quickshell.env("HOME") ?? ""

    function open(folder) {
        Quickshell.execDetached(["xdg-open", folder.path]);
    }

    function _parse(text) {
        const re = /<bookmark\b[^>]*\bhref="file:\/\/([^"]+)"[^>]*>/g;
        const best = {};
        let m;
        while ((m = re.exec(text)) !== null) {
            const tag = m[0];
            const mod = /\bmodified="([^"]+)"/.exec(tag) ?? /\bvisited="([^"]+)"/.exec(tag);
            let path;
            try {
                path = decodeURIComponent(m[1]);
            } catch (e) {
                continue;
            }
            const dir = path.endsWith("/") ? path.slice(0, -1) : path.slice(0, path.lastIndexOf("/"));
            // Local absolute paths only ("file://host/..." would be relative).
            if (!dir || !dir.startsWith("/"))
                continue;
            const when = mod ? new Date(mod[1]) : new Date(0);
            if (!best[dir] || best[dir] < when)
                best[dir] = when;
        }
        root.folders = Object.keys(best)
            .map(dir => ({
                path: dir,
                display: root.home && dir.startsWith(root.home) ? "~" + dir.slice(root.home.length) : dir,
                modified: best[dir]
            }))
            .sort((a, b) => b.modified - a.modified)
            .slice(0, 5);
    }

    FileView {
        path: {
            const xdg = Quickshell.env("XDG_DATA_HOME");
            return (xdg ? xdg : root.home + "/.local/share") + "/recently-used.xbel";
        }
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root._parse(text())
    }
}
