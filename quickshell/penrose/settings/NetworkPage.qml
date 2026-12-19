import QtQuick
import qs.config
import qs.services
import qs.popups

// Wi-Fi through NetworkManager: switch, list, connect (password asked here).
Column {
    id: root

    property string askFor: ""

    Component.onCompleted: {
        Network.popupOpen = true;
        Network.error = "";
        Network.rescan();
    }
    onVisibleChanged: {
        Network.popupOpen = visible;
        if (visible)
            Network.rescan();
    }
    Component.onDestruction: Network.popupOpen = false

    SettingRow {
        visible: !Network.available
        title: Strings.t("Сеть не найдена", "No network manager found")
        description: Strings.t("Нужен NetworkManager (nmcli).", "NetworkManager (nmcli) is needed.")
    }
    SwitchRow {
        visible: Network.available
        custom: true
        current: Network.enabled
        onFlipped: value => Network.setEnabled(value)
        title: "Wi-Fi"
        description: Network.current ? Strings.t("Подключено: ", "Connected: ") + Network.current.ssid : Strings.t("Не подключено", "Not connected")
    }
    SettingRow {
        visible: Network.available && Network.enabled
        title: Strings.t("Сети рядом", "Networks nearby")
        description: Network.error
        Row {
            spacing: 6
            FlatButton {
                text: Strings.t("Обновить", "Rescan")
                onClicked: Network.rescan()
            }
            FlatButton {
                visible: Network.current !== null
                text: Strings.t("Отключиться", "Disconnect")
                onClicked: Network.disconnect()
            }
        }
    }
    Repeater {
        model: Network.enabled ? Network.networks : []

        Column {
            id: entry
            required property var modelData
            width: root.width

            SettingRow {
                title: entry.modelData.ssid
                description: (entry.modelData.secure ? Strings.t("с паролем", "secured") : Strings.t("открытая", "open"))
                    + (entry.modelData.saved ? " · " + Strings.t("сохранена", "saved") : "")
                    + " · " + entry.modelData.signal + "%"
                FlatButton {
                    text: Network.busySsid === entry.modelData.ssid ? Strings.t("Подключаю…", "Connecting…")
                        : entry.modelData.active ? Strings.t("Подключено", "Connected") : Strings.t("Подключить", "Connect")
                    selected: entry.modelData.active
                    enabled: !entry.modelData.active && Network.busySsid === ""
                    onClicked: {
                        if (entry.modelData.secure && !entry.modelData.saved) {
                            root.askFor = entry.modelData.ssid;
                            password.text = "";
                            password.forceActiveFocus();
                        } else {
                            root.askFor = "";
                            Network.connect(entry.modelData.ssid, "");
                        }
                    }
                }
            }
            Rectangle {
                visible: root.askFor === entry.modelData.ssid
                width: parent.width - 24
                x: 24
                height: visible ? 48 : 0
                color: "transparent"

                Rectangle {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 260
                    height: 34
                    color: Theme.panel
                    border.width: Theme.borderWidth
                    border.color: password.activeFocus ? Theme.primary : Theme.outline

                    TextInput {
                        id: password
                        anchors.fill: parent
                        anchors.margins: 8
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: Theme.fg
                        font.family: Theme.fontMono
                        font.pixelSize: 13
                        cursorDelegate: Item {}
                        onAccepted: go.clicked()
                        Keys.onEscapePressed: event => { root.askFor = ""; event.accepted = true; }
                    }
                }
                FlatButton {
                    id: go
                    anchors.left: parent.left
                    anchors.leftMargin: 272
                    anchors.verticalCenter: parent.verticalCenter
                    text: Strings.t("Войти", "Join")
                    onClicked: {
                        if (password.text.length === 0)
                            return;
                        Network.connect(entry.modelData.ssid, password.text);
                        password.text = "";
                        root.askFor = "";
                    }
                }
            }
        }
    }
}
