//@ pragma UseQApplication
// Penrose: a SIGNALIS-inspired Quickshell shell for Niri.
// Run with: qs -c penrose
// The lock screen runs as its own process: see lock.qml.
// UseQApplication is needed for tray menus.

import QtQuick
import Quickshell
import qs.bar
import qs.clipboard
import qs.keys
import qs.launcher
import qs.notifications
import qs.osd
import qs.polkit
import qs.popups
import qs.power
import qs.wallpaper

ShellRoot {
    // Desktop picture, only when Noctalia (which normally draws it) is off.
    LazyLoader {
        active: !!Quickshell.env("PENROSE_WALLPAPER")
        Wallpaper {
            source: Quickshell.env("PENROSE_WALLPAPER")
        }
    }

    Variants {
        model: Quickshell.screens

        Bar {}
    }

    PopupLayer {}
    Launcher {}
    // PENROSE_OSD=off leaves the sound/brightness level to another shell
    // (for example Noctalia while both run side by side).
    LazyLoader {
        active: Quickshell.env("PENROSE_OSD") !== "off"
        Osd {}
    }
    PowerMenu {}
    // PENROSE_POLKIT=off leaves the password window to another agent
    // (Noctalia's while both run); only one polkit agent can be registered.
    LazyLoader {
        active: Quickshell.env("PENROSE_POLKIT") !== "off"
        PolkitDialog {}
    }
    KeyCheatsheet {}
    // Notification cards; only active with PENROSE_NOTIFICATIONS=on
    // (penrose-shell on sets it and turns Noctalia's daemon off).
    Toasts {}
    // Clipboard history (cliphist); opens from the quick panel or IPC.
    ClipboardPanel {}
}
