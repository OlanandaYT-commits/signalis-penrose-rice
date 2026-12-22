import QtQuick
import qs.config
import qs.services

// The time-of-day light, laid over a wallpaper. Turning it on or off, or
// waking from sleep hours later, fades slowly instead of jumping.
Rectangle {
    color: Daytime.enabled ? Daytime.tint : Qt.rgba(Daytime.tint.r, Daytime.tint.g, Daytime.tint.b, 0)

    Behavior on color {
        enabled: Theme.motion
        ColorAnimation { duration: 2500 }
    }
}
