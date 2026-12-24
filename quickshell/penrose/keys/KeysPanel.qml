import QtQuick
import qs.config
import qs.services
import qs.bar
import qs.ui

// The cheatsheet card: layer tabs, the drawn keyboard and the list of
// binds in the chosen layer. Keys with a bind in this layer are drawn in
// full colour; the pointed key gets the selection marks (red underline,
// a lighter face, bold), and its rows in the list get the red mark.
// Bound keys are raised keycaps; unbound ones are flat outlines.
Box {
    id: root

    signal closeRequested()

    readonly property var layers: ["Mod", "Mod+Shift", "Mod+Ctrl", "Mod+Alt", ""]
    property int layerIndex: 0
    readonly property string currentLayer: layers[layerIndex]
    property string pointed: ""
    // Room on the screen; a longer list of binds scrolls inside it.
    property real maxHeight: 100000
    readonly property bool overflowing: flick.contentHeight > flick.height

    onLayerIndexChanged: flick.contentY = 0

    readonly property var layerBinds: KeyBinds.binds.filter(b => root.currentLayer === "" ? !root.layers.slice(0, 4).includes(b.layer) : b.layer === root.currentLayer)

    function layerName(i) {
        if (i === 4)
            return Strings.ru ? "Остальные" : "Other";
        return layers[i].replace("Ctrl", "Ctrl").split("+").join(" + ");
    }

    function bound(niriKey) {
        return root.layerBinds.some(b => b.key.toLowerCase() === niriKey.toLowerCase());
    }

    // Drawn keys: [label, niri key name, width in units].
    readonly property var rows: [
        [["Esc", "Escape", 1], ["F1", "F1", 1], ["F2", "F2", 1], ["F3", "F3", 1], ["F4", "F4", 1], ["F5", "F5", 1], ["F6", "F6", 1], ["F7", "F7", 1], ["F8", "F8", 1], ["F9", "F9", 1], ["F10", "F10", 1], ["F11", "F11", 1], ["F12", "F12", 1], ["Print", "Print", 2]],
        [["`", "Grave", 1], ["1", "1", 1], ["2", "2", 1], ["3", "3", 1], ["4", "4", 1], ["5", "5", 1], ["6", "6", 1], ["7", "7", 1], ["8", "8", 1], ["9", "9", 1], ["0", "0", 1], ["-", "Minus", 1], ["=", "Equal", 1], ["Backspace", "BackSpace", 2]],
        [["Tab", "Tab", 1.5], ["Q", "Q", 1], ["W", "W", 1], ["E", "E", 1], ["R", "R", 1], ["T", "T", 1], ["Y", "Y", 1], ["U", "U", 1], ["I", "I", 1], ["O", "O", 1], ["P", "P", 1], ["[", "BracketLeft", 1], ["]", "BracketRight", 1], ["\\", "Backslash", 1.5]],
        [["Caps", "Caps_Lock", 1.75], ["A", "A", 1], ["S", "S", 1], ["D", "D", 1], ["F", "F", 1], ["G", "G", 1], ["H", "H", 1], ["J", "J", 1], ["K", "K", 1], ["L", "L", 1], [";", "Semicolon", 1], ["'", "Apostrophe", 1], ["Enter", "Return", 2.25]],
        [["Shift", "Shift_L", 2.25], ["Z", "Z", 1], ["X", "X", 1], ["C", "C", 1], ["V", "V", 1], ["B", "B", 1], ["N", "N", 1], ["M", "M", 1], [",", "Comma", 1], [".", "Period", 1], ["/", "Slash", 1], ["↑", "Up", 1], ["Shift", "Shift_R", 1.75]],
        [["Ctrl", "Control_L", 1.5], ["Super", "Super_L", 1.25], ["Alt", "Alt_L", 1.25], ["Space", "Space", 6], ["Alt", "Alt_R", 1.25], ["←", "Left", 1], ["↓", "Down", 1], ["→", "Right", 1.75]]
    ]
    readonly property int unit: 54
    readonly property int gap: 4

    width: 15 * unit + 14 * gap + 48
    height: column.implicitHeight + 24
    color: Theme.panel
    bevel: "raised"
    shadow: true

    focus: true
    Component.onCompleted: forceActiveFocus()

    function scrollBy(dy) {
        flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, flick.contentY + dy));
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            closeRequested();
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab) {
            layerIndex = (layerIndex + 1) % layers.length;
        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) {
            layerIndex = (layerIndex - 1 + layers.length) % layers.length;
        } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_5) {
            layerIndex = event.key - Qt.Key_1;
        } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
            scrollBy(event.key === Qt.Key_Down ? 36 : -36);
            event.accepted = true;
            return;
        } else if (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp) {
            scrollBy(event.key === Qt.Key_PageDown ? flick.height : -flick.height);
            event.accepted = true;
            return;
        } else {
            return;
        }
        pointed = "";
        event.accepted = true;
    }

    Column {
        id: column
        x: 24
        width: parent.width - 48
        spacing: 18

        // Title and layer tabs.
        Item {
            id: header
            width: parent.width
            height: 52

            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: Strings.keysTitle
                color: Theme.fg
                font.family: Theme.fontSans
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }

            Row {
                anchors.right: parent.right
                height: parent.height

                Repeater {
                    model: root.layers.length

                    Item {
                        id: tab
                        required property int index
                        readonly property bool active: root.layerIndex === index
                        width: tabText.implicitWidth + 24
                        height: parent.height

                        Text {
                            textFormat: Text.PlainText
                            id: tabText
                            anchors.centerIn: parent
                            text: root.layerName(tab.index)
                            color: tab.active ? Theme.fg : Theme.fgVariant
                            font.family: Theme.fontSans
                            font.pixelSize: 14
                            font.weight: tab.active ? Font.DemiBold : Font.Normal
                        }

                        Rectangle {
                            visible: tab.active
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 6
                            anchors.rightMargin: 6
                            height: Theme.activeUnderline
                            color: Theme.primary
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.layerIndex = tab.index;
                                root.pointed = "";
                            }
                        }
                    }
                }
            }
        }

        // The keyboard.
        Column {
            id: keyboard
            spacing: root.gap

            Repeater {
                model: root.rows

                Row {
                    id: keyRow
                    required property var modelData
                    spacing: root.gap

                    Repeater {
                        model: keyRow.modelData

                        Box {
                            id: key
                            required property var modelData
                            readonly property string niriKey: modelData[1]
                            readonly property bool isBound: root.bound(niriKey)
                            readonly property bool isPointed: root.pointed === niriKey

                            width: modelData[2] * root.unit + (modelData[2] - 1) * root.gap
                            height: 46
                            radius: Theme.radiusSmall
                            bevel: isBound ? "raised" : "none"
                            color: isPointed ? Theme.faceSelected : (isBound ? Theme.face : Theme.panel)
                            edgeColor: isBound ? Theme.edge : Theme.hover

                            Text {
                                textFormat: Text.PlainText
                                anchors.centerIn: parent
                                text: key.modelData[0]
                                color: key.isBound ? Theme.fg : Theme.fgFaint
                                font.family: Theme.fontMono
                                font.pixelSize: 13
                                font.weight: key.isPointed ? Font.DemiBold : Font.Normal
                            }

                            Stepped {
                                visible: key.isPointed
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 5
                                width: Math.min(24, parent.width - 12)
                                height: Theme.selectedStripe
                                radius: 1.5
                                step: 0
                                color: Theme.primary
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: root.pointed = key.niriKey
                            }
                        }
                    }
                }
            }
        }

        // Bind list in two columns; whole rows only, the rest scrolls.
        Item {
            width: parent.width
            height: flick.height

            Flickable {
                id: flick
                readonly property real room: root.maxHeight - header.height - keyboard.height - footer.height - 3 * column.spacing - 24
                width: parent.width
                height: Math.min(list.implicitHeight, Math.max(2, Math.floor(room / 36)) * 36)
                contentWidth: width
                contentHeight: list.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Grid {
                    id: list
                    width: flick.width
                    columns: 2
                    columnSpacing: 24
                    rowSpacing: 0

                    Repeater {
                        model: root.layerBinds

                        Rectangle {
                            id: bindRow
                            required property var modelData
                            readonly property bool isPointed: root.pointed !== "" && modelData.key.toLowerCase() === root.pointed.toLowerCase()

                            width: (list.width - list.columnSpacing) / 2
                            required property int index
                            height: 36
                            radius: Theme.radiusSmall
                            color: isPointed ? Theme.hover : "transparent"

                            Rectangle {
                                visible: bindRow.isPointed
                                x: 4
                                anchors.verticalCenter: parent.verticalCenter
                                width: Theme.pixel ? Theme.px * 2 : 3
                                height: 18
                                radius: Theme.pixel ? 0 : 1.5
                                color: Theme.primary
                            }

                            Text {
                                textFormat: Text.PlainText
                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - combo.width - 36
                                elide: Text.ElideRight
                                text: bindRow.modelData.title
                                color: Theme.fg
                                font.family: Theme.fontSans
                                font.pixelSize: 14
                                font.weight: bindRow.isPointed ? Font.DemiBold : Font.Normal
                            }

                            Row {
                                id: combo
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 3

                                Repeater {
                                    model: bindRow.modelData.mods.concat([bindRow.modelData.key])
                                    Keycap {
                                        required property string modelData
                                        text: modelData
                                    }
                                }
                            }

                            Rectangle {
                                anchors.bottom: parent.bottom
                                x: 0
                                width: parent.width
                                height: 1
                                color: Theme.hover
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: root.pointed = bindRow.modelData.key
                            }
                        }
                    }
                }
            }

            // Position mark beside the list when it does not fit.
            Rectangle {
                visible: root.overflowing
                x: parent.width + 9
                y: flick.visibleArea.yPosition * flick.height
                width: 3
                height: flick.visibleArea.heightRatio * flick.height
                radius: Theme.pixel ? 0 : 1.5
                color: Theme.edge
            }
        }

        // Footer.
        Row {
            id: footer
            spacing: 28

            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: Strings.keysSource + " · " + KeyBinds.binds.length
                color: Theme.fgFaint
                font.family: Theme.fontSans
                font.pixelSize: 13
            }

            Row {
                spacing: 8
                Keycap { anchors.verticalCenter: parent.verticalCenter; text: "← →" }
                Text {
                    textFormat: Text.PlainText
                    anchors.verticalCenter: parent.verticalCenter
                    text: Strings.ru ? "Слой" : "Layer"
                    color: Theme.fgVariant
                    font.family: Theme.fontSans
                    font.pixelSize: 13
                }
            }

            Row {
                visible: root.overflowing
                spacing: 8
                Keycap { anchors.verticalCenter: parent.verticalCenter; text: "↑ ↓" }
                Text {
                    textFormat: Text.PlainText
                    anchors.verticalCenter: parent.verticalCenter
                    text: Strings.ru ? "Прокрутка" : "Scroll"
                    color: Theme.fgVariant
                    font.family: Theme.fontSans
                    font.pixelSize: 13
                }
            }

            Row {
                spacing: 8
                Keycap { anchors.verticalCenter: parent.verticalCenter; text: "Esc" }
                Text {
                    textFormat: Text.PlainText
                    anchors.verticalCenter: parent.verticalCenter
                    text: Strings.hintClose
                    color: Theme.fgVariant
                    font.family: Theme.fontSans
                    font.pixelSize: 13
                }
            }
        }
    }
}
