import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.popups
import qs.services

// New notifications as cards under the bar, top right, on the screen with
// the focused workspace. The window only exists while a card is shown and
// only covers the cards, so it never blocks clicks elsewhere.
Scope {
    LazyLoader {
        active: Notifications.enabled && Notifications.toasts.length > 0

        PanelWindow {
            id: window

            screen: {
                const ws = Niri.workspaces.find(w => w.is_focused);
                const name = ws ? ws.output : "";
                return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
            }
            color: "transparent"
            WlrLayershell.namespace: "penrose-notifications"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Normal

            anchors {
                top: true
                right: true
            }
            margins {
                top: 2
                right: 0
            }

            // The cards plus room for their shadows.
            implicitWidth: 400
            implicitHeight: Math.max(1, column.implicitHeight + 20)

            Column {
                id: column
                x: 10
                y: 4
                width: window.width - 20
                spacing: 10

                Repeater {
                    model: Notifications.toasts

                    NotificationCard {
                        required property var modelData
                        notification: modelData
                        toast: true
                        width: column.width
                        onTimedOut: {
                            // Transient ones are not kept in the list.
                            if (modelData.transient)
                                modelData.expire();
                            Notifications.hideToast(modelData);
                        }
                    }
                }
            }
        }
    }
}
