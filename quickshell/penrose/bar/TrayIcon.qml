import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.config

// One tray icon tinted to the palette; the app's first letter in a small
// frame when its icon cannot be found (never a checkerboard).
Item {
    id: root

    required property var item
    property bool hot: false
    property int size: 16

    // A themed icon the theme does not have draws as a checkerboard, yet
    // loads "fine": ask the theme first.
    readonly property bool missing: {
        const src = String(root.item?.icon ?? "");
        if (src === "")
            return true;
        if (!src.startsWith("image://icon/"))
            return false;
        const name = src.slice(13).split("?")[0];
        return name.startsWith("/") ? false : Quickshell.iconPath(name, true) === "";
    }

    width: size
    height: size

    IconImage {
        id: icon
        anchors.centerIn: parent
        implicitSize: root.size
        // Read once more a moment after a failed load: apps often register
        // their tray item before their icon is ready.
        property int retries: 0
        source: root.item?.icon ?? ""
        visible: status === Image.Ready && !root.missing
        onStatusChanged: {
            if (status === Image.Error && retries < 3)
                retry.restart();
        }
        layer.enabled: true
        layer.effect: MultiEffect {
            saturation: -1.0
            colorization: 0.55
            colorizationColor: root.hot ? Theme.fg : Theme.fgVariant
        }

        Timer {
            id: retry
            interval: 2000
            onTriggered: {
                icon.retries++;
                icon.source = "";
                icon.source = Qt.binding(() => root.item?.icon ?? "");
            }
        }
    }

    Rectangle {
        visible: !icon.visible
        anchors.fill: parent
        color: "transparent"
        border.width: 1
        border.color: root.hot ? Theme.fg : Theme.fgVariant

        Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            text: (root.item?.title || root.item?.tooltipTitle || root.item?.id || "?").charAt(0).toUpperCase()
            color: root.hot ? Theme.fg : Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: Math.round(root.size * 0.62)
            font.weight: Font.DemiBold
        }
    }
}
