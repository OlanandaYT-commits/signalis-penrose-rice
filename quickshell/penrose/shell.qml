//@ pragma UseQApplication
// Penrose: a SIGNALIS-inspired Quickshell shell for Niri.
// Run with: qs -c penrose
// UseQApplication is needed for tray menus.

import QtQuick
import Quickshell
import qs.bar
import qs.launcher
import qs.lock

ShellRoot {
    Variants {
        model: Quickshell.screens

        Bar {}
    }

    Launcher {}

    LockScreen {}
}
