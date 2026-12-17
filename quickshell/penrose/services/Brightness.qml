pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Screen brightness through brightnessctl (must be installed).
// GUESS: the first backlight device brightnessctl picks is the right one.
Singleton {
    id: root

    property real value: 0      // 0..1
    property bool available: false
    property string device: ""
    property int maxRaw: 0
    property int _raw: -1

    signal changed()

    function step(delta) {
        const arg = Math.abs(delta) + "%" + (delta > 0 ? "+" : "-");
        setter.command = ["brightnessctl", "-m", "-c", "backlight", "set", arg];
        setter.running = true;
    }

    // Absolute level 0..1, for the quick panel slider. Never fully dark.
    property real _pending: -1
    function set(v) {
        // While a change is running, keep only the newest value for later.
        if (setter.running) {
            root._pending = v;
            return;
        }
        const pct = Math.round(Math.max(0.01, Math.min(1, v)) * 100);
        setter.command = ["brightnessctl", "-m", "-c", "backlight", "set", pct + "%"];
        setter.running = true;
    }

    function _parse(text) {
        // Machine output: device,class,current,percent,max
        const parts = text.trim().split("\n")[0]?.split(",") ?? [];
        if (parts.length >= 5) {
            root.device = parts[0];
            root.maxRaw = Number(parts[4]);
            root._raw = Number(parts[2]);
            root.value = Math.max(0, Math.min(1, Number(parts[2]) / Number(parts[4])));
            root.available = true;
        }
    }

    Process {
        id: reader
        command: ["brightnessctl", "-m", "-c", "backlight", "info"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root._parse(text)
        }
    }

    Process {
        id: setter
        onExited: {
            if (root._pending >= 0) {
                const v = root._pending;
                root._pending = -1;
                root.set(v);
            }
        }
        stdout: StdioCollector {
            onStreamFinished: {
                root._parse(text);
                root.changed();
            }
        }
    }

    // Other tools (Noctalia, the niri keys) change brightness too. sysfs does
    // not send change events, so look at the value twice a second.
    FileView {
        id: sysfs
        path: root.device ? "/sys/class/backlight/" + root.device + "/brightness" : ""
        printErrors: false
        onLoaded: {
            const raw = parseInt(text());
            if (isNaN(raw) || root.maxRaw <= 0 || raw === root._raw)
                return;
            const first = root._raw < 0;
            root._raw = raw;
            root.value = Math.max(0, Math.min(1, raw / root.maxRaw));
            if (!first)
                root.changed();
        }
    }

    Timer {
        interval: 500
        running: root.device !== ""
        repeat: true
        onTriggered: sysfs.reload()
    }
}
