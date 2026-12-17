import QtQuick
import Quickshell.Services.Pipewire
import qs.config

// Output and microphone levels, and a choice of output device.
Card {
    id: root

    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)

    title: Strings.sound
    note: Strings.t("правый клик: приложения", "right click: apps")
    width: 360

    VolumeRow {
        node: Pipewire.defaultAudioSink
        label: Strings.output
        sublabel: Pipewire.defaultAudioSink?.description ?? ""
    }

    VolumeRow {
        visible: Pipewire.defaultAudioSource !== null
        node: Pipewire.defaultAudioSource
        label: Strings.microphone
        sublabel: Pipewire.defaultAudioSource?.description ?? ""
    }

    Column {
        visible: root.sinks.length > 1
        width: parent.width
        spacing: 4

        PopupText {
            text: Strings.t("Куда выводить звук", "Play sound on")
            color: Theme.fgVariant
            font.pixelSize: 12
        }

        Repeater {
            model: root.sinks

            FlatButton {
                required property PwNode modelData
                width: parent.width
                text: modelData.description || modelData.name
                selected: Pipewire.defaultAudioSink === modelData
                onClicked: Pipewire.preferredDefaultAudioSink = modelData
            }
        }
    }
}
