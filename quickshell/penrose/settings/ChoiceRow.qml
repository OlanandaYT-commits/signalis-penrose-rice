import QtQuick
import qs.services
import qs.popups

// A setting with a few named choices. options: [[value, label], ...]
// By default the choice is stored under `key` in settings.json. A row for a
// setting that another part of the shell owns sets `custom: true`, gives
// the `current` value and reacts to `chosen(value)` itself.
SettingRow {
    id: root

    property var options: []
    property bool custom: false
    property var current: undefined
    property bool forceLocked: false
    signal chosen(var value)

    readonly property var shown: custom ? current : Settings.value(key)

    Row {
        spacing: 6
        opacity: (root.locked || root.forceLocked) ? 0.5 : 1

        Repeater {
            model: root.options

            FlatButton {
                required property var modelData
                text: modelData[1]
                selected: root.shown === modelData[0]
                enabled: !root.locked && !root.forceLocked
                onClicked: root.custom ? root.chosen(modelData[0]) : Settings.set(root.key, modelData[0])
            }
        }
    }
}
