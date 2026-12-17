pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Night mode: warmer screen colours, chosen by hand in the quick panel
// (no schedule, so nothing changes colour by surprise). Uses wlsunset, or
// gammastep when that is installed instead. The filter lives as long as the
// shell: after a shell restart it starts off.
Singleton {
    id: root

    // Colour temperature in K; 0 = off. Normal daylight is 6500.
    property int temperature: 0
    readonly property bool available: tool !== ""
    property string tool: ""

    function set(kelvin) {
        root.temperature = kelvin;
    }

    Process {
        running: true
        command: ["sh", "-c", "if command -v wlsunset >/dev/null; then echo wlsunset; elif command -v gammastep >/dev/null; then echo gammastep; fi"]
        stdout: StdioCollector {
            onStreamFinished: root.tool = text.trim()
        }
    }

    Process {
        id: filter
        running: root.available && root.temperature > 0
        // wlsunset wants a day and a night temperature; they are set 1 K
        // apart, so it holds the same warmth around the clock.
        command: root.tool === "gammastep"
            ? ["gammastep", "-m", "wayland", "-O", String(root.temperature)]
            : ["wlsunset", "-t", String(root.temperature), "-T", String(root.temperature + 1), "-S", "06:00", "-s", "18:00"]
    }
}
