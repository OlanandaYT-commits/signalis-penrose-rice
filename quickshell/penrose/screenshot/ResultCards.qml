import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.ui

// Results of a shot, bottom right of the focused screen: what was done,
// where the file is, recognised text or the QR content, with buttons.
// Short ones (copied, saved) go away after 6 s; text, QR and errors stay
// until closed. Hovering a card keeps it. Only the cards take clicks.
// Each card is a Penrose panel; a small badge says what kind of result it is
// (the picture itself for shots). No red here: nothing in a result is
// "selected", errors use the palette's error colour.
PanelWindow {
    id: window

    screen: {
        const ws = Niri.workspaces.find(w => w.is_focused);
        const name = ws ? ws.output : "";
        return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
    }
    color: "transparent"
    WlrLayershell.namespace: "penrose-screenshot-results"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors {
        bottom: true
        right: true
    }
    margins {
        bottom: 0
        right: 2
    }
    // Room around the cards for their shadows.
    implicitWidth: 420
    implicitHeight: Math.max(1, column.implicitHeight + 20)

    Column {
        id: column
        x: 10
        y: 4
        width: window.width - 20
        spacing: 10

        Repeater {
            model: Screenshot.results

            Box {
                id: card
                required property var modelData
                readonly property bool isImage: modelData.kind === "shot"
                readonly property bool hasText: (modelData.kind === "text" || modelData.kind === "qr") && modelData.text !== ""
                readonly property bool isError: modelData.kind === "error"

                width: column.width
                height: content.implicitHeight + 28
                color: Theme.panel
                bevel: "raised"
                shadow: true

                Timer {
                    interval: 6000
                    running: !modelData.sticky && !cardHover.containsMouse
                    onTriggered: Screenshot.dismiss(modelData.id)
                }


                MouseArea {
                    id: cardHover
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                }

                Column {
                    id: content
                    x: 14
                    y: 14
                    width: card.width - 28
                    spacing: 10

                    Row {
                        width: parent.width
                        spacing: 12

                        // Small preview of the picture, in a sunken frame.
                        Box {
                            visible: card.isImage
                            width: visible ? 84 : 0
                            height: 56
                            color: Theme.well
                            bevel: "sunken"
                            radius: Theme.radiusSmall
                            Image {
                                anchors.fill: parent
                                anchors.margins: 3
                                source: card.isImage ? "file://" + card.modelData.file : ""
                                fillMode: Image.PreserveAspectFit
                                smooth: !Theme.pixel
                                asynchronous: true
                                sourceSize.width: 160
                            }
                        }

                        // Badge for the other kinds.
                        Box {
                            visible: !card.isImage
                            width: visible ? 36 : 0
                            height: 36
                            radius: Theme.pixel ? 0 : 18
                            border: 0
                            bevel: "raised"
                            color: card.isError ? Theme.alpha(Theme.error, 0.18) : Theme.face

                            Text {
                                textFormat: Text.PlainText
                                anchors.centerIn: parent
                                visible: card.isError || card.modelData.kind === "text"
                                text: card.isError ? "!" : "Aa"
                                color: card.isError ? Theme.error : Theme.fg
                                font.family: Theme.fontSans
                                font.pixelSize: card.isError ? 18 : 13
                                font.weight: Font.Bold
                            }
                            ShotGlyph {
                                visible: card.modelData.kind === "qr"
                                anchors.centerIn: parent
                                width: 28
                                height: 28
                                kind: "qr"
                                scale: 0.8
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - (card.isImage ? 96 : 48) - 30
                            spacing: 3

                            Text {
                                textFormat: Text.PlainText
                                width: parent.width
                                text: card.modelData.title
                                elide: Text.ElideRight
                                color: Theme.fg
                                font.family: Theme.fontSans
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                            }
                            Text {
                                textFormat: Text.PlainText
                                visible: !card.hasText && card.modelData.text !== ""
                                width: parent.width
                                text: card.modelData.text
                                elide: Text.ElideMiddle
                                maximumLineCount: 2
                                wrapMode: card.isImage ? Text.WrapAnywhere : Text.Wrap
                                color: Theme.fgVariant
                                font.family: card.isImage ? Theme.fontMono : Theme.fontSans
                                font.pixelSize: 12
                            }
                        }

                        Item {
                            width: 26
                            height: 26
                            Stepped {
                                anchors.fill: parent
                                radius: 13
                                color: closeMouse.containsMouse ? Theme.faceHover : "transparent"
                            }
                            Text {
                                textFormat: Text.PlainText
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: -1
                                text: "×"
                                color: closeMouse.containsMouse ? Theme.fg : Theme.textMuted
                                font.family: Theme.fontSans
                                font.pixelSize: 18
                            }
                            MouseArea {
                                id: closeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Screenshot.dismiss(card.modelData.id)
                            }
                        }
                    }

                    // Recognised text or QR content: selectable, scrolls if long.
                    Box {
                        visible: card.hasText
                        width: parent.width
                        height: Math.min(160, resultText.contentHeight + 20)
                        color: Theme.well
                        bevel: "sunken"
                        radius: Theme.radiusSmall
                        clip: true

                        Flickable {
                            anchors.fill: parent
                            anchors.margins: 10
                            contentWidth: width
                            contentHeight: resultText.contentHeight
                            boundsBehavior: Flickable.StopAtBounds

                            TextEdit {
                                id: resultText
                                width: parent.width
                                text: card.modelData.text
                                readOnly: true
                                selectByMouse: true
                                // never a blinking cursor
                                cursorDelegate: Item {}
                                wrapMode: TextEdit.Wrap
                                textFormat: TextEdit.PlainText
                                color: Theme.fg
                                selectionColor: Theme.borderInactive
                                selectedTextColor: Theme.fg
                                font.family: card.modelData.kind === "qr" ? Theme.fontMono : Theme.fontSans
                                font.pixelSize: 13
                            }
                        }
                    }

                    Row {
                        spacing: 6
                        visible: card.hasText || card.isImage

                        ShotButton {
                            visible: card.hasText
                            text: Strings.t("Скопировать", "Copy")
                            onClicked: Screenshot.copyText(card.modelData.text)
                        }
                        // Only web links: a QR code is anyone's text, and other
                        // schemes (file:, app handlers) could start programs.
                        ShotButton {
                            visible: card.modelData.kind === "qr" && /^https?:\/\/\S+$/i.test(card.modelData.text.split("\n")[0])
                            text: Strings.t("Открыть ссылку", "Open link")
                            onClicked: Screenshot.open(card.modelData.text.split("\n")[0])
                        }
                        ShotButton {
                            visible: card.isImage && card.modelData.path !== ""
                            text: Strings.t("Открыть", "Open")
                            onClicked: Screenshot.open(card.modelData.path)
                        }
                        ShotButton {
                            visible: card.isImage
                            text: Strings.t("Закрепить", "Pin")
                            onClicked: {
                                Screenshot.pinFile(card.modelData.file, card.modelData.w, card.modelData.h);
                                Screenshot.dismiss(card.modelData.id);
                            }
                        }
                        ShotButton {
                            visible: card.isImage && card.modelData.path !== ""
                            text: Strings.t("Папка", "Folder")
                            onClicked: Screenshot.openFolder()
                        }
                    }
                }
            }
        }
    }
}
