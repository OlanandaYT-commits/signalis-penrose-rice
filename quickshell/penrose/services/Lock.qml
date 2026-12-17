pragma Singleton

import QtQuick
import Quickshell

// Shared lock state so the lock screen and IPC can reach it.
Singleton {
    property bool locked: false
    property date lockedAt: new Date()

    function lock() {
        lockedAt = new Date();
        locked = true;
    }
}
