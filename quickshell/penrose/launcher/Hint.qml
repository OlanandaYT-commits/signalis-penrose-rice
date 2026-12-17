import QtQuick
import qs.config
import qs.bar

// One keyboard hint: key caps followed by what they do.
Row {
    id: root

    property var keys: []
    property string label

    spacing: 8

    Repeater {
        model: root.keys
        Keycap {
            required property string modelData
            anchors.verticalCenter: parent.verticalCenter
            text: modelData
        }
    }

    Text {
        textFormat: Text.PlainText
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Theme.fgVariant
        font.family: Theme.fontSans
        font.pixelSize: 13
    }
}
