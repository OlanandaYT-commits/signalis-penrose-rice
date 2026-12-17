import QtQuick
import qs.config
import qs.ui

// Magnifier next to the pointer: the frozen picture, enlarged with hard
// pixel edges, a mark on the pixel under the pointer and its position.
Item {
    id: root

    property url source
    // Pointer in logical pixels.
    property real px: 0
    property real py: 0
    // Real pixels per logical pixel.
    property real ratio: 1
    // Size of the whole picture in logical pixels.
    property real areaW: 1
    property real areaH: 1
    // Logical pixels shown across the loupe.
    property int span: 15

    readonly property real zoom: box.width / span

    width: 148
    height: lens.height + caption.height + 6
    // Beside the pointer, flipped near the right and bottom edges.
    x: px + 24 + width > areaW ? px - 24 - width : px + 24
    y: py + 24 + height > areaH ? py - 24 - height : py + 24

    // A framed lens: a rounded panel with the square view set into it.
    Box {
        id: lens
        width: root.width
        height: root.width
        color: Theme.panel
        bevel: "raised"
        shadow: true
    }

    Rectangle {
        id: box
        x: 6
        y: 6
        width: root.width - 12
        height: root.width - 12
        color: Theme.surface
        border.width: 1
        border.color: Theme.edge
        clip: true

        Image {
            source: root.source
            width: root.areaW * root.zoom
            height: root.areaH * root.zoom
            x: box.width / 2 - root.px * root.zoom
            y: box.height / 2 - root.py * root.zoom
            smooth: false
            mipmap: false
            cache: true
            asynchronous: false
        }

        // Thin guides through the centre and the pixel under the pointer.
        Rectangle { x: box.width / 2 - 0.5; y: 1; width: 1; height: box.height / 2 - root.zoom / 2 - 1; color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.5) }
        Rectangle { x: box.width / 2 - 0.5; y: box.height / 2 + root.zoom / 2; width: 1; height: box.height / 2 - root.zoom / 2 - 1; color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.5) }
        Rectangle { x: 1; y: box.height / 2 - 0.5; width: box.width / 2 - root.zoom / 2 - 1; height: 1; color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.5) }
        Rectangle { x: box.width / 2 + root.zoom / 2; y: box.height / 2 - 0.5; width: box.width / 2 - root.zoom / 2 - 1; height: 1; color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.5) }
        Rectangle {
            x: box.width / 2 - root.zoom / 2
            y: box.height / 2 - root.zoom / 2
            width: root.zoom
            height: root.zoom
            color: "transparent"
            border.width: 1
            border.color: Theme.primary
        }
    }

    Box {
        id: caption
        anchors.top: lens.bottom
        anchors.topMargin: 6
        anchors.horizontalCenter: lens.horizontalCenter
        width: captionText.implicitWidth + 20
        height: captionText.implicitHeight + 8
        radius: Theme.pixel ? 0 : height / 2
        color: Theme.panel
        bevel: "raised"

        Text {
            textFormat: Text.PlainText
            id: captionText
            anchors.centerIn: parent
            text: Math.floor(root.px * root.ratio) + ", " + Math.floor(root.py * root.ratio)
            color: Theme.fg
            font.family: Theme.fontMono
            font.pixelSize: 11
        }
    }
}
