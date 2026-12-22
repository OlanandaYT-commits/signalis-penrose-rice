pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "palette.js" as Palette

// "Colours from the wallpaper" (off by default): when the user's own picture
// is the wallpaper, switch to the colour profile that suits it. The picture
// is looked at once per change, small (64 px), and the helper that reads it
// is thrown away right after, so nothing stays in memory.
//
// A profile chosen by hand afterwards stays until the picture changes.
// Switching the feature off brings back the profile from before it, unless
// the user has chosen another one by hand meanwhile.
Singleton {
    id: root

    property bool _started: false
    property var _job: null
    property string _jobPath: ""

    readonly property bool enabled: Settings.value("appearance.themeFromWallpaper")
    // The picture to judge by; "" while a built-in wallpaper is shown.
    readonly property string picture: Wallpapers.style === "custom" ? Wallpapers.custom : ""

    onEnabledChanged: root._later()
    onPictureChanged: root._later()

    Connections {
        target: Settings
        function onLoadedChanged() { root._later(); }
    }

    function start() {
        root._started = true;
        root._later();
    }

    // Several settings change together: act once, after all of them.
    function _later() {
        Qt.callLater(root._reconcile);
    }

    function _drop() {
        if (root._job)
            root._job.destroy();
        root._job = null;
        root._jobPath = "";
    }

    function _reconcile() {
        if (!root._started || !Settings.loaded)
            return;
        const before = Settings.value("appearance.themeBefore");
        if (!root.enabled) {
            root._drop();
            if (before === "")
                return;
            const mine = Settings.value("appearance.themePicked") === Theme.profile;
            Settings.setMany({ "appearance.themeBefore": "", "appearance.themePicked": "", "appearance.themeSource": "" });
            if (mine)
                Theme.setProfile(before);
            return;
        }
        if (before === "")
            Settings.set("appearance.themeBefore", Theme.profile);
        const path = root.picture;
        if (path === "") {
            root._drop();
            Settings.set("appearance.themeSource", "");
            return;
        }
        if (path === Settings.value("appearance.themeSource") || path === root._jobPath)
            return;
        root._drop();
        root._jobPath = path;
        root._job = reader.createObject(root, {
            "source": "file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F")
        });
    }

    function _judge(colors) {
        const path = root._jobPath;
        const id = Palette.pick(colors);
        root._drop();
        if (id === "" || !root.enabled || path !== root.picture)
            return;
        Settings.setMany({ "appearance.themeSource": path, "appearance.themePicked": id });
        Theme.setProfile(id);
    }

    Component {
        id: reader
        ColorQuantizer {
            depth: 4              // 16 colours
            rescaleSize: 64
            // Not destroyed from inside its own signal.
            onColorsChanged: Qt.callLater(root._judge, colors)
        }
    }
}
