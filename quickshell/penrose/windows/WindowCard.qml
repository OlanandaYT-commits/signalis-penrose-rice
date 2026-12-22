import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.ui

// One open window: icon, title, program. Wider windows get wider cards.
Box {
    id: root

    required property var windowId
    property var info: null          // niri's Window object
    property string appTitle: ""
    property real screenWidth: 1920
    property real maxWidth: 440
    property bool selected: false
    property bool current: false     // had the focus when the list opened

    signal activated()
    signal pointed()                 // the mouse moved over the card
    signal closeClicked()

    readonly property string _title: info?.title || appTitle || Strings.t("Без названия", "Untitled")
    readonly property string _state: {
        const parts = [];
        if (current)
            parts.push(Strings.t("вы здесь", "you are here"));
        if (info?.is_urgent)
            parts.push(Strings.t("требует внимания", "wants attention"));
        if (info?.is_floating)
            parts.push(Strings.t("плавающее", "floating"));
        return parts.join(" · ");
    }

    // Share of the screen the window takes (half when niri does not say).
    readonly property real _share: {
        const w = info?.layout?.tile_size?.[0] ?? 0;
        return w > 0 ? Math.min(1, w / screenWidth) : 0.5;
    }
    width: Math.min(maxWidth, Math.round(190 + 250 * _share))
    height: 100
    radius: Theme.radiusSmall
    border: Theme.borderWidth
    edgeColor: selected ? Theme.borderInactive : Theme.edge
    bevel: selected ? "raised" : "none"
    color: selected ? Theme.faceSelected : Theme.panel

    // Same mark as in the launcher: a short red stripe on the selected one.
    Rectangle {
        visible: root.selected
        x: 5
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.selectedStripe
        height: 56
        radius: Theme.pixel ? 0 : 1.5
        color: Theme.primary
    }

    Item {
        id: icon
        x: 18
        y: 18
        width: 32
        height: 32

        // "" when the icon theme has neither the program's icon nor the
        // generic one: then a letter stands in.
        readonly property string path: {
            const entry = DesktopEntries.heuristicLookup(root.info?.app_id ?? "");
            return Quickshell.iconPath(entry?.icon || root.info?.app_id || "application-x-executable", true)
                || Quickshell.iconPath("application-x-executable", true);
        }

        IconImage {
            anchors.fill: parent
            visible: icon.path !== ""
            source: icon.path
            // Tinted to the palette, as in the launcher.
            layer.enabled: visible
            layer.effect: MultiEffect {
                colorization: 1.0
                colorizationColor: root.selected ? Theme.fg : Theme.fgVariant
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: icon.path === ""
            color: "transparent"
            border.width: 1
            border.color: root.selected ? Theme.fgVariant : Theme.outline
            radius: Theme.radiusSmall

            Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: (root.appTitle || "?").charAt(0).toUpperCase()
                color: root.selected ? Theme.fg : Theme.fgVariant
                font.family: Theme.fontSans
                font.pixelSize: 17
                font.weight: Font.DemiBold
            }
        }
    }

    Text {
        textFormat: Text.PlainText
        anchors.left: icon.right
        anchors.leftMargin: 14
        anchors.right: parent.right
        anchors.rightMargin: 34
        y: 14
        text: root._title
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
        color: Theme.fg
        font.family: Theme.fontSans
        font.pixelSize: 15
        font.weight: root.selected ? Font.DemiBold : Font.Normal
    }

    Text {
        textFormat: Text.PlainText
        anchors.left: icon.right
        anchors.leftMargin: 14
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
        elide: Text.ElideRight
        text: [root.appTitle, root._state].filter(s => s !== "").join(" · ")
        color: Theme.fgVariant
        font.family: Theme.fontSans
        font.pixelSize: 12
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        // Only real movement selects: cards that appear or shift under a
        // still pointer must not steal the keyboard selection.
        onPositionChanged: root.pointed()
        onClicked: event => {
            if (event.button === Qt.MiddleButton)
                root.closeClicked();
            else
                root.activated();
        }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 6
        width: 26
        height: 26
        radius: Theme.radiusSmall
        visible: root.selected || mouse.containsMouse || cross.containsMouse
        color: cross.containsMouse ? Theme.hover : "transparent"

        Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            text: "✕"
            color: cross.containsMouse ? Theme.fg : Theme.textMuted
            font.pixelSize: 13
        }

        MouseArea {
            id: cross
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.closeClicked()
        }
    }
}
