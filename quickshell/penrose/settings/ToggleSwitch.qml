import QtQuick
import qs.config

// A square on/off switch. On = red square on the right. No blinking; the
// square moves only when you click (and not at all with reduced motion).
Rectangle {
    id: root

    property bool checked: false
    property bool locked: false
    signal toggled(bool value)

    implicitWidth: 46
    implicitHeight: 22
    color: checked ? Theme.borderInactive : Theme.surface
    border.width: Theme.borderWidth
    border.color: mouse.containsMouse && !locked ? Theme.fgVariant : Theme.outline
    opacity: locked ? 0.5 : 1

    Rectangle {
        id: knob
        width: 14
        height: 14
        y: 3
        x: root.checked ? root.width - width - 3 : 3
        color: root.checked ? Theme.primary : Theme.textMuted

        Behavior on x {
            NumberAnimation { duration: Theme.animFast }
        }
    }

    // Text marks next to the knob so the state is clear without colour.
    Text {
        textFormat: Text.PlainText
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? 7 : root.width - width - 7
        text: root.checked ? "I" : "O"
        color: Theme.textMuted
        font.family: Theme.fontMono
        font.pixelSize: 11
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: !root.locked
        cursorShape: root.locked ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
