import QtQuick
import qs.config
import qs.services

// Claude limits in the bar: [icon] 5ч 23% нед 41%. Static text, no motion.
// Turns to the error colour from 90%. Shows a dash when there are no numbers.
Module {
    id: root

    required property string screenName

    readonly property real worst: Math.max(ClaudeUsage.sessionPercent, ClaudeUsage.weekPercent)
    readonly property bool warn: worst >= 90

    visible: Settings.moduleOn("claude") && (ClaudeUsage.hasData || (ClaudeUsage.installed && Settings.value("claude.fetch")))
    active: Popups.current === "claude" && Popups.screenName === screenName
    onClicked: Popups.toggle("claude", root, root.screenName)

    PixelIcon {
        anchors.verticalCenter: parent.verticalCenter
        kind: "claude"
        ink: root.warn ? Theme.error : (root.hovered || root.active ? Theme.fg : Theme.fgVariant)
    }
    BarText {
        visible: !ClaudeUsage.hasData
        text: "—"
        color: Theme.textMuted
    }
    BarText {
        visible: ClaudeUsage.sessionPercent >= 0
        text: Strings.claudeShortSession + " " + Math.round(ClaudeUsage.sessionPercent) + "%"
        color: ClaudeUsage.sessionPercent >= 90 ? Theme.error : Theme.fg
        font.features: { "tnum": 1 }
    }
    BarText {
        visible: ClaudeUsage.weekPercent >= 0
        text: Strings.claudeShortWeek + " " + Math.round(ClaudeUsage.weekPercent) + "%"
        color: ClaudeUsage.weekPercent >= 90 ? Theme.error : Theme.fg
        font.features: { "tnum": 1 }
    }
}
