import QtQuick
import qs.config
import qs.services

// Shown only while focus or game mode is on: what is on, and the focus timer.
// Left click opens the quick panel, right click ends the mode.
Module {
    id: root

    required property string screenName

    visible: Modes.quiet
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Modes.off();
        else
            Popups.toggle("quick", root, root.screenName);
    }

    BarText {
        anchors.verticalCenter: parent.verticalCenter
        visible: Modes.game
        text: Strings.t("Игра", "Game")
        color: root.hovered ? Theme.fg : Theme.fgVariant
    }

    BarText {
        anchors.verticalCenter: parent.verticalCenter
        visible: Modes.focus
        text: Strings.t("Фокус ", "Focus ") + Modes.focusMinutes + Strings.unitMin
        color: root.hovered ? Theme.fg : Theme.fgVariant
        font.features: { "tnum": 1 }
    }
}
