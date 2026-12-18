import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Top bar for one screen, design "Протокол": 40 px on the surface colour.
//   left:  logo, workspaces
//   right: Claude limits, music, tray, keyboard layout, Wi-Fi, sound, CPU, memory, battery, quick panel, notifications, clock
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

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Theme.borderWidth
        color: Theme.hover
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: Theme.barPadding - 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacing

        // Penrose triangle mark: the system menu. Right click: window overview
        // (the top-left hot corner is off, so this is where it lives now).
        Module {
            id: logo
            anchors.verticalCenter: parent.verticalCenter
            active: Popups.current === "system" && Popups.screenName === bar.modelData.name
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton)
                    Niri.action(["toggle-overview"]);
                else
                    Popups.toggle("system", logo, bar.modelData.name);
            }

            Image {
                anchors.verticalCenter: parent.verticalCenter
                source: Qt.resolvedUrl("../assets/penrose-logo.svg")
                sourceSize.height: Theme.logoSize
                height: Theme.logoSize
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
        }

        Workspaces {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.modelData.name
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: Theme.barPadding - 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        PluginSlot {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.modelData.name
        }
        ClaudeLimits {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.modelData.name
        }
        NowPlaying {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.modelData.name
        }
        Tray {
            visible: Settings.moduleOn("tray")
            anchors.verticalCenter: parent.verticalCenter
            barWindow: bar
            screenName: bar.modelData.name
        }
        KeyboardLayout { anchors.verticalCenter: parent.verticalCenter }
        Wifi {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.modelData.name
        }
        Volume {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.modelData.name
        }
        Stat {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.modelData.name
            visible: Settings.moduleOn("cpu")
            leftPopup: "cpu"
            rightPopup: "cpuGraph"
            label: Strings.cpu
            icon: "cpu"
            value: Math.round(SystemStats.cpu * 100) + "%"
        }
        Stat {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.modelData.name
            visible: Settings.moduleOn("memory")
            leftPopup: "memory"
            rightPopup: "memoryGraph"
            label: Strings.memory
            icon: "memory"
            value: Math.round(SystemStats.memory * 100) + "%"
        }
        Battery {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.modelData.name
        }
        QuickButton {
            visible: Settings.moduleOn("quick")
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.modelData.name
        }
        NotificationBell {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.modelData.name
        }
        Clock {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.modelData.name
        }
    }
}
