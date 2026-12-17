import QtQuick
import qs.config

// Base block for a bar widget: a flat cell with a hover tint.
// Put content as children; handle input via the clicked/scrolled signals.
Item {
    id: root

    default property alias content: row.data
    property bool interactive: true
    // Its popup is open: keeps the hover tint and adds a red underline.
    property bool active: false
    readonly property bool hovered: mouse.containsMouse

    signal clicked(var mouse)
    signal scrolled(var wheel)

    implicitWidth: row.implicitWidth + 16
    implicitHeight: Theme.barHeight

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 6
        anchors.bottomMargin: 6
        color: root.interactive && (root.hovered || root.active) ? Theme.hover : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }

    Rectangle {
        visible: root.active
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Theme.activeUnderline
        color: Theme.primary
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: root.interactive
        enabled: root.interactive
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: mouse => root.clicked(mouse)
        onWheel: wheel => root.scrolled(wheel)
    }
}
