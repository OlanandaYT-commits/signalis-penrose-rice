import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.config

// Low battery warning through the notification daemon (Penrose's own or
// any other): an urgent notification, once at 20%, 10% and 5% while
// discharging. Urgent ones stay until closed. Nothing blinks or beeps.
// The bar's percentage also turns to the error colour below 15%.
Scope {
    id: root

    readonly property UPowerDevice device: UPower.displayDevice
    readonly property bool present: device !== null && device.isLaptopBattery
    readonly property real level: {
        if (!present)
            return 1;
        const p = device.percentage;
        return p > 1 ? p / 100 : p;
    }
    readonly property bool discharging: present && device.state === UPowerDeviceState.Discharging
    readonly property var steps: [0.20, 0.10, 0.05]
    // The lowest step already announced; reset when charging or recovered.
    property real announced: 1

    function check() {
        if (!discharging || level > 0.25) {
            announced = 1;
            return;
        }
        // Lowest step the level is at or under.
        let hit = 1;
        for (const s of steps)
            if (level <= s)
                hit = s;
        if (hit < announced) {
            announced = hit;
            const pct = Math.round(level * 100);
            Quickshell.execDetached(["notify-send", "-a", "Penrose", "-u", "critical", "-i", "battery-caution",
                Strings.t("Заряд " + pct + " %", "Battery at " + pct + "%"),
                hit <= 0.05 ? Strings.t("Компьютер скоро выключится. Подключите зарядку.", "The computer will shut down soon. Plug in the charger.")
                            : Strings.t("Подключите зарядку.", "Plug in the charger.")]);
        }
    }

    onLevelChanged: check()
    onDischargingChanged: check()
    Component.onCompleted: check()
}
