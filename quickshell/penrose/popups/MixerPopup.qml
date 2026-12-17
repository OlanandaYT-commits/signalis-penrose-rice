import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.config
import qs.services

// Per-application volume: every stream that is playing sound right now.
// (Quickshell reports playback streams with isSink true.)
Card {
    id: root

    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && n.audio && n.isSink)

    title: Strings.mixer
    note: Strings.t("левый клик: устройства", "left click: devices")
    width: 380

    PwObjectTracker {
        objects: root.streams
    }

    Repeater {
        model: root.streams

        VolumeRow {
            required property PwNode modelData
            node: modelData
            label: modelData.properties["application.name"] || modelData.description || modelData.name
            sublabel: modelData.properties["media.name"] ?? ""
            iconName: modelData.properties["application.icon-name"] ?? ""
        }
    }

    PopupText {
        visible: root.streams.length === 0
        text: Strings.noStreams
        color: Theme.textMuted
    }

    FlatButton {
        text: "pavucontrol"
        onClicked: {
            Quickshell.execDetached(["pavucontrol"]);
            Popups.close();
        }
    }
}
