import QtQuick
import qs.bar
import qs.config
import qs.services

// Clipboard history card: search line, list of copied items, newest first.
//   type to filter, ↑ ↓ to choose, Enter copies it back (then paste with
//   Ctrl+V), Delete removes it, Esc closes.
Rectangle {
    id: root

    signal closeRequested()

    property string query: ""
    property int selected: 0
    readonly property var items: {
        const q = query.trim().toLowerCase();
        const all = Clipboard.entries;
        return q === "" ? all.slice(0, 200) : all.filter(e => e.text.toLowerCase().indexOf(q) >= 0).slice(0, 200);
    }

    function activate(index) {
        const entry = root.items[index];
        if (!entry)
            return;
        Clipboard.copy(entry);
        root.closeRequested();
    }

    function move(delta) {
        if (root.items.length === 0)
            return;
        root.selected = Math.max(0, Math.min(root.items.length - 1, root.selected + delta));
        list.positionViewAtIndex(root.selected, ListView.Contain);
    }

    function focusInput() {
        input.forceActiveFocus();
    }

    onQueryChanged: selected = 0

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
        spacing: 14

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
                text: Clipboard.available ? String(Clipboard.entries.length) : ""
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
                Keys.onReturnPressed: root.activate(root.selected)
                Keys.onEnterPressed: root.activate(root.selected)
                Keys.onEscapePressed: root.closeRequested()
                Keys.onPressed: event => {
                    event.accepted = false;
                    if (event.key === Qt.Key_Delete && input.cursorPosition === input.text.length && root.items[root.selected]) {
                        Clipboard.remove(root.items[root.selected]);
                        root.selected = Math.min(root.selected, Math.max(0, root.items.length - 1));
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
            text: root.query === "" ? Strings.t("Пока ничего не скопировано", "Nothing copied yet")
                                    : Strings.t("Ничего не найдено", "Nothing found")
            color: Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: 13
        }

        ListView {
            id: list
            visible: root.items.length > 0
            width: parent.width
            height: Math.min(contentHeight, 40 * 10)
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

                Text {
                    textFormat: Text.PlainText
                    id: kind
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    visible: row.modelData.image
                    text: Strings.t("Картинка", "Picture")
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                }

                Text {
                    anchors.left: row.modelData.image ? kind.right : parent.left
                    anchors.leftMargin: row.modelData.image ? 10 : 14
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    // Line breaks and tabs shown as spaces, one line per item.
                    text: row.modelData.text.replace(/\s+/g, " ")
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: row.isSelected ? Theme.fg : Theme.fgVariant
                    font.family: row.modelData.image ? Theme.fontSans : Theme.fontMono
                    font.pixelSize: 13
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.activate(row.index)
                }
            }
        }

        // Key hints.
        Row {
            spacing: 18

            Repeater {
                model: [
                    ["Enter", Strings.t("Скопировать", "Copy")],
                    ["Del", Strings.t("Удалить", "Delete")],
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
