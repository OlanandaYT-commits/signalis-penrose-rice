import QtQuick
import qs.config

// Time and date. Updates once a minute; the colon stays solid.
Item {
    id: root
    implicitWidth: Math.max(timeText.implicitWidth, dateText.implicitWidth)
    implicitHeight: timeText.implicitHeight + dateText.implicitHeight + 4

    property date now: new Date()

    Text {
        id: timeText
        textFormat: Text.PlainText
        text: Qt.formatTime(root.now, "HH:mm")
        color: Theme.fg
        font.family: Theme.fontMono
        font.pixelSize: 56
        font.weight: Font.Light
    }
    Text {
        id: dateText
        anchors.top: timeText.bottom
        anchors.topMargin: 4
        textFormat: Text.PlainText
        text: Qt.locale(Strings.ru ? "ru_RU" : "en_US").toString(root.now, "dddd, d MMMM")
        color: Theme.fgVariant
        font.family: Theme.fontSans
        font.pixelSize: 15
    }
    Timer {
        interval: 20000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }
}
