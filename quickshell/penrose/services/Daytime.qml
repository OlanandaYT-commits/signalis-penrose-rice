pragma Singleton

import QtQuick
import Quickshell
import qs.config

// The light of the time of day over the wallpaper: a thin tint that is warm
// in the morning, absent by day, amber in the evening and dark blue at night.
// It drifts a little every minute between the points below, so there is never
// a step or a flash. Off unless "wallpaper.daytime" is set.
Singleton {
    id: root

    readonly property bool enabled: Settings.value("wallpaper.daytime")

    // hour, red, green, blue (0..255), strength
    readonly property var points: [
        [0, 4, 8, 24, 0.45],
        [5, 4, 8, 24, 0.45],
        [7, 214, 138, 112, 0.14],   // morning
        [10, 214, 170, 130, 0],     // day
        [16, 196, 112, 52, 0],
        [19, 150, 62, 28, 0.24],    // evening
        [22, 4, 8, 24, 0.45],       // night
        [24, 4, 8, 24, 0.45]
    ]

    // PENROSE_HOUR=19.5 shows the wallpaper as at that hour (for trying it out).
    readonly property string forced: Quickshell.env("PENROSE_HOUR") ?? ""
    readonly property real hour: forced !== "" && !isNaN(Number(forced))
        ? Math.max(0, Math.min(24, Number(forced)))
        : clock.date.getHours() + clock.date.getMinutes() / 60

    readonly property color tint: tintAt(hour)

    // Mixed with the strength taken into account, so a colour fading to
    // nothing does not shift the mix.
    function tintAt(h) {
        let i = 0;
        while (i < root.points.length - 2 && h >= root.points[i + 1][0])
            i++;
        const a = root.points[i], b = root.points[i + 1];
        const t = Math.max(0, Math.min(1, (h - a[0]) / (b[0] - a[0])));
        const alpha = a[4] + (b[4] - a[4]) * t;
        const channel = n => alpha > 0 ? (a[n] * a[4] * (1 - t) + b[n] * b[4] * t) / alpha / 255 : b[n] / 255;
        // Light profiles need less of it to read as evening.
        return Qt.rgba(channel(1), channel(2), channel(3), alpha * (Theme.light ? 0.7 : 1));
    }

    SystemClock {
        id: clock
        enabled: root.enabled
        precision: SystemClock.Minutes
    }
}
