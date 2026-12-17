import QtQuick
import qs.config

// Key cap label, e.g. [Enter]. Plex Mono, outlined, thicker bottom edge.
Item {
    id: root

    property alias text: label.text
    property color textColor: Theme.fg

    implicitWidth: label.implicitWidth + 14
    implicitHeight: label.implicitHeight + 5

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.width: 1
        border.color: Theme.outline
        radius: 2
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 2
        color: Theme.outline
    }

    Text {
        textFormat: Text.PlainText
        id: label
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -1
        color: root.textColor
        font.family: Theme.fontMono
        font.pixelSize: 12
    }
}
