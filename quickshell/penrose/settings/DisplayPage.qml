import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.popups

// Display: brightness, night mode, the desktop picture (follows the colour
// profile) and a way into the monitor layout.
Column {
    id: root

    SettingRow {
        visible: Brightness.available
        title: Strings.t("Яркость", "Brightness")
        description: Math.round(Brightness.value * 100) + "%"
        LevelSlider {
            width: 260
            value: Brightness.value
            onMoved: v => Brightness.set(v)
        }
    }
    SettingRow {
        visible: !Brightness.available
        title: Strings.t("Яркость", "Brightness")
        description: Strings.t("Не найдена. Нужен brightnessctl и экран с подсветкой (у обычного монитора яркость кнопками на нём).", "Not found. Needs brightnessctl and a backlit screen (an ordinary monitor has its own buttons).")
    }
    ChoiceRow {
        visible: NightMode.available
        custom: true
        current: NightMode.temperature
        onChosen: value => NightMode.set(value)
        title: Strings.t("Ночной режим", "Night mode")
        description: Strings.t("Тёплые цвета экрана. Выключается при перезапуске оболочки.", "Warmer screen colours. Starts off after a shell restart.")
        options: [[0, Strings.t("Выкл", "Off")], [4500, Strings.t("Мягкий", "Soft")], [3500, Strings.t("Тёплый", "Warm")]]
    }
    SettingRow {
        visible: !NightMode.available
        title: Strings.t("Ночной режим", "Night mode")
        description: Strings.t("Нужна программа wlsunset или gammastep.", "Needs wlsunset or gammastep.")
    }
    SettingRow {
        title: Strings.t("Обои", "Wallpaper")
        description: Strings.t("Картинка рабочего стола меняется вместе с цветовым профилем: выбери профиль на странице «Вид». Пока Penrose работает вместе с Noctalia, обои рисует Noctalia.", "The desktop picture follows the colour profile: pick one on the Appearance page. While Penrose runs next to Noctalia, Noctalia draws the wallpaper.")
        FlatButton {
            text: Strings.t("Выбрать профиль", "Pick profile")
            onClicked: Settings.requestedPage = "appearance"
        }
    }
    SettingRow {
        title: Strings.t("Мониторы и масштаб", "Monitors and scale")
        description: Strings.t("Это настраивает сам Niri в файле config.kdl (блок output). Penrose подхватывает все экраны сам.", "Niri itself sets this in config.kdl (an output block). Penrose picks up every screen on its own.")
        FlatButton {
            text: Strings.t("Открыть папку Niri", "Open Niri folder")
            onClicked: Quickshell.execDetached(["xdg-open", (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/niri"])
        }
    }
}
