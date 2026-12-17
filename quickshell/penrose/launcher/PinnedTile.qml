import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.ui

// Pinned app tile, 128 px high: a raised face. Selected: lighter face and
// outline, a short red line at the bottom, bold name (two cues, never colour
// alone).
Box {
    id: root

    required property var entry
    required property int number
    property bool selected: false

    signal activated()
    signal hoveredIn()

    height: 128
    radius: Theme.radius
    bevel: mouse.pressed ? "sunken" : "raised"
    color: selected ? Theme.faceSelected : mouse.containsMouse ? Theme.faceHover : Theme.face
    border: Theme.pixel || selected ? Theme.borderWidth : 0
    edgeColor: selected ? Theme.mix(Theme.outline, Theme.fg, 0.25) : Theme.edge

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

    Stepped {
        visible: root.selected
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        width: 32
        height: Theme.selectedStripe
        radius: 1.5
        step: 0
        color: Theme.primary
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hoveredIn()
        onClicked: root.activated()
    }
}
