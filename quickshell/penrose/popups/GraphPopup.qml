import QtQuick
import qs.config
import qs.services

// Usage over the last 3 minutes as a stepped line on a 25% grid.
// It redraws once per sample (every 2 s); nothing scrolls or blinks.
Card {
    id: root

    property string kind: "cpu"   // "cpu" or "memory"
    readonly property bool cpu: kind === "cpu"
    readonly property var history: cpu ? SystemStats.cpuHistory : SystemStats.memoryHistory

    title: cpu ? Strings.cpuHistory : Strings.memoryHistory
    note: cpu ? Math.round(SystemStats.cpu * 100) + "%"
              : SystemStats.memoryUsedGiB.toFixed(1) + " / " + SystemStats.memoryTotalGiB.toFixed(0) + (Strings.ru ? " ГБ" : " GB")
    width: 420

    onHistoryChanged: graph.requestPaint()

    Item {
        width: parent.width
        height: 150

        Canvas {
            id: graph
            anchors.fill: parent
            anchors.rightMargin: 34
            renderStrategy: Canvas.Cooperative

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const w = width, h = height;
                ctx.strokeStyle = Theme.hover;
                ctx.lineWidth = 1;
                for (let i = 0; i <= 4; i++) {
                    const y = Math.round(i * (h - 1) / 4) + 0.5;
                    ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(w, y); ctx.stroke();
                }
                const data = root.history;
                const n = SystemStats.historyLength;
                if (data.length < 2)
                    return;
                const step = w / (n - 1);
                const x0 = w - (data.length - 1) * step;
                // Filled area, then the line on top.
                ctx.beginPath();
                ctx.moveTo(x0, h);
                for (let i = 0; i < data.length; i++)
                    ctx.lineTo(x0 + i * step, h - data[i] * (h - 2) - 1);
                ctx.lineTo(w, h);
                ctx.closePath();
                ctx.fillStyle = Qt.rgba(Theme.fgVariant.r, Theme.fgVariant.g, Theme.fgVariant.b, 0.14);
                ctx.fill();
                ctx.beginPath();
                for (let i = 0; i < data.length; i++) {
                    const x = x0 + i * step, y = h - data[i] * (h - 2) - 1;
                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                }
                ctx.strokeStyle = Theme.fg;
                ctx.lineWidth = 1.5;
                ctx.stroke();
                // Latest value as a small red square.
                const last = data[data.length - 1];
                ctx.fillStyle = Theme.primary;
                ctx.fillRect(w - 4, h - last * (h - 2) - 3, 4, 4);
            }
        }

        Repeater {
            model: [100, 75, 50, 25, 0]

            Text {
                textFormat: Text.PlainText
                required property int modelData
                required property int index
                anchors.right: parent.right
                y: Math.round(index * (graph.height - 1) / 4) - height / 2
                text: modelData + "%"
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: 11
            }
        }
    }

    PopupText {
        text: Strings.t("левый клик: процессы", "left click: processes")
        color: Theme.textMuted
        font.pixelSize: 12
    }
}
