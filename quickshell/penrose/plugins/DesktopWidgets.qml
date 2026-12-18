import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Desktop widgets from plugins: each one in its own transparent window on the
// background layer, in the corner its plugin.json names ("anchor"). They sit
// under all windows, take no space and do not grab the keyboard. Only on the
// first screen.
Scope {
    Variants {
        model: Plugins.desktop

        PanelWindow {
            id: win

            required property var modelData
            readonly property var plugin: modelData

            screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            focusable: false
            WlrLayershell.namespace: "penrose-widget-" + plugin.id
            WlrLayershell.layer: WlrLayer.Bottom
            implicitWidth: Math.max(1, Math.ceil(host.item ? host.item.implicitWidth : 1))
            implicitHeight: Math.max(1, Math.ceil(host.item ? host.item.implicitHeight : 1))

            anchors {
                top: plugin.anchor.startsWith("top")
                bottom: plugin.anchor.startsWith("bottom")
                left: plugin.anchor.endsWith("left")
                right: plugin.anchor.endsWith("right")
            }
            margins {
                top: 60
                bottom: 24
                left: 24
                right: 24
            }

            PluginLoader {
                id: host
                anchors.fill: parent
                plugin: win.plugin
                screenName: win.screen ? win.screen.name : ""
            }
        }
    }
}
