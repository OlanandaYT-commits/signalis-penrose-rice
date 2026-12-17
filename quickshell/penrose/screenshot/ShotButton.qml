import QtQuick
import qs.config

// Button in the screenshot tool bar: a word and its key.
// Selected = red stripe on the left and a lighter background (two cues).
Rectangle {
    id: root

    property string text
    property string key
    property bool selected: false
    property bool accent: false
    signal clicked()

    implicitHeight: 32
    implicitWidth: row.implicitWidth + 22
    color: mouse.containsMouse ? Theme.hover : (selected ? Theme.borderInactive : "transparent")
    border.width: Theme.borderWidth
    border.color: accent ? Theme.fgVariant : (selected ? Theme.borderInactive : Theme.outline)

    Rectangle {
        visible: root.selected
        width: Theme.selectedStripe
        height: parent.height
        color: Theme.primary
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7

        Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root.selected || root.accent ? Theme.fg : Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: 13
            font.weight: root.selected || root.accent ? Font.DemiBold : Font.Normal
        }
        Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            visible: root.key !== ""
            text: root.key
            color: Theme.textMuted
            font.family: Theme.fontMono
            font.pixelSize: 11
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
