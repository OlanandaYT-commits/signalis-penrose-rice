import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import Quickshell.Wayland
import qs.config
import qs.services

// Polkit authentication agent: the "administrator password" window.
// Only one agent can run per session, so turn off Noctalia's (or any
// other) polkit agent when this one is used. isRegistered stays false
// otherwise and nothing is shown.
Scope {
    id: root

    PolkitAgent {
        id: agent
    }

    readonly property var flow: agent.flow

    LazyLoader {
        active: root.flow !== null

        PanelWindow {
            screen: {
                const ws = Niri.workspaces.find(w => w.is_focused);
                const name = ws ? ws.output : "";
                return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
            }
            color: "transparent"
            WlrLayershell.namespace: "penrose-polkit"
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
            }

            PolkitPanel {
                anchors.centerIn: parent
                flow: root.flow
            }
        }
    }
}
