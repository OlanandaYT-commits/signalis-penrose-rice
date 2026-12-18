import QtQuick
import qs.config
import qs.services
import qs.ui

// Processor and memory: level, number and the last three minutes as bars.
// The numbers change every two seconds; nothing is animated.
Column {
    id: root
    width: 220
    spacing: 10

    component Line: Column {
        id: line
        property string label
        property real level
        property string detail
        property var history: []
        property color ink: Theme.fg
        width: root.width
        spacing: 4

        Item {
            width: parent.width
            height: 16
            Text {
                textFormat: Text.PlainText
                text: line.label
                color: Theme.fgVariant
                font.family: Theme.fontSans
                font.pixelSize: 13
            }
            Text {
                anchors.right: parent.right
                textFormat: Text.PlainText
                text: line.detail
                color: line.level >= 0.9 ? Theme.error : Theme.fg
                font.family: Theme.fontMono
                font.pixelSize: 13
                font.features: { "tnum": 1 }
            }
        }
        Meter {
            width: parent.width
            value: line.level
            fillColor: line.level >= 0.9 ? Theme.error : Theme.fg
            thickness: 6
        }
        Item {
            width: parent.width
            height: 26
            Row {
                anchors.bottom: parent.bottom
                spacing: 1
                Repeater {
                    model: line.history
                    Rectangle {
                        required property var modelData
                        width: Math.max(1, (line.width - 89) / 90)
                        height: Math.max(1, modelData * 26)
                        color: Theme.alpha(Theme.fgVariant, 0.55)
                        anchors.bottom: parent.bottom
                    }
                }
            }
        }
    }

    Line {
        label: Strings.t("Процессор", "Processor")
        level: SystemStats.cpu
        detail: Math.round(SystemStats.cpu * 100) + "%"
        history: SystemStats.cpuHistory
    }
    Line {
        label: Strings.t("Память", "Memory")
        level: SystemStats.memory
        detail: SystemStats.memoryUsedGiB.toFixed(1) + " / " + SystemStats.memoryTotalGiB.toFixed(1) + " " + Strings.t("ГБ", "GB")
        history: SystemStats.memoryHistory
    }
}
