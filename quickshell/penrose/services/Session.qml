pragma Singleton

import QtQuick
import Quickshell

// Session actions shared by the power menu and IPC.
Singleton {
    id: root

    // bin/penrose-session finds the lock screen that is running (the
    // Penrose lock in lock.qml, Noctalia, or logind) and only puts the
    // machine to sleep once one of them has locked it.
    readonly property string sessionTool: Quickshell.shellPath("bin/penrose-session")

    function lock() {
        Quickshell.execDetached([root.sessionTool, "lock"]);
    }

    function suspend() {
        Quickshell.execDetached([root.sessionTool, "suspend"]);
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
