import QtQuick
import qs.config
import qs.ui

// Key cap label, e.g. [Enter]: Plex Mono on a small raised key with a
// thicker bottom edge.
Item {
    id: root

    property alias text: label.text
    property color textColor: Theme.fg

    implicitWidth: label.implicitWidth + 14
    implicitHeight: label.implicitHeight + 6

    // the key's side, seen under it
    Stepped {
        anchors.fill: parent
        radius: Theme.pixel ? 0 : 4
        step: Theme.pixel ? Theme.px : 0
        color: Theme.edge
    }
    Box {
        width: parent.width
        height: parent.height - 2
        radius: Theme.pixel ? 0 : 4
        color: Theme.face
        edgeColor: Theme.edge
        bevel: "raised"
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
