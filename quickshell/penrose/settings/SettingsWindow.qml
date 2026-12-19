import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services

// Penrose settings window (a normal floating window). Open with
//   qs -c penrose ipc call settings toggle
// or from the logo menu. Settings are saved in
// ~/.config/penrose/settings.json; see services/Settings.qml.
Scope {
    id: root

    IpcHandler {
        target: "settings"

        function toggle(): void {
            Settings.windowOpen = !Settings.windowOpen;
        }
        function open(): void {
            Settings.windowOpen = true;
        }
        // Opens the window on the "Plugins" page (the weather widget uses it).
        function plugins(): void {
            Settings.requestedPage = "plugins";
            Settings.windowOpen = true;
        }
        // Opens the window on a page by id: home, sound, display, network,
        // bluetooth, keyboard, appearance, bar, clipboard, notifications,
        // screenshots, power, system, widgets, plugins, keys, about.
        function page(id: string): void {
            Settings.requestedPage = id;
            Settings.windowOpen = true;
        }
        function hide(): void {
            Settings.windowOpen = false;
        }
    }

    LazyLoader {
        active: Settings.windowOpen

        FloatingWindow {
            visible: true
            color: Theme.surface
            title: "Penrose — " + Strings.t("Настройки", "Settings")
            implicitWidth: 940
            implicitHeight: 720
            minimumSize: Qt.size(720, 480)

            // Closed with the window's own close button.
            onVisibleChanged: if (!visible) Settings.windowOpen = false

            SettingsPanel {
                anchors.fill: parent
                onCloseRequested: Settings.windowOpen = false
            }
        }
    }
}
