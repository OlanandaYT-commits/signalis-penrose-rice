import QtQuick
import Quickshell
import qs.config

// Date in Plex Sans (dimmed) and time in Plex Sans Condensed 18 px 600.
// Click toggles seconds.
Module {
    id: root

    property bool showSeconds: false

    onClicked: showSeconds = !showSeconds

    SystemClock {
        id: clock
        precision: root.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    BarText {
        anchors.verticalCenter: parent.verticalCenter
        text: clock.date.toLocaleDateString(Strings.locale, "ddd d MMM")
        color: Theme.textMuted
    }

    BarText {
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatTime(clock.date, root.showSeconds ? "HH:mm:ss" : "HH:mm")
        font.family: Theme.fontCondensed
        font.pixelSize: Theme.clockSize
        font.weight: Font.DemiBold
        font.features: { "tnum": 1 }
    }
}
