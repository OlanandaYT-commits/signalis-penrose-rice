import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Services.UPower
import qs.config
import qs.services
import qs.wallpaper

// Lock screen, design "Досье": big clock over the wallpaper and a light
// card of the ship's onboard terminal with the password field. The card
// shows the login name only; the SIGNALIS wording is decoration
// (config/Profile.qml, docs/lore.md). Red is used only for the
// "Заблокировано" stamp. Nothing blinks, the input cursor is static.
Item {
    id: root

    // Read the Caps Lock light while the lock screen is up.
    Component.onCompleted: CapsLock.watching = true
    Component.onDestruction: CapsLock.watching = false

    // Shared with other screens through LockScreen.qml.
    required property var context

    readonly property bool ru: Strings.ru
    // Day of the year, shown as the "cycle" on the plain card.
    readonly property int dayOfYear: Math.floor((clock.date - new Date(clock.date.getFullYear(), 0, 0)) / 86400000)

    // Clear the field on every screen when the shared text is reset.
    Connections {
        target: root.context
        function onTextChanged() {
            if (password.text !== root.context.text)
                password.text = root.context.text;
        }
    }

    // Small or scaled screens (1366x768, a 4K panel at 200%): the layout is
    // drawn for about 1000x900 and shrinks to fit, so the password field is
    // never pushed off the bottom edge.
    readonly property real fit: Math.max(0.4, Math.min(1, height / (360 + card.height + 90), width / (120 + 760 + 60)))

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.surface
    }

    // Its own choice of picture ("wallpaper.lock"), or the desktop's.
    Image {
        id: backdrop
        anchors.fill: parent
        readonly property string suffix: parent.width * 10 < parent.height * 16 ? "-2160x1440" : ""
        readonly property string choice: Wallpapers.lockChoiceFor(Screen.name)
        property string broken: ""
        readonly property url picture: width > 0 && height > 0 ? Wallpapers.urlFor(choice, suffix, choice === broken) : ""
        readonly property size want: Wallpapers.decodeSize(picture, width * Screen.devicePixelRatio,
                                                           height * Screen.devicePixelRatio)
        // The size must be set before the file is read. Loading is
        // synchronous, so there is no empty frame in between.
        function load() {
            source = "";
            sourceSize = want;
            source = picture;
        }
        onPictureChanged: Qt.callLater(load)
        onWantChanged: Qt.callLater(load)
        fillMode: Image.PreserveAspectCrop
        smooth: true
        onStatusChanged: if (status === Image.Error && Wallpapers.customPath(choice) !== "") broken = choice
    }

    DayTint {
        anchors.fill: parent
    }

    // Darken the wallpaper to ~75% brightness.
    Rectangle {
        anchors.fill: parent
        visible: !Theme.light
        color: Qt.rgba(0, 0, 0, 0.25)
    }

    // Clock and date. The date hangs off the clock's baseline so the font's
    // internal leading does not open a big gap (board: 16 px).
    Item {
        x: 120 * root.fit
        y: 112 * root.fit
        scale: root.fit
        transformOrigin: Item.TopLeft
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

    // The card: an access pass with the password field under it.
    Item {
        id: card
        x: 120 * root.fit
        y: 360 * root.fit
        scale: root.fit
        transformOrigin: Item.TopLeft
        width: 760
        height: pass.height + 12 + passwordField.height

        PassCard {
            id: pass
            width: parent.width
            height: implicitHeight
            pixel: Theme.pixel === true || Quickshell.env("PENROSE_PIXEL") === "1"
            name: Profile.arianeCard ? Strings.arianeName : Profile.user
            role: Profile.arianeCard ? Strings.arianeRole : Strings.plainRole
            tag: Profile.arianeCard ? Strings.arianeTag : Strings.plainTag
            avatar: Profile.avatar
            initials: Profile.arianeCard ? Strings.arianeInitials : Profile.user.slice(0, 2).toUpperCase()
            code: Profile.cardCode
            stamp: Strings.lockedStamp
            lines: (Profile.arianeCard ? [
                [Strings.vessel, Strings.vesselName],
                [Strings.crewmate, Strings.elster]
            ] : [
                [Strings.computer, Profile.host],
                [Strings.cycle, String(root.dayOfYear)]
            ]).concat([
                [Strings.lockedAt, Strings.at(Qt.formatTime(Lock.lockedAt, "HH:mm"))]
            ]).filter(r => r[1] !== "")
        }

        // Password field.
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
                    textFormat: Text.PlainText
                    id: fieldLabel
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.context.failed ? Strings.wrongPassword : (root.context.busy ? Strings.checking : Strings.passwordFor(Profile.user))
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
                    radius: Theme.radiusSmall ?? 2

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
                    radius: Theme.radiusSmall ?? 2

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
                    radius: Theme.radiusSmall ?? 2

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
