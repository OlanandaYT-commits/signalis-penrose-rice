import QtQuick
import qs.config
import qs.services

// A pressable face. No outline in the smooth look (fewer boxes on screen),
// a thin one in the pixel look. Two cues for "selected": a lighter face and a
// short red mark inside the left edge. `accent` is the main action: a paper
// face with dark text, never red.
Box {
    id: root

    property string text
    property string key
    property bool selected: false
    property bool accent: false
    property bool compact: false
    property int textSize: 13
    property alias hovered: mouse.containsMouse
    property alias pressed: mouse.pressed
    signal clicked()

    implicitHeight: compact ? 28 : 34
    implicitWidth: row.implicitWidth + (compact ? 20 : 28)
    radius: Theme.radiusSmall
    border: Theme.pixel ? Theme.borderWidth : 0
    bevel: mouse.pressed ? "sunken" : "raised"
    opacity: enabled ? 1 : 0.45
    color: accent ? (mouse.containsMouse ? Theme.mix(Theme.fg, Theme.panel, 0.12) : Theme.fg)
                  : selected ? Theme.faceSelected
                  : mouse.containsMouse ? Theme.faceHover : Theme.face

    Rectangle {
        visible: root.selected && !root.accent
        x: Theme.pixel ? Theme.px * 2 : 5
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.pixel ? Theme.px * 2 : 3
        height: Theme.pixel ? root.height - Theme.px * 6 : Math.round(root.height * 0.5)
        radius: Theme.pixel ? 0 : 1.5
        color: Theme.primary
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7

        Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.width - (keyText.visible ? keyText.width + 7 : 0) - 18)
            elide: Text.ElideRight
            text: root.text
            color: root.accent ? Theme.surface : root.selected ? Theme.fg : Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: root.textSize
            font.weight: root.selected || root.accent ? Font.DemiBold : Font.Normal
        }
        Text {
            textFormat: Text.PlainText
            id: keyText
            anchors.verticalCenter: parent.verticalCenter
            visible: root.key !== ""
            text: root.key
            color: root.accent ? Theme.mix(Theme.surface, Theme.fg, 0.35) : Theme.textMuted
            font.family: Theme.fontMono
            font.pixelSize: 11
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            Sounds.play("click");
            root.clicked();
        }
    }
}
