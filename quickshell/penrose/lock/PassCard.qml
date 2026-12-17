import QtQuick
import Quickshell
import qs.config

// The lock screen card, drawn as an access pass: a dark frame with cut
// corners, a photo window on the left and a grey plate with a large name,
// a short status line, ruled lines and decorative marks (tribar logo,
// stripes). Inspired by the layout of the passes in SIGNALIS; nothing is
// copied, all shapes and words are our own. Static: nothing moves or blinks.
Item {
    id: root

    // Big line, printed in capitals (login name or a character name).
    property string name: ""
    // Second line, capitals; empty hides it.
    property string role: ""
    // [label, value] rows under the rules.
    property var lines: []
    // Short tag on the frame, bottom right.
    property string tag: ""
    // Picture for the photo window; initials are shown when it is missing.
    property string avatar: ""
    property string initials: ""
    property string code: "PENROSE-512"
    property string stamp: ""
    // Pixel look: stepped corners, hard edges, no font smoothing.
    property bool pixel: false

    readonly property color frameColor: Theme.outline
    readonly property color plateColor: Theme.fgVariant
    readonly property color ink: Theme.surface
    readonly property color inkMuted: Theme.outline
    readonly property color mark: Theme.fg

    readonly property int band: 18        // frame width at the top and sides
    readonly property int footer: 44      // frame height at the bottom
    readonly property int photoWidth: 176
    readonly property int textRender: pixel ? Text.NativeRendering : Text.QtRendering

    implicitWidth: 760
    implicitHeight: 324

    ChamferBox {
        anchors.fill: parent
        color: root.frameColor
        cut: 24
        pixel: root.pixel
        steps: 4
    }

    // Small crosses on the frame, like registration marks.
    Repeater {
        model: [
            [root.band + root.photoWidth + 6, 5],
            [root.width - 15, 5 + 30],
            [5, root.height - 15 - 30],
            [root.band + root.photoWidth + 6, root.height - 15]
        ]

        Item {
            required property var modelData
            x: modelData[0] - 5
            y: modelData[1]
            width: 11
            height: 11

            Rectangle { x: 5; width: 1; height: 11; color: root.mark; antialiasing: false }
            Rectangle { y: 5; width: 11; height: 1; color: root.mark; antialiasing: false }
        }
    }

    // Photo window.
    Rectangle {
        id: photo
        x: root.band
        y: root.band
        width: root.photoWidth
        height: root.height - root.band - root.footer
        color: root.ink
        border.width: 2
        border.color: Theme.hover
        antialiasing: false
        clip: true

        Image {
            id: avatarImage
            anchors.fill: parent
            anchors.margins: 2
            source: root.avatar !== "" ? "file://" + root.avatar : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: !root.pixel
        }

        // Drawn silhouette when there is no picture: head and shoulders
        // from plain shapes, so no portrait art is shipped.
        Item {
            anchors.fill: parent
            visible: avatarImage.status !== Image.Ready

            ChamferBox {
                id: shoulders
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 2
                width: parent.width - 28
                height: parent.height * 0.3
                color: Theme.hover
                cut: 30
                tl: true
                tr: true
                br: false
                pixel: root.pixel
                steps: 5
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: shoulders.top
                width: 30
                height: 18
                color: Theme.hover
                antialiasing: false
            }
            ChamferBox {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: shoulders.top
                anchors.bottomMargin: 14
                width: 84
                height: 100
                color: Theme.hover
                cut: root.pixel ? 22 : 30
                tl: true
                tr: true
                br: true
                bl: true
                pixel: root.pixel
                steps: 4
            }
            Text {
                textFormat: Text.PlainText
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 8
                text: root.initials
                color: Theme.fgFaint
                font.family: Theme.displayFont(text)
                font.pixelSize: 16
                font.weight: Font.Bold
                renderType: root.textRender
            }
        }
    }

    // Code under the photo, on the frame.
    Text {
        textFormat: Text.PlainText
        x: root.band
        anchors.verticalCenter: footerLine.verticalCenter
        text: root.code
        color: root.mark
        font.family: Theme.fontMono
        font.pixelSize: 11
        font.letterSpacing: 1
        renderType: root.textRender
    }

    Item {
        id: footerLine
        y: root.height - root.footer
        width: root.width
        height: root.footer
    }

    // Tag, bottom right.
    Text {
        textFormat: Text.PlainText
        anchors.right: parent.right
        anchors.rightMargin: 40
        anchors.verticalCenter: footerLine.verticalCenter
        text: root.tag
        color: root.mark
        font.family: Theme.displayFont(text)
        font.pixelSize: 26
        font.weight: Font.Bold
        font.letterSpacing: 2
        renderType: root.textRender
    }

    // Short dashes on the bottom frame, between photo and tag.
    Row {
        x: root.band + root.photoWidth + 22
        anchors.verticalCenter: footerLine.verticalCenter
        spacing: 4

        Repeater {
            model: [18, 6, 6, 30, 6]

            Rectangle {
                required property int modelData
                width: modelData
                height: 3
                color: root.mark
                opacity: 0.7
                antialiasing: false
            }
        }
    }

    // The grey plate.
    ChamferBox {
        id: plate
        x: photo.x + photo.width + 12
        y: root.band
        width: root.width - x - root.band
        height: photo.height
        color: root.plateColor
        cut: 16
        tl: false
        tr: true
        br: false
        pixel: root.pixel
        steps: 3
    }

    Item {
        id: plateContent
        x: plate.x + 20
        y: plate.y + 16
        width: plate.width - 40
        height: plate.height - 32

        // Header bar with a separate tick at its end.
        Rectangle {
            id: bar
            width: parent.width * 0.62
            height: 9
            color: root.ink
            antialiasing: false
        }
        Rectangle {
            anchors.left: bar.right
            anchors.leftMargin: 6
            anchors.bottom: bar.bottom
            width: 4
            height: 15
            color: root.ink
            antialiasing: false
        }

        Text {
            textFormat: Text.PlainText
            id: nameText
            y: bar.height + 8
            width: parent.width - 4
            text: root.name
            color: root.ink
            font.family: Theme.displayFont(text)
            font.pixelSize: 46
            font.weight: Font.Bold
            font.capitalization: Font.AllUppercase
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 26
            elide: Text.ElideRight
            renderType: root.textRender
        }

        Text {
            textFormat: Text.PlainText
            id: roleText
            anchors.top: nameText.bottom
            anchors.topMargin: -8
            visible: text !== ""
            height: visible ? implicitHeight : 0
            text: root.role
            color: root.ink
            font.family: Theme.displayFont(text)
            font.pixelSize: 24
            font.weight: Font.DemiBold
            font.capitalization: Font.AllUppercase
            renderType: root.textRender
        }

        // Double rule.
        Column {
            id: rules
            anchors.top: roleText.bottom
            anchors.topMargin: 8
            width: parent.width
            spacing: 3

            Rectangle { width: parent.width; height: 3; color: root.inkMuted; antialiasing: false }
            Rectangle { width: parent.width; height: 1; color: root.inkMuted; antialiasing: false }
        }

        Column {
            anchors.top: rules.bottom
            anchors.topMargin: 10
            spacing: 2

            Repeater {
                model: root.lines

                Row {
                    required property var modelData
                    spacing: 10

                    Text {
                        textFormat: Text.PlainText
                        text: parent.modelData[0]
                        color: root.inkMuted
                        font.family: Theme.displayFont(text)
                        font.pixelSize: 19
                        font.weight: Font.DemiBold
                        renderType: root.textRender
                    }
                    Text {
                        textFormat: Text.PlainText
                        text: parent.modelData[1]
                        color: root.ink
                        font.family: Theme.displayFont(text)
                        font.pixelSize: 19
                        font.weight: Font.DemiBold
                        renderType: root.textRender
                    }
                }
            }
        }

        // Bottom row: dot glyphs, tribar, stripes.
        Grid {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
            columns: 5
            spacing: 3

            Repeater {
                model: [1, 1, 0, 1, 1, 1, 0, 1, 1, 0]

                Rectangle {
                    required property int modelData
                    width: 6
                    height: 6
                    color: root.ink
                    opacity: modelData ? 1 : 0.25
                    antialiasing: false
                }
            }
        }

        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            source: Qt.resolvedUrl("../assets/penrose-logo-paper.svg")
            sourceSize.height: 30
            height: 30
            fillMode: Image.PreserveAspectFit
            smooth: !root.pixel
        }

        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 6

            Barcode {
                width: 120
                barHeight: 16
                count: 34
                seed: root.code
                color: root.ink
            }

            // Small corner triangle.
            ChamferBox {
                anchors.bottom: parent.bottom
                width: 12
                height: 12
                color: root.ink
                cut: 12
                tl: true
                br: false
                pixel: root.pixel
                steps: 3
            }
        }
    }

    // Rubber stamp over the photo. Static, the only red on this screen.
    Rectangle {
        visible: root.stamp !== ""
        x: photo.x + 10
        y: photo.y + photo.height - 58
        rotation: root.pixel ? 0 : -10
        width: stampText.implicitWidth + 18
        height: stampText.implicitHeight + 6
        color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.85)
        border.width: 3
        border.color: Theme.primary
        antialiasing: !root.pixel

        Text {
            textFormat: Text.PlainText
            id: stampText
            anchors.centerIn: parent
            text: root.stamp
            color: Theme.primary
            font.family: Theme.displayFont(text)
            font.pixelSize: 15
            font.weight: Font.Bold
            font.capitalization: Font.AllUppercase
            renderType: root.textRender
        }
    }
}
