import QtQuick
import qs.config

// Frame for a bar popup: flat panel, 1 px outline, a heading with a short
// red mark, then the content. Width is set by the popup.
Rectangle {
    id: root

    property string title
    property string note
    default property alias content: body.data

    color: Theme.surfaceContainer
    border.width: Theme.borderWidth
    border.color: Theme.outline
    implicitHeight: body.y + body.implicitHeight + 16

    Rectangle {
        x: 0
        y: 16
        width: Theme.selectedStripe
        height: 18
        color: Theme.primary
    }

    Text {
        textFormat: Text.PlainText
        id: heading
        x: 16
        y: 15
        text: root.title
        color: Theme.fg
        font.family: Theme.fontSans
        font.pixelSize: 14
        font.weight: Font.DemiBold
    }

    Text {
        textFormat: Text.PlainText
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.baseline: heading.baseline
        text: root.note
        color: Theme.textMuted
        font.family: Theme.fontSans
        font.pixelSize: 12
    }

    Column {
        id: body
        x: 16
        y: heading.y + heading.height + 12
        width: root.width - 32
        spacing: 10
    }
}
