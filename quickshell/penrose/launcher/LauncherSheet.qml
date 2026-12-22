import QtQuick
import qs.config
import qs.services
import qs.bar

// Launcher contents (design "Протокол" + pinned apps from "В"):
// a full-width #19201E sheet under the bar with an 80 px query line,
// six pinned apps (Alt+1…6) or search results, and recent folders.
Rectangle {
    id: root

    signal closeRequested()

    property string query: ""
    property int selected: 0
    readonly property bool searching: query.trim() !== ""
    readonly property var results: searching ? Search.search(query, 8) : []
    readonly property var items: searching ? results : Apps.pinned

    function activate(index) {
        const entry = root.items[index];
        if (!entry)
            return;
        if (root.searching)
            Search.run(entry);
        else
            Apps.launch(entry);
        root.closeRequested();
    }

    function move(delta) {
        if (root.items.length === 0)
            return;
        root.selected = (root.selected + delta + root.items.length) % root.items.length;
        Sounds.play("tick");
    }

    function focusInput() {
        input.forceActiveFocus();
    }

    onQueryChanged: selected = 0

    color: Theme.surfaceContainer
    implicitHeight: layout.implicitHeight + 32 + 26 + 1

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Theme.outline
    }

    Row {
        id: layout
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: 32
        anchors.leftMargin: 30
        anchors.rightMargin: 30
        spacing: 64

        Column {
            id: main
            width: layout.width - aside.width - layout.spacing
            spacing: 22

            // Query line. The red bar is the input cursor: static, never blinks.
            Item {
                width: parent.width
                height: 84

                TextInput {
                    id: input
                    anchors.left: parent.left
                    anchors.leftMargin: 30
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.fg
                    selectionColor: Theme.borderInactive
                    selectedTextColor: Theme.fg
                    font.family: Theme.displayFont(text)
                    font.pixelSize: 80
                    font.weight: Font.DemiBold
                    clip: true
                    focus: true
                    cursorDelegate: Item {}
                    onTextChanged: root.query = text

                    Keys.onPressed: event => {
                        const alt = event.modifiers & Qt.AltModifier;
                        if (alt && event.key >= Qt.Key_1 && event.key <= Qt.Key_6) {
                            const entry = Apps.pinned[event.key - Qt.Key_1];
                            if (entry) {
                                Apps.launch(entry);
                                root.closeRequested();
                            }
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Escape) {
                            root.closeRequested();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.activate(root.selected);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab
                                   || (!root.searching && event.key === Qt.Key_Right)) {
                            root.move(1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab
                                   || (!root.searching && event.key === Qt.Key_Left)) {
                            root.move(-1);
                            event.accepted = true;
                        }
                    }
                }

                Text {
                    textFormat: Text.PlainText
                    anchors.left: input.left
                    anchors.verticalCenter: input.verticalCenter
                    visible: input.text === ""
                    text: Strings.launcherPrompt
                    color: Theme.fgFaint
                    font.family: Theme.displayFont(text)
                    font.pixelSize: input.font.pixelSize
                    font.weight: input.font.weight
                    width: input.width
                    elide: Text.ElideRight
                }

                Rectangle {
                    width: 4
                    height: 64
                    radius: Theme.pixel ? 0 : 2
                    anchors.verticalCenter: parent.verticalCenter
                    x: input.x + Math.min(input.cursorRectangle.x, input.width) - 10
                    color: Theme.primary
                }
            }

            Column {
                x: 20
                width: parent.width - 20
                spacing: 12

                Text {
                    textFormat: Text.PlainText
                    text: root.searching ? Strings.resultsAll : Strings.pinned
                    color: Theme.fg
                    font.family: Theme.fontSans
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                }

                // Pinned grid.
                Row {
                    id: grid
                    visible: !root.searching
                    width: parent.width
                    spacing: 10

                    Repeater {
                        model: Apps.pinned

                        PinnedTile {
                            required property var modelData
                            required property int index
                            width: (grid.width - grid.spacing * 5) / 6
                            entry: modelData
                            number: index + 1
                            selected: root.selected === index
                            onHoveredIn: root.selected = index
                            onActivated: root.activate(index)
                        }
                    }
                }

                // Search results.
                Column {
                    visible: root.searching
                    width: parent.width

                    Repeater {
                        model: root.results

                        ResultRow {
                            required property var modelData
                            required property int index
                            width: parent.width
                            item: modelData
                            selected: root.selected === index
                            onHoveredIn: root.selected = index
                            onActivated: root.activate(index)
                        }
                    }

                    Text {
                        textFormat: Text.PlainText
                        visible: root.results.length === 0
                        height: 48
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: 17
                        text: Strings.nothingFound
                        color: Theme.fgVariant
                        font.family: Theme.fontSans
                        font.pixelSize: 15
                    }
                }
            }

            Row {
                x: 20
                spacing: 28
                Hint { keys: ["Alt", "1…6"]; label: Strings.hintPinned }
                Hint { keys: root.searching ? ["↑ ↓"] : ["← →"]; label: Strings.hintSelect }
                Hint {
                    readonly property string kind: root.searching ? (root.results[root.selected]?.kind ?? "") : ""
                    keys: ["Enter"]
                    label: kind === "calc" || kind === "emoji" ? Strings.hintCopy : Strings.hintOpen
                }
                Hint { keys: [":"]; label: Strings.hintEmoji; visible: !root.searching }
                Hint { keys: ["Esc"]; label: Strings.hintClose }
            }
        }

        // Recent folders.
        Item {
            id: aside
            // 380 px on wide screens, less on a 1080 px laptop so the query has room.
            readonly property int listWidth: Math.round(Math.min(380, layout.width * 0.3))
            width: listWidth + 33
            height: main.height

            Rectangle {
                width: 1
                height: parent.height
                color: Theme.outline
            }

            Column {
                x: 33
                width: aside.listWidth
                spacing: 0

                Text {
                    textFormat: Text.PlainText
                    bottomPadding: 6
                    text: Strings.recentFolders
                    color: Theme.fg
                    font.family: Theme.fontSans
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                }

                Repeater {
                    model: RecentFolders.folders

                    Rectangle {
                        id: folderRow
                        required property var modelData
                        width: aside.listWidth
                        height: 42
                        radius: Theme.radiusSmall
                        color: folderMouse.containsMouse ? Theme.hover : "transparent"

                        Text {
                            textFormat: Text.PlainText
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.right: when.left
                            anchors.rightMargin: 16
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideMiddle
                            text: folderRow.modelData.display
                            color: Theme.fg
                            font.family: Theme.fontMono
                            font.pixelSize: 13
                        }

                        Text {
                            textFormat: Text.PlainText
                            id: when
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: {
                                const d = folderRow.modelData.modified;
                                const today = new Date();
                                today.setHours(0, 0, 0, 0);
                                const day = 86400000;
                                if (d >= today)
                                    return Strings.today;
                                if (d >= today - day)
                                    return Strings.yesterday;
                                return d.toLocaleDateString(Strings.locale, "d MMMM");
                            }
                            color: Theme.fgVariant
                            font.family: Theme.fontSans
                            font.pixelSize: 13
                        }

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            visible: !folderMouse.containsMouse
                            color: Theme.hover
                        }

                        MouseArea {
                            id: folderMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                RecentFolders.open(folderRow.modelData);
                                root.closeRequested();
                            }
                        }
                    }
                }

                Text {
                    textFormat: Text.PlainText
                    visible: RecentFolders.folders.length === 0
                    topPadding: 10
                    text: Strings.noRecent
                    color: Theme.fgVariant
                    font.family: Theme.fontSans
                    font.pixelSize: 13
                }
            }
        }
    }
}
