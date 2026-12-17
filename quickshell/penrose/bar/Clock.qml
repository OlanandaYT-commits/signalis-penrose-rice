import QtQuick
import Quickshell
import qs.config

// Clock: dimmed date plus HH:MM in IBM Plex Mono, like the Noctalia profile.
// The date is always shown so the centre of the bar does not jump on hover.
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
        text: Qt.formatDate(clock.date, "ddd dd.MM")
        color: Theme.textMuted
        font.pixelSize: Theme.fontSize
    }

    BarText {
        text: Qt.formatTime(clock.date, root.showSeconds ? "HH:mm:ss" : "HH:mm")
        font.bold: true
    }
}
