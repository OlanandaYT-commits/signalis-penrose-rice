import QtQuick
import qs.config

// Default bar label: IBM Plex Sans, palette foreground.
Text {
    textFormat: Text.PlainText
    color: Theme.fg
    font.family: Theme.fontSans
    font.pixelSize: Theme.fontSize
    verticalAlignment: Text.AlignVCenter
}
