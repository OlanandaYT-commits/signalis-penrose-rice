import QtQuick
import Quickshell.Services.UPower
import qs.bar
import qs.config

// Battery card: big segmented cell, state, time estimate, power mode.
Card {
    id: root

    readonly property UPowerDevice device: UPower.displayDevice
    readonly property real level: {
        if (!device)
            return 0;
        const p = device.percentage;
        return p > 1 ? p / 100 : p;
    }
    readonly property bool charging: device && (device.state === UPowerDeviceState.Charging || device.state === UPowerDeviceState.PendingCharge)
    readonly property bool full: device && device.state === UPowerDeviceState.FullyCharged
    readonly property bool warn: !charging && !full && level < 0.15

    function duration(seconds) {
        if (!seconds || seconds <= 0)
            return "";
        // Round once, so that 3599 s reads "1 h 0 min" and not "60 min".
        const total = Math.round(seconds / 60);
        const h = Math.floor(total / 60);
        const m = total % 60;
        return Strings.ru ? (h > 0 ? h + " ч " : "") + m + " мин" : (h > 0 ? h + " h " : "") + m + " min";
    }

    title: Strings.battery
    note: full ? Strings.fullyCharged : (charging ? Strings.charging : Strings.runningOnBattery)
    width: 420

    Row {
        spacing: 16

        BatteryGlyph {
            anchors.verticalCenter: parent.verticalCenter
            unit: 3
            level: root.level
            charging: root.charging
            warn: root.warn
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                textFormat: Text.PlainText
                text: Math.round(root.level * 100) + "%"
                color: root.warn ? Theme.error : Theme.fg
                font.family: Theme.fontCondensed
                font.pixelSize: 34
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
            }

            PopupText {
                readonly property string remaining: root.charging ? root.duration(root.device?.timeToFull ?? 0)
                                                             : root.duration(root.device?.timeToEmpty ?? 0)
                visible: remaining !== "" && !root.full
                text: (root.charging ? Strings.timeToFull : Strings.timeLeft) + ": " + remaining
                color: Theme.fgVariant
            }
        }
    }

    Item { width: 1; height: 4 }

    PopupText {
        text: Strings.powerMode
        color: Theme.fgVariant
        font.pixelSize: 12
    }

    Row {
        id: modes
        width: parent.width
        spacing: 6

        readonly property var choices: {
            const list = [
                { mode: PowerProfile.PowerSaver, label: Strings.modeSaver },
                { mode: PowerProfile.Balanced, label: Strings.modeBalanced }
            ];
            if (PowerProfiles.hasPerformanceProfile)
                list.push({ mode: PowerProfile.Performance, label: Strings.modePerformance });
            return list;
        }

        Repeater {
            model: modes.choices

            FlatButton {
                required property var modelData
                width: (modes.width - modes.spacing * (modes.choices.length - 1)) / modes.choices.length
                text: modelData.label
                selected: PowerProfiles.profile === modelData.mode
                onClicked: PowerProfiles.profile = modelData.mode
            }
        }
    }
}
