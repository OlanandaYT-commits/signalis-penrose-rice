//@ pragma UseQApplication
// Penrose: a SIGNALIS-inspired Quickshell shell for Niri.
// Run with: qs -c penrose
// The lock screen runs as its own process: see lock.qml.
// UseQApplication is needed for tray menus.

import QtQuick
import Quickshell
import qs.bar
import qs.keys
import qs.launcher
import qs.osd
import qs.polkit
import qs.power

ShellRoot {
    Variants {
        model: Quickshell.screens

        Bar {}
    }

    Launcher {}
    Osd {}
    PowerMenu {}
    PolkitDialog {}
    KeyCheatsheet {}
}
