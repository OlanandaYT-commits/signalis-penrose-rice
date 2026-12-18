import QtQuick
import qs.config

// All colour profiles as cards. Choosing one switches the whole shell at
// once (no fade) and tells kitty, btop, GTK and Qt programs.
Grid {
    id: root

    property bool showMood: false
    property int columns_: 2

    columns: showMood ? 1 : columns_
    spacing: 6

    Repeater {
        model: Theme.profileIds

        ProfileChip {
            required property string modelData
            profileId: modelData
            showMood: root.showMood
            width: root.showMood ? root.width : (root.width - root.spacing * (root.columns - 1)) / root.columns
            onClicked: Theme.setProfile(modelData)
        }
    }
}
