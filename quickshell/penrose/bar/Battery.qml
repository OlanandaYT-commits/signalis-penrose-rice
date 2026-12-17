import QtQuick
import Quickshell.Services.UPower
import qs.config

// UPower display device. Hidden on desktops without a battery.
// Below 15% while discharging the value turns to the error colour.
Stat {
    id: root

    readonly property UPowerDevice device: UPower.displayDevice
    readonly property bool present: device !== null && device.isLaptopBattery
    // Quickshell has reported percentage as 0..1 in recent versions and
    // 0..100 in older ones; accept both.
    readonly property real level: {
        if (!present)
            return 0;
        const p = device.percentage;
        return p > 1 ? p / 100 : p;
    }
    readonly property bool charging: present && (device.state === UPowerDeviceState.Charging || device.state === UPowerDeviceState.PendingCharge)
    readonly property bool full: present && device.state === UPowerDeviceState.FullyCharged

    visible: present
    interactive: false
    label: Strings.battery
    value: Math.round(level * 100) + "%"
    note: charging ? Strings.charging : ""
    warn: present && !charging && !full && level < 0.15
}
