import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.config
import qs.ui
import qs.services

// Lock screen, design "Досье": big clock over the wallpaper and a light
// personnel-file card with the password field. Red is used only for the
// "Заблокировано" stamp. Nothing blinks, the input cursor is static.
Item {
    id: root

    // Read the Caps Lock light while the lock screen is up.
    Component.onCompleted: CapsLock.watching = true
    Component.onDestruction: CapsLock.watching = false

    // Shared with other screens through LockScreen.qml.
    required property var context

    readonly property bool ru: Strings.ru

    // Clear the field on every screen when the shared text is reset.
    Connections {
        target: root.context
        function onTextChanged() {
            if (password.text !== root.context.text)
                password.text = root.context.text;
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.surface
    }

    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl("../assets/penrose-wallpaper.png")
        fillMode: Image.PreserveAspectCrop
        smooth: false
    }

    // Darken the wallpaper to ~75% brightness.
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.25)
    }

    // Clock and date. The date hangs off the clock's baseline so the font's
    // internal leading does not open a big gap (board: 16 px).
    Item {
        x: 120
        y: 112
        width: Math.max(clockText.width, dateText.width)
        height: dateText.y + dateText.height

        Text {
            textFormat: Text.PlainText
            id: clockText
            text: Qt.formatTime(clock.date, "HH:mm")
            color: Theme.fg
            font.family: Theme.fontCondensed
            font.pixelSize: 136
            font.weight: Font.DemiBold
        }

        Text {
            textFormat: Text.PlainText
            id: dateText
            anchors.top: clockText.baseline
            anchors.topMargin: 22
            text: {
                const s = clock.date.toLocaleDateString(Strings.locale, "dddd, d MMMM");
                return s.charAt(0).toUpperCase() + s.slice(1);
            }
            color: Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: 18
        }
    }

    // Shadow under the card (soft, or hard in the pixel look).
    Box {
        x: card.x
        y: card.y
        width: card.width
        height: card.height
        radius: card.radius
        border: 0
        color: Theme.fg
        shadow: true
    }

    // The card: a paper ID card with round corners (stepped in the pixel look).
    Rectangle {
        id: card
        x: 120
        y: 360
        width: 760
        height: header.height + body.height
        radius: Theme.pixel ? 0 : 12
        color: Theme.fg

        Rectangle {
            id: header
            width: parent.width
            height: 36
            radius: card.radius
            color: Theme.outline

            // square off the header's lower corners
            Rectangle {
                y: parent.height / 2
                width: parent.width
                height: parent.height / 2
                color: Theme.outline
            }

            Text {
                textFormat: Text.PlainText
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                text: Strings.dossier
                color: Theme.fg
                font.family: Theme.fontSans
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }
        }

        Row {
            id: body
            y: header.height
            width: parent.width

            // Left column: avatar, barcode, code.
            Item {
                width: 204
                height: Math.max(leftCol.implicitHeight + 40, details.implicitHeight)

                Column {
                    id: leftCol
                    x: 20
                    y: 20
                    spacing: 12

                    Rectangle {
                        width: 164
                        height: 218
                        color: Theme.fgVariant

                        Image {
                            id: avatar
                            anchors.fill: parent
                            source: Profile.avatar ? "file://" + Profile.avatar : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }

                        Text {
                            textFormat: Text.PlainText
                            anchors.centerIn: parent
                            visible: avatar.status !== Image.Ready
                            text: Strings.avatarSlot
                            color: Theme.surface
                            font.family: Theme.fontSans
                            font.pixelSize: 13
                        }
                    }

                    Barcode {
                        width: 164
                        seed: Profile.dossierCode
                        color: Theme.surface
                    }

                    Text {
                        textFormat: Text.PlainText
                        text: Profile.dossierCode
                        color: Theme.surface
                        font.family: Theme.fontMono
                        font.pixelSize: 12
                    }
                }

                Rectangle {
                    anchors.right: parent.right
                    width: 1
                    height: parent.height
                    color: Theme.fgVariant
                }
            }

            // Right column: title, facts, password.
            Column {
                id: details
                width: card.width - 204
                topPadding: 22
                leftPadding: 26
                rightPadding: 26
                bottomPadding: 22
                spacing: 20

                Item {
                    width: details.width - 52
                    height: Math.max(titleCol.implicitHeight, 44)

                    Item {
                        id: titleCol
                        implicitWidth: Math.max(titleText.width, roleText.width)
                        implicitHeight: roleText.y + roleText.height

                        Text {
                            textFormat: Text.PlainText
                            id: titleText
                            text: Profile.dossierTitle
                            color: Theme.surface
                            font.family: Theme.displayFont(text)
                            font.pixelSize: 64
                            font.weight: Font.Bold
                        }

                        Text {
                            textFormat: Text.PlainText
                            id: roleText
                            anchors.top: titleText.baseline
                            anchors.topMargin: 12
                            text: Profile.dossierRole[Strings.lang] ?? ""
                            color: Theme.hover
                            font.family: Theme.fontSans
                            font.pixelSize: 16
                        }
                    }

                    Image {
                        anchors.right: parent.right
                        source: Qt.resolvedUrl("../assets/penrose-logo-paper.svg")
                        sourceSize.height: 44
                        height: 44
                        fillMode: Image.PreserveAspectFit
                    }
                }

                Grid {
                    columns: 2
                    columnSpacing: 24
                    rowSpacing: 14

                    Repeater {
                        model: [
                            [Strings.model, Profile.dossierModel[Strings.lang] ?? ""],
                            [Strings.unit, Profile.dossierUnit[Strings.lang] ?? ""],
                            [Strings.operator, Profile.user],
                            [Strings.lockedAt, Strings.at(Qt.formatTime(Lock.lockedAt, "HH:mm"))]
                        ]

                        Column {
                            required property var modelData
                            width: (details.width - 52 - 24) / 2
                            spacing: 2

                            Text {
                                textFormat: Text.PlainText
                                text: parent.modelData[0]
                                color: Theme.outline
                                font.family: Theme.fontSans
                                font.pixelSize: 12
                            }

                            Text {
                                textFormat: Text.PlainText
                                text: parent.modelData[1]
                                color: Theme.surface
                                font.family: Theme.fontSans
                                font.pixelSize: 18
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }

                // Password field.
                Rectangle {
                    width: details.width - 52
                    height: 48
                    radius: Theme.radiusSmall
                    color: Theme.surface

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 14

                        Text {
                            textFormat: Text.PlainText
                            id: fieldLabel
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.context.failed ? Strings.wrongPassword : (root.context.busy ? Strings.checking : Strings.password)
                            color: root.context.failed ? Theme.error : Theme.fgVariant
                            font.family: Theme.fontSans
                            font.pixelSize: 13
                        }

                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - fieldLabel.width - capsBadge.width - layoutBadge.width - enterKey.width - parent.spacing * 4
                            height: 30

                            TextInput {
                                id: password
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                echoMode: TextInput.Password
                                passwordCharacter: "•"
                                color: Theme.fg
                                font.family: Theme.fontMono
                                font.pixelSize: 18
                                font.letterSpacing: 4
                                focus: true
                                enabled: !root.context.busy
                                cursorDelegate: Item {}
                                onTextChanged: root.context.text = text
                                Keys.onReturnPressed: root.context.tryUnlock()
                                Keys.onEnterPressed: root.context.tryUnlock()
                                Keys.onEscapePressed: root.context.text = ""
                                Keys.onPressed: event => {
                                    CapsLock.checkSoon();
                                    event.accepted = false;
                                }
                                Component.onCompleted: forceActiveFocus()
                            }

                            // Static cursor.
                            Rectangle {
                                x: Math.min(password.cursorRectangle.x, parent.width - 2)
                                anchors.verticalCenter: parent.verticalCenter
                                width: 2
                                height: 22
                                color: Theme.primary
                                visible: password.activeFocus
                            }
                        }

                        // Caps Lock warning. Static: it never blinks.
                        Rectangle {
                            id: capsBadge
                            anchors.verticalCenter: parent.verticalCenter
                            visible: CapsLock.on
                            width: visible ? capsText.implicitWidth + 12 : 0
                            height: capsText.implicitHeight + 4
                            color: "transparent"
                            border.width: 1
                            border.color: Theme.error
                            radius: Theme.radiusSmall

                            Text {
                                textFormat: Text.PlainText
                                id: capsText
                                anchors.centerIn: parent
                                text: "Caps Lock"
                                color: Theme.error
                                font.family: Theme.fontSans
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                        }

                        Rectangle {
                            id: layoutBadge
                            anchors.verticalCenter: parent.verticalCenter
                            visible: Niri.keyboardLayouts.length > 1
                            width: visible ? badgeText.implicitWidth + 12 : 0
                            height: badgeText.implicitHeight + 4
                            color: "transparent"
                            border.width: 1
                            border.color: Theme.outline
                            radius: Theme.radiusSmall

                            Text {
                                textFormat: Text.PlainText
                                id: badgeText
                                anchors.centerIn: parent
                                text: {
                                    const n = Niri.keyboardLayout.toLowerCase();
                                    return n.startsWith("russian") ? "RU" : (n.startsWith("english") ? "EN" : Niri.keyboardLayout.slice(0, 2).toUpperCase());
                                }
                                color: Theme.fg
                                font.family: Theme.fontSans
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: Niri.switchKeyboardLayout()
                            }
                        }

                        Rectangle {
                            id: enterKey
                            anchors.verticalCenter: parent.verticalCenter
                            width: enterText.implicitWidth + 14
                            height: enterText.implicitHeight + 5
                            color: "transparent"
                            border.width: 1
                            border.color: Theme.outline
                            radius: Theme.radiusSmall

                            Text {
                                textFormat: Text.PlainText
                                id: enterText
                                anchors.centerIn: parent
                                text: "Enter"
                                color: Theme.fgVariant
                                font.family: Theme.fontMono
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }
        }

        // Rubber stamp. Static, the only red on this screen.
        Rectangle {
            x: 22
            y: 244
            rotation: -12
            width: stampText.implicitWidth + 20
            height: stampText.implicitHeight + 8
            radius: Theme.pixel ? 0 : 4
            color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.45)
            border.width: 3
            border.color: Theme.primary

            Text {
                textFormat: Text.PlainText
                id: stampText
                anchors.centerIn: parent
                text: Strings.lockedStamp
                color: Theme.primary
                font.family: Theme.displayFont(text)
                font.pixelSize: 15
                font.weight: Font.Bold
                font.capitalization: Font.AllUppercase
            }
        }
    }

    // Footer: battery.
    Row {
        x: 120
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 44
        spacing: 28

        Text {
            textFormat: Text.PlainText
            readonly property var dev: UPower.displayDevice
            visible: dev !== null && dev.isLaptopBattery
            text: visible ? Strings.battery + " " + Math.round((dev.percentage > 1 ? dev.percentage / 100 : dev.percentage) * 100) + "%" : ""
            color: Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: 14
        }
    }
}
