import QtQuick
import qs.bar
import qs.config
import qs.services

// Clipboard history card: search line, filter tabs, the list (pinned texts
// first, then newest copies) and a preview of the chosen item.
//   type to filter, Tab switches All / Text / Links / Pictures,
//   ↑ ↓ choose, Enter pastes into the window you came from,
//   Shift+Enter only copies, Alt+1…9 pastes that row, Ctrl+P pins,
//   Delete removes, Esc closes.
Rectangle {
    id: root

    signal closeRequested()

    property string query: ""
    property int selected: 0
    // "all", "text", "links", "images"
    property string filter: "all"
    readonly property var filters: [
        ["all", Strings.t("Всё", "All")],
        ["text", Strings.t("Текст", "Text")],
        ["links", Strings.t("Ссылки", "Links")],
        ["images", Strings.t("Картинки", "Pictures")]
    ]
    property bool wipeArmed: false

    readonly property var linkRe: /^\s*(https?:\/\/|www\.)\S+\s*$/i
    readonly property var items: {
        const q = query.trim().toLowerCase();
        const f = root.filter;
        const all = Clipboard.pinnedEntries.concat(Clipboard.entries);
        return all.filter(e => {
            if (f === "text" && (e.image || root.linkRe.test(e.text)))
                return false;
            if (f === "links" && (e.image || !root.linkRe.test(e.text)))
                return false;
            if (f === "images" && !e.image)
                return false;
            return q === "" || e.text.toLowerCase().indexOf(q) >= 0;
        }).slice(0, 300);
    }
    readonly property var current: items[selected] ?? null
    onCurrentChanged: previewTimer.restart()

    function activate(index, copyOnly) {
        const entry = root.items[index];
        if (!entry)
            return;
        root.closeRequested();
        if (copyOnly)
            Clipboard.copy(entry);
        else
            Clipboard.paste(entry);
    }

    function move(delta) {
        if (root.items.length === 0)
            return;
        root.selected = Math.max(0, Math.min(root.items.length - 1, root.selected + delta));
        list.positionViewAtIndex(root.selected, ListView.Contain);
    }

    function nextFilter(delta) {
        const i = root.filters.findIndex(f => f[0] === root.filter);
        root.filter = root.filters[(i + delta + root.filters.length) % root.filters.length][0];
    }

    function focusInput() {
        input.forceActiveFocus();
    }

    onQueryChanged: selected = 0
    onFilterChanged: selected = 0

    // Read the preview only once the selection rests for a moment.
    Timer {
        id: previewTimer
        interval: 90
        onTriggered: Clipboard.preview(root.current)
    }
    Timer {
        id: wipeDisarm
        interval: 5000
        onTriggered: root.wipeArmed = false
    }

    color: Theme.surfaceContainer
    border.width: Theme.borderWidth
    border.color: Theme.outline
    implicitHeight: column.implicitHeight + 40

    Rectangle {
        x: 0
        y: 22
        width: Theme.selectedStripe
        height: 18
        color: Theme.primary
    }

    Column {
        id: column
        x: 20
        y: 20
        width: root.width - 40
        spacing: 12

        Item {
            width: parent.width
            height: heading.implicitHeight

            Text {
                textFormat: Text.PlainText
                id: heading
                text: Strings.t("Буфер обмена", "Clipboard")
                color: Theme.fg
                font.family: Theme.fontSans
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }
            Text {
                textFormat: Text.PlainText
                anchors.right: parent.right
                anchors.baseline: heading.baseline
                text: Clipboard.available
                      ? Strings.t("в истории ", "in history ") + Clipboard.entries.length
                        + (Clipboard.pins.length > 0 ? Strings.t(", закреплено ", ", pinned ") + Clipboard.pins.length : "")
                      : ""
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: 12
            }
        }

        // Search line with a static cursor.
        Rectangle {
            width: parent.width
            height: 42
            color: Theme.surface
            border.width: Theme.borderWidth
            border.color: Theme.outline

            TextInput {
                id: input
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg
                selectionColor: Theme.borderInactive
                selectedTextColor: Theme.fg
                font.family: Theme.fontSans
                font.pixelSize: 15
                cursorDelegate: Item {}
                focus: true
                onTextChanged: root.query = text
                Keys.onUpPressed: root.move(-1)
                Keys.onDownPressed: root.move(1)
                Keys.onReturnPressed: event => root.activate(root.selected, event.modifiers & Qt.ShiftModifier)
                Keys.onEnterPressed: event => root.activate(root.selected, event.modifiers & Qt.ShiftModifier)
                Keys.onEscapePressed: root.closeRequested()
                Keys.onTabPressed: root.nextFilter(1)
                Keys.onBacktabPressed: root.nextFilter(-1)
                Keys.onPressed: event => {
                    event.accepted = false;
                    // A held key must not pin or delete row after row.
                    if (event.isAutoRepeat && (event.modifiers & Qt.ControlModifier || event.key === Qt.Key_Delete)) {
                        event.accepted = true;
                        return;
                    }
                    const alt = event.modifiers & Qt.AltModifier;
                    const ctrl = event.modifiers & Qt.ControlModifier;
                    if (alt && event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                        root.activate(event.key - Qt.Key_1, false);
                        event.accepted = true;
                    } else if (ctrl && (event.key === Qt.Key_P || event.nativeScanCode === 33)) {
                        // Ctrl+P, also with the Russian layout (the З key).
                        Clipboard.togglePin(root.current);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Delete && input.cursorPosition === input.text.length && root.current) {
                        Clipboard.remove(root.current);
                        root.selected = Math.min(root.selected, Math.max(0, root.items.length - 2));
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageDown) {
                        root.move(8);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageUp) {
                        root.move(-8);
                        event.accepted = true;
                    }
                }
            }

            Text {
                textFormat: Text.PlainText
                anchors.left: input.left
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: Strings.t("Найти в скопированном", "Search what you copied")
                color: Theme.textMuted
                font: input.font
            }

            Rectangle {
                x: input.x + Math.min(input.cursorRectangle.x, input.width - 2)
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: 20
                color: Theme.primary
                visible: input.activeFocus
            }
        }

        // Filter tabs (Tab / Shift+Tab).
        Row {
            spacing: 0

            Repeater {
                model: root.filters

                Rectangle {
                    id: tab
                    required property var modelData
                    readonly property bool on: root.filter === modelData[0]
                    width: tabText.implicitWidth + 24
                    height: 28
                    color: tabMouse.containsMouse && !on ? Theme.hover : "transparent"

                    Text {
                        textFormat: Text.PlainText
                        id: tabText
                        anchors.centerIn: parent
                        text: tab.modelData[1]
                        color: tab.on ? Theme.fg : Theme.fgVariant
                        font.family: Theme.fontSans
                        font.pixelSize: 13
                        font.weight: tab.on ? Font.DemiBold : Font.Normal
                    }
                    Rectangle {
                        visible: tab.on
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: Theme.activeUnderline
                        color: Theme.primary
                    }
                    MouseArea {
                        id: tabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.filter = tab.modelData[0];
                            input.forceActiveFocus();
                        }
                    }
                }
            }
        }

        Text {
            textFormat: Text.PlainText
            visible: Clipboard.checked && !Clipboard.available
            width: parent.width
            wrapMode: Text.Wrap
            text: Strings.t("Для истории нужны cliphist и wl-clipboard: sudo pacman -S cliphist wl-clipboard",
                            "The history needs cliphist and wl-clipboard: sudo pacman -S cliphist wl-clipboard")
            color: Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: 13
        }

        Text {
            textFormat: Text.PlainText
            visible: Clipboard.available && root.items.length === 0
            text: root.query === "" && root.filter === "all" ? Strings.t("Пока ничего не скопировано", "Nothing copied yet")
                                                            : Strings.t("Ничего не найдено", "Nothing found")
            color: Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: 13
        }

        // List on the left, preview on the right.
        Row {
            visible: root.items.length > 0
            width: parent.width
            spacing: 14

            ListView {
                id: list
                width: parent.width - preview.width - parent.spacing
                height: 40 * 9
                clip: true
                model: root.items
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool isSelected: index === root.selected

                    width: list.width
                    height: 40
                    color: isSelected ? Theme.hover : (rowMouse.containsMouse ? Theme.borderInactive : "transparent")

                    Rectangle {
                        visible: row.isSelected
                        width: Theme.selectedStripe
                        height: parent.height
                        color: Theme.primary
                    }

                    // Alt+number for the first nine rows.
                    Text {
                        textFormat: Text.PlainText
                        id: number
                        x: 12
                        width: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.index < 9 ? String(row.index + 1) : ""
                        color: Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                    }

                    Text {
                        textFormat: Text.PlainText
                        id: kind
                        anchors.left: number.right
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        visible: text !== ""
                        text: row.modelData.pinned ? Strings.t("Закреплено", "Pinned")
                            : row.modelData.image ? Strings.t("Картинка", "Picture")
                            : root.linkRe.test(row.modelData.text) ? Strings.t("Ссылка", "Link") : ""
                        color: row.modelData.pinned ? Theme.primary : Theme.textMuted
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                    }

                    Text {
                        anchors.left: kind.visible ? kind.right : number.right
                        anchors.leftMargin: 8
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        // Line breaks and tabs shown as spaces, one line per item.
                        text: row.modelData.text.replace(/\s+/g, " ")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: row.isSelected ? Theme.fg : Theme.fgVariant
                        font.family: Theme.fontSans
                        font.pixelSize: 13
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                root.selected = row.index;
                                Clipboard.togglePin(row.modelData);
                            } else {
                                root.activate(row.index, mouse.modifiers & Qt.ShiftModifier);
                            }
                        }
                    }
                }
            }

            // Preview of the chosen item.
            Rectangle {
                id: preview
                width: Math.min(300, root.width * 0.38)
                height: list.height
                color: Theme.surface
                border.width: Theme.borderWidth
                border.color: Theme.outline
                clip: true

                Image {
                    anchors.fill: parent
                    anchors.margins: 10
                    visible: Clipboard.previewImage !== ""
                    source: Clipboard.previewImage
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    sourceSize.width: 560
                    cache: false
                }

                Text {
                    anchors.fill: parent
                    anchors.margins: 12
                    visible: Clipboard.previewImage === ""
                    text: Clipboard.previewText !== "" ? Clipboard.previewText : (root.current?.text ?? "")
                    textFormat: Text.PlainText
                    wrapMode: Text.WrapAnywhere
                    elide: Text.ElideRight
                    color: Theme.fgVariant
                    font.family: Theme.fontMono
                    font.pixelSize: 12
                    lineHeight: 1.15
                }
            }
        }

        // Key hints and the clear button.
        Item {
            width: parent.width
            height: Math.max(hints.implicitHeight, wipe.height)

            Flow {
                id: hints
                width: parent.width - wipe.width - 12
                spacing: 14

                Repeater {
                    model: [
                        ["Enter", Clipboard.canPaste ? Strings.t("Вставить", "Paste") : Strings.t("Скопировать", "Copy")],
                        ["Shift+Enter", Strings.t("Только скопировать", "Copy only")],
                        ["Alt+1…9", Strings.t("Быстро", "Quick")],
                        ["Ctrl+P", Strings.t("Закрепить", "Pin")],
                        ["Tab", Strings.t("Вид", "Filter")],
                        ["Del", Strings.t("Удалить", "Delete")]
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

            // Clear the history: needs a second click, pinned texts stay.
            Rectangle {
                id: wipe
                anchors.right: parent.right
                anchors.top: parent.top
                visible: Clipboard.entries.length > 0
                width: wipeText.implicitWidth + 20
                height: 26
                color: root.wipeArmed ? Theme.borderInactive : (wipeMouse.containsMouse ? Theme.hover : "transparent")
                border.width: 1
                border.color: root.wipeArmed ? Theme.primary : Theme.outline

                Text {
                    textFormat: Text.PlainText
                    id: wipeText
                    anchors.centerIn: parent
                    text: root.wipeArmed ? Strings.t("Точно очистить? Ещё раз", "Clear? Click again") : Strings.t("Очистить историю", "Clear history")
                    color: root.wipeArmed ? Theme.fg : Theme.fgVariant
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                }
                MouseArea {
                    id: wipeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.wipeArmed) {
                            root.wipeArmed = false;
                            Clipboard.wipe();
                        } else {
                            root.wipeArmed = true;
                            wipeDisarm.restart();
                        }
                        input.forceActiveFocus();
                    }
                }
            }
        }
    }
}
