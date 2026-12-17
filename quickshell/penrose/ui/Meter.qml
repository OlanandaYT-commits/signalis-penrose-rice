import QtQuick
import qs.config

// A level 0..1: a sunken track and a fill. In the pixel look the fill is
// a row of blocks. Shows a value; it does not move by itself.
Item {
    id: root

    property real value: 0
    property color fillColor: Theme.fg
    property int thickness: 6
    readonly property real _v: Math.max(0, Math.min(1, value))

    implicitHeight: thickness

    Box {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.thickness + (Theme.pixel ? Theme.px * 2 : 0)
        radius: Theme.pixel ? 0 : height / 2
        border: 0
        color: Theme.well
        bevel: Theme.pixel ? "sunken" : "none"
    }

    // smooth fill
    Rectangle {
        visible: !Theme.pixel && root._v > 0
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(root.thickness, root._v * root.width)
        height: root.thickness
        radius: root.thickness / 2
        color: root.fillColor
    }

    // pixel fill: blocks
    Row {
        visible: Theme.pixel
        x: Theme.px * 2
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.px
        readonly property int cell: root.thickness - Theme.px * 2 + 2
        readonly property int count: Math.max(1, Math.floor((root.width - Theme.px * 4 + spacing) / (cell + spacing)))
        Repeater {
            model: Theme.pixel ? parent.count : 0
            Rectangle {
                required property int index
                width: parent.cell
                height: root.thickness - Theme.px
                color: (index + 1) / parent.count <= root._v + 0.0001 ? root.fillColor : "transparent"
            }
        }
    }
}
