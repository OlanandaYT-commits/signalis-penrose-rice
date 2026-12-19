import QtQuick
import Quickshell.Bluetooth
import qs.config
import qs.services
import qs.popups

// Bluetooth: adapter switch, paired devices (click to connect or disconnect)
// and a scan for new ones.
Column {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: {
        if (!adapter || !adapter.enabled)
            return [];
        const list = Array.prototype.slice.call(adapter.devices.values);
        list.sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || (a.name ?? "").localeCompare(b.name ?? ""));
        return list;
    }

    // Scanning only while this page is open.
    Binding {
        target: root.adapter
        property: "discovering"
        value: root.visible
        when: root.adapter !== null && root.adapter.enabled
        restoreMode: Binding.RestoreBindingOrValue
    }

    SettingRow {
        visible: root.adapter === null
        title: Strings.t("Bluetooth не найден", "No Bluetooth found")
        description: Strings.t("Нет адаптера или не запущена служба bluetooth.", "No adapter, or the bluetooth service is not running.")
    }
    SwitchRow {
        visible: root.adapter !== null
        custom: true
        current: root.adapter?.enabled ?? false
        onFlipped: value => { if (root.adapter) root.adapter.enabled = value; }
        title: "Bluetooth"
        description: root.adapter?.enabled ? Strings.t("Идёт поиск устройств рядом.", "Looking for devices nearby.") : Strings.t("Выключен.", "Off.")
    }
    Repeater {
        model: root.devices

        SettingRow {
            id: dev
            required property var modelData
            title: modelData.name || modelData.address
            description: (modelData.connected ? Strings.t("подключено", "connected") : modelData.paired ? Strings.t("сохранено", "paired") : Strings.t("новое", "new"))
            FlatButton {
                text: dev.modelData.connected ? Strings.t("Отключить", "Disconnect") : Strings.t("Подключить", "Connect")
                selected: dev.modelData.connected
                onClicked: dev.modelData.connected = !dev.modelData.connected
            }
        }
    }
}
