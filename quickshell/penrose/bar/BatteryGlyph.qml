import QtQuick
import qs.config

// Battery drawn as a flat cell with five segments (SIGNALIS terminal style).
// Charging adds a small notch mark on the left; nothing blinks.
Item {
    id: root

    property real level: 0          // 0..1
    property bool charging: false
    property bool warn: false
    property int segments: 5
    property real unit: 1           // 1 in the bar, bigger in the popup

    implicitWidth: Math.round(26 * unit)
    implicitHeight: Math.round(12 * unit)

    readonly property color ink: warn ? Theme.error : Theme.fg

    Rectangle {
        id: body
        width: parent.width - Math.round(3 * root.unit)
        height: parent.height
        color: "transparent"
        border.width: Math.max(1, Math.round(root.unit))
        border.color: root.warn ? Theme.error : Theme.fgVariant
    }

    // Terminal nub.
    Rectangle {
        anchors.left: body.right
        anchors.verticalCenter: body.verticalCenter
        width: Math.round(2 * root.unit)
        height: Math.round(body.height * 0.45)
        color: root.warn ? Theme.error : Theme.fgVariant
    }

    Row {
        id: cells
        readonly property real pad: Math.round(2 * root.unit)
        x: body.border.width + pad
        y: body.border.width + pad
        spacing: Math.max(1, Math.round(root.unit))
        readonly property real cellWidth: (body.width - 2 * (body.border.width + pad) - spacing * (root.segments - 1)) / root.segments

        Repeater {
            model: root.segments

            Rectangle {
                required property int index
                width: cells.cellWidth
                height: body.height - 2 * (body.border.width + cells.pad)
                // A segment is filled once the level reaches its middle.
                color: root.level * root.segments >= index + 0.5 ? root.ink : "transparent"
                border.width: 0
            }
        }
    }

    // Charging mark: a small primary square under the nub side.
    Rectangle {
        visible: root.charging
        anchors.right: parent.right
        anchors.bottom: parent.top
        anchors.bottomMargin: -Math.round(2 * root.unit)
        width: Math.round(3 * root.unit)
        height: Math.round(3 * root.unit)
        color: Theme.primary
    }
}
