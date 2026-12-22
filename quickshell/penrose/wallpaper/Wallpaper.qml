import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// The desktop picture, for when Penrose runs without Noctalia
// ("penrose-shell noctalia off" sets PENROSE_WALLPAPER to the picture).
// One background layer per screen; nothing moves.
Variants {
    id: root

    // PENROSE_WALLPAPER switches this layer on; the picture comes from the profile.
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
            id: picture
            anchors.fill: parent
            // Follows style and colour profile; 3:2 screens get the 2160x1440 picture.
            readonly property string suffix: parent.width * 10 < parent.height * 16 ? "-2160x1440" : ""
            property bool customFailed: false
            source: Wallpapers.currentUrl(suffix, customFailed)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            smooth: true
            // A missing or broken own picture falls back to the built-in one.
            onStatusChanged: if (status === Image.Error && Wallpapers.style === "custom") customFailed = true
            Connections {
                target: Wallpapers
                function onCustomChanged() { picture.customFailed = false; }
            }
        }
    }
}
