import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.config
import qs.services

// StatusNotifier tray. Left click activates, right click opens the item's
// menu as a Penrose card (with "pin" and "hide"), wheel scrolls. Icons that
// are not pinned wait under the arrow cell (see services/TrayPrefs.qml).
Row {
    id: root

    // The bar window, needed to anchor tray menus.
    required property var barWindow
    required property string screenName

    spacing: 4
    height: Theme.barHeight

    // The arrow: everything not on the bar opens from here.
    Item {
        id: more

        readonly property bool open: Popups.current === "trayMore"
        readonly property int count: TrayPrefs.underArrow.length

        visible: count > 0
        width: 26
        height: Theme.barHeight

        Rectangle {
            anchors.centerIn: parent
            width: 26
            height: 26
            color: moreMouse.containsMouse || more.open ? Theme.hover : "transparent"
        }

        Rectangle {
            visible: more.open
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Theme.activeUnderline
            color: Theme.primary
        }

        // A chevron, pointing down (up while open).
        Canvas {
            id: chevron
            anchors.centerIn: parent
            width: 10
            height: 6
            rotation: more.open ? 180 : 0
            property color tint: moreMouse.containsMouse || more.open ? Theme.fg : Theme.fgVariant
            onTintChanged: requestPaint()
            onPaint: {
                const c = getContext("2d");
                c.reset();
                c.strokeStyle = tint;
                c.lineWidth = 1.5;
                c.beginPath();
                c.moveTo(0.75, 0.75);
                c.lineTo(5, 5);
                c.lineTo(9.25, 0.75);
                c.stroke();
            }
        }

        MouseArea {
            id: moreMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: Popups.toggle("trayMore", more, root.screenName)
        }
    }

    Repeater {
        model: SystemTray.items

        Item {
            id: cell

            required property SystemTrayItem modelData
            readonly property var trayItem: modelData
            readonly property bool open: Popups.current === "tray" && Popups.trayItem === modelData

            visible: TrayPrefs.onBar(modelData)
            width: 26
            height: Theme.barHeight

            Rectangle {
                anchors.centerIn: parent
                width: 26
                height: 26
                color: mouse.containsMouse || cell.open ? Theme.hover : "transparent"
            }

            Rectangle {
                visible: cell.open
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: Theme.activeUnderline
                color: Theme.primary
            }

            TrayIcon {
                anchors.centerIn: parent
                item: cell.modelData
                hot: mouse.containsMouse || cell.open
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: mouse => {
                    const item = cell.modelData;
                    if (mouse.button === Qt.MiddleButton)
                        item.secondaryActivate();
                    else if (mouse.button === Qt.RightButton || item.onlyMenu)
                        Popups.toggle("tray", cell, root.screenName);
                    else
                        item.activate();
                }
                onWheel: wheel => cell.modelData.scroll(wheel.angleDelta.y, false)
            }
        }
    }
}
