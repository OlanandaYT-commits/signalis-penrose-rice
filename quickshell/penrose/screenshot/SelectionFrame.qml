import QtQuick
import qs.config
import qs.ui

// The look of the selected area. Four looks, switched with Tab or in the
// screenshot menu; none of them moves on its own (no marching ants).
//   frame      light 1 px border with short red corners
//   corners    only corner brackets, lighter shade outside
//   crosshair  guide lines through the pointer, red 1 px border
//   marks      dashed border and printer's crop marks outside the corners
// The size readout is in real pixels of the picture.
Item {
    id: root

    property string look: "frame"
    property real rx: 0
    property real ry: 0
    property real rw: 0
    property real rh: 0
    // Real pixels per logical pixel, for the size readout.
    property real ratio: 1
    property bool showSize: true
    // Only frame the area: the shade around it is drawn by the canvas.
    readonly property color paper: Theme.fg
    readonly property color red: Theme.primary

    anchors.fill: parent

    // An L-shaped bracket at one corner: o px outside the area, t px thick.
    component Corner: Item {
        id: corner
        required property int index
        property real len: 16
        property real o: 3
        property real t: 2
        property color ink: root.red
        readonly property bool isRight: index === 1 || index === 2
        readonly property bool isBottom: index >= 2
        // Arms with round ends (square in the pixel look), so the bracket
        // reads as one soft stroke instead of two hard bars.
        Rectangle {
            x: corner.isRight ? root.rx + root.rw - corner.len : root.rx - corner.o
            y: corner.isBottom ? root.ry + root.rh + corner.o - corner.t : root.ry - corner.o
            width: corner.len + corner.o
            height: corner.t
            radius: Theme.pixel ? 0 : corner.t / 2
            color: corner.ink
        }
        Rectangle {
            x: corner.isRight ? root.rx + root.rw + corner.o - corner.t : root.rx - corner.o
            y: corner.isBottom ? root.ry + root.rh - corner.len : root.ry - corner.o
            width: corner.t
            height: corner.len + corner.o
            radius: Theme.pixel ? 0 : corner.t / 2
            color: corner.ink
        }
    }

    // ----- frame
    Item {
        visible: root.look === "frame"
        anchors.fill: parent

        Rectangle {
            x: root.rx - 1
            y: root.ry - 1
            width: root.rw + 2
            height: root.rh + 2
            color: "transparent"
            border.width: 1
            border.color: root.paper
        }
        Repeater {
            model: 4
            Corner {
                len: Math.min(18, root.rw / 2, root.rh / 2)
                o: 3
                t: 3
                ink: root.red
            }
        }
    }

    // ----- corners
    Item {
        visible: root.look === "corners"
        anchors.fill: parent

        Repeater {
            model: 4
            Corner {
                len: Math.min(24, root.rw / 2, root.rh / 2)
                o: 3
                t: 3
                ink: root.paper
            }
        }
    }

    // ----- crosshair (the guide lines are drawn by the canvas)
    Rectangle {
        visible: root.look === "crosshair"
        x: root.rx - 1
        y: root.ry - 1
        width: root.rw + 2
        height: root.rh + 2
        color: "transparent"
        border.width: 1
        border.color: root.red
    }

    // ----- crop marks
    Item {
        visible: root.look === "marks"
        anchors.fill: parent

        // Static dashed border: 6 on, 4 off.
        Repeater {
            model: root.look === "marks" ? Math.ceil(root.rw / 10) : 0
            Item {
                required property int index
                Rectangle { x: root.rx + parent.index * 10; y: root.ry - 1; width: Math.min(6, root.rx + root.rw - x); height: 1; color: root.paper }
                Rectangle { x: root.rx + parent.index * 10; y: root.ry + root.rh; width: Math.min(6, root.rx + root.rw - x); height: 1; color: root.paper }
            }
        }
        Repeater {
            model: root.look === "marks" ? Math.ceil(root.rh / 10) : 0
            Item {
                required property int index
                Rectangle { x: root.rx - 1; y: root.ry + parent.index * 10; width: 1; height: Math.min(6, root.ry + root.rh - y); color: root.paper }
                Rectangle { x: root.rx + root.rw; y: root.ry + parent.index * 10; width: 1; height: Math.min(6, root.ry + root.rh - y); color: root.paper }
            }
        }
        // Crop marks: short lines that continue each edge outside the corner.
        Repeater {
            model: 4
            Item {
                required property int index
                readonly property bool isRight: index === 1 || index === 2
                readonly property bool isBottom: index >= 2
                x: isRight ? root.rx + root.rw : root.rx
                y: isBottom ? root.ry + root.rh : root.ry

                Rectangle { x: parent.isRight ? 6 : -20; y: 0; width: 14; height: 1; color: root.red }
                Rectangle { x: 0; y: parent.isBottom ? 6 : -20; width: 1; height: 14; color: root.red }
            }
        }
        // Position of the top left corner, like a drawing's reference.
        Text {
            textFormat: Text.PlainText
            x: root.rx
            y: root.ry - height - 6
            visible: root.ry > height + 8
            text: Math.round(root.rx * root.ratio) + ", " + Math.round(root.ry * root.ratio)
            color: root.paper
            font.family: Theme.fontMono
            font.pixelSize: 11
            style: Text.Outline
            styleColor: Theme.surface
        }
    }

    // ----- size readout, under the bottom right corner (inside when no room)
    Box {
        id: size
        visible: root.showSize && root.rw >= 1 && root.rh >= 1
        readonly property bool below: root.ry + root.rh + height + 8 < root.height
        x: Math.max(0, Math.min(root.width - width, root.rx + root.rw - width))
        y: below ? root.ry + root.rh + 8 : root.ry + root.rh - height - 8
        width: sizeText.implicitWidth + 18
        height: sizeText.implicitHeight + 6
        radius: Theme.pixel ? 0 : height / 2
        color: Theme.panel
        bevel: "raised"

        Text {
            textFormat: Text.PlainText
            id: sizeText
            anchors.centerIn: parent
            text: Math.round(root.rw * root.ratio) + " × " + Math.round(root.rh * root.ratio)
            color: root.paper
            font.family: Theme.fontMono
            font.pixelSize: 12
        }
    }
}
