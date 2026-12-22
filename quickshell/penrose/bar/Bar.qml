import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Top bar for one screen, design "Протокол": 40 px on the surface colour.
//   left:  logo, workspaces
//   right: screen capture sign, Claude limits, music, tray, keyboard layout, Wi-Fi, sound, CPU, memory, battery, quick panel, notifications, clock
PanelWindow {
    id: bar

    required property ShellScreen modelData

    // A screen can vanish while its bar is still alive (unplugged cable).
    readonly property string myScreen: modelData ? modelData.name : ""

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
            active: Popups.current === "system" && Popups.screenName === bar.myScreen
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton)
                    Niri.action(["toggle-overview"]);
                else
                    Popups.toggle("system", logo, bar.myScreen);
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
            screenName: bar.myScreen
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: Theme.barPadding - 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        ScreenCast {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.myScreen
        }
        PluginSlot {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.myScreen
        }
        ClaudeLimits {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.myScreen
        }
        NowPlaying {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.myScreen
        }
        Tray {
            visible: Settings.moduleOn("tray")
            anchors.verticalCenter: parent.verticalCenter
            barWindow: bar
            screenName: bar.myScreen
        }
        KeyboardLayout { anchors.verticalCenter: parent.verticalCenter }
        Wifi {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.myScreen
        }
        Volume {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.myScreen
        }
        Stat {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.myScreen
            visible: Settings.moduleOn("cpu")
            leftPopup: "cpu"
            rightPopup: "cpuGraph"
            label: Strings.cpu
            icon: "cpu"
            value: Math.round(SystemStats.cpu * 100) + "%"
        }
        Stat {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.myScreen
            visible: Settings.moduleOn("memory")
            leftPopup: "memory"
            rightPopup: "memoryGraph"
            label: Strings.memory
            icon: "memory"
            value: Math.round(SystemStats.memory * 100) + "%"
        }
        Battery {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.myScreen
        }
        QuickButton {
            visible: Settings.moduleOn("quick")
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.myScreen
        }
        ModeSign {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.myScreen
        }
        NotificationBell {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.myScreen
        }
        Clock {
            anchors.verticalCenter: parent.verticalCenter
            screenName: bar.myScreen
        }
    }
}
