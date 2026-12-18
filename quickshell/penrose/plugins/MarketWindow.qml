import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services

// The plugin market window. Open with
//   qs -c penrose ipc call plugins toggle
// or from the logo menu / settings.
Scope {
    IpcHandler {
        target: "plugins"

        function toggle(): void {
            Plugins.windowOpen = !Plugins.windowOpen;
        }
        function open(): void {
            Plugins.windowOpen = true;
        }
        function hide(): void {
            Plugins.windowOpen = false;
        }
    }

    LazyLoader {
        active: Plugins.windowOpen

        FloatingWindow {
            visible: true
            color: Theme.surface
            title: "Penrose — " + Strings.t("Плагины", "Plugins")
            implicitWidth: 820
            implicitHeight: 620
            minimumSize: Qt.size(560, 420)
            onVisibleChanged: if (!visible) Plugins.windowOpen = false

            MarketPanel {
                anchors.fill: parent
                onCloseRequested: Plugins.windowOpen = false
            }
        }
    }
}
