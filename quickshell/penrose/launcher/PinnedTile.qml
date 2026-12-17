import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.config

// Pinned app tile, 128 px high. Selected: #303B35 fill, outline border,
// 3 px red line along the bottom, bold name (two cues, never colour alone).
Rectangle {
    id: root

    required property var entry
    required property int number
    property bool selected: false

    signal activated()
    signal hoveredIn()

    height: 128
    color: selected ? Theme.hover : Theme.surface
    border.width: 1
    border.color: selected ? Theme.outline : Theme.hover

    Text {
        textFormat: Text.PlainText
        x: 10
        y: 8
        text: root.number
        color: Theme.fgFaint
        font.family: Theme.fontSans
        font.pixelSize: 13
    }

    Column {
        anchors.centerIn: parent
        spacing: 12

        IconImage {
            anchors.horizontalCenter: parent.horizontalCenter
            implicitSize: 40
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
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, root.width - 16)
            elide: Text.ElideRight
            text: root.entry?.name ?? ""
            color: Theme.fg
            font.family: Theme.fontSans
            font.pixelSize: 15
            font.weight: root.selected ? Font.DemiBold : Font.Normal
        }
    }

    Rectangle {
        visible: root.selected
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Theme.selectedStripe
        color: Theme.primary
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hoveredIn()
        onClicked: root.activated()
    }
}
