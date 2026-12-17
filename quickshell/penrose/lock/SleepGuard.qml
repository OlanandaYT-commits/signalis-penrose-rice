import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Locks the screen before the computer sleeps: lid close, systemctl suspend,
// hibernate, or the session menu. Also answers `loginctl lock-session`.
//
// While awake it holds a logind "delay" sleep inhibitor. When logind
// announces sleep, the screen is locked and the inhibitor is let go only
// once every screen shows the lock (or after 3 s at the latest, logind waits
// at most InhibitDelayMaxSec anyway). After waking up it is taken again.
//
// PENROSE_LOCK_ON_SLEEP=off turns this off, for example while another lock
// screen (Noctalia) does the same.
Scope {
    id: root

    readonly property bool enabled: Quickshell.env("PENROSE_LOCK_ON_SLEEP") !== "off"
    property bool goingToSleep: false
    // Hold the inhibitor while awake; let go of it once locked for sleep.
    property bool holdInhibitor: enabled
    // Set imperatively (not bound), so the retry timer cannot break a binding.
    onHoldInhibitorChanged: inhibitor.running = holdInhibitor
    Component.onCompleted: inhibitor.running = holdInhibitor

    function _release() {
        safety.stop();
        root.holdInhibitor = false;
    }

    function _handle(word) {
        if (word === "sleep") {
            root.goingToSleep = true;
            Lock.lock();
            if (Lock.secure)
                root._release();
            else
                safety.restart();
        } else if (word === "wake") {
            root.goingToSleep = false;
            safety.stop();
            root.holdInhibitor = root.enabled;
        } else if (word === "lock") {
            Lock.lock();
        }
    }

    Connections {
        target: Lock
        function onSecureChanged() {
            if (Lock.secure && root.goingToSleep)
                root._release();
        }
    }

    Timer {
        id: safety
        interval: 3000
        onTriggered: root._release()
    }

    Process {
        id: inhibitor
        // setpriv --pdeathsig: if this lock process is killed or crashes,
        // the inhibitor goes with it instead of staying behind forever.
        command: ["setpriv", "--pdeathsig", "KILL", "systemd-inhibit", "--what=sleep", "--mode=delay",
            "--who=Penrose", "--why=Lock the screen before sleep",
            "setpriv", "--pdeathsig", "KILL", "sleep", "infinity"]
        // If it dies on its own (logind restarted), take it again.
        onRunningChanged: {
            if (!running && root.holdInhibitor)
                retake.restart();
        }
    }

    Timer {
        id: retake
        interval: 5000
        onTriggered: inhibitor.running = root.holdInhibitor
    }

    Process {
        id: watcher
        running: root.enabled
        command: ["setpriv", "--pdeathsig", "TERM", Quickshell.shellPath("bin/penrose-logind-watch")]
        stdout: SplitParser {
            onRead: line => root._handle(line.trim())
        }
        onExited: (code, status) => {
            if (code === 3) {
                console.warn("Penrose lock: gdbus is missing, no lock before sleep");
                root.holdInhibitor = false;
            } else if (root.enabled) {
                rewatch.restart();
            }
        }
    }

    Timer {
        id: rewatch
        interval: 3000
        onTriggered: watcher.running = root.enabled
    }
}
