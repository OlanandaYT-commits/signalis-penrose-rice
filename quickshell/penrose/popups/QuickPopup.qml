import QtQuick
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import qs.config
import qs.services
import qs.ui

// Quick panel: switches for Wi-Fi, Bluetooth, microphone and "do not
// disturb", sound and brightness sliders, Bluetooth devices, and the
// clipboard history. Everything changes at once; nothing animates.
Card {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    // Paired devices first, connected on top; at most six.
    readonly property var btDevices: {
        if (!adapter || !adapter.enabled)
            return [];
        const list = Array.prototype.filter.call(adapter.devices.values, d => d.paired || d.connected);
        list.sort((a, b) => (b.connected - a.connected) || (a.name ?? "").localeCompare(b.name ?? ""));
        return list.slice(0, 6);
    }

    title: Strings.t("Быстрые настройки", "Quick settings")
    width: 380

    PwObjectTracker {
        objects: [root.sink, root.source].filter(n => n !== null)
    }

    Grid {
        id: toggles
        width: parent.width
        columns: 2
        spacing: 6

        readonly property real cell: (width - spacing) / 2

        FlatButton {
            width: toggles.cell
            visible: Network.available
            text: "Wi-Fi" + (Network.enabled && Network.current ? ": " + Network.current.ssid : (Network.enabled ? "" : Strings.t(" выкл", " off")))
            selected: Network.enabled
            onClicked: Network.setEnabled(!Network.enabled)
        }
        FlatButton {
            width: toggles.cell
            visible: root.adapter !== null
            text: "Bluetooth" + (root.adapter?.enabled ? "" : Strings.t(" выкл", " off"))
            selected: root.adapter?.enabled ?? false
            onClicked: root.adapter.enabled = !root.adapter.enabled
        }
        FlatButton {
            width: toggles.cell
            visible: root.source !== null && root.source.audio !== null
            text: root.source?.audio?.muted ? Strings.t("Микрофон выкл", "Microphone off") : Strings.t("Микрофон", "Microphone")
            selected: !(root.source?.audio?.muted ?? true)
            onClicked: root.source.audio.muted = !root.source.audio.muted
        }
        FlatButton {
            width: toggles.cell
            visible: Notifications.enabled
            text: Strings.t("Не беспокоить", "Do not disturb")
            selected: Notifications.dnd
            onClicked: Notifications.dnd = !Notifications.dnd
        }
    }

    // Focus and game mode.
    ModeSection {
        width: parent.width
    }

    // Sound.
    Column {
        visible: root.sink !== null && root.sink.audio !== null
        width: parent.width
        spacing: 2

        Item {
            width: parent.width
            height: soundLabel.implicitHeight

            PopupText {
                id: soundLabel
                text: Strings.sound
                color: Theme.fgVariant
                font.pixelSize: 12
            }
            PopupText {
                anchors.right: parent.right
                text: root.sink?.audio?.muted ? Strings.muted : Math.round((root.sink?.audio?.volume ?? 0) * 100) + "%"
                color: Theme.fgVariant
                font.pixelSize: 12
                font.features: { "tnum": 1 }
            }
        }
        LevelSlider {
            width: parent.width
            value: root.sink?.audio?.volume ?? 0
            muted: root.sink?.audio?.muted ?? false
            onMoved: v => {
                root.sink.audio.muted = false;
                root.sink.audio.volume = v;
            }
        }
    }

    // Brightness.
    Column {
        visible: Brightness.available
        width: parent.width
        spacing: 2

        Item {
            width: parent.width
            height: brightLabel.implicitHeight

            PopupText {
                id: brightLabel
                text: Strings.t("Яркость", "Brightness")
                color: Theme.fgVariant
                font.pixelSize: 12
            }
            PopupText {
                anchors.right: parent.right
                text: Math.round(Brightness.value * 100) + "%"
                color: Theme.fgVariant
                font.pixelSize: 12
                font.features: { "tnum": 1 }
            }
        }
        LevelSlider {
            width: parent.width
            value: Brightness.value
            onMoved: v => Brightness.set(v)
        }
    }

    // Night mode.
    Column {
        visible: NightMode.available
        width: parent.width
        spacing: 4

        PopupText {
            text: Strings.t("Ночной режим", "Night mode")
            color: Theme.fgVariant
            font.pixelSize: 12
        }

        Row {
            id: night
            width: parent.width
            spacing: 6

            Repeater {
                model: [
                    { kelvin: 0, label: Strings.t("Выкл", "Off") },
                    { kelvin: 4500, label: Strings.t("Мягкий", "Soft") },
                    { kelvin: 3500, label: Strings.t("Тёплый", "Warm") }
                ]

                FlatButton {
                    required property var modelData
                    width: (night.width - night.spacing * 2) / 3
                    text: modelData.label
                    selected: NightMode.temperature === modelData.kelvin
                    onClicked: NightMode.set(modelData.kelvin)
                }
            }
        }
    }

    // Bluetooth devices.
    Column {
        visible: root.btDevices.length > 0
        width: parent.width
        spacing: 4

        PopupText {
            text: Strings.t("Устройства Bluetooth", "Bluetooth devices")
            color: Theme.fgVariant
            font.pixelSize: 12
        }

        Repeater {
            model: root.btDevices

            FlatButton {
                required property var modelData
                width: parent.width
                text: (modelData.name || modelData.address)
                      + (modelData.batteryAvailable ? ", " + Math.round(modelData.battery * 100) + "%" : "")
                      + (modelData.connected ? "" : Strings.t(": не подключено", ": not connected"))
                selected: modelData.connected
                onClicked: modelData.connected = !modelData.connected
            }
        }
    }

    // Look of the shell: smooth (default) or pixel. Saved in
    // ~/.config/penrose/look.json; PENROSE_PIXEL in the environment wins.
    Column {
        width: parent.width
        spacing: 4

        PopupText {
            text: Theme.pixelLocked ? Strings.t("Вид (задан PENROSE_PIXEL)", "Look (set by PENROSE_PIXEL)") : Strings.t("Вид", "Look")
            color: Theme.fgVariant
            font.pixelSize: 12
        }

        Segmented {
            width: parent.width
            fill: true
            enabled: !Theme.pixelLocked
            opacity: enabled ? 1 : 0.5
            model: [[false, Strings.t("Плавный", "Smooth")], [true, Strings.t("Пиксельный", "Pixel")]]
            current: Theme.pixel
            onPicked: value => Theme.setPixel(value)
        }

        // Second switch, only in the pixel look: the pixel font.
        Segmented {
            visible: Theme.pixel
            width: parent.width
            fill: true
            enabled: !Theme.pixelFontLocked
            opacity: enabled ? 1 : 0.5
            model: [[false, Strings.t("Обычный шрифт", "Normal font")], [true, Strings.t("Пиксельный шрифт", "Pixel font")]]
            current: Theme.pixelFont
            onPicked: value => Theme.setPixelFont(value)
        }
    }

    // Colour profile.
    Column {
        width: parent.width
        spacing: 4

        PopupText {
            text: Strings.t("Цветовой профиль", "Colour profile")
            color: Theme.fgVariant
            font.pixelSize: 12
        }
        ProfilePicker {
            width: parent.width
        }
    }

    Row {
        id: links
        width: parent.width
        spacing: 6

        FlatButton {
            width: (links.width - links.spacing) / 2
            text: Strings.t("Буфер обмена", "Clipboard")
            onClicked: {
                Popups.close();
                Clipboard.panelOpen = true;
            }
        }
        FlatButton {
            width: (links.width - links.spacing) / 2
            visible: Network.available
            text: Strings.t("Сети Wi-Fi", "Wi-Fi networks")
            onClicked: Popups.current = "wifi"
        }
    }
}
