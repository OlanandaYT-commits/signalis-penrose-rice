import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.ui

// Search result row. Selected: a raised rounded face with a short red mark
// on the left, bold name.
Box {
    id: root

    required property var entry
    property bool selected: false

    signal activated()
    signal hoveredIn()

    height: 48
    radius: Theme.radiusSmall
    border: Theme.pixel && selected ? Theme.borderWidth : 0
    bevel: selected ? "raised" : "none"
    color: selected ? Theme.faceSelected : "transparent"

    Stepped {
        visible: root.selected
        x: Theme.pixel ? Theme.px * 2 : 5
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.pixel ? Theme.px * 2 : 3
        height: 24
        radius: 1.5
        step: 0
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
