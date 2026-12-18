import QtQuick
import qs.services

// A setting with an on/off switch. Stored under `key` in settings.json, or,
// with `custom: true`, shown from `current` and handed to `flipped(value)`
// for a setting that another part of the shell owns.
SettingRow {
    id: root

    property bool custom: false
    property bool current: false
    property bool forceLocked: false
    signal flipped(bool value)

    ToggleSwitch {
        checked: root.custom ? root.current : Settings.value(root.key)
        locked: root.locked || root.forceLocked
        onToggled: value => root.custom ? root.flipped(value) : Settings.set(root.key, value)
    }
}
