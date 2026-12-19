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
Singleton {
    id: root

    // id, Russian name, English name
    readonly property var styles: [
        { id: "penrose", ru: "Пенроуз", en: "Penrose" },
        { id: "grid", ru: "Сетка", en: "Grid" },
        { id: "radar", ru: "Радар", en: "Radar" },
        { id: "scan", ru: "Развёртка", en: "Scan" },
        { id: "plain", ru: "Тишина", en: "Plain" }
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

    // Picture for the current style and profile; "custom" falls back to the
    // Penrose picture while the file is missing (the Image tells us).
    function currentUrl(suffix, customFailed) {
        if (root.style === "custom" && root.custom !== "" && !customFailed)
            return "file://" + encodeURI(root.custom);
        return root.builtinUrl(root.style === "custom" ? "penrose" : root.style, Theme.profile, suffix);
    }

    function setStyle(id) {
        Settings.set("wallpaper.style", id);
        root._tellDesktop();
    }

    function setCustom(path) {
        Settings.set("wallpaper.custom", path);
        Settings.set("wallpaper.style", "custom");
        root._tellDesktop();
    }

    // Noctalia (when it still draws the wallpaper) follows through the script.
    function _tellDesktop() {
        Quickshell.execDetached(["sh", "-c", "command -v penrose-shell >/dev/null 2>&1 && penrose-shell wallpaper; true"]);
    }

    // Opens a file dialog (zenity, kdialog or yad) and copies the choice into userDir.
    function addPicture() {
        if (!adder.running)
            adder.running = true;
    }

    function openFolder() {
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$1\" && xdg-open \"$1\"", "sh", root.userDir]);
    }

    function removePicture(path) {
        // Only files inside the user folder can be removed from here.
        if (path.indexOf(root.userDir + "/") !== 0 || path.indexOf("..") >= 0)
            return;
        Quickshell.execDetached(["rm", "-f", "--", path]);
        if (root.custom === path)
            root.setStyle("penrose");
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
        command: [Quickshell.shellPath("bin/penrose-wallpaper-add"), root.userDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (path !== "")
                    root.setCustom(path);
            }
        }
    }
}
