import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config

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
            anchors.fill: parent
            // Follows the colour profile; 3:2 screens get the 2160x1440 picture.
            readonly property string suffix: parent.width * 10 < parent.height * 16 ? "-2160x1440" : ""
            source: Theme.profile === "penrose" ? Qt.resolvedUrl("../assets/penrose-wallpaper" + suffix + ".png")
                                                : Qt.resolvedUrl("../assets/wallpapers/" + Theme.profile + suffix + ".png")
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            smooth: true
        }
    }
}
