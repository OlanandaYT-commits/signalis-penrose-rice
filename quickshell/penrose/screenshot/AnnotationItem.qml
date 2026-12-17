import QtQuick
import QtQuick.Shapes
import qs.config

// One mark on a screenshot. Coordinates are logical pixels inside the
// selection. Shapes are vectors, so they stay sharp when the picture is
// grabbed at the screen's real (physical) size.
//   spec: { type, color, size, x1, y1, x2, y2, points, text, n }
//   type: arrow, rect, pen, marker, text, step, pixel, redact
Item {
    id: root

    property var spec: null
    // The frozen screen picture, for "pixel" (blurred by big pixels).
    property Item source: null
    // Where the selection starts on that picture.
    property real originX: 0
    property real originY: 0

    readonly property real bx0: spec ? Math.min(spec.x1, spec.x2) : 0
    readonly property real by0: spec ? Math.min(spec.y1, spec.y2) : 0
    readonly property real boxW: spec ? Math.abs(spec.x2 - spec.x1) : 0
    readonly property real boxH: spec ? Math.abs(spec.y2 - spec.y1) : 0

    anchors.fill: parent

    Loader {
        anchors.fill: parent
        active: root.spec !== null
        sourceComponent: {
            switch (root.spec?.type) {
            case "arrow": return arrow;
            case "rect": return box;
            case "pen": return pen;
            case "marker": return marker;
            case "text": return label;
            case "step": return step;
            case "pixel": return pixel;
            case "redact": return redact;
            default: return null;
            }
        }
    }

    Component {
        id: arrow

        Shape {
            id: arr
            readonly property real dx: root.spec.x2 - root.spec.x1
            readonly property real dy: root.spec.y2 - root.spec.y1
            readonly property real len: Math.max(1, Math.sqrt(dx * dx + dy * dy))
            readonly property real ux: dx / len
            readonly property real uy: dy / len
            readonly property real head: Math.min(len, Math.max(12, root.spec.size * 4.5))
            readonly property real half: head * 0.45
            // Base of the head, where the shaft ends.
            readonly property real bx: root.spec.x2 - ux * head
            readonly property real by: root.spec.y2 - uy * head

            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.spec.color
                strokeWidth: root.spec.size
                fillColor: "transparent"
                capStyle: ShapePath.FlatCap
                startX: root.spec.x1
                startY: root.spec.y1
                PathLine { x: arr.bx; y: arr.by }
            }
            ShapePath {
                strokeColor: "transparent"
                fillColor: root.spec.color
                startX: root.spec.x2
                startY: root.spec.y2
                PathLine { x: arr.bx - arr.uy * arr.half; y: arr.by + arr.ux * arr.half }
                PathLine { x: arr.bx + arr.uy * arr.half; y: arr.by - arr.ux * arr.half }
                PathLine { x: root.spec.x2; y: root.spec.y2 }
            }
        }
    }

    Component {
        id: box

        Item {
            Rectangle {
                x: root.bx0
                y: root.by0
                width: Math.max(1, root.boxW)
                height: Math.max(1, root.boxH)
                color: "transparent"
                border.width: root.spec.size
                border.color: root.spec.color
            }
        }
    }

    Component {
        id: pen

        Shape {
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.spec.color
                strokeWidth: root.spec.size
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathPolyline { path: root.spec.points }
            }
        }
    }

    Component {
        id: marker

        Item {
            // A see-through highlighter block, like a marker pen over text.
            Rectangle {
                x: root.bx0
                y: root.by0
                width: Math.max(1, root.boxW)
                height: Math.max(1, root.boxH)
                color: Qt.rgba(root.spec.color.r, root.spec.color.g, root.spec.color.b, 0.38)
            }
        }
    }

    Component {
        id: label

        Item {
            Text {
                x: root.spec.x1
                y: root.spec.y1
                text: root.spec.text
                textFormat: Text.PlainText
                color: root.spec.color
                font.family: Theme.fontSans
                font.pixelSize: 12 + root.spec.size * 3
                font.weight: Font.DemiBold
                // A dark edge keeps light text readable on any background.
                style: Text.Outline
                styleColor: root.spec.color.hslLightness > 0.5 ? Theme.surface : Theme.fg
            }
        }
    }

    Component {
        id: step

        Item {
            Rectangle {
                readonly property real d: 18 + root.spec.size * 3
                x: root.spec.x1 - d / 2
                y: root.spec.y1 - d / 2
                width: d
                height: d
                radius: d / 2
                color: root.spec.color
                border.width: 1
                border.color: Theme.surface

                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    text: String(root.spec.n)
                    // Text on red (and on any light colour) is always dark.
                    color: root.spec.color.hslLightness > 0.35 ? Theme.surface : Theme.fg
                    font.family: Theme.fontSans
                    font.pixelSize: parent.d * 0.55
                    font.weight: Font.Bold
                }
            }
        }
    }

    Component {
        id: pixel

        Item {
            // Big pixels: the part of the picture, drawn at 1/12 size and
            // stretched back without smoothing.
            ShaderEffectSource {
                x: root.bx0
                y: root.by0
                width: Math.max(1, root.boxW)
                height: Math.max(1, root.boxH)
                sourceItem: root.source
                sourceRect: Qt.rect(root.originX + root.bx0, root.originY + root.by0, Math.max(1, root.boxW), Math.max(1, root.boxH))
                textureSize: Qt.size(Math.max(1, Math.round(root.boxW / 12)), Math.max(1, Math.round(root.boxH / 12)))
                smooth: false
                live: true
                hideSource: false
            }
        }
    }

    Component {
        id: redact

        Item {
            Rectangle {
                x: root.bx0
                y: root.by0
                width: Math.max(1, root.boxW)
                height: Math.max(1, root.boxH)
                color: Theme.surface
            }
        }
    }
}
