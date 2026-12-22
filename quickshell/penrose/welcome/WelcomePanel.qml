import QtQuick
import qs.config
import qs.services
import qs.bar
import qs.popups
import qs.ui

// The three steps of the first-run window. The language changes at once (only
// the words change). The colour profile is only drawn in a small preview and
// applied by the last button, so the screen does not jump between dark and
// light while choosing. Skipping keeps the colours as they were.
Rectangle {
    id: root

    signal closeRequested()

    property int step: 0
    readonly property int steps: 3
    property string picked: ""
    readonly property string profile: picked || Theme.profile

    // The main actions, found by what a bind does, so the keys shown are the
    // ones in your niri config. Actions without a key are left out.
    readonly property var wanted: [
        [/launcher/, Strings.t("Открыть список программ", "Open the app list")],
        [/spawn "(kitty|alacritty|foot|ghostty|wezterm)"/, Strings.t("Терминал", "Terminal")],
        [/^close-window/, Strings.t("Закрыть окно", "Close the window")],
        [/^toggle-overview/, Strings.t("Обзор всех окон", "Overview of all windows")],
        [/"session" "lock"$|penrose-session" "lock"|"lock" "lock"/, Strings.t("Заблокировать экран", "Lock the screen")],
        [/clipboard/, Strings.t("История копирования", "Clipboard history")],
        [/"shot" "region"|screenshot-region|^screenshot$/, Strings.t("Снимок экрана", "Screenshot")],
        [/"keys" "toggle"|^show-hotkey-overlay/, Strings.t("Все сочетания клавиш", "All shortcuts")]
    ]
    // Key names as printed on the keyboard, not as niri spells them.
    readonly property var capNames: ({ "Return": "Enter", "Slash": "/", "Comma": ",", "Period": ".", "Print": "Print Screen" })
    readonly property var keyRows: {
        const out = [];
        for (const [re, title] of root.wanted) {
            const found = KeyBinds.binds.filter(b => re.test((b.action ?? "").trim()));
            const bind = found.find(b => b.mods.length > 0) ?? found[0];
            if (bind)
                out.push({ title: title, caps: bind.mods.concat([root.capNames[bind.key] ?? bind.key]) });
        }
        return out;
    }

    function next() {
        if (root.step < root.steps - 1) {
            root.step += 1;
            return;
        }
        if (root.picked !== "")
            Theme.setProfile(root.picked);
        root.closeRequested();
    }
    function back() {
        root.step = Math.max(0, root.step - 1);
    }
    function move(delta) {
        if (root.step === 0) {
            Settings.set("appearance.language", delta > 0 ? "en" : "ru");
        } else if (root.step === 1) {
            const ids = Theme.profileIds;
            root.picked = ids[Math.max(0, Math.min(ids.length - 1, ids.indexOf(root.profile) + delta))];
        }
    }

    color: Theme.surface
    focus: true
    Component.onCompleted: {
        KeyBinds.reload();
        forceActiveFocus();
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape)
            root.closeRequested();
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Right)
            root.next();
        else if (event.key === Qt.Key_Backspace || event.key === Qt.Key_Left)
            root.back();
        else if (event.key === Qt.Key_Down)
            root.move(1);
        else if (event.key === Qt.Key_Up)
            root.move(-1);
        else
            return;
        event.accepted = true;
    }

    component Note: Text {
        textFormat: Text.PlainText
        width: parent.width
        wrapMode: Text.WordWrap
        color: Theme.fgVariant
        font.family: Theme.fontSans
        font.pixelSize: 14
    }

    // --- Header ---
    Image {
        id: logo
        x: 32
        y: 28
        source: Qt.resolvedUrl("../assets/penrose-logo.svg")
        sourceSize.height: 36
        height: 36
        fillMode: Image.PreserveAspectFit
    }
    Text {
        textFormat: Text.PlainText
        anchors.left: logo.right
        anchors.leftMargin: 14
        anchors.verticalCenter: logo.verticalCenter
        text: [Strings.t("Язык", "Language"), Strings.t("Цвета", "Colours"), Strings.t("Основные клавиши", "Main keys")][root.step]
        color: Theme.fg
        font.family: Theme.displayFont(text)
        font.pixelSize: 26
    }
    Text {
        textFormat: Text.PlainText
        anchors.right: parent.right
        anchors.rightMargin: 32
        anchors.verticalCenter: logo.verticalCenter
        text: Strings.t("Шаг ", "Step ") + (root.step + 1) + Strings.t(" из ", " of ") + root.steps
        color: Theme.textMuted
        font.family: Theme.fontSans
        font.pixelSize: 13
    }

    Item {
        id: body
        x: 32
        y: 92
        width: parent.width - 64
        height: parent.height - y - 92

        // --- 1: language ---
        Column {
            visible: root.step === 0
            width: parent.width
            spacing: 16

            Note {
                text: Strings.t("Это Penrose: панель, меню и окна для Niri. Три коротких шага, любой можно пропустить.", "This is Penrose: a bar, menus and windows for Niri. Three short steps, all optional.")
            }
            Note { text: Strings.t("На каком языке писать?", "Which language should it use?") }
            Segmented {
                width: 320
                fill: true
                enabled: !Settings.overridden("appearance.language")
                model: [["ru", "Русский"], ["en", "English"]]
                current: Strings.lang
                onPicked: value => Settings.set("appearance.language", value)
            }
            Note {
                visible: Settings.overridden("appearance.language")
                text: Strings.t("Язык задан переменной PENROSE_LANG.", "The language is set by PENROSE_LANG.")
            }
        }

        // --- 2: colours, with a preview ---
        Item {
            visible: root.step === 1
            anchors.fill: parent

            Column {
                id: choices
                width: 290
                spacing: 8

                Repeater {
                    model: Theme.profileIds

                    Rectangle {
                        id: choice
                        required property string modelData
                        readonly property bool current: root.profile === modelData
                        width: choices.width
                        height: 56
                        radius: Theme.radiusSmall
                        color: current ? Theme.faceSelected : choiceMouse.containsMouse ? Theme.faceHover : Theme.face
                        border.width: current ? 2 : 0
                        border.color: Theme.primary

                        Rectangle {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 28
                            height: 28
                            color: Profiles.table[choice.modelData].bg
                            border.width: 1
                            border.color: Theme.fgVariant
                            Rectangle {
                                anchors.centerIn: parent
                                width: 10
                                height: 10
                                color: Profiles.table[choice.modelData].accent
                            }
                        }
                        Column {
                            x: 52
                            width: parent.width - x - 10
                            anchors.verticalCenter: parent.verticalCenter
                            Text {
                                textFormat: Text.PlainText
                                text: Theme.profileName(choice.modelData)
                                color: Theme.fg
                                font.family: Theme.fontSans
                                font.pixelSize: 14
                                font.weight: choice.current ? Font.DemiBold : Font.Normal
                            }
                            Text {
                                textFormat: Text.PlainText
                                width: parent.width
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                text: Theme.profileMood(choice.modelData)
                                color: Theme.fgVariant
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                            }
                        }
                        MouseArea {
                            id: choiceMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.picked = choice.modelData
                        }
                    }
                }
            }

            Column {
                anchors.left: choices.right
                anchors.leftMargin: 24
                anchors.right: parent.right
                spacing: 12

                // A still picture of the shell in the chosen colours.
                Rectangle {
                    id: preview
                    readonly property var c: Profiles.table[root.profile]
                    width: parent.width
                    height: 252
                    color: c.bg
                    border.width: 1
                    border.color: c.line

                    Rectangle {
                        x: 1
                        y: 1
                        width: parent.width - 2
                        height: 30
                        color: preview.c.panel

                        Row {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 14
                            Repeater {
                                model: ["1", "2", "3"]
                                Column {
                                    required property string modelData
                                    spacing: 2
                                    Text {
                                        textFormat: Text.PlainText
                                        text: parent.modelData
                                        color: parent.modelData === "1" ? preview.c.fg : preview.c.muted
                                        font.family: Theme.fontSans
                                        font.pixelSize: 12
                                    }
                                    Rectangle {
                                        width: 8
                                        height: 2
                                        color: parent.modelData === "1" ? preview.c.accent : "transparent"
                                    }
                                }
                            }
                        }
                        Text {
                            textFormat: Text.PlainText
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: "21:40"
                            color: preview.c.fg
                            font.family: Theme.fontSans
                            font.pixelSize: 13
                        }
                    }

                    Rectangle {
                        x: 36
                        y: 58
                        width: parent.width - 72
                        height: 164
                        color: preview.c.panel
                        border.width: 1
                        border.color: preview.c.line

                        Column {
                            x: 14
                            y: 12
                            width: parent.width - 28
                            spacing: 8

                            Text {
                                textFormat: Text.PlainText
                                text: Strings.t("Пример окна", "Sample window")
                                color: preview.c.fg
                                font.family: Theme.fontSans
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                            }
                            Rectangle {
                                width: parent.width
                                height: 30
                                color: preview.c.hover
                                Rectangle { width: 3; height: parent.height; color: preview.c.accent }
                                Text {
                                    textFormat: Text.PlainText
                                    x: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Strings.t("Выбранная строка", "Selected row")
                                    color: preview.c.fg
                                    font.family: Theme.fontSans
                                    font.pixelSize: 12
                                }
                            }
                            Text {
                                textFormat: Text.PlainText
                                x: 12
                                text: Strings.t("Обычная строка", "Another row")
                                color: preview.c.fg2
                                font.family: Theme.fontSans
                                font.pixelSize: 12
                            }
                            Rectangle {
                                width: 96
                                height: 28
                                color: preview.c.fg
                                Text {
                                    textFormat: Text.PlainText
                                    anchors.centerIn: parent
                                    text: Strings.t("Кнопка", "Button")
                                    color: preview.c.bg
                                    font.family: Theme.fontSans
                                    font.pixelSize: 12
                                }
                            }
                        }
                    }
                }
                Note {
                    font.pixelSize: 12
                    text: Strings.t("Цвета поменяются, когда нажмёшь «Готово».", "The colours change when you press Done.")
                }
            }
        }

        // --- 3: main keys ---
        Column {
            visible: root.step === 2
            width: parent.width

            Note {
                bottomPadding: 10
                text: root.keyRows.length > 0
                    ? Strings.t("Это клавиши из твоих настроек Niri. Penrose твои сочетания не меняет.", "These keys come from your Niri config. Penrose keeps your shortcuts.") + (root.keyRows.some(r => r.caps.includes("Mod")) ? Strings.t(" Mod — обычно клавиша Windows.", " Mod is usually the Windows key.") : "")
                    : Strings.t("В настройках Niri сочетания не найдены. Программы можно открыть через значок слева на панели.", "No shortcuts found in the Niri config. Open apps with the icon at the left of the bar.")
            }

            Repeater {
                model: root.keyRows

                Item {
                    id: row
                    required property var modelData
                    width: parent.width
                    height: 40

                    Text {
                        textFormat: Text.PlainText
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.title
                        color: Theme.fg
                        font.family: Theme.fontSans
                        font.pixelSize: 14
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        Repeater {
                            model: row.modelData.caps
                            Keycap {
                                required property string modelData
                                text: modelData
                            }
                        }
                    }
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: Theme.hover
                    }
                }
            }
        }
    }

    // --- Buttons ---
    Text {
        textFormat: Text.PlainText
        x: 32
        anchors.verticalCenter: buttons.verticalCenter
        text: Strings.t("Открыть снова: Настройки → О программе", "Open again: Settings → About")
        color: Theme.textMuted
        font.family: Theme.fontSans
        font.pixelSize: 12
    }
    Row {
        id: buttons
        anchors.right: parent.right
        anchors.rightMargin: 32
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 28
        spacing: 10

        FlatButton {
            visible: root.step < root.steps - 1
            text: Strings.t("Пропустить", "Skip")
            onClicked: root.closeRequested()
        }
        FlatButton {
            visible: root.step > 0
            text: Strings.t("Назад", "Back")
            onClicked: root.back()
        }
        FlatButton {
            accent: true
            text: root.step < root.steps - 1 ? Strings.t("Дальше", "Next") : Strings.t("Готово", "Done")
            onClicked: root.next()
        }
    }
}
