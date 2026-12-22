import QtQuick
import qs.config
import qs.services
import qs.ui

// Focus and game mode in the quick panel.
Column {
    id: root

    spacing: 4

    PopupText {
        text: Strings.t("Фокус", "Focus") + (Modes.focus
            ? (Modes.focusLength > 0 ? Strings.t(": осталось ", ": left ") : Strings.t(": идёт ", ": running "))
              + Modes.focusMinutes + Strings.unitMin
            : "")
        color: Theme.fgVariant
        font.pixelSize: 12
    }

    Segmented {
        width: parent.width
        fill: true
        textSize: 12
        model: [[-1, Strings.t("Выкл", "Off")], [25, "25" + Strings.unitMin], [50, "50" + Strings.unitMin], [0, Strings.t("Без срока", "No limit")]]
        current: Modes.focus ? Modes.focusLength : -1
        onPicked: value => value < 0 ? Modes.stopFocus() : Modes.startFocus(value)
    }

    FlatButton {
        width: parent.width
        text: Strings.t("Игровой режим", "Game mode")
        selected: Modes.game
        onClicked: Modes.game = !Modes.game
    }

    PopupText {
        visible: Modes.quiet
        width: parent.width
        wrapMode: Text.Wrap
        text: Modes.game
            ? Strings.t("Уведомления молчат (кроме срочных), анимации, виджеты и звуки меню выключены.", "Notifications are silent (except urgent ones); animations, widgets and menu sounds are off.")
            : Strings.t("Уведомления молчат, кроме срочных.", "Notifications are silent, except urgent ones.")
        color: Theme.textMuted
        font.pixelSize: 12
    }
}
