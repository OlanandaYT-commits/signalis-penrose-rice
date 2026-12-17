import QtQuick
import qs.config

// A row of choices in one sunken well; the chosen one is a raised face with
// the red mark. model: [[value, label], ...] or [[value, label, key], ...]
Box {
    id: root

    property var model: []
    property var current
    property int textSize: 13
    property bool compact: false
    // Share the width equally instead of sizing each choice to its text.
    property bool fill: false
    signal picked(var value)

    implicitWidth: row.implicitWidth + 2 * pad
    implicitHeight: (compact ? 28 : 34) + 2 * pad
    readonly property int pad: Theme.pixel ? Theme.px * 2 : 3
    color: Theme.well
    border: Theme.pixel ? Theme.borderWidth : 0
    bevel: "sunken"
    radius: Theme.radiusSmall + pad

    Row {
        id: row
        x: root.pad
        y: root.pad
        spacing: Theme.pixel ? Theme.px : 2

        Repeater {
            model: root.model

            Button {
                id: seg
                required property var modelData
                readonly property bool isCurrent: modelData[0] === root.current
                height: root.compact ? 28 : 34
                width: root.fill ? (root.width - 2 * root.pad - row.spacing * (root.model.length - 1)) / root.model.length : implicitWidth
                compact: root.compact
                text: modelData[1]
                key: modelData.length > 2 ? modelData[2] : ""
                textSize: root.textSize
                selected: isCurrent
                bevel: isCurrent ? "raised" : "none"
                border: Theme.pixel && isCurrent ? Theme.borderWidth : 0
                color: isCurrent ? Theme.faceSelected : hovered ? Theme.alpha(Theme.hover, 0.6) : Theme.well
                onClicked: root.picked(modelData[0])
            }
        }
    }
}
