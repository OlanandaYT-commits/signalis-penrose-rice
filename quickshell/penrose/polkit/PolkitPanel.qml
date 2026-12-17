import QtQuick
import qs.config
import qs.bar

// Card for one polkit request: what asks, why, and a password field with a
// static cursor. A failed try shows text in the error colour, no flashing.
Rectangle {
    id: root

    required property var flow

    readonly property bool failed: flow?.failed ?? false

    function submit() {
        if (!flow || !flow.isResponseRequired)
            return;
        flow.submit(field.text);
        field.text = "";
    }

    function cancel() {
        flow?.cancelAuthenticationRequest();
    }

    width: 520
    height: column.implicitHeight
    color: Theme.surfaceContainer
    border.width: 1
    border.color: Theme.outline

    Column {
        id: column
        width: parent.width

        Item {
            width: parent.width
            height: 48

            Text {
                textFormat: Text.PlainText
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                text: Strings.authTitle
                color: Theme.fg
                font.family: Theme.fontSans
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }
        }

        Column {
            x: 20
            width: parent.width - 40
            spacing: 12
            bottomPadding: 20

            Text {
                textFormat: Text.PlainText
                width: parent.width
                wrapMode: Text.WordWrap
                text: root.flow?.message ?? ""
                color: Theme.fg
                font.family: Theme.fontSans
                font.pixelSize: 15
            }

            Text {
                textFormat: Text.PlainText
                width: parent.width
                elide: Text.ElideMiddle
                text: root.flow?.actionId ?? ""
                color: Theme.fgFaint
                font.family: Theme.fontMono
                font.pixelSize: 12
            }

            // Password field.
            Rectangle {
                width: parent.width
                height: 48
                color: Theme.surface
                border.width: root.failed ? 1 : 0
                border.color: Theme.error

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 14

                    Text {
                        textFormat: Text.PlainText
                        id: prompt
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            // PAM prompts come in English ("Password:"); use ours.
                            const p = (root.flow?.inputPrompt ?? "").replace(/:\s*$/, "");
                            return p === "" || /^password$/i.test(p) ? Strings.password : p;
                        }
                        color: Theme.fgVariant
                        font.family: Theme.fontSans
                        font.pixelSize: 13
                    }

                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - prompt.width - parent.spacing
                        height: 30

                        TextInput {
                            id: field
                            anchors.fill: parent
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: (root.flow?.responseVisible ?? false) ? TextInput.Normal : TextInput.Password
                            passwordCharacter: "•"
                            color: Theme.fg
                            font.family: Theme.fontMono
                            font.pixelSize: 18
                            font.letterSpacing: 4
                            cursorDelegate: Item {}
                            focus: true
                            Component.onCompleted: forceActiveFocus()
                            Keys.onReturnPressed: root.submit()
                            Keys.onEnterPressed: root.submit()
                            Keys.onEscapePressed: root.cancel()
                        }

                        Rectangle {
                            x: Math.min(field.cursorRectangle.x, parent.width - 2)
                            anchors.verticalCenter: parent.verticalCenter
                            width: 2
                            height: 22
                            color: Theme.primary
                            visible: field.activeFocus
                        }
                    }
                }
            }

            Text {
                textFormat: Text.PlainText
                visible: text !== ""
                width: parent.width
                wrapMode: Text.WordWrap
                text: root.failed ? Strings.authFailed : (root.flow?.supplementaryMessage ?? "")
                color: root.failed || (root.flow?.supplementaryIsError ?? false) ? Theme.error : Theme.fgVariant
                font.family: Theme.fontSans
                font.pixelSize: 13
            }

            Row {
                spacing: 28
                topPadding: 4

                Row {
                    spacing: 8
                    Keycap { anchors.verticalCenter: parent.verticalCenter; text: "Enter" }
                    Text {
                        textFormat: Text.PlainText
                        anchors.verticalCenter: parent.verticalCenter
                        text: Strings.authConfirm
                        color: Theme.fgVariant
                        font.family: Theme.fontSans
                        font.pixelSize: 13
                    }
                }

                Row {
                    spacing: 8
                    Keycap { anchors.verticalCenter: parent.verticalCenter; text: "Esc" }
                    Text {
                        textFormat: Text.PlainText
                        anchors.verticalCenter: parent.verticalCenter
                        text: Strings.cancel
                        color: Theme.fgVariant
                        font.family: Theme.fontSans
                        font.pixelSize: 13
                    }
                }
            }
        }
    }
}
