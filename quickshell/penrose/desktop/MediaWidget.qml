import QtQuick
import qs.config
import qs.services
import qs.ui

// Now playing (MPRIS): title, artist and previous / play / next.
Column {
    id: root
    width: 260
    spacing: 8

    readonly property var player: Media.player

    Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: Media.hasTrack ? root.player.trackTitle : Strings.t("Ничего не играет", "Nothing playing")
        color: Media.hasTrack ? Theme.fg : Theme.textMuted
        font.family: Theme.fontSans
        font.pixelSize: 16
        font.weight: Font.DemiBold
    }
    Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: Media.hasTrack ? (root.player.trackArtist ?? "") : ""
        color: Theme.fgVariant
        font.family: Theme.fontSans
        font.pixelSize: 13
        height: 18
    }
    Row {
        spacing: 8
        Repeater {
            model: [
                { "glyph": "‹‹", "act": "prev" },
                { "glyph": root.player && root.player.isPlaying ? "II" : "▶", "act": "toggle" },
                { "glyph": "››", "act": "next" }
            ]
            Box {
                required property var modelData
                width: 56
                height: 30
                color: m.containsMouse ? Theme.faceHover : Theme.face
                bevel: "raised"
                radius: Theme.radiusSmall
                opacity: root.player ? 1 : 0.4
                Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: modelData.glyph
                    color: Theme.fg
                    font.family: Theme.fontMono
                    font.pixelSize: 14
                }
                MouseArea {
                    id: m
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !!root.player
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (modelData.act === "prev")
                            root.player.previous();
                        else if (modelData.act === "next")
                            root.player.next();
                        else
                            root.player.togglePlaying();
                    }
                }
            }
        }
    }
}
