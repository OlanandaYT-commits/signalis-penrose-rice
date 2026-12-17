import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.config
import qs.services

// On-screen level for sound and brightness. It appears only in answer to a
// change (keys, wheel, IPC) and hides after 1.5 s. No fade, no motion.
//
// Sound changes are picked up from PipeWire on their own. For brightness,
// bind the keys in niri to:
//   qs -c penrose ipc call osd brightnessUp / brightnessDown
Scope {
    id: root

    property string kind: "sound"
    property bool shown: false
    property bool armed: false

    readonly property PwNode sink: Pipewire.defaultAudioSink

    function show(what) {
        if (!root.armed)
            return;
        root.kind = what;
        root.shown = true;
        hideTimer.restart();
    }

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    Connections {
        target: root.sink?.audio ?? null
        function onVolumeChanged() { root.show("sound"); }
        function onMutedChanged() { root.show("sound"); }
    }

    Connections {
        target: Brightness
        function onChanged() { root.show("brightness"); }
    }

    // Ignore the initial values reported at startup.
    Timer {
        interval: 1500
        running: true
        onTriggered: root.armed = true
    }

    Timer {
        id: hideTimer
        interval: 1500
        onTriggered: root.shown = false
    }

    IpcHandler {
        target: "osd"

        function brightnessUp(): void {
            Brightness.step(5);
        }
        function brightnessDown(): void {
            Brightness.step(-5);
        }
    }

    LazyLoader {
        active: root.shown

        PanelWindow {
            screen: {
                const ws = Niri.workspaces.find(w => w.is_focused);
                const name = ws ? ws.output : "";
                return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
            }
            anchors.bottom: true
            margins.bottom: 86
            exclusiveZone: 0
            // the card plus room for its shadow
            implicitWidth: 384
            implicitHeight: 88
            color: "transparent"
            WlrLayershell.namespace: "penrose-osd"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}

            OsdPanel {
                anchors.fill: parent
                anchors.margins: 12
                anchors.bottomMargin: 14
                label: root.kind === "sound" ? Strings.sound : Strings.brightness
                muted: root.kind === "sound" && (root.sink?.audio?.muted ?? false)
                value: root.kind === "sound" ? (root.sink?.audio?.volume ?? 0) : Brightness.value
            }
        }
    }
}
