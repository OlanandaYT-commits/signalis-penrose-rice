pragma Singleton

import QtQuick
import Quickshell
import qs.services

// Quiet menu sounds: "click" (a button), "tick" (the launcher selection
// moves), "open" and "close" (a menu). Off unless "sound.ui" is on
// (Settings, Sound page). The files are made by tools/build-sounds.py.
// Nothing is kept in memory: each sound is played by pw-play (or paplay),
// started on demand and gone a moment later. Game mode mutes them.
Singleton {
    id: root

    readonly property bool enabled: Settings.value("sound.ui") && !Modes.game
    property double _last: 0

    function play(name) {
        if (!root.enabled)
            return;
        // One action often reports twice (a click that also closes a menu),
        // and a held arrow repeats fast: at most one sound per 60 ms.
        const now = Date.now();
        if (now - root._last < 60)
            return;
        root._last = now;
        const file = Qt.resolvedUrl("../assets/sounds/" + name + ".wav").toString().replace(/^file:\/\//, "");
        Quickshell.execDetached(["sh", "-c",
            'if command -v pw-play >/dev/null; then exec pw-play "$1"; elif command -v paplay >/dev/null; then exec paplay "$1"; fi',
            "sh", decodeURIComponent(file)]);
    }
}
