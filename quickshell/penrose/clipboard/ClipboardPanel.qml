import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Clipboard history window, centred on the focused output.
//   qs -c penrose ipc call clipboard toggle
// Also opens from the quick panel.
Scope {
    LazyLoader {
        // Prepare the window in the background at start-up, so the first
        // Mod+V opens it at once.
        loading: true
        active: Clipboard.panelOpen

        PanelWindow {
            id: window

            screen: {
                const ws = Niri.workspaces.find(w => w.is_focused);
                const name = ws ? ws.output : "";
                return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
            }
            color: "transparent"
            WlrLayershell.namespace: "penrose-clipboard"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            // Dim everything below; a click outside closes.
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.65)

                MouseArea {
                    anchors.fill: parent
                    onClicked: Clipboard.panelOpen = false
                }
            }

            ClipboardSheet {
                width: Math.min(900, window.width - 40)
                height: implicitHeight
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.max(Theme.barHeight + 20, (window.height - height) / 3)
                onCloseRequested: Clipboard.panelOpen = false
                Component.onCompleted: focusInput()

                // Swallow clicks so they do not reach the dimmer.
                MouseArea {
                    anchors.fill: parent
                    z: -1
                }
            }
        }
    }
}
