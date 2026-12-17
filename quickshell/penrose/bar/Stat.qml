import QtQuick
import qs.config
import qs.services

// "Label value" pair, e.g. "Память 41%". The label is dimmed, the value is
// in the foreground colour, or in the error colour when `warn` is set.
Module {
    id: root

    property string label
    property string value
    property string note
    property bool warn: false
    property bool dimValue: false
    // Popups opened by left and right click (see services/Popups.qml).
    property string leftPopup
    property string rightPopup
    property string screenName
    // Pixel icon in place of the text label (see PixelIcon.qml).
    property string icon
    property real iconLevel: 1
    property bool iconOff: false

    interactive: leftPopup !== "" || rightPopup !== ""
    active: Popups.current !== "" && (Popups.current === leftPopup || Popups.current === rightPopup)
              && Popups.screenName === screenName

    onClicked: mouse => {
        const name = mouse.button === Qt.RightButton ? root.rightPopup
                   : mouse.button === Qt.LeftButton ? root.leftPopup : "";
        if (name !== "")
            Popups.toggle(name, root, root.screenName);
    }

    BarText {
        visible: root.icon === ""
        text: root.label
        color: Theme.fgVariant
    }

    PixelIcon {
        visible: root.icon !== ""
        anchors.verticalCenter: parent.verticalCenter
        kind: root.icon
        level: root.iconLevel
        off: root.iconOff
        ink: root.warn ? Theme.error : (root.hovered || root.active ? Theme.fg : Theme.fgVariant)
    }

    BarText {
        text: root.value
        color: root.warn ? Theme.error : (root.dimValue ? Theme.textMuted : Theme.fg)
        font.weight: root.warn ? Font.DemiBold : Font.Normal
        font.features: { "tnum": 1 }
    }

    BarText {
        visible: root.note !== ""
        text: root.note
        color: Theme.textMuted
    }
}
