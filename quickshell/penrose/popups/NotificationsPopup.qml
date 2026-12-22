import QtQuick
import qs.config

import qs.services

// Notification list from the bar bell: do not disturb, clear all, and every
// notification that has not been dismissed yet, newest first.
Card {
    id: root

    title: Strings.t("Уведомления", "Notifications")
    note: Notifications.count > 0 ? String(Notifications.count) : ""
    width: 400

    Component.onCompleted: Notifications.toasts = []

    Row {
        id: actions
        width: parent.width
        spacing: 6

        FlatButton {
            width: (actions.width - actions.spacing) / 2
            text: Strings.t("Не беспокоить", "Do not disturb")
            selected: Notifications.dnd
            onClicked: Notifications.dnd = !Notifications.dnd
        }

        FlatButton {
            width: (actions.width - actions.spacing) / 2
            text: Strings.t("Очистить всё", "Clear all")
            enabled: Notifications.count > 0
            opacity: enabled ? 1 : 0.5
            onClicked: Notifications.clearAll()
        }
    }

    PopupText {
        visible: Notifications.quiet
        width: parent.width
        wrapMode: Text.Wrap
        text: Strings.t("Карточки не появляются, кроме срочных. Всё остальное собирается здесь.",
                        "No cards pop up except urgent ones. Everything else is kept here.")
        color: Theme.textMuted
        font.pixelSize: 12
    }

    PopupText {
        visible: Notifications.count === 0
        text: Strings.t("Уведомлений нет", "No notifications")
        color: Theme.fgVariant
    }

    Flickable {
        visible: Notifications.count > 0
        width: parent.width
        height: Math.min(contentHeight, 460)
        contentHeight: list.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: list
            width: parent.width
            spacing: 2

            Repeater {
                model: Notifications.list

                NotificationCard {
                    required property var modelData
                    notification: modelData
                    width: list.width
                }
            }
        }
    }
}
