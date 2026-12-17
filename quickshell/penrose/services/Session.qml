pragma Singleton

import QtQuick
import Quickshell

// Session actions shared by the power menu and IPC.
Singleton {
    id: root

    // The lock lives in its own instance (lock.qml), reached over IPC.
    readonly property var lockCommand: ["qs", "-p", Quickshell.shellPath("lock.qml"), "ipc", "call", "lock", "lock"]

    function lock() {
        Quickshell.execDetached(root.lockCommand);
    }

    // Lock first, so the machine wakes up locked.
    function suspend() {
        Quickshell.execDetached(["sh", "-c", root.lockCommand.map(a => "'" + a.replace(/'/g, "'\\''") + "'").join(" ") + "; sleep 1; systemctl suspend"]);
    }

    function logout() {
        Quickshell.execDetached(["niri", "msg", "action", "quit", "--skip-confirmation"]);
    }

    function reboot() {
        Quickshell.execDetached(["systemctl", "reboot"]);
    }

    function poweroff() {
        Quickshell.execDetached(["systemctl", "poweroff"]);
    }
}
