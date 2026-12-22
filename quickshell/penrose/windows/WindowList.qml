import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.services

// All open windows on the focused screen, grouped by workspace. Toggle with
//   qs -c penrose ipc call windows toggle
// This is not niri's own overview (Mod+Tab), which stays as it is. niri 26.04
// gives other programs no way to capture a single window, so the cards show
// the icon and title, and their width follows the width of the window.
// Nothing exists while it is closed.
Scope {
    id: root

    property bool open: false
    // The window that had the focus when the list was opened (the list itself
    // takes the keyboard, so niri reports no focused window after that).
    property var cameFrom: null
    onOpenChanged: Sounds.play(open ? "open" : "close")

    function show() {
        if (root.open)
            return;
        root.cameFrom = Niri.focusedWindowId;
        root.open = true;
    }

    IpcHandler {
        target: "windows"

        function toggle(): void {
            if (root.open)
                root.open = false;
            else
                root.show();
        }
        function open(): void {
            root.show();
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
            WlrLayershell.namespace: "penrose-windows"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            exclusionMode: ExclusionMode.Ignore

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            WindowSheet {
                anchors.fill: parent
                cameFrom: root.cameFrom
                onCloseRequested: root.open = false
                Component.onCompleted: focusInput()
            }
        }
    }
}
