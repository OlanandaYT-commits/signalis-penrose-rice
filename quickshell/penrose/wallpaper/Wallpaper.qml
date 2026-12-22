import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// The desktop picture, for when Penrose runs without Noctalia
// ("penrose-shell noctalia off" sets PENROSE_WALLPAPER to the picture).
// One background layer per screen. Nothing moves by itself; a change of
// picture or of the time of day is a soft fade.
Variants {
    id: root

    // PENROSE_WALLPAPER switches this layer on; the picture comes from the profile.
    required property string source

    model: Quickshell.screens

    PanelWindow {
        id: window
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

        FadePicture {
            id: picture
            anchors.fill: parent
            // Follows the choice for this monitor and the colour profile;
            // 3:2 screens get the 2160x1440 picture.
            readonly property string suffix: parent.width * 10 < parent.height * 16 ? "-2160x1440" : ""
            readonly property string choice: Wallpapers.choiceFor(modelData.name)
            property string broken: ""
            source: parent.width > 0 && parent.height > 0 ? Wallpapers.urlFor(choice, suffix, choice === broken) : ""
            // A missing or broken own picture falls back to the built-in one.
            onFailed: if (Wallpapers.customPath(choice) !== "") broken = choice
        }

        DayTint {
            anchors.fill: parent
        }
    }
}
