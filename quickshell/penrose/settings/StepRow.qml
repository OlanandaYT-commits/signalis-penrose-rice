import QtQuick
import qs.config
import qs.services
import qs.popups

// A number setting with − and + buttons. 0 can be shown as a word ("never").
SettingRow {
    id: root

    property real from: 0
    property real to: 60
    property real step: 1
    property string suffix: ""
    property string zeroLabel: ""

    readonly property real current: Settings.value(root.key)

    function _clamp(v) {
        return Math.max(root.from, Math.min(root.to, Math.round(v * 100) / 100));
    }

    Row {
        spacing: 6
        opacity: root.locked ? 0.5 : 1

        FlatButton {
            text: "−"
            enabled: !root.locked
            width: 34
            onClicked: Settings.set(root.key, root._clamp(root.current - root.step))
        }
        Text {
            textFormat: Text.PlainText
            width: 96
            height: 34
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: (root.current === 0 && root.zeroLabel !== "") ? root.zeroLabel : (root.current + " " + root.suffix)
            color: Theme.fg
            font.family: Theme.fontSans
            font.pixelSize: 13
        }
        FlatButton {
            text: "+"
            enabled: !root.locked
            width: 34
            onClicked: Settings.set(root.key, root._clamp(root.current + root.step))
        }
    }
}
