//@ pragma UseQApplication
// Penrose: a SIGNALIS-inspired Quickshell shell for Niri.
// Run with: qs -p ~/.config/quickshell/penrose   (or `qs -c penrose`)
// UseQApplication is needed for tray menus.

import QtQuick
import Quickshell
import qs.bar

ShellRoot {
    Variants {
        model: Quickshell.screens

        Bar {}
    }
}
