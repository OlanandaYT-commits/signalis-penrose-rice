import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.config

// Search result row. Selected: 3 px red stripe on the left, #303B35 fill,
// bold name.
Rectangle {
    id: root

    required property var entry
    property bool selected: false

    signal activated()
    signal hoveredIn()

    height: 48
    color: selected ? Theme.hover : "transparent"

    Rectangle {
        visible: root.selected
        width: Theme.selectedStripe
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        color: Theme.primary
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 17
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14

        IconImage {
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: 24
            source: Quickshell.iconPath(root.entry?.icon ?? "", "application-x-executable")
            // Tint to the palette so colourful app icons do not break it.
            layer.enabled: true
            layer.effect: MultiEffect {
                colorization: 1.0
                colorizationColor: root.selected ? Theme.fg : Theme.fgVariant
            }
        }

        Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            text: root.entry?.name ?? ""
            color: Theme.fg
            font.family: Theme.fontSans
            font.pixelSize: 16
            font.weight: root.selected ? Font.DemiBold : Font.Normal
        }

        Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            text: root.entry?.genericName ?? ""
            visible: text !== "" && text !== root.entry?.name
            color: Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: 13
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hoveredIn()
        onClicked: root.activated()
    }
}
