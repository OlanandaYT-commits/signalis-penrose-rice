//@ pragma UseQApplication
// Penrose: a SIGNALIS-inspired Quickshell shell for Niri.
// Run with: qs -c penrose
// The lock screen runs as its own process: see lock.qml.
// UseQApplication is needed for tray menus.

import QtQuick
import Quickshell
import qs.alerts
import qs.bar
import qs.clipboard
import qs.desktop
import qs.keys
import qs.launcher
import qs.notifications
import qs.osd
import qs.plugins
import qs.polkit
import qs.popups
import qs.power
import qs.screenshot
import qs.services
import qs.settings
import qs.wallpaper
import qs.welcome
import qs.windows

ShellRoot {
    // "Colours from the wallpaper": only this process decides, not the lock.
    Component.onCompleted: AutoColors.start()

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
    BatteryAlert {}
    Launcher {}
    // All open windows on one screen (IPC `windows toggle`); built when opened.
    WindowList {}
    // PENROSE_OSD=off leaves the sound/brightness level to another shell
    // (for example Noctalia while both run side by side).
    LazyLoader {
        active: Settings.osdEnabled
        Osd {}
    }
    PowerMenu {}
    // PENROSE_POLKIT=off leaves the password window to another agent
    // (Noctalia's while both run); only one polkit agent can be registered.
    LazyLoader {
        active: Settings.polkitEnabled
        PolkitDialog {}
    }
    KeyCheatsheet {}
    // Notification cards; only active with PENROSE_NOTIFICATIONS=on
    // (penrose-shell on sets it and turns Noctalia's daemon off).
    Toasts {}
    // Clipboard history (cliphist); opens from the quick panel or IPC.
    ClipboardPanel {}
    // Screenshots: area, window, screen, text and QR reading, pins.
    ScreenshotTool {}
    // Settings window: logo menu, IPC `settings toggle`, file ~/.config/penrose/settings.json.
    SettingsWindow {}
    // First-run window: opens once after a new install; IPC `welcome open`.
    WelcomeWindow {}
    // Plugins: market window (IPC `plugins toggle`).
    MarketWindow {}
    // Desktop widgets (built-in and plugins); move them by the title strip.
    DesktopLayer {}
}
