import QtQuick
import qs.config
import qs.services

// Niri workspaces of one output, by name (Code/Web/... or Код/Веб/...),
// unnamed ones by index. The active one is marked twice: bold text and a
// 2 px red underline. Workspaces with windows use the secondary text colour,
// empty ones are dimmed further, urgent ones use the error colour. Nothing blinks.
// Click focuses, mouse wheel moves up/down.
Row {
    id: root

    required property string screenName

    spacing: 0
    height: Theme.barHeight

    Repeater {
        model: Niri.workspacesOn(root.screenName)

        Item {
            id: cell

            required property var modelData
            readonly property bool active: modelData.is_active
            readonly property bool urgent: modelData.is_urgent
            readonly property int windows: Niri.windowCount(modelData.id)

            // niri always keeps one empty unnamed workspace at the end; it
            // is only shown while you are on it.
            visible: !!modelData.name || active || windows > 0

            width: labelText.implicitWidth + 20
            height: Theme.barHeight

            Rectangle {
                anchors.fill: parent
                anchors.topMargin: 6
                anchors.bottomMargin: 6
                color: mouse.containsMouse ? Theme.hover : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.animFast } }
            }

            BarText {
                id: labelText
                anchors.centerIn: parent
                text: cell.modelData.name ? cell.modelData.name : String(cell.modelData.idx)
                font.weight: cell.active ? Font.DemiBold : Font.Normal
                color: cell.urgent ? Theme.error : (cell.active ? Theme.fg : (cell.windows > 0 ? Theme.fgVariant : Theme.textMuted))
            }

            Rectangle {
                visible: cell.active
                height: Theme.activeUnderline
                color: Theme.primary
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 6
                anchors.rightMargin: 6
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Niri.focusWorkspace(cell.modelData)
                onWheel: wheel => Niri.focusWorkspaceRelative(wheel.angleDelta.y < 0 ? 1 : -1, root.screenName)
            }
        }
    }
}
