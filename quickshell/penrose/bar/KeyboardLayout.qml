import QtQuick
import qs.config
import qs.services

// Current XKB layout from niri (e.g. "English (US)" -> "EN").
// Click switches to the next layout.
Module {
    id: root

    visible: Niri.keyboardLayouts.length > 1
    onClicked: Niri.switchKeyboardLayout()

    function shortName(name) {
        if (!name)
            return "--";
        const lower = name.toLowerCase();
        if (lower.startsWith("russian"))
            return "RU";
        if (lower.startsWith("english"))
            return "EN";
        return name.slice(0, 2).toUpperCase();
    }

    BarText {
        text: root.shortName(Niri.keyboardLayout)
        font.pixelSize: Theme.fontSize
        font.bold: true
    }
}
