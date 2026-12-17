import QtQuick
import qs.config

// The one surface of the shell: panels, buttons, fields, keys.
//   bevel "raised": a light lip on top (smooth) or a full light/dark bevel
//                   (pixel look), for things you press or that float.
//   bevel "sunken": a dark inner top edge, for fields and tracks.
//   shadow:         soft layered shadow (smooth) or a hard offset one (pixel).
// Fills should be opaque: the outline is drawn underneath the fill.
Item {
    id: root

    property color color: Theme.panel
    property color edgeColor: Theme.edge
    property int border: Theme.borderWidth
    property real radius: Theme.radius
    property string bevel: "none"
    property bool shadow: false
    default property alias content: inner.data

    readonly property int _step: Theme.cornerStep
    readonly property real _innerRadius: Math.max(0, radius - border)

    // ---- shadow
    Repeater {
        model: root.shadow && !Theme.pixel ? [[18, 0.10, 8], [8, 0.16, 3], [2, 0.30, 1]] : []
        Rectangle {
            required property var modelData
            x: -modelData[0] / 2
            y: modelData[2]
            width: root.width + modelData[0]
            height: root.height + modelData[0] / 2
            radius: root.radius + modelData[0] / 2
            color: Theme.alpha(Theme.shadow, modelData[1])
        }
    }
    Stepped {
        visible: root.shadow && Theme.pixel
        x: Theme.px * 3
        y: Theme.px * 3
        width: root.width
        height: root.height
        color: Theme.alpha(Theme.shadow, 0.6)
        step: root._step
    }

    // ---- outline, then fill
    Stepped {
        visible: root.border > 0
        anchors.fill: parent
        color: root.edgeColor
        radius: root.radius
        step: root._step
    }
    Stepped {
        id: fill
        anchors.fill: parent
        anchors.margins: root.border
        color: root.color
        radius: root._innerRadius
        step: root._step
    }

    // ---- bevel
    // smooth: a 1 px line under the top edge, shortened by the radius
    Rectangle {
        visible: !Theme.pixel && root.bevel !== "none"
        x: root.border + root._innerRadius * 0.6
        y: root.border
        width: Math.max(0, root.width - 2 * x)
        height: 1
        color: root.bevel === "raised" ? Theme.lip : Theme.alpha(Theme.shadow, 0.35)
    }
    // pixel: full bevel, light top/left and dark bottom/right (or reversed)
    Item {
        visible: Theme.pixel && root.bevel !== "none"
        anchors.fill: parent
        anchors.margins: root.border
        readonly property color hi: root.bevel === "raised" ? Theme.lip : Theme.alpha(Theme.shadow, 0.5)
        readonly property color lo: root.bevel === "raised" ? Theme.alpha(Theme.shadow, 0.5) : Theme.lip
        readonly property int s: root._step
        readonly property int p: Theme.px
        Rectangle { x: parent.s * 2; width: parent.width - parent.s * 4; height: parent.p; color: parent.hi }
        Rectangle { y: parent.s * 2; height: parent.height - parent.s * 4; width: parent.p; color: parent.hi }
        Rectangle { x: parent.s * 2; y: parent.height - parent.p; width: parent.width - parent.s * 4; height: parent.p; color: parent.lo }
        Rectangle { x: parent.width - parent.p; y: parent.s * 2; height: parent.height - parent.s * 4; width: parent.p; color: parent.lo }
    }

    Item {
        id: inner
        anchors.fill: parent
    }
}
