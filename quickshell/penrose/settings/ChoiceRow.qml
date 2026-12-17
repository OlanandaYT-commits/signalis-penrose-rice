import QtQuick
import qs.services
import qs.popups

// A setting with a few named choices. options: [[value, label], ...]
SettingRow {
    id: root

    property var options: []

    Row {
        spacing: 6
        opacity: root.locked ? 0.5 : 1

        Repeater {
            model: root.options

            FlatButton {
                required property var modelData
                text: modelData[1]
                selected: Settings.value(root.key) === modelData[0]
                enabled: !root.locked
                onClicked: Settings.set(root.key, modelData[0])
            }
        }
    }
}
