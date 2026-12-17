import QtQuick
import Quickshell.Services.UPower
import qs.config

// UPower display device. Hidden on desktops without a battery.
// Turns red below 20% while discharging, shows a "+" while charging.
Module {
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
    readonly property bool low: present && !charging && !full && level < 0.2

    visible: present
    interactive: false
    marked: low

    function formatTime(seconds) {
        if (!seconds || seconds <= 0)
            return "";
        const h = Math.floor(seconds / 3600);
        const m = Math.floor((seconds % 3600) / 60);
        return h + ":" + String(m).padStart(2, "0");
    }

    BarText {
        text: root.charging ? "PWR+" : "PWR"
        color: root.charging ? Theme.tertiary : Theme.textMuted
        font.pixelSize: Theme.fontSize
    }

    Meter {
        value: root.level
        segments: 5
        activeColor: root.low ? Theme.primary : Theme.fg
    }

    BarText {
        text: Math.round(root.level * 100) + "%"
        color: root.low ? Theme.primary : Theme.fg
        font.pixelSize: Theme.fontSize
    }

    BarText {
        readonly property string eta: root.present ? root.formatTime(root.charging ? root.device.timeToFull : root.device.timeToEmpty) : ""
        visible: root.present && eta !== "" && !root.full
        text: eta
        color: Theme.textMuted
        font.pixelSize: Theme.fontSize
    }
}
