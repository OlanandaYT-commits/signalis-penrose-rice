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

    required property var item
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

        // Emoji and calculator answers have a glyph instead of an icon.
        Text {
            textFormat: Text.PlainText
            visible: root.item?.kind === "calc" || root.item?.kind === "emoji"
            anchors.verticalCenter: parent.verticalCenter
            width: 24
            horizontalAlignment: Text.AlignHCenter
            text: root.item?.kind === "calc" ? "=" : (root.item?.glyph ?? "")
            color: root.item?.kind === "calc" ? Theme.primary : Theme.fg
            font.family: root.item?.kind === "calc" ? Theme.fontMono : "Noto Color Emoji"
            font.pixelSize: root.item?.kind === "calc" ? 22 : 20
        }

        IconImage {
            visible: root.item?.kind === "app" || root.item?.kind === "window"
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: 24
            source: Quickshell.iconPath(root.item?.kind === "app" ? (root.item?.entry?.icon ?? "") : (root.item?.icon ?? ""), "application-x-executable")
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
            text: root.item?.title ?? ""
            color: Theme.fg
            font.pixelSize: root.item?.kind === "calc" ? 20 : 16
            font.family: root.item?.kind === "calc" ? Theme.fontMono : Theme.fontSans
            font.weight: root.selected ? Font.DemiBold : Font.Normal
        }

        Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            text: root.item?.kind === "window" ? Strings.kindWindow + (root.item.sub !== "" ? " · " + root.item.sub : "") : (root.item?.sub ?? "")
            visible: text !== "" && text !== root.item?.title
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
