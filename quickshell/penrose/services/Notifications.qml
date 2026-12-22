pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Penrose notification daemon (org.freedesktop.Notifications).
//
// Only one program can be the notification daemon, so this is off unless
// PENROSE_NOTIFICATIONS=on. `penrose-shell on` sets that and turns off
// Noctalia's daemon (notification.enable_daemon = false); `penrose-shell off`
// gives them back to Noctalia.
//
// Every notification stays in the list until it is dismissed (×, "Clear
// all", or the app withdraws it). A short card ("toast") shows new ones under
// the bar; it hides by itself after the app's timeout (6 s by default),
// except urgent ones, which stay until closed. "Do not disturb" keeps
// collecting them but shows no cards, except urgent ones.
Singleton {
    id: root

    readonly property bool enabled: Quickshell.env("PENROSE_NOTIFICATIONS") === "on"
    property bool dnd: Settings.dnd
    // Quick panel and bell set dnd directly (which drops the binding above),
    // so keep the settings file and the live value in step both ways.
    onDndChanged: Settings.set("notifications.dnd", dnd)
    Connections {
        target: Settings
        function onDndChanged() {
            if (root.dnd !== Settings.dnd)
                root.dnd = Settings.dnd;
        }
    }

    // Silent right now: "do not disturb", focus or game mode. Urgent
    // notifications are shown all the same.
    readonly property bool quiet: dnd || Modes.quiet
    onQuietChanged: {
        if (quiet)
            root.toasts = root.toasts.filter(t => root.isUrgent(t));
    }

    // Newest first.
    readonly property var list: loader.item ? Array.prototype.slice.call(loader.item.trackedNotifications.values).reverse() : []
    readonly property int count: list.length
    // Notifications shown as cards right now, newest first, at most maxToasts.
    property var toasts: []
    readonly property int maxToasts: 4

    // id -> arrival time; the protocol carries no timestamp.
    property var _times: ({})

    function arrivedAt(n) {
        return n ? (root._times[n.id] ?? null) : null;
    }

    function isUrgent(n) {
        return n && n.urgency === NotificationUrgency.Critical;
    }

    function hideToast(n) {
        root.toasts = root.toasts.filter(t => t !== n);
    }

    function dismiss(n) {
        root.hideToast(n);
        n.dismiss();
    }

    function clearAll() {
        root.toasts = [];
        for (const n of root.list)
            n.dismiss();
    }

    // The action the app marks "default" runs on a click on the card.
    function defaultAction(n) {
        return n ? (Array.prototype.find.call(n.actions, a => a.identifier === "default") ?? null) : null;
    }

    function invoke(n, action) {
        action.invoke();
        // Apps that want to stay after an action say so with "resident".
        if (!n.resident)
            root.dismiss(n);
        else
            root.hideToast(n);
    }

    // An app that floods the daemon must not fill the memory: past this many,
    // the oldest are dismissed.
    readonly property int maxKept: 200

    function _add(n) {
        n.tracked = true;
        const kept = root.list;
        for (let i = root.maxKept; i < kept.length; i++)
            kept[i].dismiss();
        const times = Object.assign({}, root._times);
        times[n.id] = new Date();
        root._times = times;
        n.closed.connect(() => {
            root.hideToast(n);
            const t = Object.assign({}, root._times);
            delete t[n.id];
            root._times = t;
        });
        // An app replacing its notification (same id, new text) updates the
        // same object; show its card again.
        n.summaryChanged.connect(() => root._show(n));
        n.bodyChanged.connect(() => root._show(n));
        root._show(n);
    }

    function _show(n) {
        if (root.quiet && !root.isUrgent(n))
            return;
        const rest = root.toasts.filter(t => t !== n);
        root.toasts = [n].concat(rest).slice(0, root.maxToasts);
    }

    LazyLoader {
        id: loader
        active: root.enabled

        NotificationServer {
            keepOnReload: true
            bodySupported: true
            // Plain text only: markup and links from apps are shown as text.
            bodyMarkupSupported: false
            bodyHyperlinksSupported: false
            bodyImagesSupported: false
            actionsSupported: true
            imageSupported: true
            persistenceSupported: true
            onNotification: n => root._add(n)
        }
    }

    // qs -c penrose ipc call notifications <toggleDnd|clear|dismissLatest>
    IpcHandler {
        target: "notifications"

        function toggleDnd(): void {
            root.dnd = !root.dnd;
        }
        function clear(): void {
            root.clearAll();
        }
        function dismissLatest(): void {
            const n = root.toasts[0] ?? root.list[0];
            if (n)
                root.dismiss(n);
        }
    }
}
