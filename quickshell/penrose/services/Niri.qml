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
    // Unnamed ones fall back to their index, which niri resolves on the
    // focused output. GUESS: fine for one monitor; multi-monitor setups with
    // unnamed workspaces may need focus-monitor first.
    function focusWorkspace(ws) {
        action(["focus-workspace", ws.name ? ws.name : String(ws.idx)]);
    }

    function focusWorkspaceRelative(delta) {
        action([delta > 0 ? "focus-workspace-down" : "focus-workspace-up"]);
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
        } else if (event.KeyboardLayoutsChanged) {
            const kl = event.KeyboardLayoutsChanged.keyboard_layouts;
            root.keyboardLayouts = kl.names;
            root.keyboardLayoutIndex = kl.current_idx;
        } else if (event.KeyboardLayoutSwitched) {
            root.keyboardLayoutIndex = event.KeyboardLayoutSwitched.idx;
        } else if (event.OverviewOpenedOrClosed) {
            root.overviewOpen = event.OverviewOpenedOrClosed.is_open;
        }
        // Other events (window layouts, cast, config reload, ...) are ignored for now.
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
            if (!running)
                reconnect.restart();
        }
        onExited: (code, status) => console.warn("Niri: event stream exited with", code, "- reconnecting")
    }

    Timer {
        id: reconnect
        interval: 3000
        onTriggered: stream.running = true
    }
}
