import QtQuick
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.config
import qs.services
import qs.popups

// "Overview": the things people change most, in one list. Each row has its
// control and a "More" button that opens the full page.
Column {
    id: root

    signal go(string id)

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property UPowerDevice battery: UPower.displayDevice
    readonly property bool hasBattery: battery !== null && battery.isLaptopBattery

    PwObjectTracker {
        objects: [root.sink, root.source].filter(n => n !== null)
    }

    SettingRow {
        visible: root.sink !== null && root.sink.audio !== null
        title: Strings.t("Звук", "Sound")
        description: root.sink?.description ?? ""
        Row {
            spacing: 10
            LevelSlider {
                width: 200
                anchors.verticalCenter: parent.verticalCenter
                value: root.sink?.audio?.volume ?? 0
                muted: root.sink?.audio?.muted ?? false
                onMoved: v => {
                    root.sink.audio.muted = false;
                    root.sink.audio.volume = v;
                }
            }
            FlatButton {
                text: Strings.t("Ещё", "More")
                onClicked: root.go("sound")
            }
        }
    }
    SettingRow {
        visible: Brightness.available
        title: Strings.t("Яркость", "Brightness")
        description: Math.round(Brightness.value * 100) + "%"
        Row {
            spacing: 10
            LevelSlider {
                width: 200
                anchors.verticalCenter: parent.verticalCenter
                value: Brightness.value
                onMoved: v => Brightness.set(v)
            }
            FlatButton {
                text: Strings.t("Ещё", "More")
                onClicked: root.go("display")
            }
        }
    }
    SwitchRow {
        visible: Network.available
        custom: true
        current: Network.enabled
        onFlipped: value => Network.setEnabled(value)
        title: "Wi-Fi"
        description: Network.current ? Network.current.ssid : (Network.enabled ? Strings.t("не подключено", "not connected") : Strings.t("выключен", "off"))
    }
    SwitchRow {
        visible: root.adapter !== null
        custom: true
        current: root.adapter?.enabled ?? false
        onFlipped: value => { if (root.adapter) root.adapter.enabled = value; }
        title: "Bluetooth"
        description: root.adapter?.enabled ? Strings.t("включён", "on") : Strings.t("выключен", "off")
    }
    SwitchRow {
        visible: root.source !== null && root.source.audio !== null
        custom: true
        current: !(root.source?.audio?.muted ?? true)
        onFlipped: value => { if (root.source) root.source.audio.muted = !value; }
        title: Strings.t("Микрофон", "Microphone")
        description: root.source?.description ?? ""
    }
    SwitchRow {
        custom: true
        current: Settings.value("notifications.dnd")
        onFlipped: value => Settings.set("notifications.dnd", value)
        title: Strings.t("Не беспокоить", "Do not disturb")
    }
    ChoiceRow {
        visible: NightMode.available
        custom: true
        current: NightMode.temperature
        onChosen: value => NightMode.set(value)
        title: Strings.t("Ночной режим", "Night mode")
        options: [[0, Strings.t("Выкл", "Off")], [4500, Strings.t("Мягкий", "Soft")], [3500, Strings.t("Тёплый", "Warm")]]
    }
    SettingRow {
        visible: Niri.keyboardLayouts.length > 1
        title: Strings.t("Раскладка", "Keyboard layout")
        description: Niri.keyboardLayout
        FlatButton {
            text: Strings.t("Следующая", "Next")
            onClicked: Niri.switchKeyboardLayout()
        }
    }
    SettingRow {
        visible: root.hasBattery
        title: Strings.t("Батарея", "Battery")
        description: root.hasBattery ? Math.round((root.battery.percentage > 1 ? root.battery.percentage : root.battery.percentage * 100)) + "%" : ""
        Row {
            spacing: 6
            Repeater {
                model: [
                    { mode: PowerProfile.PowerSaver, label: Strings.modeSaver },
                    { mode: PowerProfile.Balanced, label: Strings.modeBalanced }
                ]
                FlatButton {
                    required property var modelData
                    text: modelData.label
                    selected: PowerProfiles.profile === modelData.mode
                    onClicked: PowerProfiles.profile = modelData.mode
                }
            }
        }
    }
    SettingRow {
        title: Strings.t("Заблокировать экран", "Lock the screen")
        FlatButton {
            text: Strings.t("Заблокировать", "Lock")
            onClicked: Session.lock()
        }
    }
}
