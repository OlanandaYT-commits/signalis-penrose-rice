pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray

// Which bar popup is open, on which screen and under which bar cell.
// Only one popup is open at a time; opening another replaces it.
Singleton {
    id: root

    // "", "battery", "cpu", "cpuGraph", "memory", "memoryGraph", "sound", "mixer", "tray", "trayMore", "wifi", "notifications", "media", "quick", "system", "calendar", "claude"
    property string current: ""
    property string screenName: ""
    onCurrentChanged: Sounds.play(current !== "" ? "open" : "close")
    // Right edge of the bar cell, in screen coordinates.
    property real anchorRight: 0
    // The tray item whose menu is shown, for current === "tray".
    property var trayItem: null

    function toggle(name, cell, screenName) {
        if (root.current === name && (name !== "tray" || root.trayItem === cell.trayItem)) {
            root.close();
            return;
        }
        const pos = cell.mapToItem(null, cell.width, 0);
        root.anchorRight = pos.x;
        root.screenName = screenName;
        root.trayItem = cell.trayItem ?? null;
        root.current = name;
    }

    function close() {
        root.current = "";
        root.trayItem = null;
    }

    // qs -c penrose ipc call popup toggle battery   (opens at the right edge
    // of the focused screen; names as in `current` above, except "tray").
    IpcHandler {
        target: "popup"

        function toggle(name: string): void {
            if (root.current === name) {
                root.close();
                return;
            }
            const ws = Niri.workspaces.find(w => w.is_focused);
            root.screenName = ws ? ws.output : (Quickshell.screens[0]?.name ?? "");
            // The system menu sits under the logo on the left, the rest on the right.
            root.anchorRight = name === "system" ? 0 : 100000;
            root.trayItem = null;
            root.current = name;
        }
        function hide(): void {
            root.close();
        }
        // Menu of the n-th tray icon (from 0), for keyboard binds and tests.
        function trayMenu(index: int): void {
            const item = SystemTray.items.values[index];
            if (!item)
                return;
            const ws = Niri.workspaces.find(w => w.is_focused);
            root.screenName = ws ? ws.output : (Quickshell.screens[0]?.name ?? "");
            root.anchorRight = 100000;
            root.trayItem = item;
            root.current = "tray";
        }
    }
}
