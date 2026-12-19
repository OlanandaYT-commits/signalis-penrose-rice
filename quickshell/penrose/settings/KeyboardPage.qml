import QtQuick
import qs.config
import qs.services
import qs.popups

// Keyboard layouts (from Niri) and the language of the Penrose interface.
Column {
    id: root

    SettingRow {
        visible: Niri.keyboardLayouts.length === 0
        title: Strings.t("Раскладки", "Layouts")
        description: Strings.t("Список раскладок приходит из Niri. Пока его нет (Niri не запущен). Раскладки добавляются в config.kdl, блок input → keyboard → xkb.", "The layout list comes from Niri and is empty now (Niri not running). Layouts are added in config.kdl, input → keyboard → xkb.")
    }
    SettingRow {
        visible: Niri.keyboardLayouts.length > 0
        title: Strings.t("Раскладка клавиатуры", "Keyboard layout")
        description: Strings.t("Сейчас: ", "Now: ") + Niri.keyboardLayout
        Column {
            spacing: 4
            Repeater {
                model: Niri.keyboardLayouts
                FlatButton {
                    required property string modelData
                    required property int index
                    width: 240
                    text: modelData
                    selected: Niri.keyboardLayoutIndex === index
                    onClicked: Niri.action(["switch-layout", String(index)])
                }
            }
        }
    }
    SettingRow {
        title: Strings.t("Сочетание для смены раскладки", "Layout switch key")
        description: Strings.t("Задаётся в config.kdl Niri (xkb → options, например grp:alt_shift_toggle). Твои старые клавиши Penrose не трогает.", "Set in Niri's config.kdl (xkb → options, for example grp:alt_shift_toggle). Penrose leaves your old keys alone.")
    }
    ChoiceRow {
        key: "appearance.language"
        title: Strings.t("Язык Penrose", "Penrose language")
        description: Strings.t("Авто — как в системе.", "Auto follows the system.")
        options: [["auto", Strings.t("Авто", "Auto")], ["ru", "Русский"], ["en", "English"]]
    }
}
