import QtQuick
import Quickshell.Services.UPower
import qs.config
import qs.services

// UPower display device, drawn as a segmented cell plus the percentage.
// Click opens the battery card with the power mode switch.
// Below 15% while discharging it turns to the error colour.
Module {
    id: root

    required property string screenName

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
    readonly property bool warn: present && !charging && !full && level < 0.15

    visible: present && Settings.moduleOn("battery")
    active: Popups.current === "battery"
    onClicked: Popups.toggle("battery", root, root.screenName)

    BatteryGlyph {
        anchors.verticalCenter: parent.verticalCenter
        level: root.level
        charging: root.charging
        warn: root.warn
    }

    BarText {
        anchors.verticalCenter: parent.verticalCenter
        text: Math.round(root.level * 100) + "%"
        color: root.warn ? Theme.error : Theme.fg
        font.features: { "tnum": 1 }
    }
}
