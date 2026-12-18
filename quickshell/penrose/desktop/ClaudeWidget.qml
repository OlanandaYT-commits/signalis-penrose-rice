import QtQuick
import qs.config
import qs.services
import qs.ui

// Claude usage limits: 5 hours and 7 days, as the bar shows them.
Column {
    id: root
    width: 220
    spacing: 10

    component Row2: Column {
        id: r
        property string label
        property var win
        property real percent
        width: root.width
        spacing: 4
        visible: percent >= 0
        Item {
            width: parent.width
            height: 16
            Text {
                textFormat: Text.PlainText
                text: r.label
                color: Theme.fgVariant
                font.family: Theme.fontSans
                font.pixelSize: 13
            }
            Text {
                anchors.right: parent.right
                textFormat: Text.PlainText
                text: Math.round(r.percent) + "%"
                color: r.percent >= 90 ? Theme.error : Theme.fg
                font.family: Theme.fontMono
                font.pixelSize: 13
            }
        }
        Meter {
            width: parent.width
            value: r.percent / 100
            fillColor: r.percent >= 90 ? Theme.error : Theme.fg
            thickness: 6
        }
        Text {
            textFormat: Text.PlainText
            text: Strings.claudeResetsIn + " " + ClaudeUsage.resetText(r.win)
            color: Theme.textMuted
            font.family: Theme.fontSans
            font.pixelSize: 12
        }
    }

    Row2 { label: Strings.claudeSession; win: ClaudeUsage.session; percent: ClaudeUsage.sessionPercent }
    Row2 { label: Strings.claudeWeek; win: ClaudeUsage.week; percent: ClaudeUsage.weekPercent }
    Text {
        visible: !ClaudeUsage.hasData
        width: root.width
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        text: Strings.claudeNoData
        color: Theme.textMuted
        font.family: Theme.fontSans
        font.pixelSize: 13
    }
}
