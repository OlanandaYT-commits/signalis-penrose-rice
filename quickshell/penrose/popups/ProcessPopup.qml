import QtQuick
import Quickshell
import qs.config
import qs.services

// Mini task manager: the programs using the most processor or memory,
// with a bar per row. "Open btop" for the full picture.
Card {
    id: root

    property string kind: "cpu"   // "cpu" or "memory"
    readonly property bool cpu: kind === "cpu"
    readonly property var rows: cpu ? Processes.byCpu : Processes.byMemory
    readonly property real maxValue: {
        let m = 0;
        for (const r of rows)
            m = Math.max(m, cpu ? r.cpu : r.kib);
        return m > 0 ? m : 1;
    }

    function amount(r) {
        if (cpu)
            return (r.cpu >= 10 ? Math.round(r.cpu) : r.cpu.toFixed(1)) + "%";
        const gib = r.kib / 1048576;
        return gib >= 1 ? gib.toFixed(1) + (Strings.ru ? " ГБ" : " GB")
                        : Math.round(r.kib / 1024) + (Strings.ru ? " МБ" : " MB");
    }

    title: cpu ? Strings.topCpu : Strings.topMemory
    note: cpu ? Math.round(SystemStats.cpu * 100) + "%"
              : SystemStats.memoryUsedGiB.toFixed(1) + " / " + SystemStats.memoryTotalGiB.toFixed(0) + (Strings.ru ? " ГБ" : " GB")
    width: 380

    Component.onCompleted: Processes.active = true
    Component.onDestruction: Processes.active = false

    Column {
        width: parent.width
        spacing: 2

        Repeater {
            model: root.rows

            Item {
                required property var modelData
                width: parent.width
                height: 30

                PopupText {
                    anchors.left: parent.left
                    anchors.right: value.left
                    anchors.rightMargin: 12
                    anchors.top: parent.top
                    anchors.topMargin: 3
                    text: modelData.name + (modelData.count > 1 ? "  ×" + modelData.count : "")
                }

                PopupText {
                    id: value
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.topMargin: 3
                    text: root.amount(modelData)
                    color: Theme.fgVariant
                    font.features: { "tnum": 1 }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 3
                    width: parent.width
                    height: 3
                    color: Theme.hover
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 3
                    width: parent.width * (root.cpu ? modelData.cpu : modelData.kib) / root.maxValue
                    height: 3
                    color: Theme.fgVariant
                }
            }
        }

        PopupText {
            visible: root.rows.length === 0
            height: 30
            text: "…"
            color: Theme.textMuted
        }
    }

    Row {
        spacing: 8

        FlatButton {
            text: Strings.openMonitor
            onClicked: {
                Quickshell.execDetached(["kitty", "btop"]);
                Popups.close();
            }
        }

        PopupText {
            anchors.verticalCenter: parent.verticalCenter
            text: Strings.t("правый клик: график", "right click: graph")
            color: Theme.textMuted
            font.pixelSize: 12
        }
    }
}
