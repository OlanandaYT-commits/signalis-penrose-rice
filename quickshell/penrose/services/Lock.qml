pragma Singleton

import QtQuick
import Quickshell

// Shared lock state so the lock screen and IPC can reach it.
Singleton {
    property bool locked: false
    property date lockedAt: new Date()
    // True once niri has confirmed the lock and every screen shows the lock
    // surface. Set by LockScreen from WlSessionLock.secure.
    property bool secure: false

    function lock() {
        if (!locked)
            lockedAt = new Date();
        locked = true;
    }
}
