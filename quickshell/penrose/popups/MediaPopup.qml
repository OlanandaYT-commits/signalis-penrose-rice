import QtQuick
import qs.bar
import qs.config
import qs.services

// Player card: cover, title, artist, album, previous / play / next, and a
// choice of player when there is more than one.
Card {
    id: root

    readonly property var player: Media.player

    title: root.player?.identity || Strings.t("Музыка", "Music")
    note: Media.duration(root.player?.length ?? 0)
    width: 400

    Row {
        width: parent.width
        spacing: 14

        Rectangle {
            id: cover
            width: 96
            height: 96
            color: Theme.surface
            border.width: Theme.borderWidth
            border.color: Theme.outline

            // Shown until (or instead of) the cover.
            PixelIcon {
                anchors.centerIn: parent
                visible: !art.visible
                kind: "note"
                pixel: 3
                ink: Theme.outline
            }

            Image {
                id: art
                anchors.fill: parent
                anchors.margins: 1
                // Cover from a file or over https only (players like Spotify
                // use https); other schemes are not loaded.
                source: /^(file:|https:)/i.test(root.player?.trackArtUrl ?? "") ? root.player.trackArtUrl : ""
                sourceSize.width: 192
                sourceSize.height: 192
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: status === Image.Ready
            }
        }

        Column {
            width: parent.width - cover.width - parent.spacing
            anchors.verticalCenter: cover.verticalCenter
            spacing: 4

            PopupText {
                width: parent.width
                text: root.player?.trackTitle ?? ""
                textFormat: Text.PlainText
                font.pixelSize: 16
                font.weight: Font.DemiBold
                wrapMode: Text.Wrap
                maximumLineCount: 2
            }
            PopupText {
                width: parent.width
                visible: text !== ""
                text: root.player?.trackArtist ?? ""
                textFormat: Text.PlainText
                color: Theme.fgVariant
            }
            PopupText {
                width: parent.width
                visible: text !== ""
                text: root.player?.trackAlbum ?? ""
                textFormat: Text.PlainText
                color: Theme.textMuted
                font.pixelSize: 12
            }
        }
    }

    Row {
        id: controls
        width: parent.width
        spacing: 6

        FlatButton {
            width: (controls.width - controls.spacing * 2) / 3
            text: Strings.t("Назад", "Previous")
            enabled: root.player?.canGoPrevious ?? false
            opacity: enabled ? 1 : 0.5
            onClicked: root.player.previous()
        }
        FlatButton {
            width: (controls.width - controls.spacing * 2) / 3
            text: root.player?.isPlaying ? Strings.t("Пауза", "Pause") : Strings.t("Играть", "Play")
            selected: root.player?.isPlaying ?? false
            enabled: root.player?.canTogglePlaying ?? false
            opacity: enabled ? 1 : 0.5
            onClicked: root.player.togglePlaying()
        }
        FlatButton {
            width: (controls.width - controls.spacing * 2) / 3
            text: Strings.t("Дальше", "Next")
            enabled: root.player?.canGoNext ?? false
            opacity: enabled ? 1 : 0.5
            onClicked: root.player.next()
        }
    }

    Column {
        visible: Media.players.length > 1
        width: parent.width
        spacing: 4

        PopupText {
            text: Strings.t("Плееры", "Players")
            color: Theme.fgVariant
            font.pixelSize: 12
        }

        Repeater {
            model: Media.players

            FlatButton {
                required property var modelData
                width: parent.width
                text: (modelData.identity || "?") + (modelData.trackTitle ? ": " + modelData.trackTitle : "")
                selected: modelData === root.player
                onClicked: Media.picked = modelData
            }
        }
    }
}
