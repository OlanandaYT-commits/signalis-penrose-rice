import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// A screenshot kept on top of everything, for reference while you work.
// Drag to move, wheel to scale, right click or Esc over it to close.
// It takes pointer input only on itself; it does not take the keyboard
// unless you click it, so typing elsewhere is not interrupted.
PanelWindow {
    id: window

    required property var pin
    property real zoom: 1
    // Position inside the screen, from the top left.
    property real posX: 80
    property real posY: 80

    screen: {
        const ws = Niri.workspaces.find(w => w.is_focused);
        const name = ws ? ws.output : "";
        return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
    }
    color: "transparent"
    WlrLayershell.namespace: "penrose-screenshot-pin"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    // A layer window covering the screen would block clicks, so the window
    // is only as big as the picture and moves by its margins.
    anchors {
        top: true
        left: true
    }
    margins {
        left: Math.round(window.posX)
        top: Math.round(window.posY)
    }
    implicitWidth: Math.max(40, Math.round(pin.w * zoom)) + 2
    implicitHeight: Math.max(40, Math.round(pin.h * zoom)) + 2

    Rectangle {
        anchors.fill: parent
        color: Theme.surface
        border.width: 1
        border.color: Theme.fg
        focus: true
        Keys.onEscapePressed: Screenshot.unpin(window.pin.id)

        Image {
            x: 1
            y: 1
            width: parent.width - 2
            height: parent.height - 2
            source: "file://" + window.pin.file
            smooth: true
            mipmap: true
            cache: false
        }

        MouseArea {
            id: drag
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            property real sx: 0
            property real sy: 0
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

            onPressed: event => {
                if (event.button === Qt.RightButton) {
                    Screenshot.unpin(window.pin.id);
                    return;
                }
                // The window moves with the pointer, so only the offset from
                // the press point inside the window matters.
                sx = event.x;
                sy = event.y;
            }
            onPositionChanged: event => {
                if (!pressed)
                    return;
                window.posX = Math.max(0, Math.min(window.screen.width - 40, window.posX + event.x - sx));
                window.posY = Math.max(0, Math.min(window.screen.height - 40, window.posY + event.y - sy));
            }
            onWheel: wheel => {
                window.zoom = Math.max(0.2, Math.min(4, window.zoom * (wheel.angleDelta.y > 0 ? 1.1 : 1 / 1.1)));
            }
        }

        // Close mark, only while the pointer is over the picture.
        Rectangle {
            visible: hover.hovered
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 6
            width: 24
            height: 24
            radius: Theme.pixel ? 0 : 12
            color: Theme.panel
            border.width: 1
            border.color: Theme.edge

            Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: "×"
                color: Theme.fg
                font.family: Theme.fontSans
                font.pixelSize: 15
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Screenshot.unpin(window.pin.id)
            }
        }

        HoverHandler {
            id: hover
        }
    }
}
