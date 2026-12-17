import QtQuick
import qs.config

// "Label value" pair, e.g. "Память 41%". The label is dimmed, the value is
// in the foreground colour, or in the error colour when `warn` is set.
Module {
    id: root

    property string label
    property string value
    property string note
    property bool warn: false

    BarText {
        text: root.label
        color: Theme.fgVariant
    }

    BarText {
        text: root.value
        color: root.warn ? Theme.error : Theme.fg
        font.weight: root.warn ? Font.DemiBold : Font.Normal
        font.features: { "tnum": 1 }
    }

    BarText {
        visible: root.note !== ""
        text: root.note
        color: Theme.textMuted
    }
}
