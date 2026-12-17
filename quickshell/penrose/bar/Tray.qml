import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.config
import qs.services

// StatusNotifier tray. Left click activates, right click (or a menu-only
// item) opens the item's menu as a Penrose card, wheel scrolls.
Row {
    id: root

    // The bar window, needed to anchor tray menus.
    required property var barWindow
    required property string screenName

    spacing: 4
    height: Theme.barHeight

    Repeater {
        model: SystemTray.items

        Item {
            id: cell

            required property SystemTrayItem modelData
            readonly property var trayItem: modelData
            readonly property bool open: Popups.current === "tray" && Popups.trayItem === modelData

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

            IconImage {
                anchors.centerIn: parent
                implicitSize: 16
                source: cell.modelData.icon
                // Tint to the palette so tray icons match the bar text.
                layer.enabled: true
                layer.effect: MultiEffect {
                    saturation: -1.0
                    colorization: 0.55
                    colorizationColor: mouse.containsMouse || cell.open ? Theme.fg : Theme.fgVariant
                }
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: mouse => {
                    const item = cell.modelData;
                    if (mouse.button === Qt.MiddleButton) {
                        item.secondaryActivate();
                    } else if (mouse.button === Qt.RightButton || item.onlyMenu) {
                        if (item.hasMenu)
                            Popups.toggle("tray", cell, root.screenName);
                    } else {
                        item.activate();
                    }
                }
                onWheel: wheel => cell.modelData.scroll(wheel.angleDelta.y, false)
            }
        }
    }
}
