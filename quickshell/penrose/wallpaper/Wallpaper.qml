import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config

// The desktop picture, for when Penrose runs without Noctalia
// ("penrose-shell noctalia off" sets PENROSE_WALLPAPER to the picture).
// One background layer per screen; nothing moves.
Variants {
    id: root

    required property string source

    model: Quickshell.screens

    PanelWindow {
        required property var modelData

        screen: modelData
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "penrose-wallpaper"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: Theme.surface

        Image {
            anchors.fill: parent
            source: "file://" + root.source
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            smooth: true
            sourceSize.width: parent.width
            sourceSize.height: parent.height
        }
    }
}
