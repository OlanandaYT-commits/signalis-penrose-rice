import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.config

// StatusNotifier tray. Left click activates, right click (or a menu-only
// item) opens the item's menu, wheel scrolls.
Row {
    id: root

    // The bar window, needed to anchor tray menus.
    required property var barWindow

    spacing: 4
    height: Theme.barHeight

    Repeater {
        model: SystemTray.items

        Item {
            id: cell

            required property SystemTrayItem modelData

            width: 22
            height: Theme.barHeight

            Rectangle {
                anchors.centerIn: parent
                width: 22
                height: 22
                color: mouse.containsMouse ? Theme.hover : "transparent"
            }

            IconImage {
                anchors.centerIn: parent
                implicitSize: 16
                source: cell.modelData.icon
                // Desaturate so tray icons stay within the palette.
                layer.enabled: true
                layer.effect: MultiEffect {
                    saturation: -1.0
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
                        if (item.hasMenu) {
                            const pos = cell.mapToItem(null, 0, cell.height);
                            item.display(root.barWindow, pos.x, pos.y);
                        }
                    } else {
                        item.activate();
                    }
                }
                onWheel: wheel => cell.modelData.scroll(wheel.angleDelta.y, false)
            }
        }
    }
}
