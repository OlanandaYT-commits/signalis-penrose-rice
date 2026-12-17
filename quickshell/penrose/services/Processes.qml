pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Top processes for the CPU and memory popups. Sampled every 2 s, and only
// while one of those popups is open. Processes with the same name (a browser's
// many helpers) are added up into one row.
Singleton {
    id: root

    property bool active: false
    property var byCpu: []      // [{ name, cpu (0..100 of one core), count }]
    property var byMemory: []   // [{ name, kib, count }]

    function _group(rows, field) {
        const map = {};
        for (const r of rows) {
            const g = map[r.name] ?? (map[r.name] = { name: r.name, cpu: 0, kib: 0, count: 0 });
            g.cpu += r.cpu;
            g.kib += r.kib;
            g.count += 1;
        }
        return Object.values(map).sort((a, b) => b[field] - a[field]).slice(0, 7);
    }

    function _parse(text) {
        let rows = [];
        let header = true;
        for (const line of text.split("\n")) {
            const t = line.trim();
            // Two frames: keep only the second, measured over 0.7 s.
            if (t.startsWith("top -")) {
                rows = [];
                header = true;
                continue;
            }
            if (header) {
                if (t.startsWith("PID"))
                    header = false;
                continue;
            }
            // PID USER PR NI VIRT RES SHR S %CPU %MEM TIME+ COMMAND
            const f = t.split(/\s+/);
            if (f.length < 12)
                continue;
            const name = f.slice(11).join(" ");
            if (name === "top")
                continue;
            const res = f[5];
            let kib = parseFloat(res);
            if (/g$/.test(res)) kib *= 1048576;
            else if (/m$/.test(res)) kib *= 1024;
            rows.push({ name: name, cpu: parseFloat(f[8]) || 0, kib: kib || 0 });
        }
        root.byCpu = root._group(rows, "cpu").filter(g => g.cpu >= 0.1);
        root.byMemory = root._group(rows, "kib");
    }

    Process {
        id: sampler
        // top's own sample gives current CPU use (ps only has lifetime averages).
        command: ["sh", "-c", "LC_ALL=C top -b -n 2 -d 0.7 -w 512"]
        stdout: StdioCollector {
            onStreamFinished: root._parse(text)
        }
    }

    Timer {
        interval: 2000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: sampler.running = true
    }
}
