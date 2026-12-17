import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config

// Top bar for one screen. Layout follows the Noctalia profile:
//   left:   mark, workspaces, focused window
//   centre: clock
//   right:  keyboard layout, tray, volume, battery
PanelWindow {
    id: bar

    required property ShellScreen modelData

    screen: modelData
    color: Theme.surface
    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight
    WlrLayershell.namespace: "penrose-bar"
    WlrLayershell.layer: WlrLayer.Top

    anchors {
        top: true
        left: true
        right: true
    }

    // Thin outline along the bottom edge.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Theme.borderWidth
        color: Theme.outline
    }

    Row {
        id: left
        anchors.left: parent.left
        anchors.leftMargin: Theme.barPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacing + 4

        // SIGNALIS-style unit tag. GUESS: decorative; rename freely.
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 8
                height: 8
                color: Theme.primary
            }

            BarText {
                text: "Penrose"
                font.pixelSize: Theme.fontSize
                font.bold: true
                color: Theme.primary
            }
        }

        Workspaces {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.modelData.name
        }

        WindowTitle {
            anchors.verticalCenter: parent.verticalCenter
            maxWidth: Math.max(0, center.x - left.x - x - 40)
        }
    }

    Clock {
        id: center
        anchors.centerIn: parent
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: Theme.barPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacing

        KeyboardLayout { anchors.verticalCenter: parent.verticalCenter }
        Tray {
            anchors.verticalCenter: parent.verticalCenter
            barWindow: bar
        }
        Volume { anchors.verticalCenter: parent.verticalCenter }
        Battery { anchors.verticalCenter: parent.verticalCenter }
    }
}
