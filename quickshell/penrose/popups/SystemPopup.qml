import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services

// System menu behind the Penrose logo, like the Start or Apple menu:
// pinned apps, recent folders, settings, colour theme, "About this
// computer" and the session. Pages open in place with a "Back" row.
// Log out, restart and shut down need a second click; nothing blinks.
Card {
    id: root

    // "", "about", "folders", "settings", "theme"
    property string page: ""
    // Session action waiting for its second click: "", "logout", "reboot", "poweroff"
    property string armed: ""

    readonly property bool ru: Strings.ru
    readonly property var info: SystemInfo.info

    title: page === "about" ? Strings.t("Об этом компьютере", "About this computer")
         : page === "folders" ? Strings.t("Недавние папки", "Recent folders")
         : page === "settings" ? Strings.t("Настройки", "Settings")
         : page === "theme" ? Strings.t("Цветовая тема", "Colour theme")
         : (SystemInfo.user !== "" ? SystemInfo.user : "Penrose")
    note: page === "" && info.host ? info.host + (info.uptime ? " · " + SystemInfo.uptimeText(info.uptime, ru) : "") : ""
    width: 340

    Component.onCompleted: SystemInfo.refresh()

    function run(cmd) {
        Popups.close();
        Quickshell.execDetached(cmd);
    }

    function ipc(target, fn) {
        root.run(["qs", "-p", Quickshell.shellPath("shell.qml"), "ipc", "call", target, fn]);
    }

    function session(action) {
        if (root.armed !== action) {
            root.armed = action;
            disarm.restart();
            return;
        }
        Popups.close();
        if (action === "logout")
            Session.logout();
        else if (action === "reboot")
            Session.reboot();
        else if (action === "poweroff")
            Session.poweroff();
    }

    // A second click must come within 5 s, otherwise the row calms down.
    Timer {
        id: disarm
        interval: 5000
        onTriggered: root.armed = ""
    }

    Component {
        id: separator
        Rectangle {
            width: parent ? parent.width : 0
            height: 1
            color: Theme.outline
        }
    }

    // ---------- Back row on inner pages ----------
    MenuRow {
        visible: root.page !== ""
        text: "‹  " + Strings.back
        muted: true
        onClicked: root.page = ""
    }

    // ---------- Main page ----------
    Column {
        visible: root.page === ""
        width: parent.width
        spacing: 2

        // Pinned apps as icon tiles.
        Row {
            visible: Apps.pinned.length > 0
            spacing: 6
            bottomPadding: 6

            Repeater {
                model: Apps.pinned

                Rectangle {
                    id: tile
                    required property var modelData
                    width: 46
                    height: 46
                    color: tileMouse.containsMouse ? Theme.hover : "transparent"
                    border.width: 1
                    border.color: Theme.outline

                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: 26
                        asynchronous: true
                        source: Quickshell.iconPath(tile.modelData.icon, "application-x-executable")
                    }

                    MouseArea {
                        id: tileMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Popups.close();
                            Apps.launch(tile.modelData);
                        }
                    }
                }
            }
        }

        MenuRow {
            text: Strings.t("Все приложения", "All apps")
            hint: "›"
            onClicked: root.ipc("launcher", "open")
        }
        MenuRow {
            text: Strings.t("Недавние папки", "Recent folders")
            hint: "›"
            onClicked: root.page = "folders"
        }
        MenuRow {
            text: Strings.t("Обзор окон", "Window overview")
            onClicked: root.run(["niri", "msg", "action", "toggle-overview"])
        }

        Loader { sourceComponent: separator; width: parent.width }

        MenuRow {
            text: Strings.t("Настройки", "Settings")
            // The settings window (Mod+S too).
            onClicked: {
                Popups.close();
                Settings.windowOpen = true;
            }
        }
        MenuRow {
            text: Strings.t("Плагины", "Plugins")
            onClicked: {
                Popups.close();
                Plugins.windowOpen = true;
            }
        }
        MenuRow {
            text: Strings.t("Цветовая тема", "Colour theme")
            hint: Theme.paletteName + "  ›"
            onClicked: root.page = "theme"
        }
        MenuRow {
            text: Strings.t("Об этом компьютере", "About this computer")
            hint: "›"
            onClicked: root.page = "about"
        }

        Loader { sourceComponent: separator; width: parent.width }

        MenuRow {
            text: Strings.actLock
            onClicked: {
                Popups.close();
                Session.lock();
            }
        }
        MenuRow {
            text: Strings.actSuspend
            onClicked: {
                Popups.close();
                Session.suspend();
            }
        }
        MenuRow {
            text: root.armed === "logout" ? Strings.t("Точно выйти? Нажмите ещё раз", "Log out? Click again") : Strings.actLogout
            armed: root.armed === "logout"
            onClicked: root.session("logout")
        }
        MenuRow {
            text: root.armed === "reboot" ? Strings.t("Точно перезагрузить? Ещё раз", "Restart? Click again") : Strings.actReboot
            armed: root.armed === "reboot"
            onClicked: root.session("reboot")
        }
        MenuRow {
            text: root.armed === "poweroff" ? Strings.t("Точно выключить? Ещё раз", "Shut down? Click again") : Strings.actPoweroff
            armed: root.armed === "poweroff"
            onClicked: root.session("poweroff")
        }
    }

    // ---------- Recent folders ----------
    Column {
        visible: root.page === "folders"
        width: parent.width
        spacing: 2

        MenuRow {
            text: Strings.t("Домашняя папка", "Home folder")
            hint: "~"
            onClicked: root.run(["xdg-open", RecentFolders.home])
        }
        Repeater {
            model: RecentFolders.folders

            MenuRow {
                required property var modelData
                text: modelData.path.slice(modelData.path.lastIndexOf("/") + 1) || "/"
                hint: modelData.display
                onClicked: {
                    Popups.close();
                    RecentFolders.open(modelData);
                }
            }
        }
        MenuRow {
            visible: RecentFolders.folders.length === 0
            enabled: false
            text: Strings.t("Пока пусто", "Nothing yet")
        }
    }

    // ---------- Settings ----------
    Column {
        visible: root.page === "settings"
        width: parent.width
        spacing: 2

        MenuRow {
            text: Strings.t("Быстрые настройки", "Quick settings")
            hint: Strings.t("Wi-Fi, звук, яркость", "Wi-Fi, sound, brightness")
            onClicked: Popups.current = "quick"
        }
        MenuRow {
            text: Strings.t("Сети Wi-Fi", "Wi-Fi networks")
            visible: Network.available
            onClicked: Popups.current = "wifi"
        }
        MenuRow {
            text: Strings.t("Горячие клавиши", "Keyboard shortcuts")
            onClicked: root.ipc("keys", "toggle")
        }
        MenuRow {
            visible: SystemInfo.has("noctalia")
            text: Strings.t("Обои", "Wallpaper")
            onClicked: root.run(["noctalia", "msg", "panel-toggle", "wallpaper"])
        }

        Loader { sourceComponent: separator; width: parent.width }

        MenuRow {
            visible: SystemInfo.has("pavucontrol")
            text: Strings.t("Звук: устройства", "Sound devices")
            hint: "pavucontrol"
            onClicked: root.run(["pavucontrol"])
        }
        MenuRow {
            visible: SystemInfo.has("nwg-displays") || SystemInfo.has("wdisplays")
            text: Strings.t("Экраны", "Displays")
            hint: SystemInfo.has("nwg-displays") ? "nwg-displays" : "wdisplays"
            onClicked: root.run([SystemInfo.has("nwg-displays") ? "nwg-displays" : "wdisplays"])
        }
        MenuRow {
            visible: SystemInfo.has("blueman-manager")
            text: "Bluetooth"
            hint: "blueman"
            onClicked: root.run(["blueman-manager"])
        }
        MenuRow {
            visible: SystemInfo.has("nm-connection-editor")
            text: Strings.t("Сетевые подключения", "Network connections")
            onClicked: root.run(["nm-connection-editor"])
        }
        MenuRow {
            visible: SystemInfo.has("noctalia")
            text: Strings.t("Настройки Noctalia", "Noctalia settings")
            onClicked: root.run(["noctalia", "msg", "settings-open"])
        }
    }

    // ---------- Colour theme ----------
    Column {
        visible: root.page === "theme"
        width: parent.width
        spacing: 4

        Repeater {
            model: Theme.paletteNames

            MenuRow {
                required property string modelData
                text: modelData
                armed: modelData === Theme.paletteName
                hint: modelData === Theme.paletteName ? Strings.t("сейчас", "current") : ""
                onClicked: Theme.setPalette(modelData)
            }
        }
        MenuRow {
            visible: Theme.paletteNames.length === 0
            enabled: false
            text: Strings.t("Палитры не найдены", "No palettes found")
        }
        PopupText {
            width: parent.width
            wrapMode: Text.Wrap
            text: Strings.t("Цвета меняются сразу у панели и у Noctalia.", "Colours change at once for the bar and Noctalia.")
            color: Theme.textMuted
            font.pixelSize: 12
        }
    }

    // ---------- About this computer ----------
    Column {
        visible: root.page === "about"
        width: parent.width
        spacing: 6

        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: Qt.resolvedUrl("../assets/penrose-logo.svg")
            sourceSize.height: 44
            height: 44
            fillMode: Image.PreserveAspectFit
        }
        PopupText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: [root.info.vendor, root.info.model].filter(s => s && s !== "").join(" ") || (root.info.host ?? "")
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }
        PopupText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Strings.terminalTitle
            color: Theme.textMuted
            font.pixelSize: 12
        }

        Repeater {
            model: [
                [Strings.t("Система", "System"), root.info.os],
                [Strings.t("Ядро", "Kernel"), root.info.kernel],
                [Strings.t("Процессор", "Processor"), root.info.cpu ? root.info.cpu + (root.info.cores ? " · " + root.info.cores + Strings.t(" потоков", " threads") : "") : ""],
                [Strings.t("Видеокарта", "Graphics"), root.info.gpu],
                [Strings.t("Память", "Memory"), root.info.mem ? root.info.mem + Strings.t(" ГиБ", " GiB") : ""],
                [Strings.t("Диск", "Disk"), root.info.disk ? root.info.disk + Strings.t(" занято", " used") : ""],
                [Strings.t("Экран", "Display"), Quickshell.screens.map(s => s.width + "×" + s.height).join(", ")],
                [Strings.t("Работает", "Up for"), root.info.uptime ? SystemInfo.uptimeText(root.info.uptime, root.ru) : ""],
                ["Niri", (root.info.niri ?? "").replace(/^niri\s*/, "")],
                [Strings.t("Пользователь", "User"), SystemInfo.user + (root.info.host ? "@" + root.info.host : "")]
            ].filter(r => r[1] && r[1] !== "")

            Item {
                required property var modelData
                width: parent.width
                height: Math.max(keyText.implicitHeight, valueText.implicitHeight)

                PopupText {
                    id: keyText
                    width: 96
                    text: parent.modelData[0]
                    color: Theme.textMuted
                    font.pixelSize: 12
                }
                PopupText {
                    id: valueText
                    anchors.left: keyText.right
                    anchors.right: parent.right
                    text: parent.modelData[1]
                    wrapMode: Text.Wrap
                    font.pixelSize: 12
                }
            }
        }

        FlatButton {
            width: parent.width
            text: Strings.t("Скопировать сведения", "Copy the details")
            onClicked: {
                const i = root.info;
                const lines = [i.os, "Kernel " + i.kernel, i.cpu, i.gpu, i.mem + " GiB", i.niri].filter(s => s && s !== "" && s.indexOf("undefined") < 0);
                Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "sh", lines.join("\n")]);
                Popups.close();
            }
        }
    }
}
