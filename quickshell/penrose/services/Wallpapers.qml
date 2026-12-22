pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel
import qs.config

// The desktop picture: which one is chosen and where it lives.
//
// Built-in styles come in every colour profile (assets/wallpapers/
// <style>-<profile>.png), so changing the profile recolours the picture and
// keeps the style. "custom" shows the user's own file instead. Pictures the
// user added live in ~/.local/share/penrose/wallpapers (never in the repo).
//
// A "choice" is a style id or "custom:/path/to/picture". The common choice is
// wallpaper.style + wallpaper.custom; a monitor can have its own one in
// wallpaper.outputs, and the lock screen has wallpaper.lock.
Singleton {
    id: root

    // id, Russian name, English name
    readonly property var styles: [
        { id: "penrose", ru: "Пенроуз", en: "Penrose" },
        { id: "grid", ru: "Сетка", en: "Grid" },
        { id: "radar", ru: "Радар", en: "Radar" },
        { id: "scan", ru: "Развёртка", en: "Scan" },
        { id: "plain", ru: "Тишина", en: "Plain" },
        { id: "orbit", ru: "Орбита", en: "Orbit" },
        { id: "tower", ru: "Вышка", en: "Mast" },
        { id: "bulkhead", ru: "Шлюз", en: "Bulkhead" },
        { id: "tribar", ru: "Трибар", en: "Tribar" }
    ]

    readonly property string style: {
        const v = Settings.value("wallpaper.style");
        return (v === "custom" || root.styles.some(x => x.id === v)) ? v : "penrose";
    }
    readonly property string custom: Settings.value("wallpaper.custom")

    readonly property string userDir: {
        const xdg = Quickshell.env("XDG_DATA_HOME");
        return (xdg ? xdg : Quickshell.env("HOME") + "/.local/share") + "/penrose/wallpapers";
    }
    readonly property alias userFiles: folder

    // suffix is "" or "-2160x1440" (3:2 screens).
    function builtinUrl(styleId, profileId, suffix) {
        const asset = "../assets/";
        if (styleId === "penrose")
            return profileId === "penrose" ? Qt.resolvedUrl(asset + "penrose-wallpaper" + suffix + ".png")
                                           : Qt.resolvedUrl(asset + "wallpapers/" + profileId + suffix + ".png");
        return Qt.resolvedUrl(asset + "wallpapers/" + styleId + "-" + profileId + suffix + ".png");
    }

    readonly property string commonChoice: root.style === "custom" && root.custom !== ""
        ? "custom:" + root.custom : (root.style === "custom" ? "penrose" : root.style)

    readonly property var outputs: {
        const map = Settings.value("wallpaper.outputs");
        return map && !Array.isArray(map) ? map : ({});
    }
    readonly property string lockChoice: Settings.value("wallpaper.lock")

    // What a monitor shows.
    function choiceFor(screenName) {
        const own = root.outputs[screenName];
        return typeof own === "string" && own !== "" ? own : root.commonChoice;
    }

    // What the lock screen shows on a monitor.
    function lockChoiceFor(screenName) {
        return root.lockChoice === "desktop" ? root.choiceFor(screenName) : root.lockChoice;
    }

    // The size to decode a picture at. Own photos can be far bigger than the
    // screen (6000x4000 is about 90 MB of RAM), so they are decoded at
    // screen size. Built-in pictures are left alone (0x0 = the file's own):
    // they already fit, and asking for a size would unpack their small
    // palette format into a four times bigger one.
    readonly property string _assets: String(Qt.resolvedUrl("../assets/"))
    function decodeSize(url, width, height) {
        return String(url).startsWith(root._assets) ? Qt.size(0, 0)
                                                    : Qt.size(Math.ceil(width), Math.ceil(height));
    }

    // Own picture of a choice, "" for a built-in one.
    function customPath(choice) {
        return choice.indexOf("custom:") === 0 ? choice.slice(7) : "";
    }

    // Picture for a choice in the current profile. An own picture that cannot
    // be read (`broken`) gives way to the Penrose one.
    function urlFor(choice, suffix, broken) {
        const path = root.customPath(choice);
        if (path !== "" && !broken)
            return "file://" + encodeURI(path);
        const id = root.styles.some(x => x.id === choice) ? choice : "penrose";
        return root.builtinUrl(id, Theme.profile, suffix);
    }

    // target: "" every screen, "@lock" the lock screen, else a monitor name.
    // An empty choice takes a monitor's own picture away.
    function choose(target, choice) {
        if (target === "@lock") {
            Settings.set("wallpaper.lock", choice);
            return;
        }
        if (target === "") {
            const path = root.customPath(choice);
            if (path !== "")
                Settings.set("wallpaper.custom", path);
            Settings.set("wallpaper.style", path !== "" ? "custom" : choice);
            root._tellDesktop();
            return;
        }
        const next = Object.assign({}, root.outputs);
        if (choice === "")
            delete next[target];
        else
            next[target] = choice;
        Settings.set("wallpaper.outputs", next);
    }

    // Noctalia (when it still draws the wallpaper) follows through the script.
    function _tellDesktop() {
        Quickshell.execDetached(["sh", "-c", "command -v penrose-shell >/dev/null 2>&1 && penrose-shell wallpaper; true"]);
    }

    // Opens a file dialog (zenity, kdialog or yad) and copies the choice into userDir.
    function addPicture(target) {
        if (!adder.running) {
            adder.target = target;
            adder.running = true;
        }
    }

    function openFolder() {
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$1\" && xdg-open \"$1\"", "sh", root.userDir]);
    }

    function removePicture(path) {
        // Only files inside the user folder can be removed from here.
        if (path.indexOf(root.userDir + "/") !== 0 || path.indexOf("..") >= 0)
            return;
        Quickshell.execDetached(["rm", "-f", "--", path]);
        const gone = "custom:" + path;
        if (root.custom === path)
            root.choose("", "penrose");
        if (root.lockChoice === gone)
            root.choose("@lock", "penrose");
        for (const name in root.outputs)
            if (root.outputs[name] === gone)
                root.choose(name, "");
    }

    FolderListModel {
        id: folder
        folder: "file://" + root.userDir
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp", "*.PNG", "*.JPG", "*.JPEG", "*.WEBP"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    Process {
        id: adder
        property string target: ""
        command: [Quickshell.shellPath("bin/penrose-wallpaper-add"), root.userDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (path !== "")
                    root.choose(adder.target, "custom:" + path);
            }
        }
    }
}
