import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.popups
import qs.services

// Results of a shot, bottom right of the focused screen: what was done,
// where the file is, recognised text or the QR content, with buttons.
// Short ones (copied, saved) go away after 6 s; text, QR and errors stay
// until closed. Hovering a card keeps it. Only the cards take clicks.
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
        bottom: 12
        right: 12
    }
    implicitWidth: 400
    implicitHeight: Math.max(1, column.implicitHeight)

    Column {
        id: column
        width: window.width
        spacing: 6

        Repeater {
            model: Screenshot.results

            Rectangle {
                id: card
                required property var modelData
                readonly property bool isImage: modelData.kind === "shot"
                readonly property bool hasText: (modelData.kind === "text" || modelData.kind === "qr") && modelData.text !== ""

                width: column.width
                height: content.implicitHeight + 24
                color: Theme.surfaceContainer
                border.width: Theme.borderWidth
                border.color: Theme.outline

                Timer {
                    interval: 6000
                    running: !modelData.sticky && !cardHover.containsMouse
                    onTriggered: Screenshot.dismiss(modelData.id)
                }

                // Error and "found nothing" cards are plain; the stripe is red
                // only for the thing that just happened.
                Rectangle {
                    width: Theme.selectedStripe
                    height: parent.height
                    color: card.modelData.kind === "error" ? Theme.error : Theme.primary
                }

                MouseArea {
                    id: cardHover
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                }

                Column {
                    id: content
                    x: 16
                    y: 12
                    width: card.width - 32
                    spacing: 8

                    Row {
                        width: parent.width
                        spacing: 10

                        // Small preview of the picture.
                        Image {
                            visible: card.isImage
                            width: visible ? 76 : 0
                            height: 48
                            source: card.isImage ? "file://" + card.modelData.file : ""
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            asynchronous: true
                            sourceSize.width: 160
                        }

                        Column {
                            width: parent.width - (card.isImage ? 86 : 0) - 28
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

                        Text {
                            textFormat: Text.PlainText
                            text: "×"
                            color: closeMouse.containsMouse ? Theme.fg : Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 18
                            MouseArea {
                                id: closeMouse
                                anchors.fill: parent
                                anchors.margins: -6
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Screenshot.dismiss(card.modelData.id)
                            }
                        }
                    }

                    // Recognised text or QR content: selectable, scrolls if long.
                    Rectangle {
                        visible: card.hasText
                        width: parent.width
                        height: Math.min(160, resultText.contentHeight + 16)
                        color: Theme.surface
                        border.width: 1
                        border.color: Theme.outline
                        clip: true

                        Flickable {
                            anchors.fill: parent
                            anchors.margins: 8
                            contentWidth: width
                            contentHeight: resultText.contentHeight
                            boundsBehavior: Flickable.StopAtBounds

                            TextEdit {
                                id: resultText
                                width: parent.width
                                text: card.modelData.text
                                readOnly: true
                                // No cursor at all: Qt's own one blinks.
                                cursorDelegate: Item {}
                                selectByMouse: true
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
                        spacing: 4

                        FlatButton {
                            visible: card.hasText
                            text: Strings.t("Скопировать", "Copy")
                            onClicked: Screenshot.copyText(card.modelData.text)
                        }
                        FlatButton {
                            visible: card.modelData.kind === "qr" && /^https?:\/\/[^\s]+$/i.test(card.modelData.text.split("\n")[0])
                            text: Strings.t("Открыть ссылку", "Open link")
                            onClicked: Screenshot.openLink(card.modelData.text)
                        }
                        FlatButton {
                            visible: card.isImage && card.modelData.path !== ""
                            text: Strings.t("Открыть", "Open")
                            onClicked: Screenshot.open(card.modelData.path)
                        }
                        FlatButton {
                            visible: card.isImage
                            text: Strings.t("Закрепить", "Pin")
                            onClicked: {
                                Screenshot.pinFile(card.modelData.file, card.modelData.w, card.modelData.h);
                                Screenshot.dismiss(card.modelData.id);
                            }
                        }
                        FlatButton {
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
