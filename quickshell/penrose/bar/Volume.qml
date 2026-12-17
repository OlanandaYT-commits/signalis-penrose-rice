import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.config

// Default PipeWire sink. Wheel changes volume by 5%, left click mutes,
// right click opens pavucontrol (GUESS: swap for your mixer).
Stat {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink !== null && sink.audio !== null
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : true

    visible: sink !== null
    label: Strings.sound
    value: muted ? Strings.muted : Math.round(volume * 100) + "%"

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Quickshell.execDetached(["pavucontrol"]);
        else if (ready)
            sink.audio.muted = !sink.audio.muted;
    }

    onScrolled: wheel => {
        if (!ready)
            return;
        const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
        // Cap at 100%, but do not snap down if something else set it higher.
        const current = sink.audio.volume;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(Math.max(1, current), current + step));
    }
}
