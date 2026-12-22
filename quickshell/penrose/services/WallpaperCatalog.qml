pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// The catalog of Signalis pictures from the internet: names, authors and links
// only (assets/wallpaper-catalog.json). No picture is part of Penrose and
// nothing is fetched until the user presses a button.
Singleton {
    id: root

    property var items: []
    property string busyId: ""   // being downloaded now
    property string failedId: "" // the last download that did not work

    function get(id, target) {
        if (loader.running)
            return;
        root.failedId = "";
        root.busyId = id;
        loader.target = target;
        loader.saved = "";
        loader.running = true;
    }

    function openPage(url) {
        if (url.indexOf("https://") === 0)
            Quickshell.execDetached(["xdg-open", url]);
    }

    FileView {
        path: Quickshell.shellPath("assets/wallpaper-catalog.json")
        onLoaded: {
            try {
                root.items = JSON.parse(text()).items;
            } catch (e) {
                console.warn("wallpaper catalog: " + e);
            }
        }
    }

    Process {
        id: loader
        property string target: ""
        property string saved: ""
        command: [Quickshell.shellPath("bin/penrose-wallpaper-get"),
            Quickshell.shellPath("assets/wallpaper-catalog.json"), root.busyId, Wallpapers.userDir]
        stdout: StdioCollector {
            onStreamFinished: loader.saved = text.trim()
        }
        onExited: exitCode => {
            // stdout can finish after the exit, so look at it a moment later.
            Qt.callLater(() => {
                if (exitCode === 0 && loader.saved !== "")
                    Wallpapers.choose(loader.target, "custom:" + loader.saved);
                else
                    root.failedId = root.busyId;
                root.busyId = "";
            });
        }
    }
}
