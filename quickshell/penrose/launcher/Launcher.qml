import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.services

// Launcher window on the focused output. Toggle it with
//   qs -c penrose ipc call launcher toggle
// (bind that to Mod+Space in niri instead of the Noctalia launcher).
Scope {
    id: root

    property bool open: false
    onOpenChanged: Sounds.play(open ? "open" : "close")

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            root.open = !root.open;
        }
        function open(): void {
            root.open = true;
        }
        function hide(): void {
            root.open = false;
        }
    }

    LazyLoader {
        active: root.open

        PanelWindow {
            id: window

            screen: {
                const ws = Niri.workspaces.find(w => w.is_focused);
                const name = ws ? ws.output : "";
                return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
            }
            color: "transparent"
            WlrLayershell.namespace: "penrose-launcher"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            // Dim everything below the sheet; a click outside closes.
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.65)

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.open = false
                }
            }

            LauncherSheet {
                id: sheet
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: implicitHeight
                onCloseRequested: root.open = false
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
