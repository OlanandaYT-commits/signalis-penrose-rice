import QtQuick
import qs.config
import qs.services
import qs.ui

// Tools and actions under the selected area, on a floating panel.
//   first row: marks you can draw (one group), colours, thickness
//   second row: the main action, then what else to do with the picture
// Groups sit in sunken wells so the bar reads as a few blocks, not a row
// of twenty boxes.
Box {
    id: root

    // The ShotCanvas this bar belongs to.
    required property Item canvas

    readonly property var toolList: [
        ["move", Strings.t("Выделение", "Select"), "V"],
        ["arrow", Strings.t("Стрелка", "Arrow"), "1"],
        ["rect", Strings.t("Рамка", "Box"), "2"],
        ["pen", Strings.t("Карандаш", "Pen"), "3"],
        ["marker", Strings.t("Маркер", "Marker"), "4"],
        ["text", Strings.t("Надпись", "Text"), "5"],
        ["step", Strings.t("Номер", "Number"), "6"],
        ["pixel", Strings.t("Размыть", "Pixelate"), "7"],
        ["redact", Strings.t("Закрасить", "Black out"), "8"]
    ]

    readonly property string doneLabel: {
        switch (Screenshot.afterCapture) {
        case "copy": return Strings.t("Скопировать", "Copy");
        case "save": return Strings.t("Сохранить", "Save");
        default: return Strings.t("Готово", "Done");
        }
    }

    color: Theme.panel
    bevel: "raised"
    shadow: true
    implicitWidth: Math.max(tools.implicitWidth, actions.implicitWidth) + 24
    implicitHeight: column.implicitHeight + 24

    // Clicks on the bar never reach the canvas below.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onWheel: wheel => wheel.accepted = true
    }

    Column {
        id: column
        x: 12
        y: 12
        spacing: 10

        Row {
            id: tools
            spacing: 10

            Segmented {
                compact: true
                model: root.toolList
                current: root.canvas.tool
                onPicked: value => root.canvas.setTool(value)
            }

            // Colours from the palette.
            Box {
                readonly property int pad: Theme.pixel ? Theme.px * 2 : 3
                width: swatches.implicitWidth + 2 * pad + 8
                height: 28 + 2 * pad
                color: Theme.well
                bevel: "sunken"
                border: Theme.pixel ? Theme.borderWidth : 0
                radius: Theme.radiusSmall + pad

                Row {
                    id: swatches
                    x: parent.pad + 4
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Repeater {
                        model: root.canvas.colors

                        Item {
                            id: swatch
                            required property var modelData
                            readonly property bool isSelected: Qt.colorEqual(root.canvas.ink, modelData)
                            width: 26
                            height: 28

                            // ring: the chosen colour
                            Stepped {
                                anchors.centerIn: parent
                                width: 24
                                height: 24
                                radius: 12
                                step: Theme.pixel ? 2 : 0
                                color: swatch.isSelected ? Theme.fg : swatchMouse.containsMouse ? Theme.hover : "transparent"
                            }
                            Stepped {
                                anchors.centerIn: parent
                                width: 20
                                height: 20
                                radius: 10
                                step: Theme.pixel ? 2 : 0
                                color: Theme.well
                            }
                            Stepped {
                                anchors.centerIn: parent
                                width: 16
                                height: 16
                                radius: 8
                                step: Theme.pixel ? 2 : 0
                                color: swatch.modelData
                            }
                            // second cue: a red dot under it
                            Rectangle {
                                visible: swatch.isSelected
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: parent.height - 2
                                width: 8
                                height: 2
                                color: Theme.primary
                            }
                            MouseArea {
                                id: swatchMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.canvas.ink = swatch.modelData
                            }
                        }
                    }
                }
            }

            Segmented {
                compact: true
                model: [[1, "S"], [2, "M"], [3, "L"]]
                current: root.canvas.sizeIndex
                onPicked: value => root.canvas.sizeIndex = value
            }
        }

        Row {
            id: actions
            spacing: 6

            ShotButton {
                text: root.doneLabel
                key: "Enter"
                accent: true
                onClicked: root.canvas.finish(Screenshot.afterCapture)
            }
            ShotButton {
                visible: Screenshot.afterCapture !== "copy"
                text: Strings.t("Скопировать", "Copy")
                key: "Ctrl+C"
                onClicked: root.canvas.finish("copy")
            }
            ShotButton {
                visible: Screenshot.afterCapture !== "save"
                text: Strings.t("Сохранить", "Save")
                key: "Ctrl+S"
                onClicked: root.canvas.finish("save")
            }

            Rectangle { width: 1; height: 20; anchors.verticalCenter: parent.verticalCenter; color: Theme.divider }

            ShotButton {
                text: Strings.t("Текст", "Text")
                key: "T"
                onClicked: root.canvas.finish("text")
            }
            ShotButton {
                text: Strings.t("QR-код", "QR code")
                key: "Q"
                onClicked: root.canvas.finish("qr")
            }
            ShotButton {
                text: Strings.t("Закрепить", "Pin")
                key: "P"
                onClicked: root.canvas.finish("pin")
            }

            Rectangle { width: 1; height: 20; anchors.verticalCenter: parent.verticalCenter; color: Theme.divider }

            ShotButton {
                text: Strings.t("Отменить", "Undo")
                key: "Ctrl+Z"
                visible: root.canvas.marks.length > 0
                onClicked: root.canvas.undo()
            }
            ShotButton {
                text: Strings.t("Выйти", "Close")
                key: "Esc"
                onClicked: Screenshot.cancel()
            }
        }
    }
}
