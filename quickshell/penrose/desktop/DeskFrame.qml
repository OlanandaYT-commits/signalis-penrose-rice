import QtQuick
import qs.config
import qs.ui

// The frame every desktop widget sits in: a quiet card with a thin title
// strip. Hold the strip and drag to move the widget. Nothing blinks.
Item {
    id: root

    property string title: ""
    property bool movable: true
    // Pressed on the strip: the layer moves the widget.
    signal dragStarted(real x, real y)
    signal dragMoved(real x, real y)
    signal dragEnded()

    default property alias content: body.data
    property real bodyWidth: 200
    property real bodyHeight: 80

    readonly property int stripHeight: 22
    implicitWidth: bodyWidth + 2 * pad
    implicitHeight: stripHeight + bodyHeight + pad
    readonly property int pad: 12

    Box {
        anchors.fill: parent
        color: Theme.panel
        bevel: "raised"
        shadow: true
        radius: Theme.radius
    }

    Item {
        id: strip
        width: parent.width
        height: root.stripHeight

        Rectangle {
            x: root.pad
            y: (parent.height - height) / 2
            width: 3
            height: 10
            color: Theme.primary
        }
        Text {
            x: root.pad + 10
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - root.pad * 2 - 10
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: root.title
            color: Theme.textMuted
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSizeSmall
        }
        MouseArea {
            anchors.fill: parent
            enabled: root.movable
            hoverEnabled: true
            cursorShape: root.movable ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.ArrowCursor
            onPressed: mouse => root.dragStarted(mouse.x, mouse.y)
            onPositionChanged: mouse => {
                if (pressed)
                    root.dragMoved(mouse.x, mouse.y);
            }
            onReleased: root.dragEnded()
        }
    }

    Item {
        id: body
        x: root.pad
        y: root.stripHeight
        width: root.bodyWidth
        height: root.bodyHeight
    }
}
