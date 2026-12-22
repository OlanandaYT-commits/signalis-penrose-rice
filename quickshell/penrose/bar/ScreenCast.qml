import QtQuick
import qs.config
import qs.services
import qs.ui

// "The screen is being captured": a solid chip while any app records or shares
// the screen, and a Stop button next to it. Nothing blinks or pulses. It is a
// privacy sign, so there is no switch to hide it.
Row {
    id: root

    required property string screenName

    visible: Casts.shown
    spacing: 4

    Module {
        id: cell
        anchors.verticalCenter: parent.verticalCenter
        active: Popups.current === "cast" && Popups.screenName === root.screenName
        onClicked: Popups.toggle("cast", cell, root.screenName)

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: label.implicitWidth + 30
            implicitHeight: 22
            radius: Theme.pixel ? 0 : 5
            color: Theme.primary

            // Square: capturing. Two bars: paused by the app.
            Rectangle {
                visible: !Casts.paused
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 8
                height: 8
                color: Theme.fgOnPrimary
            }
            Repeater {
                model: Casts.paused ? 2 : 0
                Rectangle {
                    required property int index
                    x: 8 + index * 5
                    y: 7
                    width: 3
                    height: 8
                    color: Theme.fgOnPrimary
                }
            }

            BarText {
                id: label
                x: 22
                anchors.verticalCenter: parent.verticalCenter
                text: Casts.paused ? Strings.t("Захват на паузе", "Capture paused")
                                   : Strings.t("Запись экрана", "Screen capture")
                color: Theme.fgOnPrimary
                font.weight: Font.DemiBold
            }
        }
    }

    Button {
        visible: Casts.stoppable
        anchors.verticalCenter: parent.verticalCenter
        compact: true
        implicitHeight: 24
        text: Strings.t("Стоп", "Stop")
        onClicked: Casts.stopAll()
    }
}
