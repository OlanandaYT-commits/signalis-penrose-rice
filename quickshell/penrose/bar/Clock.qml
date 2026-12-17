import QtQuick
import Quickshell
import qs.config
import qs.services

// Date in Plex Sans (dimmed) and time in Plex Sans Condensed 18 px 600.
// Left click opens the calendar, right click toggles seconds.
Module {
    id: root

    required property string screenName
    property bool showSeconds: false

    active: Popups.current === "calendar" && Popups.screenName === screenName
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            showSeconds = !showSeconds;
        else
            Popups.toggle("calendar", root, root.screenName);
    }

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
