import QtQuick
import qs.config

// A filled shape with round corners (smooth look) or two-step pixel
// corners (pixel look). Three rectangles make the stepped outline, so it
// needs no Shape and stays sharp at any scale.
Item {
    id: root

    property color color: Theme.panel
    property real radius: Theme.radius
    property int step: Theme.cornerStep

    Rectangle {
        visible: root.step === 0
        anchors.fill: parent
        radius: Math.min(root.radius, root.width / 2, root.height / 2)
        color: root.color
    }

    // pixel corners: |  ##########  |   rows 0..step
    //                | ############ |   rows step..2*step
    //                |##############|   the rest
    Rectangle {
        visible: root.step > 0
        x: root.step * 2
        width: Math.max(0, root.width - root.step * 4)
        height: root.height
        color: root.color
    }
    Rectangle {
        visible: root.step > 0
        x: root.step
        y: root.step
        width: Math.max(0, root.width - root.step * 2)
        height: Math.max(0, root.height - root.step * 2)
        color: root.color
    }
    Rectangle {
        visible: root.step > 0
        y: root.step * 2
        width: root.width
        height: Math.max(0, root.height - root.step * 4)
        color: root.color
    }
}
