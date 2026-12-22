pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Facts for "About this computer" and the system menu heading, read once
// when asked (refresh()), and which settings apps are installed.
Singleton {
    id: root

    property var info: ({})
    // The release number, from the VERSION file next to shell.qml.
    readonly property string version: versionFile.text().trim()
    FileView {
        id: versionFile
        path: Quickshell.shellPath("VERSION")
        blockLoading: true
        printErrors: false
    }
    readonly property string user: Quickshell.env("USER") ?? ""
    // Installed helpers: { pavucontrol: true, ... }
    property var apps: ({})

    function refresh() {
        if (!reader.running)
            reader.running = true;
    }

    function has(cmd) {
        return root.apps[cmd] === true;
    }

    // 93784 s -> "1 д 2 ч" / "26 мин"
    function uptimeText(seconds, ru) {
        const s = Number(seconds) || 0;
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
        if (d > 0)
            return ru ? d + " д " + h + " ч" : d + "d " + h + "h";
        if (h > 0)
            return ru ? h + " ч " + m + " мин" : h + "h " + m + "m";
        return ru ? m + " мин" : m + " min";
    }

    Process {
        id: reader
        command: ["sh", "-c",
            ". /etc/os-release 2>/dev/null; echo \"os=${PRETTY_NAME:-Linux}\";" +
            "echo \"kernel=$(uname -r)\";" +
            "echo \"host=$(cat /etc/hostname 2>/dev/null || uname -n)\";" +
            "echo \"vendor=$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null)\";" +
            "echo \"model=$(cat /sys/class/dmi/id/product_name 2>/dev/null)\";" +
            "echo \"cpu=$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ *//')\";" +
            "echo \"cores=$(nproc)\";" +
            "echo \"mem=$(awk '/MemTotal/{printf \"%.1f\", $2/1048576}' /proc/meminfo)\";" +
            "echo \"gpu=$(lspci 2>/dev/null | grep -m1 -E 'VGA|3D|Display' | sed -E 's/^[^ ]+ [^:]+: //; s/ \\(rev [^)]*\\)//')\";" +
            "echo \"disk=$(df -h --output=used,size / 2>/dev/null | tail -n1 | awk '{print $1\" / \"$2}')\";" +
            "echo \"uptime=$(cut -d. -f1 /proc/uptime)\";" +
            "echo \"niri=$(niri --version 2>/dev/null | head -n1)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                for (const line of text.split("\n")) {
                    const i = line.indexOf("=");
                    if (i > 0)
                        out[line.slice(0, i)] = line.slice(i + 1).trim();
                }
                root.info = out;
            }
        }
    }

    Process {
        running: true
        command: ["sh", "-c", "for c in pavucontrol nwg-displays wdisplays blueman-manager nm-connection-editor systemsettings noctalia kitty ghostty foot alacritty; do command -v $c >/dev/null && echo $c; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                for (const c of text.split("\n"))
                    if (c)
                        out[c] = true;
                root.apps = out;
            }
        }
    }
}
