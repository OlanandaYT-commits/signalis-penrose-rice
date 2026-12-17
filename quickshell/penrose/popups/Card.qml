import QtQuick
import qs.config
import qs.ui

// Frame for a bar popup: a Penrose panel (title strip with the tribar, soft
// corners, a shadow), then the content in a column. Width is set by the popup.
Panel {
    id: root

    default property alias content: body.data

    implicitHeight: body.y + body.implicitHeight + 16

    Column {
        id: body
        x: 16
        y: root.contentY + 14
        width: root.width - 32
        spacing: 10
    }
}
