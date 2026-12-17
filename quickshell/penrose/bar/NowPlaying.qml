import QtQuick
import qs.config
import qs.services

// What is playing: a note and "Title — Artist", cut to fit. Nothing scrolls.
// Left click opens the player card, middle click plays or pauses,
// the wheel goes to the next or previous track.
Module {
    id: root

    required property string screenName
    readonly property var player: Media.player

    visible: Media.hasTrack && Settings.moduleOn("music")
    active: Popups.current === "media" && Popups.screenName === screenName

    onClicked: mouse => {
        if (mouse.button === Qt.MiddleButton) {
            if (root.player?.canTogglePlaying)
                root.player.togglePlaying();
        } else {
            Popups.toggle("media", root, root.screenName);
        }
    }
    onScrolled: wheel => {
        if (!root.player)
            return;
        if (wheel.angleDelta.y < 0 && root.player.canGoNext)
            root.player.next();
        else if (wheel.angleDelta.y > 0 && root.player.canGoPrevious)
            root.player.previous();
    }

    PixelIcon {
        anchors.verticalCenter: parent.verticalCenter
        kind: "note"
        ink: root.player?.isPlaying ? (root.hovered || root.active ? Theme.fg : Theme.fgVariant) : Theme.textMuted
    }

    BarText {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 240)
        elide: Text.ElideRight
        text: Media.label(root.player)
        textFormat: Text.PlainText
        color: root.player?.isPlaying ? Theme.fg : Theme.textMuted
    }
}
