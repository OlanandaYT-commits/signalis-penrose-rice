import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.ui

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
        top: Theme.barHeight + 2
        right: 0
    }
    // Room around the card for its shadow.
    implicitWidth: 290
    implicitHeight: 104

    Box {
        x: 12
        y: 10
        width: parent.width - 24
        height: parent.height - 24
        color: Theme.panel
        bevel: "raised"
        shadow: true
        focus: true
        Keys.onEscapePressed: Screenshot.cancel()

        // The number sits in a round well; it changes once a second and
        // nothing else moves.
        Box {
            id: digit
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 54
            height: 54
            radius: Theme.pixel ? 0 : 27
            color: Theme.well
            bevel: "sunken"
            border: 0

            Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: String(Screenshot.countdown)
                color: Theme.fg
                font.family: Theme.fontCondensed
                font.pixelSize: 34
                font.weight: Font.DemiBold
            }
        }

        Column {
            anchors.left: digit.right
            anchors.leftMargin: 14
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
