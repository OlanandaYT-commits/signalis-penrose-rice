import QtQuick
import qs.bar
import qs.config
import qs.ui
import qs.services

// Wi-Fi networks from NetworkManager. Click a network to connect; secured
// networks that are not saved yet ask for the password here.
Card {
    id: root

    property string askFor: ""   // SSID waiting for a password

    title: "Wi-Fi"
    note: Network.current ? Network.current.ssid : Strings.t("не подключено", "not connected")
    width: 360

    Component.onCompleted: {
        Network.popupOpen = true;
        Network.error = "";
        Network.rescan();
    }
    Component.onDestruction: Network.popupOpen = false

    Row {
        spacing: 6

        FlatButton {
            text: Network.enabled ? Strings.t("Wi-Fi включён", "Wi-Fi on") : Strings.t("Wi-Fi выключен", "Wi-Fi off")
            selected: Network.enabled
            onClicked: Network.setEnabled(!Network.enabled)
        }

        FlatButton {
            visible: Network.current !== null
            text: Strings.t("Отключиться", "Disconnect")
            onClicked: Network.disconnect()
        }
    }

    Column {
        visible: Network.enabled
        width: parent.width
        spacing: 0

        Repeater {
            model: Network.networks

            Column {
                id: entry
                required property var modelData
                readonly property bool asking: root.askFor === modelData.ssid
                width: parent.width

                Box {
                    width: parent.width
                    height: 34
                    radius: Theme.radiusSmall
                    border: Theme.pixel && entry.modelData.active ? Theme.borderWidth : 0
                    bevel: entry.modelData.active ? "raised" : "none"
                    color: rowMouse.containsMouse ? Theme.hover : (entry.modelData.active ? Theme.faceSelected : "transparent")

                    Stepped {
                        visible: entry.modelData.active
                        x: Theme.pixel ? Theme.px * 2 : 4
                        anchors.verticalCenter: parent.verticalCenter
                        width: Theme.pixel ? Theme.px * 2 : 3
                        height: 18
                        radius: 1.5
                        step: 0
                        color: Theme.primary
                    }

                    PixelIcon {
                        id: bars
                        anchors.verticalCenter: parent.verticalCenter
                        x: 14
                        kind: "wifi"
                        pixel: 1.2
                        level: entry.modelData.signal / 100
                        ink: Theme.fg
                    }

                    PopupText {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: bars.right
                        anchors.leftMargin: 10
                        anchors.right: status.left
                        anchors.rightMargin: 8
                        text: entry.modelData.ssid
                        font.weight: entry.modelData.active ? Font.DemiBold : Font.Normal
                    }

                    PopupText {
                        id: status
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        text: Network.busySsid === entry.modelData.ssid ? Strings.t("подключаю…", "connecting…")
                            : entry.modelData.active ? Strings.t("подключено", "connected")
                            : entry.modelData.saved ? Strings.t("сохранена", "saved")
                            : entry.modelData.secure ? Strings.t("с паролем", "secured") : Strings.t("открытая", "open")
                        color: entry.modelData.active ? Theme.fg : Theme.textMuted
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const n = entry.modelData;
                            if (n.active || Network.busySsid !== "")
                                return;
                            if (n.secure && !n.saved) {
                                root.askFor = n.ssid;
                            } else {
                                root.askFor = "";
                                Network.connect(n.ssid, "");
                            }
                        }
                    }
                }

                // Password line under the chosen network.
                Box {
                    visible: entry.asking
                    width: parent.width
                    height: visible ? 40 : 0
                    radius: Theme.radiusSmall
                    color: Theme.well
                    bevel: "sunken"

                    TextInput {
                        id: password
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.right: go.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        echoMode: TextInput.Password
                        color: Theme.fg
                        font.family: Theme.fontSans
                        font.pixelSize: 13
                        clip: true
                        // The default cursor blinks; a static one is drawn below.
                        cursorDelegate: Item {}
                        focus: entry.asking
                        onVisibleChanged: if (visible) forceActiveFocus()
                        Keys.onReturnPressed: go.submit()
                        Keys.onEnterPressed: go.submit()

                        Text {
                            textFormat: Text.PlainText
                            visible: password.text === ""
                            anchors.verticalCenter: parent.verticalCenter
                            text: Strings.t("Пароль сети", "Network password")
                            color: Theme.textMuted
                            font: password.font
                        }

                        // Static cursor.
                        Rectangle {
                            x: Math.min(password.cursorRectangle.x, password.width - 2)
                            anchors.verticalCenter: parent.verticalCenter
                            width: 2
                            height: 18
                            color: Theme.primary
                            visible: password.activeFocus
                        }
                    }

                    FlatButton {
                        id: go
                        function submit() {
                            if (password.text === "")
                                return;
                            Network.connect(entry.modelData.ssid, password.text);
                            password.text = "";
                            root.askFor = "";
                        }
                        anchors.right: parent.right
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        implicitHeight: 30
                        text: Strings.t("Подключить", "Connect")
                        onClicked: submit()
                    }
                }
            }
        }

        PopupText {
            visible: Network.networks.length === 0
            height: 30
            text: Strings.t("Ищу сети…", "Looking for networks…")
            color: Theme.textMuted
        }
    }

    PopupText {
        visible: Network.error !== ""
        width: parent.width
        wrapMode: Text.Wrap
        text: Network.error
        color: Theme.error
        font.pixelSize: 12
    }
}
