import QtQuick
import Quickshell
import qs.config
import qs.launcher
import qs.services

// The contents of the window list: a search line, then one row per workspace.
// Arrows and Tab move the selection, Enter goes to the window, Delete closes
// it, Esc clears the search and then the list. Mouse: click goes, the cross or
// the middle button closes, a click on the empty background leaves.
Rectangle {
    id: root

    signal closeRequested()

    property var cameFrom: null
    property string query: ""
    property var selectedId: null

    // id -> card item, for moving up and down by what is on screen.
    property var cards: ({})

    color: Theme.surface

    // ---------- data ----------
    function appName(w) {
        const entry = DesktopEntries.heuristicLookup(w.app_id ?? "");
        if (entry?.name)
            return entry.name;
        // Without a desktop entry: the last part of "org.kde.kate", but
        // "telegram" for "org.telegram.desktop".
        const parts = (w.app_id ?? "").split(".");
        if (parts.length > 1 && parts[parts.length - 1].toLowerCase() === "desktop")
            parts.pop();
        return parts.pop();
    }

    function workspaceName(ws) {
        return ws.name ? ws.name : Strings.t("Стол ", "Workspace ") + ws.idx;
    }

    function matches(w, ws) {
        const needle = root.query.trim().toLowerCase();
        if (needle === "")
            return true;
        return [w.title ?? "", w.app_id ?? "", root.appName(w), ws ? root.workspaceName(ws) : ""]
            .join("\n").toLowerCase().includes(needle);
    }

    // Left to right as on the workspace: columns, then tiles; floating last.
    function order(a, b) {
        const pa = a.layout?.pos_in_scrolling_layout;
        const pb = b.layout?.pos_in_scrolling_layout;
        if (pa && pb)
            return (pa[0] - pb[0]) || (pa[1] - pb[1]) || (a.id - b.id);
        if (pa || pb)
            return pa ? -1 : 1;
        return a.id - b.id;
    }

    // [{ ws: workspace id or -1, ids: [window ids] }] for what is shown.
    readonly property var sectors: {
        const byWs = {};
        const known = {};
        for (const ws of Niri.workspaces)
            known[ws.id] = ws;
        for (const key in Niri.windows) {
            const w = Niri.windows[key];
            const ws = known[w.workspace_id];
            if (!root.matches(w, ws))
                continue;
            const id = ws ? ws.id : -1;
            (byWs[id] = byWs[id] ?? []).push(w);
        }
        return Niri.workspaces.map(ws => ws.id).concat([-1])
            .filter(id => byWs[id])
            .map(id => ({ ws: id, ids: byWs[id].sort(root.order).map(w => w.id) }));
    }
    readonly property var ordered: sectors.reduce((all, s) => all.concat(s.ids), [])
    readonly property int total: Object.keys(Niri.windows).length

    // ---------- selection ----------
    property int _index: 0

    function select(id) {
        root.selectedId = id;
        root._index = Math.max(0, root.ordered.indexOf(id));
        Qt.callLater(root.reveal);
    }

    // The window used last before the current one, so Enter goes "back".
    function initialSelection() {
        let best = null;
        let bestTime = -1;
        for (const id of root.ordered) {
            const t = Niri.windows[id]?.focus_timestamp;
            const time = t ? t.secs + t.nanos / 1e9 : -1;
            if (id !== root.cameFrom && time > bestTime) {
                best = id;
                bestTime = time;
            }
        }
        if (best !== null)
            return best;
        return root.ordered.find(id => id !== root.cameFrom) ?? root.ordered[0] ?? null;
    }

    // Keep a selection while windows open and close.
    onOrderedChanged: {
        if (root.ordered.length === 0)
            root.selectedId = null;
        else if (root.selectedId === null)
            root.select(root.initialSelection());
        else if (root.ordered.indexOf(root.selectedId) < 0)
            root.select(root.ordered[Math.min(root._index, root.ordered.length - 1)]);
        else
            root._index = root.ordered.indexOf(root.selectedId);
    }
    onQueryChanged: if (query.trim() !== "" && ordered.length > 0) select(ordered[0])
    Component.onCompleted: if (selectedId === null && ordered.length > 0) select(initialSelection())

    function step(delta) {
        const n = root.ordered.length;
        if (n === 0)
            return;
        const i = root.ordered.indexOf(root.selectedId);
        root.select(root.ordered[(i + delta + n) % n]);
    }

    // Up and down: the nearest line of cards in that direction, then the card
    // closest sideways.
    function stepLine(dir) {
        const from = root.cards[root.selectedId];
        if (!from)
            return root.step(dir);
        const a = from.mapToItem(list, from.width / 2, from.height / 2);
        let best = null;
        let bestDy = 0;
        let bestDx = 0;
        for (const id of root.ordered) {
            const card = root.cards[id];
            if (!card)
                continue;
            const b = card.mapToItem(list, card.width / 2, card.height / 2);
            const dy = (b.y - a.y) * dir;
            const dx = Math.abs(b.x - a.x);
            if (dy < 1)
                continue;
            if (best === null || dy < bestDy - 1 || (dy < bestDy + 1 && dx < bestDx)) {
                best = id;
                bestDy = dy;
                bestDx = dx;
            }
        }
        if (best !== null)
            root.select(best);
    }

    // Scroll so that the selected card is visible (no animation).
    function reveal() {
        const card = root.cards[root.selectedId];
        if (!card)
            return;
        const top = card.mapToItem(list, 0, 0).y;
        if (top < scroll.contentY)
            scroll.contentY = Math.max(0, top - 4);
        else if (top + card.height > scroll.contentY + scroll.height)
            scroll.contentY = top + card.height - scroll.height + 4;
    }

    // ---------- actions ----------
    function go(id) {
        if (id === null || !Niri.windows[id])
            return;
        root.closeRequested();
        Niri.action(["focus-window", "--id", String(id)]);
    }

    function closeWindow(id) {
        if (id === null || !Niri.windows[id])
            return;
        Niri.action(["close-window", "--id", String(id)]);
    }

    function focusInput() {
        input.forceActiveFocus();
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.closeRequested()
    }

    // ---------- header: the search line ----------
    Item {
        id: header
        x: 48
        y: 32
        width: parent.width - 96
        height: 72

        TextInput {
            id: input
            anchors.left: parent.left
            anchors.leftMargin: 30
            anchors.right: count.left
            anchors.rightMargin: 24
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.fg
            selectionColor: Theme.borderInactive
            selectedTextColor: Theme.fg
            font.family: Theme.displayFont(text)
            font.pixelSize: 56
            font.weight: Font.DemiBold
            clip: true
            focus: true
            cursorDelegate: Item {}
            onTextChanged: root.query = text

            Keys.onPressed: event => {
                const ctrl = event.modifiers & Qt.ControlModifier;
                if (event.key === Qt.Key_Escape) {
                    if (input.text !== "")
                        input.text = "";
                    else
                        root.closeRequested();
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.go(root.selectedId);
                } else if (event.key === Qt.Key_Delete || (ctrl && event.key === Qt.Key_W)) {
                    if (!event.isAutoRepeat)
                        root.closeWindow(root.selectedId);
                } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab) {
                    root.step(1);
                } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) {
                    root.step(-1);
                } else if (event.key === Qt.Key_Down) {
                    root.stepLine(1);
                } else if (event.key === Qt.Key_Up) {
                    root.stepLine(-1);
                } else {
                    return;
                }
                event.accepted = true;
            }
        }

        Text {
            textFormat: Text.PlainText
            anchors.left: input.left
            anchors.verticalCenter: input.verticalCenter
            visible: input.text === ""
            text: Strings.t("Окна", "Windows")
            color: Theme.fgFaint
            font.family: Theme.displayFont(text)
            font.pixelSize: input.font.pixelSize
            font.weight: input.font.weight
        }

        // Static input cursor, never blinks.
        Rectangle {
            width: 4
            height: 46
            radius: Theme.pixel ? 0 : 2
            anchors.verticalCenter: parent.verticalCenter
            x: input.x + Math.min(input.cursorRectangle.x, input.width) - 10
            color: Theme.primary
        }

        Text {
            id: count
            textFormat: Text.PlainText
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: Strings.t("Открыто: ", "Open: ") + root.total
            color: Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: 16
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: Theme.outline
        }
    }

    // ---------- the workspaces ----------
    Flickable {
        id: scroll
        x: header.x
        anchors.top: header.bottom
        anchors.topMargin: 20
        anchors.bottom: hints.top
        anchors.bottomMargin: 20
        width: header.width
        contentWidth: width
        contentHeight: list.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        // A click between the cards leaves, like on the rest of the background.
        MouseArea {
            width: scroll.width
            height: Math.max(scroll.height, list.height)
            onClicked: root.closeRequested()
        }

        Column {
            id: list
            width: parent.width
            spacing: 18

            Repeater {
                // Keyed by workspace id, so cards are not rebuilt (and their
                // icons not reloaded) every time a title changes.
                model: ScriptModel {
                    values: root.sectors.map(s => s.ws)
                }

                Item {
                    id: sector
                    required property var modelData
                    readonly property var ws: Niri.workspaces.find(w => w.id === modelData) ?? null
                    width: list.width
                    height: Math.max(label.height, flow.height) + 19

                    Column {
                        id: label
                        width: 200
                        spacing: 4

                        Text {
                            textFormat: Text.PlainText
                            width: parent.width - 16
                            elide: Text.ElideRight
                            text: sector.ws ? root.workspaceName(sector.ws) : Strings.t("Другие", "Other")
                            color: Theme.fg
                            font.family: Theme.displayFont(text)
                            font.pixelSize: 26
                            font.weight: Font.DemiBold
                        }
                        // Red marks the workspace you are on.
                        Rectangle {
                            visible: sector.ws?.is_focused ?? false
                            width: 28
                            height: Theme.activeUnderline
                            color: Theme.primary
                        }
                        Text {
                            textFormat: Text.PlainText
                            visible: text !== ""
                            text: {
                                if (!sector.ws)
                                    return "";
                                const parts = [];
                                if (sector.ws.name)
                                    parts.push(Strings.t("стол ", "workspace ") + sector.ws.idx);
                                if (Quickshell.screens.length > 1)
                                    parts.push(sector.ws.output);
                                return parts.join(" · ");
                            }
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 13
                        }
                    }

                    Flow {
                        id: flow
                        x: label.width
                        width: parent.width - x
                        spacing: 10

                        Repeater {
                            model: ScriptModel {
                                values: (root.sectors.find(s => s.ws === sector.modelData)?.ids) ?? []
                            }

                            WindowCard {
                                id: card
                                required property var modelData
                                windowId: modelData
                                info: Niri.windows[modelData] ?? null
                                appTitle: info ? root.appName(info) : ""
                                screenWidth: root.width
                                maxWidth: flow.width
                                selected: root.selectedId === modelData
                                current: root.cameFrom === modelData
                                onPointed: root.select(modelData)
                                onActivated: root.go(modelData)
                                onCloseClicked: root.closeWindow(modelData)
                                Component.onCompleted: root.cards[modelData] = card
                                Component.onDestruction: {
                                    if (root.cards[windowId] === card)
                                        delete root.cards[windowId];
                                }
                            }
                        }
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1
                        color: Theme.divider
                    }
                }
            }
        }
    }

    Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        visible: root.ordered.length === 0
        text: root.total === 0 ? Strings.t("Открытых окон нет", "No open windows") : Strings.nothingFound
        color: Theme.fgVariant
        font.family: Theme.fontSans
        font.pixelSize: 18
    }

    Row {
        id: hints
        x: header.x
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        spacing: 28
        Hint { keys: ["← → ↑ ↓"]; label: Strings.hintSelect }
        Hint { keys: ["Enter"]; label: Strings.t("Перейти", "Go to") }
        Hint { keys: ["Delete"]; label: Strings.t("Закрыть окно", "Close window") }
        Hint { keys: ["Esc"]; label: Strings.t("Выйти", "Leave") }
    }
}
