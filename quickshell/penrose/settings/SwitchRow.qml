import QtQuick
import qs.services

// A setting with an on/off switch.
SettingRow {
    id: root

    ToggleSwitch {
        checked: Settings.value(root.key)
        locked: root.locked
        onToggled: value => Settings.set(root.key, value)
    }
}
