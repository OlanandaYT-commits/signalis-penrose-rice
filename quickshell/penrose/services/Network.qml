pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Wi-Fi through NetworkManager's nmcli. Polled every 10 s (every 3 s while
// the Wi-Fi popup is open); nothing here runs a scan on its own except
// when the popup opens.
Singleton {
    id: root

    property bool popupOpen: false
    property bool enabled: true
    property bool available: false
    property var networks: []        // [{ ssid, signal (0..100), secure, active, saved }]
    readonly property var current: networks.find(n => n.active) ?? null
    property var saved: []           // connection names of saved Wi-Fi profiles
    property string busySsid: ""
    property string error: ""

    function refresh() { lister.running = true; }

    function rescan() {
        scanner.running = true;
    }

    function setEnabled(on) {
        Quickshell.execDetached(["nmcli", "radio", "wifi", on ? "on" : "off"]);
        root.enabled = on;
        delayed.restart();
    }

    // Connect to a network: saved ones come up by name, open ones need
    // nothing, others need the password typed in the popup.
    function connect(ssid, password) {
        root.error = "";
        root.busySsid = ssid;
        if (root.saved.indexOf(ssid) >= 0 && !password)
            connector.command = ["nmcli", "--wait", "20", "connection", "up", "id", ssid];
        else if (password)
            connector.command = ["nmcli", "--wait", "20", "device", "wifi", "connect", ssid, "password", password];
        else
            connector.command = ["nmcli", "--wait", "20", "device", "wifi", "connect", ssid];
        connector.running = true;
    }

    function disconnect() {
        if (root.current)
            Quickshell.execDetached(["nmcli", "connection", "down", "id", root.current.ssid]);
        delayed.restart();
    }

    // Splits an nmcli -t line on ":" that are not escaped as "\:".
    function _fields(line) {
        const out = [];
        let cur = "";
        for (let i = 0; i < line.length; i++) {
            const c = line[i];
            if (c === "\\" && i + 1 < line.length) {
                cur += c + line[i + 1];
                i++;
            } else if (c === ":") {
                out.push(cur);
                cur = "";
            } else {
                cur += c;
            }
        }
        out.push(cur);
        return out;
    }

    function _unescape(field) {
        return field.replace(/\\:/g, ":").replace(/\\\\/g, "\\");
    }

    function _parse(text) {
        const lines = text.split("\n");
        const radio = lines.shift() ?? "";
        root.enabled = radio.trim() === "enabled";
        const savedNames = [];
        const nets = {};
        for (const line of lines) {
            if (line.startsWith("SAVED:")) {
                savedNames.push(line.slice(6));
                continue;
            }
            // IN-USE:SSID:SIGNAL:SECURITY, colons in the SSID are escaped.
            const parts = root._fields(line);
            if (parts.length < 4 || parts[1] === "")
                continue;
            const ssid = root._unescape(parts[1]);
            const n = { ssid: ssid, signal: Number(parts[2]) || 0, secure: parts[3] !== "" && parts[3] !== "--", active: parts[0] === "*" };
            const prev = nets[ssid];
            if (!prev || n.active || (!prev.active && n.signal > prev.signal))
                nets[ssid] = n;
        }
        root.saved = savedNames;
        const list = Object.values(nets);
        for (const n of list)
            n.saved = savedNames.indexOf(n.ssid) >= 0;
        list.sort((a, b) => (b.active - a.active) || (b.saved - a.saved) || (b.signal - a.signal));
        root.networks = list.slice(0, 12);
        root.available = true;
    }

    Process {
        id: lister
        command: ["sh", "-c", "nmcli -t -f WIFI general; nmcli -t -f NAME,TYPE connection show | sed -n 's/^\\(.*\\):802-11-wireless$/SAVED:\\1/p'; nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list --rescan no"]
        stdout: StdioCollector {
            onStreamFinished: root._parse(text)
        }
    }

    Process {
        id: scanner
        command: ["nmcli", "device", "wifi", "rescan"]
        onExited: delayed.restart()
    }

    Process {
        id: connector
        stderr: StdioCollector {
            onStreamFinished: {
                const t = text.trim();
                if (t !== "")
                    root.error = t.replace(/^Error:\s*/, "");
            }
        }
        onExited: code => {
            root.busySsid = "";
            if (code !== 0 && root.error === "")
                root.error = Strings.t("Не удалось подключиться", "Could not connect");
            root.refresh();
        }
    }

    Timer {
        id: delayed
        interval: 1500
        onTriggered: root.refresh()
    }

    Timer {
        interval: root.popupOpen ? 3000 : 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
