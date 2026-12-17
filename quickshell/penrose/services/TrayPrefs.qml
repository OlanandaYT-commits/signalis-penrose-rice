pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

// Which tray icons sit on the bar and which wait under the arrow.
//
// With "tray.overflow" on (the default) the bar shows only pinned icons and
// icons that ask for attention; the rest open from the arrow, so a dozen
// background apps (Discord, Steam...) do not fill the bar. A hidden icon is
// never on the bar, not even when it asks for attention; it still waits
// under the arrow, dimmed, so it can be shown again. Both lists live in
// ~/.config/penrose/settings.json as app ids ("tray.pinned", "tray.hidden").
Singleton {
    id: root

    readonly property bool overflow: Settings.value("tray.overflow")
    readonly property var pinned: root._list("tray.pinned")
    readonly property var hidden: root._list("tray.hidden")

    // Every tray item, and the ones that are not on the bar.
    readonly property var items: SystemTray.items.values
    readonly property var underArrow: root.items.filter(i => !root.onBar(i))

    function _list(key) {
        const v = Settings.value(key);
        return Array.isArray(v) ? v.filter(s => typeof s === "string") : [];
    }

    // The name an icon is remembered by. Apps keep their id between runs.
    function key(item) {
        return String(item?.id || item?.title || "");
    }

    function title(item) {
        return item?.tooltipTitle || item?.title || item?.id || "";
    }

    function isPinned(item) {
        return root.pinned.indexOf(root.key(item)) >= 0;
    }

    function isHidden(item) {
        return root.hidden.indexOf(root.key(item)) >= 0;
    }

    function wantsAttention(item) {
        return item?.status === Status.NeedsAttention;
    }

    function onBar(item) {
        if (!item || root.isHidden(item))
            return false;
        return !root.overflow || root.isPinned(item) || root.wantsAttention(item);
    }

    function _set(key, list, item, on) {
        const k = root.key(item);
        if (k === "")
            return;
        const next = list.filter(s => s !== k);
        if (on)
            next.push(k);
        Settings.set(key, next);
    }

    // Pinning shows the icon again; hiding unpins it.
    function setPinned(item, on) {
        root._set("tray.pinned", root.pinned, item, on);
        if (on)
            root._set("tray.hidden", root.hidden, item, false);
    }

    function setHidden(item, on) {
        root._set("tray.hidden", root.hidden, item, on);
        if (on)
            root._set("tray.pinned", root.pinned, item, false);
    }

    function showAll() {
        Settings.set("tray.hidden", []);
    }
}
