// Penrose greeter: the login screen. Runs in greetd under a small niri
// session (see tools/penrose-login). It is the lock screen's twin: same
// wallpaper, clock and access pass, with the account chooser added.
//
//   qs -p /usr/local/share/penrose-greeter/penrose/greeter.qml
// Try it in a window without greetd (any password "penrose", nothing is
// launched):
//   PENROSE_GREETER_MOCK=1 qs -p quickshell/penrose/greeter.qml
//
// Nothing here blinks or flashes: no cursor blink, no fades, no animation.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.greeter

ShellRoot {
    GreeterContext {
        id: ctx
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            color: "black"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "penrose-greeter"
            exclusionMode: ExclusionMode.Ignore
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            GreeterSurface {
                anchors.fill: parent
                context: ctx
            }
        }
    }
}
