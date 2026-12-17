import QtQuick
import qs.config
import qs.services

// Wi-Fi signal bars; click opens the network list.
Module {
    id: root

    required property string screenName
    readonly property var net: Network.current

    visible: Network.available && Settings.moduleOn("wifi")
    active: Popups.current === "wifi" && Popups.screenName === screenName
    onClicked: Popups.toggle("wifi", root, root.screenName)

    PixelIcon {
        anchors.verticalCenter: parent.verticalCenter
        kind: "wifi"
        level: root.net ? root.net.signal / 100 : 0
        off: !Network.enabled || !root.net
        ink: root.hovered || root.active ? Theme.fg : Theme.fgVariant
    }
}
