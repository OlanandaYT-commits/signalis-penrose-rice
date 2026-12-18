import QtQuick

// Desktop widget "Desktop clock": time and date, updated once a second.
// Nothing blinks: the colon stays solid.
Item {
    id: root

    property var theme: ({ "fg": "#E4DFD3", "textMuted": "#788780", "primary": "#DF6056", "fontMono": "monospace", "fontSans": "sans-serif" })
    property string lang: "en"
    property string screenName: ""
    property string pluginDir: ""

    property date now: new Date()

    implicitWidth: Math.max(timeText.implicitWidth, dateText.implicitWidth) + 8
    implicitHeight: timeText.implicitHeight + dateText.implicitHeight + 14

    Rectangle {
        width: 3
        height: parent.height - 8
        y: 4
        color: root.theme.primary
    }
    Text {
        id: timeText
        x: 14
        textFormat: Text.PlainText
        text: Qt.formatTime(root.now, "HH:mm")
        color: root.theme.fg
        font.family: root.theme.fontMono
        font.pixelSize: 64
        font.weight: Font.Light
    }
    Text {
        id: dateText
        x: 16
        anchors.top: timeText.bottom
        textFormat: Text.PlainText
        text: Qt.locale(root.lang === "ru" ? "ru_RU" : "en_US").toString(root.now, "dddd, d MMMM")
        color: root.theme.textMuted
        font.family: root.theme.fontSans
        font.pixelSize: 16
    }
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }
}
