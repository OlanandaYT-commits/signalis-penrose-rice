import QtQuick
import qs.config

// Text button; `selected` draws the red stripe used for the current choice.
Rectangle {
    id: root

    property string text
    property bool selected: false
    signal clicked()

    implicitHeight: 34
    implicitWidth: label.implicitWidth + 28
    color: mouse.containsMouse ? Theme.hover : (selected ? Theme.borderInactive : "transparent")
    border.width: Theme.borderWidth
    border.color: selected ? Theme.borderInactive : Theme.outline

    Rectangle {
        visible: root.selected
        width: Theme.selectedStripe
        height: parent.height
        color: Theme.primary
    }

    Text {
        textFormat: Text.PlainText
        id: label
        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.width - 20)
        elide: Text.ElideRight
        text: root.text
        color: root.selected ? Theme.fg : Theme.fgVariant
        font.family: Theme.fontSans
        font.pixelSize: 13
        font.weight: root.selected ? Font.DemiBold : Font.Normal
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
