import QtQuick
import qs.config
import qs.services

// Tools and actions under the selected area.
//   first row: marks you can draw, colour, thickness
//   second row: what to do with the picture
Rectangle {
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

    color: Theme.surfaceContainer
    border.width: Theme.borderWidth
    border.color: Theme.outline
    implicitWidth: Math.max(tools.implicitWidth, actions.implicitWidth) + 20
    implicitHeight: column.implicitHeight + 20

    // Clicks on the bar never reach the canvas below.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onWheel: wheel => wheel.accepted = true
    }

    Column {
        id: column
        x: 10
        y: 10
        spacing: 8

        Row {
            id: tools
            spacing: 4

            Repeater {
                model: root.toolList

                ShotButton {
                    required property var modelData
                    text: modelData[1]
                    key: modelData[2]
                    selected: root.canvas.tool === modelData[0]
                    onClicked: root.canvas.setTool(modelData[0])
                }
            }

            Item { width: 8; height: 1 }

            // Colours from the palette.
            Repeater {
                model: root.canvas.colors

                Rectangle {
                    id: swatch
                    required property var modelData
                    required property int index
                    readonly property bool isSelected: Qt.colorEqual(root.canvas.ink, modelData)
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    height: 26
                    color: isSelected ? Theme.borderInactive : (swatchMouse.containsMouse ? Theme.hover : "transparent")
                    border.width: 1
                    border.color: isSelected ? Theme.fg : Theme.outline

                    Rectangle {
                        anchors.centerIn: parent
                        width: 14
                        height: 14
                        color: swatch.modelData
                        border.width: 1
                        border.color: Theme.outline
                    }
                    Rectangle {
                        visible: swatch.isSelected
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: Theme.activeUnderline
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

            Item { width: 8; height: 1 }

            ShotButton {
                text: Strings.t("Толщина ", "Size ") + root.canvas.sizeIndex
                key: "[ ]"
                onClicked: root.canvas.sizeIndex = root.canvas.sizeIndex % 3 + 1
            }
        }

        Row {
            id: actions
            spacing: 4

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
            ShotButton {
                text: Strings.t("Распознать текст", "Read text")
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

            Item { width: 8; height: 1 }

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
