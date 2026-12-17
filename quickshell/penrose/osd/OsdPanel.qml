import QtQuick
import qs.config
import qs.ui

// The OSD card: label, level meter and value. A raised panel with a soft
// shadow (hard in the pixel look); the meter is blocks in the pixel look.
Box {
    id: root

    property string label
    property real value: 0
    property bool muted: false

    color: Theme.panel
    bevel: "raised"
    shadow: true
    radius: Theme.pixel ? 0 : height / 2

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

        Meter {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - labelText.width - valueText.width - parent.spacing * 2
            thickness: 8
            value: root.muted ? 0 : root.value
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
