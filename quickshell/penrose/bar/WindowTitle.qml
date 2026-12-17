import QtQuick
import qs.config
import qs.services

// Title of the focused window, prefixed with its app id.
Item {
    id: root

    property int maxWidth: 420
    readonly property var win: Niri.focusedWindow

    implicitWidth: Math.min(row.implicitWidth, maxWidth)
    implicitHeight: Theme.barHeight
    clip: true

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        BarText {
            text: root.win && root.win.app_id ? root.win.app_id.split(".").pop() : ""
            color: Theme.primary
            font.pixelSize: Theme.fontSize
        }

        Text {
            width: Math.min(implicitWidth, Math.max(0, root.maxWidth - x))
            text: root.win ? (root.win.title ?? "") : ""
            elide: Text.ElideRight
            color: Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: Theme.fontSize + 2
            verticalAlignment: Text.AlignVCenter
        }
    }
}
