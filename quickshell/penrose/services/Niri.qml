pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Niri state, fed by `niri msg --json event-stream`.
// Quickshell has no built-in Niri module, so this singleton keeps its own
// copy of the compositor state. On connect, niri sends the full state
// (WorkspacesChanged, WindowsChanged, KeyboardLayoutsChanged, ...), then
// incremental events. If niri restarts, the stream is reopened.
Singleton {
    id: root

    // Sorted by output, then idx. Each item is niri's Workspace object:
    // { id, idx, name, output, is_active, is_focused, is_urgent, active_window_id }
    property var workspaces: []
    // id -> niri Window object { id, title, app_id, workspace_id, is_focused, ... }
    property var windows: ({})
    property var focusedWindowId: null
    readonly property var focusedWindow: focusedWindowId !== null ? (windows[focusedWindowId] ?? null) : null

    property var keyboardLayouts: []
    property int keyboardLayoutIndex: 0
    readonly property string keyboardLayout: keyboardLayouts[keyboardLayoutIndex] ?? ""

    property bool overviewOpen: false
    // stream_id -> niri Cast (screen sharing and recording), see services/Casts.qml
    property var casts: ({})
    readonly property bool connected: stream.running

    function workspacesOn(outputName) {
        return workspaces.filter(ws => ws.output === outputName);
    }

    function windowCount(workspaceId) {
        let n = 0;
        for (const key in windows)
            if (windows[key].workspace_id === workspaceId)
                n++;
        return n;
    }

    // Named workspaces are addressed by name, which works from any output.
    // Unnamed ones are addressed by index, which niri resolves on the focused
    // output, so that output is focused first (a click on another monitor's
    // bar would otherwise switch the wrong monitor).
    function focusWorkspace(ws) {
        if (ws.name)
            action(["focus-workspace", ws.name]);
        else
            root._onOutput(ws.output, ["focus-workspace", String(ws.idx)]);
    }

    // Wheel over a bar: move on that bar's output.
    function focusWorkspaceRelative(delta, outputName) {
        root._onOutput(outputName, [delta > 0 ? "focus-workspace-down" : "focus-workspace-up"]);
    }

    function _onOutput(outputName, args) {
        const focused = root.workspaces.find(w => w.is_focused);
        if (!outputName || (focused && focused.output === outputName)) {
            action(args);
            return;
        }
        Quickshell.execDetached(["sh", "-c", 'niri msg action focus-monitor "$1" && shift && niri msg action "$@"',
            "sh", outputName].concat(args));
    }

    function switchKeyboardLayout() {
        action(["switch-layout", "next"]);
    }

    function action(args) {
        Quickshell.execDetached(["niri", "msg", "action"].concat(args));
    }

    function _sortWorkspaces(list) {
        return list.slice().sort((a, b) => {
            if (a.output !== b.output)
                return (a.output ?? "").localeCompare(b.output ?? "");
            return a.idx - b.idx;
        });
    }

    function _updateWorkspace(id, patch) {
        root.workspaces = root.workspaces.map(ws => ws.id === id ? Object.assign({}, ws, patch(ws)) : ws);
    }

    function _updateWindow(id, patch) {
        if (!root.windows[id])
            return;
        const map = Object.assign({}, root.windows);
        map[id] = Object.assign({}, map[id], patch);
        root.windows = map;
    }

    function _handle(event) {
        if (event.WorkspacesChanged) {
            root.workspaces = _sortWorkspaces(event.WorkspacesChanged.workspaces);
        } else if (event.WorkspaceActivated) {
            const ev = event.WorkspaceActivated;
            const target = root.workspaces.find(ws => ws.id === ev.id);
            if (!target)
                return;
            root.workspaces = root.workspaces.map(ws => {
                const copy = Object.assign({}, ws);
                if (ws.output === target.output)
                    copy.is_active = ws.id === ev.id;
                if (ev.focused)
                    copy.is_focused = ws.id === ev.id;
                return copy;
            });
        } else if (event.WorkspaceUrgencyChanged) {
            const ev = event.WorkspaceUrgencyChanged;
            _updateWorkspace(ev.id, () => ({ is_urgent: ev.urgent }));
        } else if (event.WorkspaceActiveWindowChanged) {
            const ev = event.WorkspaceActiveWindowChanged;
            _updateWorkspace(ev.workspace_id, () => ({ active_window_id: ev.active_window_id }));
        } else if (event.WindowsChanged) {
            const map = {};
            root.focusedWindowId = null;
            for (const w of event.WindowsChanged.windows) {
                map[w.id] = w;
                if (w.is_focused)
                    root.focusedWindowId = w.id;
            }
            root.windows = map;
        } else if (event.WindowOpenedOrChanged) {
            const w = event.WindowOpenedOrChanged.window;
            const map = Object.assign({}, root.windows);
            map[w.id] = w;
            root.windows = map;
            if (w.is_focused)
                root.focusedWindowId = w.id;
        } else if (event.WindowClosed) {
            const map = Object.assign({}, root.windows);
            delete map[event.WindowClosed.id];
            root.windows = map;
            if (root.focusedWindowId === event.WindowClosed.id)
                root.focusedWindowId = null;
        } else if (event.WindowFocusChanged) {
            root.focusedWindowId = event.WindowFocusChanged.id;
        } else if (event.WindowLayoutsChanged) {
            // Columns and sizes: the window list (windows/) is laid out by them.
            for (const [id, layout] of event.WindowLayoutsChanged.changes)
                _updateWindow(id, { layout: layout });
        } else if (event.WindowFocusTimestampChanged) {
            const ev = event.WindowFocusTimestampChanged;
            _updateWindow(ev.id, { focus_timestamp: ev.focus_timestamp });
        } else if (event.WindowUrgencyChanged) {
            const ev = event.WindowUrgencyChanged;
            _updateWindow(ev.id, { is_urgent: ev.urgent });
        } else if (event.KeyboardLayoutsChanged) {
            const kl = event.KeyboardLayoutsChanged.keyboard_layouts;
            root.keyboardLayouts = kl.names;
            root.keyboardLayoutIndex = kl.current_idx;
        } else if (event.KeyboardLayoutSwitched) {
            root.keyboardLayoutIndex = event.KeyboardLayoutSwitched.idx;
        } else if (event.OverviewOpenedOrClosed) {
            root.overviewOpen = event.OverviewOpenedOrClosed.is_open;
        } else if (event.CastsChanged) {
            const map = {};
            for (const c of event.CastsChanged.casts)
                map[c.stream_id] = c;
            root.casts = map;
        } else if (event.CastStartedOrChanged) {
            const c = event.CastStartedOrChanged.cast;
            root.casts = Object.assign({}, root.casts, { [c.stream_id]: c });
        } else if (event.CastStopped) {
            const map = Object.assign({}, root.casts);
            delete map[event.CastStopped.stream_id];
            root.casts = map;
        }
        // Other events (config reload, ...) are ignored for now.
    }

    Process {
        id: stream
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (!line)
                    return;
                try {
                    root._handle(JSON.parse(line));
                } catch (e) {
                    console.warn("Niri: bad event", e, line);
                }
            }
        }
        // Also covers the case where `niri` is not running or not installed:
        // the process then never starts, so `exited` alone is not enough.
        onRunningChanged: {
            if (!running) {
                root.casts = ({});
                reconnect.restart();
            }
        }
        onExited: (code, status) => console.warn("Niri: event stream exited with", code, "- reconnecting")
    }

    Timer {
        id: reconnect
        interval: 3000
        onTriggered: stream.running = true
    }
}
