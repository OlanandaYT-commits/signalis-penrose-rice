import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.bar
import qs.config
import qs.popups
import qs.services
import qs.ui

// Screenshot menu: what to capture, the delay, the look of the selection
// and what Enter does. Opens with `qs -c penrose ipc call shot menu`.
PanelWindow {
    id: window

    screen: {
        const ws = Niri.workspaces.find(w => w.is_focused);
        const name = ws ? ws.output : "";
        return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
    }
    color: "transparent"
    WlrLayershell.namespace: "penrose-screenshot-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    readonly property var captures: [
        ["region", Strings.t("Область или окно", "Area or window"), "Mod+Shift+Print"],
        ["window", Strings.t("Окно", "Window"), ""],
        ["screen", Strings.t("Весь экран", "Whole screen"), ""],
        ["quick", Strings.t("Быстро: область сразу в буфер", "Quick: area straight to clipboard"), ""],
        ["text", Strings.t("Распознать текст", "Read text"), "Mod+Ctrl+Print"],
        ["qr", Strings.t("Прочитать QR-код", "Read QR code"), "Mod+Alt+Print"],
        ["last", Strings.t("Та же область, что в прошлый раз", "Same area as last time"), ""]
    ]
    property int selectedRow: 0

    function run(row) {
        const mode = captures[row][0];
        // Mode keys that take no delay still start at once.
        Screenshot.start(mode, ["region", "window", "screen"].indexOf(mode) >= 0 ? Screenshot.delay : 0);
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.65)

        MouseArea {
            anchors.fill: parent
            onClicked: Screenshot.menuOpen = false
        }
    }

    Panel {
        id: card
        width: Math.min(640, window.width - 40)
        height: body.y + body.implicitHeight + footer.height + 18
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(Theme.barHeight + 20, (window.height - height) / 3)
        title: Strings.t("Снимок экрана", "Screenshot")
        note: Strings.t("Ножницы Penrose", "Penrose snipping")
        focus: true

        Keys.onEscapePressed: Screenshot.menuOpen = false
        Keys.onUpPressed: window.selectedRow = window.selectedRow <= 3 ? 0 : window.selectedRow - 1
        Keys.onDownPressed: window.selectedRow = window.selectedRow < 3 ? 3 : Math.min(window.captures.length - 1, window.selectedRow + 1)
        Keys.onLeftPressed: if (window.selectedRow > 0 && window.selectedRow < 3) window.selectedRow--
        Keys.onRightPressed: if (window.selectedRow < 2) window.selectedRow++
        Keys.onReturnPressed: window.run(window.selectedRow)
        Keys.onEnterPressed: window.run(window.selectedRow)
        Keys.onPressed: event => {
            event.accepted = true;
            if (event.key === Qt.Key_Tab)
                Screenshot.nextFrameStyle();
            else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_7)
                window.run(event.key - Qt.Key_1);
            else
                event.accepted = false;
        }

        MouseArea {
            anchors.fill: parent
            z: -1
        }

        Column {
            id: body
            x: 18
            y: card.contentY + 16
            width: card.width - 36
            spacing: 16

            // The three main ways, as big tiles.
            Row {
                width: parent.width
                spacing: 8

                Repeater {
                    model: 3

                    Box {
                        id: tile
                        required property int index
                        readonly property var entry: window.captures[index]
                        readonly property bool isSelected: index === window.selectedRow
                        width: (body.width - 16) / 3
                        height: 104
                        radius: Theme.radius
                        border: Theme.pixel || isSelected ? Theme.borderWidth : 0
                        edgeColor: isSelected ? Theme.mix(Theme.outline, Theme.fg, 0.25) : Theme.edge
                        bevel: tileMouse.pressed ? "sunken" : "raised"
                        color: isSelected ? Theme.faceSelected : tileMouse.containsMouse ? Theme.faceHover : Theme.face

                        ShotGlyph {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 16
                            kind: tile.entry[0]
                            active: tile.isSelected
                        }
                        Text {
                            textFormat: Text.PlainText
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 56
                            width: parent.width - 16
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: tile.entry[1]
                            color: tile.isSelected ? Theme.fg : Theme.fgVariant
                            font.family: Theme.fontSans
                            font.pixelSize: 14
                            font.weight: tile.isSelected ? Font.DemiBold : Font.Normal
                        }
                        Text {
                            textFormat: Text.PlainText
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 78
                            text: tile.entry[2] !== "" ? tile.entry[2] : String(tile.index + 1)
                            color: Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                        }
                        // current: a red underline inside the tile
                        Stepped {
                            visible: tile.isSelected
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: parent.height - 7
                            width: 28
                            height: 3
                            radius: 1.5
                            step: 0
                            color: Theme.primary
                        }
                        MouseArea {
                            id: tileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: window.run(tile.index)
                        }
                    }
                }
            }

            // The other ways, as a list.
            Column {
                width: parent.width
                spacing: 2

                Repeater {
                    model: window.captures.length - 3

                    Box {
                        id: row
                        required property int index
                        readonly property int rowIndex: index + 3
                        readonly property var entry: window.captures[rowIndex]
                        readonly property bool isSelected: rowIndex === window.selectedRow
                        width: parent.width
                        height: 42
                        radius: Theme.radiusSmall
                        border: Theme.pixel && isSelected ? Theme.borderWidth : 0
                        bevel: isSelected ? "raised" : "none"
                        color: isSelected ? Theme.faceSelected : rowMouse.containsMouse ? Theme.faceHover : Theme.panel

                        Stepped {
                            visible: row.isSelected
                            x: Theme.pixel ? Theme.px * 2 : 5
                            anchors.verticalCenter: parent.verticalCenter
                            width: Theme.pixel ? Theme.px * 2 : 3
                            height: 20
                            radius: 1.5
                            step: 0
                            color: Theme.primary
                        }
                        ShotGlyph {
                            x: 16
                            anchors.verticalCenter: parent.verticalCenter
                            width: 34
                            height: 24
                            kind: row.entry[0]
                            active: row.isSelected
                        }
                        Text {
                            textFormat: Text.PlainText
                            x: 64
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 64 - keyHint.width - 30
                            elide: Text.ElideRight
                            text: row.entry[1]
                            color: row.isSelected ? Theme.fg : Theme.fgVariant
                            font.family: Theme.fontSans
                            font.pixelSize: 14
                            font.weight: row.isSelected ? Font.DemiBold : Font.Normal
                        }
                        Row {
                            id: keyHint
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8
                            Text {
                                textFormat: Text.PlainText
                                anchors.verticalCenter: parent.verticalCenter
                                text: row.entry[2]
                                color: Theme.textMuted
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                            }
                            Keycap {
                                anchors.verticalCenter: parent.verticalCenter
                                text: String(row.rowIndex + 1)
                                textColor: Theme.fgVariant
                            }
                        }
                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: window.run(row.rowIndex)
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.divider
            }

            // Settings: label on the left, choices on the right.
            Grid {
                columns: 2
                columnSpacing: 14
                rowSpacing: 10
                verticalItemAlignment: Grid.AlignVCenter

                Text {
                    textFormat: Text.PlainText
                    width: 96
                    text: Strings.t("Задержка", "Delay")
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                }
                Segmented {
                    textSize: 12
                    model: [0, 3, 5, 10].map(d => [d, d === 0 ? Strings.t("Нет", "None") : d + Strings.t(" с", " s")])
                    current: Screenshot.delay
                    onPicked: value => {
                        Screenshot.delay = value;
                        Screenshot.saveSettings();
                    }
                }

                Text {
                    textFormat: Text.PlainText
                    width: 96
                    text: Strings.t("Щелчок мимо окон", "Click outside windows")
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                    wrapMode: Text.Wrap
                }
                Segmented {
                    textSize: 12
                    model: [["screen", Strings.t("Весь экран", "Whole screen")], ["active", Strings.t("Активное окно", "Active window")]]
                    current: Screenshot.clickEmpty
                    onPicked: value => {
                        Screenshot.clickEmpty = value;
                        Screenshot.saveSettings();
                    }
                }

                Text {
                    textFormat: Text.PlainText
                    width: 96
                    text: Strings.t("Вид выделения", "Selection look")
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                    wrapMode: Text.Wrap
                }
                Segmented {
                    textSize: 12
                    model: Screenshot.frameStyles.map(f => [f, Screenshot.frameStyleName(f)])
                    current: Screenshot.frameStyle
                    onPicked: value => {
                        Screenshot.frameStyle = value;
                        Screenshot.saveSettings();
                    }
                }

                Text {
                    textFormat: Text.PlainText
                    width: 96
                    text: Strings.t("Enter делает", "Enter does")
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                }
                Segmented {
                    textSize: 12
                    model: ["copy,save", "copy", "save"].map(a => [a, Screenshot.afterName(a)])
                    current: Screenshot.afterCapture
                    onPicked: value => {
                        Screenshot.afterCapture = value;
                        Screenshot.saveSettings();
                    }
                }
            }

            // Missing tools.
            Box {
                id: missingBox
                readonly property var missing: ["grim", "wl-copy", "tesseract", "zbarimg"].filter(t => Screenshot.missingTool(t))
                visible: missing.length > 0
                width: parent.width
                height: missingCol.implicitHeight + 20
                color: Theme.well
                bevel: "sunken"
                border: 0
                radius: Theme.radiusSmall

                Column {
                    id: missingCol
                    x: 12
                    y: 10
                    width: parent.width - 24
                    spacing: 4

                    Text {
                        textFormat: Text.PlainText
                        width: parent.width
                        wrapMode: Text.Wrap
                        text: Strings.t("Не хватает программ (без них часть функций не работает):", "Missing programs (some functions need them):")
                        color: Theme.fgVariant
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                    }
                    Repeater {
                        model: missingBox.missing
                        Text {
                            textFormat: Text.PlainText
                            required property string modelData
                            text: Screenshot.installHint(modelData)
                            color: Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                        }
                    }
                }
            }
        }

        // Footer strip with the keys.
        Item {
            id: footer
            x: card.border
            y: card.height - height - card.border
            width: card.width - 2 * card.border
            height: 42

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.divider
            }

            Row {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                spacing: 18

                Repeater {
                    model: [
                        ["Enter", Strings.t("Снять", "Capture")],
                        ["1–7", Strings.t("Сразу", "Direct")],
                        ["Tab", Strings.t("Вид рамки", "Frame look")],
                        ["Esc", Strings.t("Закрыть", "Close")]
                    ]

                    Row {
                        required property var modelData
                        spacing: 6

                        Keycap {
                            anchors.verticalCenter: parent.verticalCenter
                            text: parent.modelData[0]
                        }
                        Text {
                            textFormat: Text.PlainText
                            anchors.verticalCenter: parent.verticalCenter
                            text: parent.modelData[1]
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 12
                        }
                    }
                }
            }
        }
    }
}
