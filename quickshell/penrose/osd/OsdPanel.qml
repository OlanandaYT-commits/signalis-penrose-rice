import QtQuick
import qs.config

// The OSD card: label, level bar and value.
Rectangle {
    id: root

    property string label
    property real value: 0
    property bool muted: false

    color: Theme.surfaceContainer
    border.width: 1
    border.color: Theme.outline

    Row {
        anchors.fill: parent
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        spacing: 16

        Text {
            textFormat: Text.PlainText
            id: labelText
            anchors.verticalCenter: parent.verticalCenter
            width: 76
            text: root.label
            color: Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: 14
        }

        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - labelText.width - valueText.width - parent.spacing * 2
            height: 6

            Rectangle {
                anchors.fill: parent
                color: Theme.hover
            }

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, root.muted ? 0 : root.value))
                height: parent.height
                color: Theme.fg
            }
        }

        Text {
            textFormat: Text.PlainText
            id: valueText
            anchors.verticalCenter: parent.verticalCenter
            width: 56
            horizontalAlignment: Text.AlignRight
            text: root.muted ? Strings.muted : Math.round(root.value * 100) + "%"
            color: Theme.fg
            font.family: Theme.displayFont(text)
            font.pixelSize: 22
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
        }
    }
}
