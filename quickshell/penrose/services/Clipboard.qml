pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Clipboard history through cliphist (needs cliphist and wl-clipboard).
// The shell itself feeds cliphist with everything copied, text and pictures,
// unless PENROSE_CLIPBOARD=off (for example when another history runs).
// Entries are only listed while the clipboard window is open.
Singleton {
    id: root

    property bool panelOpen: false
    property bool available: false
    property bool checked: false
    readonly property bool collect: Quickshell.env("PENROSE_CLIPBOARD") !== "off"
    // [{ id, text, image }] newest first; image entries carry a short description.
    property var entries: []

    function refresh() {
        if (root.available)
            lister.running = true;
    }

    // Puts an entry back on the clipboard. Only the numeric id is on the
    // command line, never the content.
    function copy(entry) {
        Quickshell.execDetached(["sh", "-c", "printf '%s\\t\\n' \"$1\" | cliphist decode | wl-copy", "sh", String(entry.id)]);
    }

    function remove(entry) {
        root.entries = root.entries.filter(e => e.id !== entry.id);
        Quickshell.execDetached(["sh", "-c", "printf '%s\\t\\n' \"$1\" | cliphist delete", "sh", String(entry.id)]);
    }

    function wipe() {
        root.entries = [];
        Quickshell.execDetached(["cliphist", "wipe"]);
    }

    // "[[ binary data 12 KiB png 800x600 ]]" -> "png 800×600, 12 KiB"
    function _describeImage(preview) {
        const m = /\[\[ binary data (.+?) (\w+) (\d+)x(\d+) \]\]/.exec(preview);
        if (!m)
            return preview;
        return m[2] + " " + m[3] + "×" + m[4] + ", " + m[1];
    }

    function _parse(text) {
        const out = [];
        for (const line of text.split("\n")) {
            const tab = line.indexOf("\t");
            if (tab <= 0)
                continue;
            const id = Number(line.slice(0, tab));
            const preview = line.slice(tab + 1);
            const image = preview.startsWith("[[ binary data");
            out.push({ id: id, text: image ? root._describeImage(preview) : preview, image: image });
            if (out.length >= 300)
                break;
        }
        root.entries = out;
    }

    onPanelOpenChanged: if (panelOpen) refresh()

    Process {
        running: true
        command: ["sh", "-c", "command -v cliphist && command -v wl-paste && command -v wl-copy"]
        onExited: code => {
            root.available = code === 0;
            root.checked = true;
            if (root.panelOpen)
                root.refresh();
        }
    }

    Process {
        id: lister
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: root._parse(text)
        }
    }

    // Feed the history. wl-paste --watch runs cliphist on every copy.
    // setpriv --pdeathsig: the watchers stop with the bar, even when it is
    // killed, so a restart never leaves a second set storing everything twice.
    Process {
        running: root.available && root.collect
        command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--type", "text", "--watch", "cliphist", "store"]
    }
    Process {
        running: root.available && root.collect
        command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--type", "image", "--watch", "cliphist", "store"]
    }

    // qs -c penrose ipc call clipboard toggle
    IpcHandler {
        target: "clipboard"

        function toggle(): void {
            root.panelOpen = !root.panelOpen;
        }
        function open(): void {
            root.panelOpen = true;
        }
        function hide(): void {
            root.panelOpen = false;
        }
    }
}
