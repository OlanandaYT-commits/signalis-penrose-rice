import QtQuick
import qs.config
import qs.services

// Bell with the number of notifications not dismissed yet.
// Left click opens the list, right click turns "do not disturb" on or off
// (the bell is crossed out while it is on).
Module {
    id: root

    required property string screenName

    visible: Notifications.enabled && Settings.moduleOn("bell")
    active: Popups.current === "notifications" && Popups.screenName === screenName

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Notifications.dnd = !Notifications.dnd;
        else
            Popups.toggle("notifications", root, root.screenName);
    }

    PixelIcon {
        anchors.verticalCenter: parent.verticalCenter
        kind: "bell"
        off: Notifications.quiet
        ink: root.hovered || root.active ? Theme.fg : Theme.fgVariant
    }

    BarText {
        anchors.verticalCenter: parent.verticalCenter
        visible: Notifications.count > 0
        text: Notifications.count > 99 ? "99+" : String(Notifications.count)
        color: root.hovered || root.active ? Theme.fg : Theme.fgVariant
    }
}
