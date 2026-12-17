pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// CPU and memory usage from /proc, sampled every 2 seconds.
Singleton {
    id: root

    property real cpu: 0      // 0..1, all cores
    property real memory: 0   // 0..1, (MemTotal - MemAvailable) / MemTotal
    property real memoryUsedGiB: 0
    property real memoryTotalGiB: 0
    // Last 90 samples (3 minutes), oldest first, for the graphs.
    property var cpuHistory: []
    property var memoryHistory: []
    readonly property int historyLength: 90

    function _push(list, value) {
        const next = list.concat([value]);
        return next.length > root.historyLength ? next.slice(next.length - root.historyLength) : next;
    }

    property var _prevIdle: 0
    property var _prevTotal: 0

    function _parse(text) {
        const lines = text.split("\n");
        for (const line of lines) {
            if (line.startsWith("cpu ")) {
                const v = line.trim().split(/\s+/).slice(1).map(Number);
                const idle = v[3] + (v[4] || 0); // idle + iowait
                const total = v.reduce((a, b) => a + b, 0);
                const dTotal = total - root._prevTotal;
                if (root._prevTotal > 0 && dTotal > 0)
                    root.cpu = Math.max(0, Math.min(1, 1 - (idle - root._prevIdle) / dTotal));
                root._prevIdle = idle;
                root._prevTotal = total;
            }
        }
        const total = /MemTotal:\s+(\d+)/.exec(text);
        const avail = /MemAvailable:\s+(\d+)/.exec(text);
        if (total && avail) {
            const t = Number(total[1]);
            const used = t - Number(avail[1]);
            root.memory = used / t;
            root.memoryUsedGiB = used / 1048576;
            root.memoryTotalGiB = t / 1048576;
        }
        root.cpuHistory = root._push(root.cpuHistory, root.cpu);
        root.memoryHistory = root._push(root.memoryHistory, root.memory);
    }

    Process {
        id: sampler
        command: ["sh", "-c", "head -n1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo"]
        stdout: StdioCollector {
            onStreamFinished: root._parse(text)
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: sampler.running = true
    }
}
