pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Focus and game mode.
//
//   focus: notifications stay silent (urgent ones still show) and the bar
//          shows a work timer: 25 or 50 minutes counting down, or an open
//          one counting up.
//   game:  silent notifications too, plus no animations, no desktop widgets
//          and no menu sounds.
//
// Neither mode writes anything to the settings: other parts only look at
// `quiet` and `game` while the mode is on. So turning it off puts everything
// back exactly as it was, and after a shell restart both are off.
//
//   qs -c penrose ipc call modes <toggleGame|toggleFocus|off>
//   qs -c penrose ipc call modes focus 50      (0 = no end time)
Singleton {
    id: root

    property bool game: false
    property bool focus: false
    // Length of the running focus session; 0 = open end.
    property int focusLength: 0
    readonly property bool quiet: game || focus

    property double _started: 0
    property double _now: 0
    // Minutes left (timed session) or minutes worked (open one).
    readonly property int focusMinutes: {
        const passed = Math.max(0, root._now - root._started) / 60000;
        return root.focusLength > 0 ? Math.max(0, Math.ceil(root.focusLength - passed)) : Math.floor(passed);
    }

    function startFocus(length) {
        root.focusLength = Math.max(0, Math.round(length));
        root._started = Date.now();
        root._now = root._started;
        root.focus = true;
    }

    function stopFocus() {
        root.focus = false;
    }

    function off() {
        root.focus = false;
        root.game = false;
    }

    function _finish() {
        const length = root.focusLength;
        root.focus = false;
        Quickshell.execDetached(["notify-send", "-a", "Penrose", "-t", "15000",
            Strings.t("Фокус окончен", "Focus session over"),
            Strings.t("Прошло минут: " + length + ". Пора размяться.", "Minutes passed: " + length + ". Time for a break.")]);
    }

    // Runs only during a focus session. The wall clock is read each time, so
    // a session also ends on time after the computer slept.
    Timer {
        interval: 5000
        repeat: true
        running: root.focus
        onTriggered: {
            root._now = Date.now();
            if (root.focusLength > 0 && root._now - root._started >= root.focusLength * 60000)
                root._finish();
        }
    }

    IpcHandler {
        target: "modes"

        function toggleGame(): void {
            root.game = !root.game;
        }
        function toggleFocus(): void {
            if (root.focus)
                root.stopFocus();
            else
                root.startFocus(25);
        }
        function focus(minutes: int): void {
            root.startFocus(minutes);
        }
        function off(): void {
            root.off();
        }
        function status(): string {
            return (root.game ? "game " : "") + (root.focus ? "focus " + root.focusMinutes : "") || "off";
        }
    }
}
