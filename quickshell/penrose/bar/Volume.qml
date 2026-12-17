import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.config

// Default PipeWire sink. Wheel changes volume by 5%, left click mutes,
// right click opens pavucontrol (GUESS: swap for your mixer).
// Red stays reserved for focus and critical states, so mute is just dimmed.
Module {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink !== null && sink.audio !== null
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : true

    visible: sink !== null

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
        sink.audio.muted = false;
        // Cap at 100%, but do not snap down if something else set it higher.
        const current = sink.audio.volume;
        sink.audio.volume = Math.max(0, Math.min(Math.max(1, current), current + step));
    }

    BarText {
        text: "VOL"
        color: Theme.textMuted
        font.pixelSize: Theme.fontSize
    }

    Meter {
        value: root.muted ? 0 : root.volume
        activeColor: Theme.fg
    }

    BarText {
        text: root.muted ? "MUTE" : String(Math.round(root.volume * 100)).padStart(3, " ")
        color: root.muted ? Theme.textMuted : Theme.fg
        font.pixelSize: Theme.fontSize
    }
}
