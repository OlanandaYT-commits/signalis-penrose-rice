import QtQuick
import qs.config
import qs.services
import qs.ui

// Claude limits card: session and week, each with a level bar, percent and
// time to reset. Values are static; nothing blinks or moves.
Card {
    id: root

    title: Strings.claudeTitle
    note: ClaudeUsage.stale ? Strings.claudeStale.replace("%1", ClaudeUsage.ageMinutes) : ""
    width: 380

    component Row2: Column {
        id: row
        property string label
        property var win
        width: parent.width
        spacing: 5
        visible: win !== null

        Item {
            width: parent.width
            height: 28
            PopupText {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: row.label
                color: Theme.fgVariant
            }
            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: row.win ? Math.round(row.win.used) + "%" : ""
                color: row.win && row.win.used >= 90 ? Theme.error : Theme.fg
                font.family: Theme.fontCondensed
                font.pixelSize: 24
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
            }
        }
        Meter {
            width: parent.width
            value: row.win ? row.win.used / 100 : 0
            fillColor: row.win && row.win.used >= 90 ? Theme.error : Theme.fg
        }
        PopupText {
            visible: row.win && row.win.resets_at
            text: Strings.claudeResetsIn + ": " + ClaudeUsage.resetText(row.win)
            color: Theme.textMuted
            font.pixelSize: 12
        }
    }

    Row2 { label: Strings.claudeSession; win: ClaudeUsage.session }
    Row2 { label: Strings.claudeWeek; win: ClaudeUsage.week }

    PopupText {
        visible: !ClaudeUsage.hasData
        width: parent.width
        text: Strings.claudeNoData
    }
    Text {
        visible: !ClaudeUsage.hasData
        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: Strings.claudeNoDataNote
        color: Theme.textMuted
        font.family: Theme.fontSans
        font.pixelSize: 12
    }
    PopupText {
        visible: ClaudeUsage.hasData
        width: parent.width
        text: Strings.claudeFresh
        color: Theme.textMuted
        font.pixelSize: 11
    }
}
