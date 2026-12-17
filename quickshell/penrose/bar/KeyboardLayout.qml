import QtQuick
import qs.config
import qs.services

// Current XKB layout from niri ("English (US)" -> EN, "Russian" -> RU).
// Click switches to the next layout. Hidden with a single layout.
Module {
    id: root

    visible: Niri.keyboardLayouts.length > 1 && Settings.moduleOn("layout")
    onClicked: Niri.switchKeyboardLayout()

    function shortName(name) {
        if (!name)
            return "";
        const lower = name.toLowerCase();
        if (lower.startsWith("russian"))
            return "RU";
        if (lower.startsWith("english"))
            return "EN";
        return name.slice(0, 2).toUpperCase();
    }

    BarText {
        text: root.shortName(Niri.keyboardLayout)
        font.weight: Font.DemiBold
    }
}
