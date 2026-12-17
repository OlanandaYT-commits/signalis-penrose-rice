import QtQuick
import qs.config

// Flat horizontal slider 0..1. Drag, click or wheel to change; no animation.
Item {
    id: root

    property real value: 0
    property bool muted: false
    signal moved(real value)

    implicitHeight: 22

    function _set(v) {
        root.moved(Math.max(0, Math.min(1, v)));
    }

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 4
        color: Theme.hover
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(1, root.value) * track.width
        height: 4
        color: root.muted ? Theme.textMuted : Theme.fg
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: Math.min(1, root.value) * (track.width - width)
        width: 4
        height: 16
        color: root.muted ? Theme.textMuted : Theme.primary
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onPressed: mouse => root._set(mouse.x / width)
        onPositionChanged: mouse => { if (pressed) root._set(mouse.x / width); }
        onWheel: wheel => root._set(root.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))
    }
}
