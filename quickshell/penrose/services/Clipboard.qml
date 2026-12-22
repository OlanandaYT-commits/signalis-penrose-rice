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
    readonly property bool collect: Settings.clipboardEnabled
    // [{ id, text, image }] newest first; image entries carry a short description.
    property var entries: []

    function refresh() {
        if (root.available)
            lister.running = true;
    }

    // Puts an entry back on the clipboard. Only the numeric id is on the
    // command line, never the content.
    function copy(entry) {
        if (entry.pinned) {
            Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "sh", entry.full]);
            return;
        }
        Quickshell.execDetached(["sh", "-c", "printf '%s\\t\\n' \"$1\" | cliphist decode | wl-copy", "sh", String(entry.id)]);
    }

    // Copies an entry and pastes it into the window that had focus before
    // the clipboard opened (wtype presses Ctrl+V, or Ctrl+Shift+V in a
    // terminal). Without wtype it only copies.
    readonly property var terminals: ["kitty", "ghostty", "com.mitchellh.ghostty", "foot", "footclient", "Alacritty", "alacritty", "org.wezfurlong.wezterm", "konsole", "org.kde.konsole", "xterm", "st"]
    property string targetApp: ""
    property bool canPaste: false

    function paste(entry) {
        const shift = root.terminals.indexOf(root.targetApp) >= 0 ? "1" : "";
        const keys = "if [ -n \"$3\" ]; then wtype -M ctrl -M shift -k v -m shift -m ctrl; else wtype -M ctrl -k v -m ctrl; fi";
        if (entry.pinned) {
            Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy; " + (root.canPaste ? "sleep 0.3; " + keys.replace(/\$3/g, "$2") : ""), "sh", entry.full, shift]);
            return;
        }
        Quickshell.execDetached(["sh", "-c", "printf '%s\\t\\n' \"$1\" | cliphist decode | wl-copy; " + (root.canPaste ? "sleep 0.3; " + keys.replace(/\$3/g, "$2") : ""), "sh", String(entry.id), shift]);
    }

    // ---- Preview of the selected entry: full text or the picture ----
    property var previewEntry: null
    property string previewText: ""
    property string previewImage: ""
    readonly property string cacheDir: (Quickshell.env("XDG_RUNTIME_DIR") ?? "/tmp") + "/penrose-clipboard"

    function preview(entry) {
        if (root.previewEntry && entry && root.previewEntry.id === entry.id && root.previewEntry.pinned === entry.pinned)
            return;
        root.previewEntry = entry;
        root.previewText = "";
        root.previewImage = "";
        if (!entry)
            return;
        if (entry.pinned) {
            root.previewText = entry.full;
            return;
        }
        previewer.running = false;
        previewer.entryId = entry.id;
        if (entry.image) {
            previewer.command = ["sh", "-c", "mkdir -p \"$2\" && f=\"$2/$1.img\" && { [ -s \"$f\" ] || printf '%s\\t\\n' \"$1\" | cliphist decode > \"$f\"; } && printf '%s' \"$f\"", "sh", String(entry.id), root.cacheDir];
        } else {
            previewer.command = ["sh", "-c", "printf '%s\\t\\n' \"$1\" | cliphist decode | head -c 6000", "sh", String(entry.id)];
        }
        previewer.image = entry.image;
        previewer.running = true;
    }

    Process {
        id: previewer
        property int entryId: -1
        property bool image: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.previewEntry || root.previewEntry.pinned || root.previewEntry.id !== previewer.entryId)
                    return;
                if (previewer.image)
                    root.previewImage = text !== "" ? "file://" + text : "";
                else
                    root.previewText = text;
            }
        }
    }

    // ---- Pinned texts: kept in a file, shown above the history ----
    readonly property string pinsPath: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/penrose/clipboard-pins.json"
    property var pins: []   // [string]
    readonly property var pinnedEntries: root.pins.map((t, i) => ({ id: -1 - i, text: t, full: t, image: false, pinned: true }))

    function togglePin(entry) {
        if (!entry || entry.image)
            return;
        if (entry.pinned) {
            root.pins = root.pins.filter(t => t !== entry.full);
            root._savePins();
            return;
        }
        pinner.running = false;
        pinner.command = ["sh", "-c", "printf '%s\\t\\n' \"$1\" | cliphist decode | head -c 8000", "sh", String(entry.id)];
        pinner.running = true;
    }

    function _savePins() {
        pinsFile.setText(JSON.stringify(root.pins));
    }

    Process {
        id: pinner
        stdout: StdioCollector {
            onStreamFinished: {
                if (text === "" || root.pins.indexOf(text) >= 0)
                    return;
                root.pins = [text].concat(root.pins).slice(0, 30);
                root._savePins();
            }
        }
    }

    // The state folder may not exist yet; FileView does not create it.
    Process {
        running: true
        command: ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\"", "sh", root.pinsPath]
    }

    FileView {
        id: pinsFile
        path: root.pinsPath
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                const list = JSON.parse(text());
                root.pins = Array.isArray(list) ? list.filter(t => typeof t === "string") : [];
            } catch (e) {
                root.pins = [];
            }
        }
    }

    function remove(entry) {
        if (entry.pinned) {
            root.togglePin(entry);
            return;
        }
        root.entries = root.entries.filter(e => e.id !== entry.id);
        Quickshell.execDetached(["sh", "-c", "printf '%s\\t\\n' \"$1\" | cliphist delete", "sh", String(entry.id)]);
    }

    // Clears the history; pinned texts stay.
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

    onPanelOpenChanged: {
        if (panelOpen) {
            // The window that had focus is where Enter pastes.
            root.targetApp = Niri.focusedWindow?.app_id ?? "";
            refresh();
        } else {
            root.preview(null);
            previewer.running = false;
            // Picture previews live in XDG_RUNTIME_DIR, which is RAM: drop
            // them, the history itself stays in cliphist.
            Quickshell.execDetached(["rm", "-rf", "--", root.cacheDir]);
        }
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v wtype >/dev/null && echo paste; command -v cliphist && command -v wl-paste && command -v wl-copy"]
        stdout: StdioCollector {
            onStreamFinished: root.canPaste = text.indexOf("paste") >= 0
        }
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
        command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--type", "text", "--watch", "cliphist", "-max-items", "1000000", "store"]
    }
    Process {
        running: root.available && root.collect
        command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--type", "image", "--watch", "cliphist", "-max-items", "1000000", "store"]
    }

    // The history stays between sessions; only its size is limited.
    // Settings "clipboard.limitGb" (default 2): past it, the oldest entries
    // go first. cliphist itself would keep only 750 entries, so it is told
    // to keep (almost) any number and bin/penrose-clip-trim counts bytes.
    readonly property real limitGiB: {
        const v = Number(Settings.value("clipboard.limitGb"));
        return v > 0 ? v : 2;
    }
    Process {
        id: trimmer
        command: [Quickshell.shellPath("bin/penrose-clip-trim"), String(Math.round(root.limitGiB * 1073741824))]
        onExited: if (root.panelOpen) root.refresh()
    }
    Timer {
        // Shortly after start, then every 10 minutes.
        running: root.available && root.collect
        interval: 600000
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!trimmer.running) trimmer.running = true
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
