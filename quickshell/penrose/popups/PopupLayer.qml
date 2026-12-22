import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Window for bar popups. It covers the screen under the bar (the bar stays
// clickable, so another cell switches the popup); a click elsewhere or Esc
// closes it. Popups appear and disappear at once: no fades, no slides.
Scope {
    LazyLoader {
        active: Popups.current !== ""

        PanelWindow {
            id: window

            screen: Quickshell.screens.find(s => s.name === Popups.screenName) ?? Quickshell.screens[0]
            color: "transparent"
            WlrLayershell.namespace: "penrose-popup"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            exclusionMode: ExclusionMode.Normal

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onClicked: Popups.close()
            }

            Item {
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: Popups.close()
            }

            Loader {
                id: card
                // Right edge under the bar cell, kept on screen.
                x: Math.max(8, Math.min(window.width - width - 8, Popups.anchorRight - width))
                y: 6
                sourceComponent: {
                    switch (Popups.current) {
                    case "battery": return battery;
                    case "cpu": return cpuList;
                    case "memory": return memoryList;
                    case "cpuGraph": return cpuGraph;
                    case "memoryGraph": return memoryGraph;
                    case "sound": return sound;
                    case "mixer": return mixer;
                    case "tray": return tray;
                    case "trayMore": return trayMore;
                    case "wifi": return wifi;
                    case "notifications": return notifications;
                    case "media": return media;
                    case "quick": return quick;
                    case "system": return system;
                    case "calendar": return calendar;
                    case "claude": return claude;
                    case "cast": return cast;
                    }
                    return null;
                }

                // Swallow clicks on the card itself.
                MouseArea {
                    anchors.fill: parent
                    z: -1
                    acceptedButtons: Qt.AllButtons
                }
            }

            Component { id: battery; BatteryPopup {} }
            Component { id: cpuList; ProcessPopup { kind: "cpu" } }
            Component { id: memoryList; ProcessPopup { kind: "memory" } }
            Component { id: cpuGraph; GraphPopup { kind: "cpu" } }
            Component { id: memoryGraph; GraphPopup { kind: "memory" } }
            Component { id: sound; SoundPopup {} }
            Component { id: mixer; MixerPopup {} }
            Component { id: wifi; WifiPopup {} }
            Component { id: notifications; NotificationsPopup {} }
            Component { id: media; MediaPopup {} }
            Component { id: quick; QuickPopup {} }
            Component { id: system; SystemPopup {} }
            Component { id: calendar; CalendarPopup {} }
            Component { id: claude; ClaudeUsagePopup {} }
            Component { id: cast; CastPopup {} }
            Component { id: tray; TrayMenuPopup { item: Popups.trayItem } }
            Component { id: trayMore; TrayMorePopup {} }
        }
    }
}
