import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Screenshot tool windows. Logic and IPC live in services/Screenshot.qml.
//   - selection: a full-screen layer on every output while choosing
//   - countdown: a small card while the delay runs (numbers, no flashing)
//   - results:   cards bottom right (copied, saved, recognised text, QR)
//   - pins:      pictures kept on top, one window each
//   - menu:      what to capture, delay, look of the frame
Scope {
    // Selection overlay on every screen, only while a frozen frame is ready.
    Variants {
        model: Screenshot.phase === "select" ? Quickshell.screens : []

        PanelWindow {
            id: overlay
            required property var modelData
            screen: modelData
            color: "transparent"
            WlrLayershell.namespace: "penrose-screenshot"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: Screenshot.activeScreen === modelData.name ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
            exclusionMode: ExclusionMode.Ignore

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            ShotCanvas {
                anchors.fill: parent
                screenName: overlay.modelData.name
                frame: Screenshot.frames[overlay.modelData.name] ?? ""
            }
        }
    }

    Loader {
        active: Screenshot.phase === "countdown"
        sourceComponent: CountdownCard {}
    }

    Loader {
        active: Screenshot.menuOpen
        sourceComponent: ShotMenu {}
    }

    Loader {
        active: Screenshot.results.length > 0
        sourceComponent: ResultCards {}
    }

    Variants {
        model: Screenshot.pins

        PinnedShot {
            required property var modelData
            pin: modelData
        }
    }
}
