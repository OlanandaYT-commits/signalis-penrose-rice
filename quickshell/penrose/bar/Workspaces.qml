import QtQuick
import qs.config
import qs.services

// Niri workspaces of one output. Named workspaces show their name
// (Code/Web/Chat/Files from niri/*.kdl), unnamed ones show their index.
// Click focuses, mouse wheel moves up/down. Urgent workspaces get an
// error-coloured border; nothing blinks (no flashing, for photosensitivity).
Row {
    id: root

    required property string screenName

    spacing: 2
    height: Theme.barHeight

    Repeater {
        model: Niri.workspacesOn(root.screenName)

        Item {
            id: cell

            required property var modelData
            required property int index
            readonly property bool active: modelData.is_active
            readonly property bool focused: modelData.is_focused
            readonly property bool urgent: modelData.is_urgent
            readonly property int windows: Niri.windowCount(modelData.id)
            readonly property string label: (modelData.name ? modelData.name : String(modelData.idx))

            width: labelText.implicitWidth + 18
            height: Theme.barHeight

            Rectangle {
                id: bg
                anchors.fill: parent
                anchors.topMargin: 6
                anchors.bottomMargin: 6
                color: cell.active ? Theme.primary : (mouse.containsMouse ? Theme.hover : "transparent")
                border.width: cell.active ? 0 : Theme.borderWidth
                border.color: cell.urgent ? Theme.error : Theme.outline
                Behavior on color { ColorAnimation { duration: Theme.animNormal } }
            }

            BarText {
                id: labelText
                anchors.centerIn: parent
                text: cell.label
                font.pixelSize: Theme.fontSize
                font.bold: cell.active
                color: cell.active ? Theme.fgOnPrimary : (cell.windows > 0 || cell.urgent ? Theme.fg : Theme.textMuted)
            }

            // Occupied marker: small square under the label.
            Rectangle {
                visible: cell.windows > 0 && !cell.active
                width: 4
                height: 2
                color: Theme.primary
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: bg.bottom
                anchors.bottomMargin: 2
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Niri.focusWorkspace(cell.modelData)
                onWheel: wheel => Niri.focusWorkspaceRelative(wheel.angleDelta.y < 0 ? 1 : -1)
            }
        }
    }
}
