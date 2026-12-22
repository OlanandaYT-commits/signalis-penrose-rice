pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Screen captures niri reports (screen sharing and recorders), and how to stop
// them. PipeWire casts (browser, OBS) are stopped by niri itself. niri cannot
// stop wlr-screencopy casts, so for the two known command line recorders the
// recorder gets Ctrl+C (SIGINT), which also saves the file. Anything else has
// to be stopped in its own window.
Singleton {
    id: root

    readonly property var recorders: ["wf-recorder", "wl-screenrec"]

    readonly property var list: Object.values(Niri.casts)
    // pid -> process name, for wlr-screencopy casts
    property var names: ({})

    // Stays true for a moment after the last cast ends, so that a capture which
    // restarts quickly never makes the bar cell blink.
    readonly property bool shown: list.length > 0 || hold.running
    readonly property bool paused: list.length > 0 && !list.some(c => c.is_active)
    readonly property bool stoppable: list.some(c => canStop(c))

    // Something was being captured: only then is there an end to hold for.
    property bool was: false
    onListChanged: {
        if (list.length > 0) {
            was = true;
        } else if (was) {
            was = false;
            hold.restart();
        }
    }

    function appName(cast) {
        return cast.pid !== null && cast.pid !== undefined ? (names[cast.pid] ?? "") : "";
    }

    function canStop(cast) {
        return cast.kind === "PipeWire" || recorders.indexOf(appName(cast)) >= 0;
    }

    function stop(cast) {
        if (cast.kind === "PipeWire") {
            Niri.action(["stop-cast", "--session-id", String(cast.session_id)]);
        } else if (canStop(cast)) {
            // Check the name again right before the signal: the pid may have been reused.
            Quickshell.execDetached(["sh", "-c",
                'case "$(cat "/proc/$1/comm" 2>/dev/null)" in wf-recorder|wl-screenrec) kill -INT "$1" ;; esac',
                "sh", String(cast.pid)]);
        }
    }

    function stopAll() {
        for (const cast of list)
            stop(cast);
    }

    Timer {
        id: hold
        interval: 2000
    }

    Instantiator {
        model: root.list.filter(c => c.pid !== null && c.pid !== undefined).map(c => c.pid)

        delegate: FileView {
            required property int modelData
            path: "/proc/" + modelData + "/comm"
            onLoaded: root.names = Object.assign({}, root.names, { [modelData]: text().trim() })
        }
    }
}
