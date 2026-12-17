import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.bar
import qs.config
import qs.services

// The icons that are not on the bar, as a grid. Left click opens the app,
// right click its menu (with "pin to the bar" and "hide"). Hidden icons
// come last, dimmed.
Card {
    id: root

    readonly property var waiting: TrayPrefs.underArrow.filter(i => !TrayPrefs.isHidden(i))
    readonly property var hiddenItems: TrayPrefs.underArrow.filter(i => TrayPrefs.isHidden(i))
    property var hoveredItem: null

    title: Strings.t("Фоновые программы", "Background apps")
    note: String(TrayPrefs.underArrow.length)
    width: 7 * 40 + 32

    component Cell: Item {
        id: cell

        required property var modelData
        property bool dim: false
        readonly property var trayItem: modelData
        readonly property bool open: Popups.current === "tray" && Popups.trayItem === modelData

        width: 40
        height: 40

        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            color: mouse.containsMouse ? Theme.hover : "transparent"
            border.width: TrayPrefs.wantsAttention(cell.modelData) ? 1 : 0
            border.color: Theme.primary
        }

        TrayIcon {
            anchors.centerIn: parent
            size: 20
            item: cell.modelData
            hot: mouse.containsMouse
            opacity: cell.dim ? 0.45 : 1
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onContainsMouseChanged: {
                if (containsMouse)
                    root.hoveredItem = cell.modelData;
                else if (root.hoveredItem === cell.modelData)
                    root.hoveredItem = null;
            }
            onClicked: mouse => {
                const item = cell.modelData;
                if (mouse.button === Qt.MiddleButton) {
                    item.secondaryActivate();
                } else if (mouse.button === Qt.RightButton || item.onlyMenu) {
                    // The menu takes this card's place, under the same arrow.
                    const right = Popups.anchorRight;
                    Popups.trayItem = item;
                    Popups.current = "tray";
                    Popups.anchorRight = right;
                } else {
                    item.activate();
                    Popups.close();
                }
            }
            onWheel: wheel => cell.modelData.scroll(wheel.angleDelta.y, false)
        }
    }

    Flow {
        width: parent.width
        visible: root.waiting.length > 0

        Repeater {
            model: root.waiting
            Cell {}
        }
    }

    PopupText {
        textFormat: Text.PlainText
        visible: root.hiddenItems.length > 0
        text: Strings.t("Спрятанные", "Hidden")
        color: Theme.textMuted
    }

    Flow {
        width: parent.width
        visible: root.hiddenItems.length > 0

        Repeater {
            model: root.hiddenItems
            Cell { dim: true }
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
    }

    // Name of the icon under the pointer, else how to use the card.
    PopupText {
        textFormat: Text.PlainText
        width: parent.width
        elide: Text.ElideRight
        text: root.hoveredItem ? TrayPrefs.title(root.hoveredItem) : Strings.t("Правый клик: меню, закрепить, спрятать", "Right click: menu, pin or hide")
        color: root.hoveredItem ? Theme.fg : Theme.fgVariant
    }
}
