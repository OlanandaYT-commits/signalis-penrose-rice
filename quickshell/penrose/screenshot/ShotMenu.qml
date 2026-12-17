import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.bar
import qs.config
import qs.popups
import qs.services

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

    Rectangle {
        id: card
        width: Math.min(520, window.width - 40)
        height: body.implicitHeight + 40
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(Theme.barHeight + 20, (window.height - height) / 3)
        color: Theme.surfaceContainer
        border.width: Theme.borderWidth
        border.color: Theme.outline
        focus: true

        Keys.onEscapePressed: Screenshot.menuOpen = false
        Keys.onUpPressed: window.selectedRow = Math.max(0, window.selectedRow - 1)
        Keys.onDownPressed: window.selectedRow = Math.min(window.captures.length - 1, window.selectedRow + 1)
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

        Rectangle {
            y: 22
            width: Theme.selectedStripe
            height: 18
            color: Theme.primary
        }

        MouseArea {
            anchors.fill: parent
            z: -1
        }

        Column {
            id: body
            x: 20
            y: 20
            width: card.width - 40
            spacing: 14

            Text {
                textFormat: Text.PlainText
                text: Strings.t("Снимок экрана", "Screenshot")
                color: Theme.fg
                font.family: Theme.fontSans
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }

            Column {
                width: parent.width

                Repeater {
                    model: window.captures

                    Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool isSelected: index === window.selectedRow
                        width: parent.width
                        height: 38
                        color: isSelected ? Theme.hover : (rowMouse.containsMouse ? Theme.borderInactive : "transparent")

                        Rectangle {
                            visible: row.isSelected
                            width: Theme.selectedStripe
                            height: parent.height
                            color: Theme.primary
                        }
                        Text {
                            textFormat: Text.PlainText
                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: String(row.index + 1)
                            color: Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                        }
                        Text {
                            textFormat: Text.PlainText
                            x: 38
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 38 - keyHint.width - 28
                            elide: Text.ElideRight
                            text: row.modelData[1]
                            color: row.isSelected ? Theme.fg : Theme.fgVariant
                            font.family: Theme.fontSans
                            font.pixelSize: 14
                            font.weight: row.isSelected ? Font.DemiBold : Font.Normal
                        }
                        Text {
                            textFormat: Text.PlainText
                            id: keyHint
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: row.modelData[2]
                            color: Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                        }
                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: window.run(row.index)
                        }
                    }
                }
            }

            // Delay.
            Column {
                width: parent.width
                spacing: 6

                Text {
                    textFormat: Text.PlainText
                    text: Strings.t("Задержка перед снимком", "Delay before the shot")
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                }
                Row {
                    spacing: 4
                    Repeater {
                        model: [0, 3, 5, 10]
                        FlatButton {
                            required property int modelData
                            text: modelData === 0 ? Strings.t("Нет", "None") : modelData + Strings.t(" с", " s")
                            selected: Screenshot.delay === modelData
                            onClicked: {
                                Screenshot.delay = modelData;
                                Screenshot.saveSettings();
                            }
                        }
                    }
                }
            }

            // A click on empty space.
            Column {
                width: parent.width
                spacing: 6

                Text {
                    textFormat: Text.PlainText
                    text: Strings.t("Простой щелчок мимо окон снимает", "A plain click outside windows takes")
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                }
                Row {
                    spacing: 4
                    Repeater {
                        model: ["screen", "active"]
                        FlatButton {
                            required property string modelData
                            text: modelData === "screen" ? Strings.t("Весь экран", "Whole screen") : Strings.t("Активное окно", "Active window")
                            selected: Screenshot.clickEmpty === modelData
                            onClicked: {
                                Screenshot.clickEmpty = modelData;
                                Screenshot.saveSettings();
                            }
                        }
                    }
                }
            }

            // Look of the selection.
            Column {
                width: parent.width
                spacing: 6

                Text {
                    textFormat: Text.PlainText
                    text: Strings.t("Вид выделения (Tab меняет и во время выбора)", "Selection look (Tab changes it while choosing too)")
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                }
                Row {
                    spacing: 4
                    Repeater {
                        model: Screenshot.frameStyles
                        FlatButton {
                            required property string modelData
                            text: Screenshot.frameStyleName(modelData)
                            selected: Screenshot.frameStyle === modelData
                            onClicked: {
                                Screenshot.frameStyle = modelData;
                                Screenshot.saveSettings();
                            }
                        }
                    }
                }
            }

            // What Enter does.
            Column {
                width: parent.width
                spacing: 6

                Text {
                    textFormat: Text.PlainText
                    text: Strings.t("Что делает Enter", "What Enter does")
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                }
                Row {
                    spacing: 4
                    Repeater {
                        model: ["copy,save", "copy", "save"]
                        FlatButton {
                            required property string modelData
                            text: Screenshot.afterName(modelData)
                            selected: Screenshot.afterCapture === modelData
                            onClicked: {
                                Screenshot.afterCapture = modelData;
                                Screenshot.saveSettings();
                            }
                        }
                    }
                }
            }

            // Missing tools.
            Column {
                width: parent.width
                spacing: 4
                visible: missing.length > 0
                readonly property var missing: ["grim", "wl-copy", "tesseract", "zbarimg"].filter(t => Screenshot.missingTool(t))

                Text {
                    textFormat: Text.PlainText
                    text: Strings.t("Не хватает программ (без них часть функций не работает):", "Missing programs (some functions need them):")
                    color: Theme.fgVariant
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                }
                Repeater {
                    model: parent.missing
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

            Row {
                spacing: 18

                Repeater {
                    model: [
                        ["Enter", Strings.t("Выбрать", "Start")],
                        ["1–7", Strings.t("Сразу", "Direct")],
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
