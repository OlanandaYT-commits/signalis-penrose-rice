// Penrose lock: a separate Quickshell instance with the lock screen,
// idle auto-lock and screen power-off. It runs apart from the bar, so a bar crash cannot take
// the lock or auto-lock down with it.
//
// Start it at login next to the shell:
//   qs -p ~/.config/quickshell/penrose/lock.qml
// Lock now:
//   qs -p ~/.config/quickshell/penrose/lock.qml ipc call lock lock
//
// If this process itself dies while the screen is locked, niri keeps the
// session locked (blank screen) until a locker reconnects: switch to a TTY
// and run the command above again.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.lock
import qs.services

ShellRoot {
    LockScreen {}

    // Lock before sleep (lid close, systemctl suspend) and on
    // `loginctl lock-session`. PENROSE_LOCK_ON_SLEEP=off turns it off.
    SleepGuard {}

    // Auto-lock after PENROSE_LOCK_AFTER seconds without input (default
    // 5 minutes, 0 turns it off). Apps that inhibit idle, like video
    // players, are respected.
    IdleMonitor {
        readonly property real after: {
            const raw = Quickshell.env("PENROSE_LOCK_AFTER");
            if (!raw)
                return 300;
            const v = Number(raw);
            return isNaN(v) || v < 0 ? 300 : v;
        }
        enabled: after > 0 && !Lock.locked
        timeout: after
        onIsIdleChanged: {
            if (isIdle)
                Lock.lock();
        }
    }

    // Turn the screens off after PENROSE_SCREEN_OFF_AFTER seconds (default
    // 10 minutes, 0 turns it off). Any input wakes them again.
    IdleMonitor {
        readonly property real after: {
            const raw = Quickshell.env("PENROSE_SCREEN_OFF_AFTER");
            if (!raw)
                return 600;
            const v = Number(raw);
            return isNaN(v) || v < 0 ? 600 : v;
        }
        enabled: after > 0
        timeout: after
        onIsIdleChanged: {
            if (isIdle)
                Quickshell.execDetached(["niri", "msg", "action", "power-off-monitors"]);
        }
    }
}
