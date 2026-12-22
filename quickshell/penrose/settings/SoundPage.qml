import QtQuick
import Quickshell.Services.Pipewire
import qs.config
import qs.services
import qs.popups

// Sound: output and microphone levels, and the choice of output and input device.
Column {
    id: root

    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var sources: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio && String(n.name).indexOf("monitor") < 0)

    PwObjectTracker {
        objects: root.sinks.concat(root.sources).concat([Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].filter(n => n !== null))
    }

    SettingRow {
        visible: Pipewire.defaultAudioSink === null
        title: Strings.t("Звуковая система не найдена", "No sound system found")
        description: Strings.t("Нужен PipeWire.", "PipeWire is needed.")
    }
    Item {
        visible: Pipewire.defaultAudioSink !== null
        width: parent.width
        height: 72
        VolumeRow {
            y: 10
            node: Pipewire.defaultAudioSink
            label: Strings.output
            sublabel: Pipewire.defaultAudioSink?.description ?? ""
        }
    }
    Item {
        visible: Pipewire.defaultAudioSource !== null
        width: parent.width
        height: 72
        VolumeRow {
            y: 10
            node: Pipewire.defaultAudioSource
            label: Strings.microphone
            sublabel: Pipewire.defaultAudioSource?.description ?? ""
        }
    }
    SettingRow {
        visible: root.sinks.length > 1
        title: Strings.t("Куда выводить звук", "Play sound on")
        Column {
            spacing: 4
            Repeater {
                model: root.sinks
                FlatButton {
                    required property PwNode modelData
                    width: 300
                    text: modelData.description || modelData.name
                    selected: Pipewire.defaultAudioSink === modelData
                    onClicked: Pipewire.preferredDefaultAudioSink = modelData
                }
            }
        }
    }
    SettingRow {
        visible: root.sources.length > 1
        title: Strings.t("Откуда слушать", "Record from")
        Column {
            spacing: 4
            Repeater {
                model: root.sources
                FlatButton {
                    required property PwNode modelData
                    width: 300
                    text: modelData.description || modelData.name
                    selected: Pipewire.defaultAudioSource === modelData
                    onClicked: Pipewire.preferredDefaultAudioSource = modelData
                }
            }
        }
    }
    SwitchRow {
        key: "sound.ui"
        title: Strings.t("Звуки меню", "Menu sounds")
        description: Strings.t("Тихие щелчки при открытии меню и нажатии кнопок.", "Quiet clicks when menus open and buttons are pressed.")
    }
    SwitchRow {
        key: "system.osd"
        title: Strings.t("Показывать уровень при смене", "Show the level on change")
        description: Strings.t("Полоска внизу экрана после смены громкости или яркости.", "The bar at the bottom of the screen after a volume or brightness change.")
    }
}
