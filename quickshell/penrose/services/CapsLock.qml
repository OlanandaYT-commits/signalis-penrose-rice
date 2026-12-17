pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Caps Lock state from the keyboard LEDs in /sys/class/leds/*::capslock,
// which the compositor keeps in step with the key. Only read while someone
// asks (the lock screen): call check() after a key press, and `watching`
// keeps a slow 1 s check running for keys pressed elsewhere.
// GUESS: works for keyboards that expose a capslock LED (most do, including
// laptop keyboards without a physical light).
Singleton {
    id: root

    property bool on: false
    property bool watching: false

    function check() {
        if (!reader.running)
            reader.running = true;
    }

    // After a key press the LED changes a moment later.
    function checkSoon() {
        soon.restart();
    }

    Timer {
        id: soon
        interval: 120
        onTriggered: root.check()
    }

    Process {
        id: reader
        command: ["sh", "-c", "cat /sys/class/leds/*::capslock/brightness 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.on = text.split("\n").some(l => Number(l) > 0)
        }
    }

    Timer {
        interval: 1000
        running: root.watching
        repeat: true
        triggeredOnStart: true
        onTriggered: root.check()
    }
}
