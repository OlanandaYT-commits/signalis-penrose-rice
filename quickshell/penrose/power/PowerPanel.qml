import QtQuick
import qs.config
import qs.services
import qs.bar

// Menu card: five rows; the selected one has a 3 px red stripe, #303B35
// fill and bold text. Destructive actions switch the card to a plain
// confirmation step.
Rectangle {
    id: root

    signal closeRequested()

    property int selected: 0
    property int confirming: -1

    readonly property var actions: [
        { key: "L", label: Strings.actLock, confirm: false, run: () => Session.lock() },
        { key: "S", label: Strings.actSuspend, confirm: false, run: () => Session.suspend() },
        { key: "E", label: Strings.actLogout, confirm: true, run: () => Session.logout() },
        { key: "R", label: Strings.actReboot, confirm: true, run: () => Session.reboot() },
        { key: "P", label: Strings.actPoweroff, confirm: true, run: () => Session.poweroff() }
    ]

    function trigger(index) {
        const a = actions[index];
        if (!a)
            return;
        if (a.confirm && confirming !== index) {
            selected = index;
            confirming = index;
            return;
        }
        closeRequested();
        a.run();
    }

    width: 440
    height: column.implicitHeight
    color: Theme.surfaceContainer
    border.width: 1
    border.color: Theme.outline

    focus: true
    Component.onCompleted: forceActiveFocus()

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            if (confirming >= 0)
                confirming = -1;
            else
                closeRequested();
        } else if (event.key === Qt.Key_Down || event.key === Qt.Key_J || event.key === Qt.Key_Tab) {
            confirming = -1;
            selected = (selected + 1) % actions.length;
        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_K || event.key === Qt.Key_Backtab) {
            confirming = -1;
            selected = (selected - 1 + actions.length) % actions.length;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            trigger(selected);
        } else {
            const letter = event.text.toUpperCase();
            const i = actions.findIndex(a => a.key === letter);
            if (i < 0)
                return;
            trigger(i);
        }
        event.accepted = true;
    }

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
                text: Strings.session
                color: Theme.fg
                font.family: Theme.fontSans
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }
        }

        Repeater {
            model: root.actions

            Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool isSelected: root.selected === index

                width: column.width
                height: 48
                color: isSelected ? Theme.hover : "transparent"

                Rectangle {
                    visible: row.isSelected
                    width: Theme.selectedStripe
                    height: parent.height
                    color: Theme.primary
                }

                Row {
                    x: 20
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 14

                    Keycap {
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.key
                        textColor: Theme.fgVariant
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.label
                        color: Theme.fg
                        font.family: Theme.fontSans
                        font.pixelSize: 15
                        font.weight: row.isSelected ? Font.DemiBold : Font.Normal
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: if (root.confirming < 0) root.selected = row.index
                    onClicked: root.trigger(row.index)
                }
            }
        }

        // Confirmation step for log out, restart and shut down.
        Rectangle {
            visible: root.confirming >= 0
            x: 1
            width: column.width - 2
            height: visible ? confirmCol.implicitHeight + 33 : 0
            color: Theme.surface

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.outline
            }

            Column {
                id: confirmCol
                x: 20
                y: 16
                width: parent.width - 40
                spacing: 10

                Text {
                    textFormat: Text.PlainText
                    text: (root.actions[root.confirming]?.label ?? "") + ". " + Strings.confirmQuestion
                    color: Theme.fg
                    font.family: Theme.displayFont(text)
                    font.pixelSize: 24
                    font.weight: Font.DemiBold
                }

                Text {
                    textFormat: Text.PlainText
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: Strings.confirmNote
                    color: Theme.fgVariant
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
                            text: Strings.confirmYes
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

        // Footer hints.
        Rectangle {
            visible: root.confirming < 0
            width: column.width
            height: visible ? 44 : 0
            color: "transparent"

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.outline
            }

            Row {
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Keycap { anchors.verticalCenter: parent.verticalCenter; text: "↑ ↓" }
                Text {
                    textFormat: Text.PlainText
                    anchors.verticalCenter: parent.verticalCenter
                    text: Strings.hintLetter
                    rightPadding: 20
                    color: Theme.fgVariant
                    font.family: Theme.fontSans
                    font.pixelSize: 13
                }
                Keycap { anchors.verticalCenter: parent.verticalCenter; text: "Esc" }
                Text {
                    textFormat: Text.PlainText
                    anchors.verticalCenter: parent.verticalCenter
                    text: Strings.hintClose
                    color: Theme.fgVariant
                    font.family: Theme.fontSans
                    font.pixelSize: 13
                }
            }
        }
    }
}
