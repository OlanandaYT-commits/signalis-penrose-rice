import QtQuick
import qs.config

// Segmented level gauge (0..1), like the SIGNALIS health/inventory readouts.
Row {
    id: root

    property real value: 0
    property int segments: 6
    property color activeColor: Theme.fg
    property color inactiveColor: Theme.outline

    spacing: 2
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined

    Repeater {
        model: root.segments
        Rectangle {
            required property int index
            width: 3
            height: 10
            color: index < Math.round(root.value * root.segments) ? root.activeColor : root.inactiveColor
            Behavior on color { ColorAnimation { duration: Theme.animFast } }
        }
    }
}
