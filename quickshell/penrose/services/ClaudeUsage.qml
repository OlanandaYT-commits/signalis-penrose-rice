pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Claude usage limits (5 hours and 7 days), read from the file that
// bin/penrose-claude-usage writes when Claude Code runs. Only numbers that
// Claude Code reported are shown. A window whose reset time has passed is
// dropped, because its number is no longer true.
Singleton {
    id: root

    readonly property string path: {
        const xdg = Quickshell.env("XDG_CACHE_HOME");
        return (xdg ? xdg : Quickshell.env("HOME") + "/.cache") + "/penrose/claude-usage.json";
    }

    property var _data: ({})
    // Claude Code has been used on this computer. Without it the bar cell
    // has nothing to show and is hidden.
    property bool installed: false
    Process {
        running: true
        command: ["sh", "-c", "test -d \"${CLAUDE_CONFIG_DIR:-$HOME/.claude}\""]
        onExited: code => root.installed = code === 0
    }
    // Seconds since epoch, refreshed once a minute so expired windows drop out.
    property real now: Date.now() / 1000

    function _live(w) {
        if (!w || typeof w.used !== "number")
            return null;
        if (w.resets_at && w.resets_at <= root.now)
            return null;
        return w;
    }

    readonly property var session: _live(_data.five_hour)
    readonly property var week: _live(_data.seven_day)
    readonly property bool hasData: session !== null || week !== null
    readonly property real updated: _data.updated ?? 0
    // Minutes since Claude Code last reported.
    readonly property int ageMinutes: updated > 0 ? Math.max(0, Math.round((now - updated) / 60)) : 0
    readonly property bool stale: ageMinutes > 30

    // 0..100 or -1 when unknown.
    readonly property real sessionPercent: session ? session.used : -1
    readonly property real weekPercent: week ? week.used : -1

    function resetText(w) {
        if (!w || !w.resets_at)
            return "";
        const left = Math.max(0, w.resets_at - root.now);
        const d = Math.floor(left / 86400);
        const h = Math.floor((left % 86400) / 3600);
        const m = Math.floor((left % 3600) / 60);
        return d > 0 ? d + Strings.unitDay + h + Strings.unitHour
                     : (h > 0 ? h + Strings.unitHour + m + Strings.unitMin : m + Strings.unitMin);
    }

    FileView {
        path: root.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const parsed = JSON.parse(text());
                root._data = parsed && typeof parsed === "object" ? parsed : ({});
            } catch (e) {
                root._data = ({});
            }
            root.now = Date.now() / 1000;
        }
    }

    // Without Claude Code running: ask Anthropic every 5 minutes with the
    // sign-in Claude Code keeps (switch: settings "claude.fetch").
    Process {
        id: fetcher
        command: [Quickshell.shellPath("bin/penrose-claude-usage"), "fetch"]
    }
    Timer {
        interval: 300000
        running: Settings.value("claude.fetch")
        repeat: true
        triggeredOnStart: true
        onTriggered: fetcher.running = true
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.now = Date.now() / 1000
    }
}
