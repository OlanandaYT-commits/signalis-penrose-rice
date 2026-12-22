import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.plugins
import qs.services

// Desktop widgets: the built-in ones (clock, load, note, player, Claude
// limits) and the "desktop" plugins. One transparent window on the
// background layer of the first screen, under every other window. Only the
// widgets themselves take the mouse (the rest of the window is click-through),
// and the keyboard only while you type in the note. Drag a widget by its
// title strip; the place is remembered (DesktopState). New widgets without a
// place line up down the right edge, below the bar.
Scope {
    id: root

    readonly property var builtins: [
        { "id": "clock", "key": "desktop.clock", "ru": "Часы и дата", "en": "Clock and date" },
        { "id": "system", "key": "desktop.system", "ru": "Нагрузка", "en": "System load" },
        { "id": "notes", "key": "desktop.notes", "ru": "Заметка", "en": "Note" },
        { "id": "media", "key": "desktop.media", "ru": "Плеер", "en": "Player" },
        { "id": "claude", "key": "desktop.claude", "ru": "Лимиты Claude", "en": "Claude limits" }
    ]

    // What is shown now: [{id, kind, title, plugin?}].
    readonly property var shown: {
        const list = [];
        // Game mode takes the widgets down; their places are kept.
        if (Modes.game)
            return list;
        for (const b of root.builtins)
            if (Settings.value(b.key))
                list.push({ "id": b.id, "kind": "builtin", "title": Strings.ru ? b.ru : b.en });
        for (const p of Plugins.desktop)
            list.push({ "id": "plugin:" + p.id, "kind": "plugin", "title": Plugins.tr(p.name), "plugin": p });
        return list;
    }

    PanelWindow {
        id: win

        screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
        visible: Settings.value("desktop.enabled") && root.shown.length > 0
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "penrose-desktop"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        // Clicks anywhere except on a widget go to whatever is behind.
        mask: Region {
            regions: masks.list
        }

        readonly property int gap: 16
        readonly property int top: Theme.barHeight + 20
        readonly property int grid: 8

        // Automatic places: down the right edge, a new column to the left
        // when a column is full. Recomputed whenever a size changes.
        property var autoPos: ({})
        function relayout() {
            const out = {};
            let x = win.width - win.gap;
            let y = win.top;
            let colW = 0;
            for (let i = 0; i < rep.count; i++) {
                const it = rep.itemAt(i);
                if (!it)
                    continue;
                if (y + it.height > win.height - win.gap && colW > 0) {
                    x -= colW + win.gap;
                    y = win.top;
                    colW = 0;
                }
                out[it.wid] = [x - it.width, y];
                y += it.height + win.gap;
                colW = Math.max(colW, it.width);
            }
            win.autoPos = out;
        }
        onWidthChanged: Qt.callLater(relayout)
        onHeightChanged: Qt.callLater(relayout)

        Repeater {
            id: rep
            model: root.shown

            DeskFrame {
                id: card

                required property var modelData
                readonly property string wid: modelData.id
                readonly property var saved: DesktopState.pos(wid)
                property bool dragging: false
                property real dragX: 0
                property real dragY: 0
                property real grabX: 0
                property real grabY: 0
                // This card's part of the window that takes the mouse.
                readonly property Region region: Region {
                    item: card
                }

                title: modelData.title
                movable: !Settings.value("desktop.locked")
                bodyWidth: Math.max(60, card.content_ ? card.content_.implicitWidth : 60)
                bodyHeight: Math.max(20, card.content_ ? card.content_.implicitHeight : 20)
                // The widget's own top item (built-in or plugin).
                readonly property var content_: {
                    const l = loader.item;
                    return l ? l.item : null;
                }

                function clampX(v) { return Math.max(0, Math.min(win.width - width, v)); }
                function clampY(v) { return Math.max(Theme.barHeight + 4, Math.min(win.height - height, v)); }

                x: dragging ? dragX : (saved ? clampX(saved[0]) : (win.autoPos[wid] ? win.autoPos[wid][0] : win.width))
                y: dragging ? dragY : (saved ? clampY(saved[1]) : (win.autoPos[wid] ? win.autoPos[wid][1] : win.top))

                onImplicitWidthChanged: Qt.callLater(win.relayout)
                onImplicitHeightChanged: Qt.callLater(win.relayout)
                Component.onCompleted: Qt.callLater(win.relayout)

                onDragStarted: (mx, my) => {
                    card.grabX = mx;
                    card.grabY = my;
                    card.dragX = card.x;
                    card.dragY = card.y;
                    card.dragging = true;
                }
                onDragMoved: (mx, my) => {
                    if (!card.dragging)
                        return;
                    // The strip sits at the top-left of the card, so its own
                    // coordinates are the card's; the card moves under the
                    // pointer, so move by the pointer's offset from the grab.
                    card.dragX = card.clampX(card.dragX + mx - card.grabX);
                    card.dragY = card.clampY(card.dragY + my - card.grabY);
                }
                onDragEnded: {
                    if (!card.dragging)
                        return;
                    const g = win.grid;
                    DesktopState.setPos(card.wid, card.clampX(Math.round(card.dragX / g) * g), card.clampY(Math.round(card.dragY / g) * g));
                    card.dragging = false;
                }

                Loader {
                    id: loader
                    sourceComponent: card.modelData.kind === "plugin" ? pluginBox : builtinBox
                }

                Component {
                    id: builtinBox
                    Loader {
                        id: inner
                        source: {
                            switch (card.wid) {
                            case "clock": return "ClockWidget.qml";
                            case "system": return "SystemWidget.qml";
                            case "notes": return "NotesWidget.qml";
                            case "media": return "MediaWidget.qml";
                            default: return "ClaudeWidget.qml";
                            }
                        }
                    }
                }
                Component {
                    id: pluginBox
                    PluginLoader {
                        plugin: card.modelData.plugin
                        screenName: win.screen ? win.screen.name : ""
                    }
                }
            }
        }

        // The input regions are the cards' own (card.region), collected
        // whenever a card appears or goes. (They used to be made by an
        // Instantiator that looked a card up once, before it existed, so
        // every region stayed empty and no click ever reached a widget.)
        QtObject {
            id: masks
            property var list: []
            function refresh() {
                const l = [];
                for (let i = 0; i < rep.count; i++) {
                    const it = rep.itemAt(i);
                    if (it)
                        l.push(it.region);
                }
                masks.list = l;
            }
        }
        Connections {
            target: rep
            function onItemAdded() { Qt.callLater(masks.refresh); }
            function onCountChanged() { Qt.callLater(masks.refresh); }
            function onItemRemoved() { Qt.callLater(masks.refresh); }
        }
    }
}
