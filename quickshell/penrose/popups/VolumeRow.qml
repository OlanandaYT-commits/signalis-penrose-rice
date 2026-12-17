import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import qs.config

// One PipeWire node: name, mute toggle, slider, percent.
Item {
    id: root

    required property PwNode node
    property string label
    property string sublabel
    property string iconName

    readonly property bool ready: node !== null && node.audio !== null
    readonly property real volume: ready ? node.audio.volume : 0
    readonly property bool muted: ready ? node.audio.muted : false

    width: parent ? parent.width : 300
    height: 52

    PwObjectTracker {
        objects: root.node ? [root.node] : []
    }

    // Empty when the icon theme lacks it, so nothing broken is drawn.
    readonly property string iconSource: iconName !== "" ? Quickshell.iconPath(iconName, true) : ""

    IconImage {
        id: icon
        visible: root.iconSource !== ""
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.topMargin: 2
        implicitSize: visible ? 16 : 0
        source: root.iconSource
    }

    PopupText {
        anchors.left: icon.visible ? icon.right : parent.left
        anchors.leftMargin: icon.visible ? 8 : 0
        anchors.right: muteButton.left
        anchors.rightMargin: 8
        anchors.top: parent.top
        text: root.label + (root.sublabel !== "" ? "  ·  " + root.sublabel : "")
        color: root.muted ? Theme.textMuted : Theme.fg
    }

    Text {
        textFormat: Text.PlainText
        id: muteButton
        anchors.right: percent.left
        anchors.rightMargin: 10
        anchors.top: parent.top
        text: root.muted ? Strings.muted : Strings.t("выкл", "mute")
        color: root.muted ? Theme.primary : Theme.textMuted
        font.family: Theme.fontSans
        font.pixelSize: 12
        font.weight: root.muted ? Font.DemiBold : Font.Normal

        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: if (root.ready) root.node.audio.muted = !root.node.audio.muted
        }
    }

    PopupText {
        id: percent
        anchors.right: parent.right
        anchors.top: parent.top
        width: 40
        horizontalAlignment: Text.AlignRight
        text: Math.round(root.volume * 100) + "%"
        color: Theme.fgVariant
        font.features: { "tnum": 1 }
    }

    LevelSlider {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 6
        value: root.volume
        muted: root.muted
        onMoved: v => {
            if (!root.ready)
                return;
            root.node.audio.muted = false;
            root.node.audio.volume = v;
        }
    }
}
