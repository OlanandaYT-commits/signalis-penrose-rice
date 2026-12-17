import QtQuick
import qs.config

// Small drawings for the capture modes, made of plain shapes so they follow
// the look (round or pixel corners) and the palette. `active` turns the
// part that will be captured red.
Item {
    id: root

    property string kind: "region"
    property bool active: false
    readonly property color ink: active ? Theme.fg : Theme.fgVariant
    readonly property color mark: active ? Theme.primary : Theme.fgVariant
    readonly property real r: Theme.pixel ? 0 : 3

    implicitWidth: 44
    implicitHeight: 30

    // The screen: an outline with a stand.
    Rectangle {
        id: screen
        visible: ["region", "window", "screen", "last", "quick"].indexOf(root.kind) >= 0
        width: root.width
        height: root.height - 4
        radius: root.r
        color: root.kind === "screen" ? Theme.alpha(root.mark, 0.28) : "transparent"
        border.width: root.kind === "screen" ? 2 : 1
        border.color: root.kind === "screen" ? root.mark : root.ink
    }
    Rectangle {
        visible: screen.visible
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - 3
        width: 12
        height: 2
        radius: root.r ? 1 : 0
        color: root.ink
    }

    // region / last / quick: an area inside the screen
    Rectangle {
        visible: root.kind === "region" || root.kind === "last" || root.kind === "quick"
        x: 9; y: 6
        width: root.width - 20
        height: root.height - 16
        radius: root.r ? 2 : 0
        color: Theme.alpha(root.mark, 0.22)
        border.width: 2
        border.color: root.mark
    }
    // last: a return arrow over the area
    Text {
        textFormat: Text.PlainText
        visible: root.kind === "last"
        anchors.centerIn: screen
        text: "↺"
        color: root.ink
        font.family: Theme.fontSans
        font.pixelSize: 15
        font.weight: Font.DemiBold
    }
    // quick: straight to the clipboard, a small sheet in the corner
    Rectangle {
        visible: root.kind === "quick"
        x: root.width - 14; y: root.height - 18
        width: 12; height: 14
        radius: root.r ? 2 : 0
        color: Theme.panel
        border.width: 1
        border.color: root.ink
    }

    // window: a window with a title strip
    Rectangle {
        visible: root.kind === "window"
        x: 7; y: 5
        width: root.width - 16
        height: root.height - 14
        radius: root.r ? 2 : 0
        color: Theme.alpha(root.mark, 0.22)
        border.width: 2
        border.color: root.mark
        Rectangle {
            x: 2; y: 2
            width: parent.width - 4
            height: 3
            color: root.mark
        }
    }

    // text: a page with lines and "Aa"
    Item {
        visible: root.kind === "text"
        anchors.fill: parent
        Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            text: "Aa"
            color: root.mark
            font.family: Theme.fontSans
            font.pixelSize: 19
            font.weight: Font.DemiBold
        }
        Rectangle { x: 2; y: 2; width: 8; height: 2; color: root.ink }
        Rectangle { x: 2; y: 2; width: 2; height: 8; color: root.ink }
        Rectangle { x: root.width - 10; y: root.height - 4; width: 8; height: 2; color: root.ink }
        Rectangle { x: root.width - 4; y: root.height - 10; width: 2; height: 8; color: root.ink }
    }

    // qr: three finder squares and a few modules
    Item {
        visible: root.kind === "qr"
        width: 28; height: 28
        anchors.centerIn: parent
        Repeater {
            model: [[0, 0], [18, 0], [0, 18]]
            Rectangle {
                required property var modelData
                x: modelData[0]; y: modelData[1]
                width: 10; height: 10
                radius: root.r ? 2 : 0
                color: "transparent"
                border.width: 2
                border.color: root.ink
                Rectangle { anchors.centerIn: parent; width: 4; height: 4; color: root.mark }
            }
        }
        Repeater {
            model: [[13, 3], [13, 13], [18, 14], [23, 19], [14, 22], [20, 24]]
            Rectangle {
                required property var modelData
                x: modelData[0]; y: modelData[1]
                width: 3; height: 3
                color: root.ink
            }
        }
    }
}
