import QtQuick
import Quickshell.Io

// Bar widget "Uptime". The shell fills in `theme`, `lang`, `screenName` and
// `pluginDir` when they are declared. Size yourself with implicitWidth; the
// bar sets the height.
Item {
    id: root

    property var theme: ({ "fg": "#E4DFD3", "textMuted": "#788780", "fontMono": "monospace" })
    property string lang: "en"
    property string screenName: ""
    property string pluginDir: ""

    property real seconds: -1
    readonly property string label: {
        if (seconds < 0)
            return "—";
        const h = Math.floor(seconds / 3600);
        const m = Math.floor((seconds % 3600) / 60);
        const unitH = lang === "ru" ? "ч" : "h";
        const unitM = lang === "ru" ? "м" : "m";
        return h + unitH + " " + m + unitM;
    }

    implicitWidth: row.implicitWidth + 16

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: root.lang === "ru" ? "ВКЛ" : "UP"
            color: root.theme.textMuted
            font.family: root.theme.fontMono
            font.pixelSize: 11
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: root.label
            color: root.theme.fg
            font.family: root.theme.fontMono
            font.pixelSize: 13
        }
    }

    FileView {
        id: file
        path: "/proc/uptime"
        printErrors: false
        onLoaded: root.seconds = parseFloat(text().split(" ")[0])
    }
    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: file.reload()
    }
}
