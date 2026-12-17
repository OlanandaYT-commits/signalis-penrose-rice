import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Delay before the shot: a number in the corner of the focused screen.
// It only counts down by changing the digit; nothing blinks. Esc or a click
// cancels. The card is gone before the picture is taken.
PanelWindow {
    id: window

    screen: {
        const ws = Niri.workspaces.find(w => w.is_focused);
        const name = ws ? ws.output : "";
        return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
    }
    color: "transparent"
    WlrLayershell.namespace: "penrose-screenshot-countdown"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        right: true
    }
    margins {
        top: Theme.barHeight + 12
        right: 12
    }
    implicitWidth: 250
    implicitHeight: 76

    Rectangle {
        anchors.fill: parent
        color: Theme.surfaceContainer
        border.width: Theme.borderWidth
        border.color: Theme.outline
        focus: true
        Keys.onEscapePressed: Screenshot.cancel()

        Rectangle {
            width: Theme.selectedStripe
            height: parent.height
            color: Theme.primary
        }

        Text {
            textFormat: Text.PlainText
            id: digit
            x: 22
            anchors.verticalCenter: parent.verticalCenter
            text: String(Screenshot.countdown)
            color: Theme.fg
            font.family: Theme.fontCondensed
            font.pixelSize: 44
            font.weight: Font.DemiBold
        }

        Column {
            anchors.left: digit.right
            anchors.leftMargin: 18
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Text {
                textFormat: Text.PlainText
                width: parent.width
                text: Strings.t("Снимок через…", "Screenshot in…")
                elide: Text.ElideRight
                color: Theme.fg
                font.family: Theme.fontSans
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }
            Text {
                textFormat: Text.PlainText
                width: parent.width
                text: Strings.t("Подготовьте экран. Esc или щелчок отменяют.", "Set the screen up. Esc or a click cancels.")
                wrapMode: Text.Wrap
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: 11
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Screenshot.cancel()
        }
    }
}
