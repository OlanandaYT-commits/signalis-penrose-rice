import QtQuick
import qs.config
import qs.services

// Opens the quick panel: Wi-Fi, Bluetooth, sound, brightness, do not disturb.
Module {
    id: root

    required property string screenName

    active: Popups.current === "quick" && Popups.screenName === screenName
    onClicked: Popups.toggle("quick", root, root.screenName)

    PixelIcon {
        anchors.verticalCenter: parent.verticalCenter
        kind: "sliders"
        ink: root.hovered || root.active ? Theme.fg : Theme.fgVariant
    }
}
