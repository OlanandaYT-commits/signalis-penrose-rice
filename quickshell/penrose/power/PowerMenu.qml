import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.services

// Power / session menu. Open with
//   qs -c penrose ipc call power toggle
// (Mod+Shift+P in the README binds). Letters or arrows pick an action,
// Enter runs it. Log out, restart and shut down ask once more; nothing
// runs on a timer.
Scope {
    id: root

    property bool open: false
    onOpenChanged: Sounds.play(open ? "open" : "close")

    IpcHandler {
        target: "power"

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
            screen: {
                const ws = Niri.workspaces.find(w => w.is_focused);
                const name = ws ? ws.output : "";
                return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
            }
            color: "transparent"
            WlrLayershell.namespace: "penrose-power"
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

            PowerPanel {
                anchors.centerIn: parent
                onCloseRequested: root.open = false
            }
        }
    }
}
