import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.services

// Keyboard cheatsheet: a drawn keyboard with the niri binds of one
// modifier layer. Open with
//   qs -c penrose ipc call keys toggle
// (penrose-shell binds it to Mod+F1 when that key is free).
Scope {
    id: root

    property bool open: false

    IpcHandler {
        target: "keys"

        function toggle(): void {
            if (!root.open)
                KeyBinds.reload();
            root.open = !root.open;
        }
        function hide(): void {
            root.open = false;
        }
    }

    LazyLoader {
        active: root.open

        PanelWindow {
            screen: {
                const ws = Niri.workspaces.find(w => w.is_focused);
                const name = ws ? ws.output : "";
                return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
            }
            color: "transparent"
            WlrLayershell.namespace: "penrose-keys"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.65)

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.open = false
                }
            }

            KeysPanel {
                anchors.centerIn: parent
                maxHeight: parent.height - 48
                onCloseRequested: root.open = false
            }
        }
    }
}
