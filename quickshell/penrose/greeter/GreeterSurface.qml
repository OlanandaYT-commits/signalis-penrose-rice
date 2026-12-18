import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.lock

// Login screen, the lock screen's twin ("Досье"): clock over the wallpaper,
// the access pass and the password field under it. The account chooser sits
// above the field when the computer has more than one person. The stamp says
// "Вход" instead of "Заблокировано". Static: nothing blinks, fades or moves.
Item {
    id: root

    required property var context

    readonly property int dayOfYear: Math.floor((clock.date - new Date(clock.date.getFullYear(), 0, 0)) / 86400000)
    readonly property string account: root.context.user

    Component.onCompleted: CapsLock.watching = true
    Component.onDestruction: CapsLock.watching = false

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
        source: Qt.resolvedUrl(Theme.profile === "penrose" ? "../assets/penrose-wallpaper.png"
                                                           : "../assets/wallpapers/" + Theme.profile + ".png")
        fillMode: Image.PreserveAspectCrop
        smooth: false
    }

    Rectangle {
        anchors.fill: parent
        visible: !Theme.light
        color: Qt.rgba(0, 0, 0, 0.25)
    }

    Item {
        x: 120
        y: 112
        width: Math.max(clockText.width, dateText.width)
        height: dateText.y + dateText.height

        Text {
            id: clockText
            textFormat: Text.PlainText
            text: Qt.formatTime(clock.date, "HH:mm")
            color: Theme.fg
            font.family: Theme.fontCondensed
            font.pixelSize: 136
            font.weight: Font.DemiBold
        }

        Text {
            id: dateText
            textFormat: Text.PlainText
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

    Item {
        id: card
        x: 120
        y: 360
        width: 760
        height: pass.height + 12 + passwordField.height

        PassCard {
            id: pass
            width: parent.width
            height: implicitHeight
            pixel: Theme.pixel === true || Quickshell.env("PENROSE_PIXEL") === "1"
            name: Profile.arianeCard ? Strings.arianeName : root.account
            role: Profile.arianeCard ? Strings.arianeRole : Strings.plainRole
            tag: Profile.arianeCard ? Strings.arianeTag : Strings.plainTag
            avatar: Profile.avatar
            initials: Profile.arianeCard ? Strings.arianeInitials : root.account.slice(0, 2).toUpperCase()
            code: Profile.cardCode
            stamp: Strings.signIn
            lines: (Profile.arianeCard ? [
                [Strings.vessel, Strings.vesselName],
                [Strings.crewmate, Strings.elster]
            ] : [
                [Strings.computer, Profile.host],
                [Strings.cycle, String(root.dayOfYear)]
            ]).filter(r => r[1] !== "")
        }

        Rectangle {
            id: passwordField
            y: pass.height + 12
            width: parent.width
            height: 48
            color: Theme.surface
            border.width: 1
            border.color: Theme.outline

            Row {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 14

                Text {
                    id: fieldLabel
                    textFormat: Text.PlainText
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.context.launching ? Strings.signingIn
                        : root.context.failed ? Strings.wrongPassword
                        : root.context.busy ? Strings.checking
                        : root.context.user === "" ? Strings.noAccounts
                        : Strings.passwordFor(root.context.user)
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
                        enabled: !root.context.busy && !root.context.launching
                        cursorDelegate: Item {}
                        onTextChanged: root.context.text = text
                        Keys.onReturnPressed: root.context.tryLogin()
                        Keys.onEnterPressed: root.context.tryLogin()
                        Keys.onEscapePressed: root.context.text = ""
                        Keys.onPressed: event => {
                            CapsLock.checkSoon();
                            // Arrows change the account while the field is empty.
                            if (text === "" && event.key === Qt.Key_Left) {
                                root.context.nextUser(-1);
                                event.accepted = true;
                            } else if (text === "" && event.key === Qt.Key_Right) {
                                root.context.nextUser(1);
                                event.accepted = true;
                            } else {
                                event.accepted = false;
                            }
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

                Rectangle {
                    id: capsBadge
                    anchors.verticalCenter: parent.verticalCenter
                    visible: CapsLock.on
                    width: visible ? capsText.implicitWidth + 12 : 0
                    height: capsText.implicitHeight + 4
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.error
                    radius: Theme.radiusSmall ?? 2

                    Text {
                        id: capsText
                        textFormat: Text.PlainText
                        anchors.centerIn: parent
                        text: "Caps Lock"
                        color: Theme.error
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }

                // Keyboard layout: needed to type a password in the right alphabet.
                Rectangle {
                    id: layoutBadge
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Niri.keyboardLayouts.length > 1
                    width: visible ? badgeText.implicitWidth + 12 : 0
                    height: badgeText.implicitHeight + 4
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.outline
                    radius: Theme.radiusSmall ?? 2

                    Text {
                        id: badgeText
                        textFormat: Text.PlainText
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
                    radius: Theme.radiusSmall ?? 2

                    Text {
                        id: enterText
                        textFormat: Text.PlainText
                        anchors.centerIn: parent
                        text: "Enter"
                        color: Theme.fgVariant
                        font.family: Theme.fontMono
                        font.pixelSize: 12
                    }
                }
            }
        }

        // Account chooser under the field: one chip per account.
        Row {
            y: passwordField.y + passwordField.height + 14
            spacing: 8
            visible: root.context.users.length > 1

            Repeater {
                model: root.context.users

                Rectangle {
                    required property string modelData
                    required property int index
                    readonly property bool current: index === root.context.userIndex
                    width: chipText.implicitWidth + 28
                    height: 30
                    color: current ? Theme.hover : "transparent"
                    border.width: 1
                    border.color: current ? Theme.fg : Theme.outline
                    radius: Theme.radiusSmall ?? 2

                    Text {
                        id: chipText
                        textFormat: Text.PlainText
                        anchors.centerIn: parent
                        text: parent.modelData
                        color: parent.current ? Theme.fg : Theme.fgVariant
                        font.family: Theme.fontSans
                        font.pixelSize: 14
                        font.weight: parent.current ? Font.DemiBold : Font.Normal
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            root.context.userIndex = parent.index;
                            root.context.text = "";
                            password.forceActiveFocus();
                        }
                    }
                }
            }

            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: 10
                text: Strings.accountHint
                color: Theme.fgVariant
                font.family: Theme.fontSans
                font.pixelSize: 12
            }
        }
    }

    // Footer: restart and shut down. Plain buttons, no confirmation: nothing
    // is open on a login screen.
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 56
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 40
        spacing: 10
        visible: !root.context.launching

        Repeater {
            model: [
                [Strings.actReboot, "reboot"],
                [Strings.actPoweroff, "poweroff"]
            ]

            Rectangle {
                required property var modelData
                width: btnText.implicitWidth + 28
                height: 32
                color: area.containsMouse ? Theme.hover : "transparent"
                border.width: 1
                border.color: Theme.outline
                radius: Theme.radiusSmall ?? 2

                Text {
                    id: btnText
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    text: parent.modelData[0]
                    color: Theme.fg
                    font.family: Theme.fontSans
                    font.pixelSize: 14
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.context.mock ? console.log("mock:", parent.modelData[1])
                                                 : Quickshell.execDetached(["systemctl", parent.modelData[1]])
                }
            }
        }
    }

    Text {
        x: 120
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 44
        textFormat: Text.PlainText
        text: Strings.terminalTitle
        color: Theme.fgVariant
        font.family: Theme.fontSans
        font.pixelSize: 14
    }
}
