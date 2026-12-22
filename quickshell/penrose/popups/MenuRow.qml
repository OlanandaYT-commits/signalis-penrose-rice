import QtQuick
import qs.config
import qs.services

// One row of a Penrose menu: text on the left, a hint (key, value or ›)
// on the right. `armed` marks a row that waits for a second click.
Rectangle {
    id: root

    property string text
    property string hint
    property bool muted: false
    property bool armed: false
    property bool enabled: true
    signal clicked()

    width: parent ? parent.width : 200
    height: 30
    color: armed ? Theme.borderInactive : (mouse.containsMouse && enabled ? Theme.hover : "transparent")

    Rectangle {
        visible: root.armed
        width: Theme.selectedStripe
        height: parent.height
        color: Theme.primary
    }

    Text {
        textFormat: Text.PlainText
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.right: hintText.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        elide: Text.ElideRight
        color: !root.enabled || root.muted ? Theme.textMuted : Theme.fg
        font.family: Theme.fontSans
        font.pixelSize: 13
        font.weight: root.armed ? Font.DemiBold : Font.Normal
    }

    Text {
        textFormat: Text.PlainText
        id: hintText
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, root.width * 0.55)
        elide: Text.ElideLeft
        horizontalAlignment: Text.AlignRight
        text: root.hint
        color: Theme.textMuted
        font.family: Theme.fontSans
        font.pixelSize: 12
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            Sounds.play("click");
            root.clicked();
        }
    }
}
