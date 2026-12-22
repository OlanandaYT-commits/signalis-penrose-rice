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
        description: Strings.t("Выбери картинку или добавь свою. Пока Penrose работает вместе с Noctalia, обои рисует Noctalia: одну картинку на все мониторы и без смены по времени суток.", "Pick a picture or add your own. While Penrose runs next to Noctalia, Noctalia draws the wallpaper: one picture for every monitor, and no time-of-day light.")
        FlatButton {
            text: Strings.t("Профиль цветов", "Colour profile")
            onClicked: Settings.requestedPage = "appearance"
        }
    }
    WallpaperPicker {
        width: parent.width - 4
        bottomPadding: 14
    }
    SwitchRow {
        key: "wallpaper.daytime"
        title: Strings.t("Обои по времени суток", "Wallpaper follows the time of day")
        description: Strings.t("Утром картинка чуть теплее, вечером янтарная, ночью темнее. Меняется понемногу, без вспышек.", "A little warmer in the morning, amber in the evening, darker at night. It drifts slowly, with no flashes.")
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
