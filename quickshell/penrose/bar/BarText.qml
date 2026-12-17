import QtQuick
import qs.config

// Monospace label used across the bar.
Text {
    color: Theme.fg
    font.family: Theme.fontMono
    font.pixelSize: Theme.fontSize + 2
    verticalAlignment: Text.AlignVCenter
    renderType: Text.NativeRendering
}
