import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.popups
import qs.desktop

// The content of the settings window: a list of sections on the left and
// the settings of the chosen section on the right. Every change is saved at
// once to ~/.config/penrose/settings.json and applied live.
Rectangle {
    id: root

    signal closeRequested()

    // PENROSE_SETTINGS_SECTION opens a given page by id ("sound", "plugins", ...)
    // or by number (used by the headless test).
    property int section: {
        const want = Quickshell.env("PENROSE_SETTINGS_SECTION") || "";
        const byId = root.sections.findIndex(x => x.id === want);
        return byId >= 0 ? byId : Math.max(0, Math.min(root.sections.length - 1, Number(want) || 0));
    }
    readonly property string page: root.sections[root.section].id
    // `group` starts a labelled block in the list on the left.
    readonly property var sections: [
        { id: "home", title: Strings.t("Обзор", "Overview"), group: Strings.t("Система", "System") },
        { id: "sound", title: Strings.t("Звук", "Sound") },
        { id: "display", title: Strings.t("Экран и фон", "Display and wallpaper") },
        { id: "network", title: Strings.t("Сеть", "Network") },
        { id: "bluetooth", title: "Bluetooth" },
        { id: "keyboard", title: Strings.t("Клавиатура и язык", "Keyboard and language") },
        { id: "appearance", title: Strings.t("Вид", "Appearance"), group: "Penrose" },
        { id: "bar", title: Strings.t("Панель", "Bar") },
        { id: "clipboard", title: Strings.t("Буфер обмена", "Clipboard") },
        { id: "notifications", title: Strings.t("Уведомления", "Notifications") },
        { id: "screenshots", title: Strings.t("Снимки экрана", "Screenshots") },
        { id: "power", title: Strings.t("Питание и блокировка", "Power and lock") },
        { id: "system", title: Strings.t("Окна системы", "System windows") },
        { id: "widgets", title: Strings.t("Виджеты", "Widgets") },
        { id: "plugins", title: Strings.t("Плагины", "Plugins") },
        { id: "keys", title: Strings.t("Клавиши", "Keys") },
        { id: "transfer", title: Strings.t("Перенос настроек", "Move settings") },
        { id: "about", title: Strings.t("О программе", "About") }
    ]

    color: Theme.surface
    focus: true
    Component.onCompleted: {
        forceActiveFocus();
        root._takeRequest();
    }

    function goto(id) {
        const i = root.sections.findIndex(x => x.id === id);
        if (i >= 0)
            root.section = i;
    }

    // Another part of the shell can ask for a page (IPC `settings plugins`).
    function _takeRequest() {
        const i = root.sections.findIndex(x => x.id === Settings.requestedPage);
        if (i >= 0)
            root.section = i;
        Settings.requestedPage = "";
    }
    Connections {
        target: Settings
        function onRequestedPageChanged() { root._takeRequest(); }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            root.closeRequested();
        } else if (event.key === Qt.Key_Down) {
            root.section = Math.min(root.section + 1, root.sections.length - 1);
        } else if (event.key === Qt.Key_Up) {
            root.section = Math.max(root.section - 1, 0);
        } else {
            return;
        }
        event.accepted = true;
    }

    // --- Sections list ---
    Rectangle {
        id: side
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        width: 230
        color: Theme.surfaceContainer

        Image {
            id: logo
            anchors.left: parent.left
            anchors.leftMargin: 18
            anchors.top: parent.top
            anchors.topMargin: 18
            source: Qt.resolvedUrl("../assets/penrose-logo.svg")
            sourceSize.height: 24
            height: 24
            fillMode: Image.PreserveAspectFit
        }
        Text {
            textFormat: Text.PlainText
            anchors.left: logo.right
            anchors.leftMargin: 10
            anchors.verticalCenter: logo.verticalCenter
            text: Strings.t("Настройки", "Settings")
            color: Theme.fg
            font.family: Theme.displayFont(text)
            font.pixelSize: 18
        }

        Flickable {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: logo.bottom
            anchors.topMargin: 12
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 40
            clip: true
            contentHeight: list.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: list
                width: parent.width

                Repeater {
                    model: root.sections

                    Column {
                        id: entry
                        required property var modelData
                        required property int index
                        readonly property bool current: root.section === index
                        width: list.width

                        Text {
                            textFormat: Text.PlainText
                            visible: entry.modelData.group !== undefined
                            height: visible ? 30 : 0
                            leftPadding: 18
                            topPadding: 10
                            text: (entry.modelData.group ?? "").toUpperCase()
                            color: Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                        }
                        Rectangle {
                            width: parent.width
                            height: 34
                            color: rowMouse.containsMouse ? Theme.hover : (entry.current ? Theme.borderInactive : "transparent")

                            Rectangle {
                                visible: entry.current
                                width: Theme.selectedStripe
                                height: parent.height
                                color: Theme.primary
                            }
                            Text {
                                textFormat: Text.PlainText
                                anchors.left: parent.left
                                anchors.leftMargin: 18
                                anchors.verticalCenter: parent.verticalCenter
                                text: (entry.index + 1 < 10 ? "0" : "") + (entry.index + 1)
                                color: Theme.textMuted
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                            }
                            Text {
                                textFormat: Text.PlainText
                                anchors.left: parent.left
                                anchors.leftMargin: 48
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                elide: Text.ElideRight
                                text: entry.modelData.title
                                color: entry.current ? Theme.fg : Theme.fgVariant
                                font.family: Theme.fontSans
                                font.pixelSize: 14
                                font.weight: entry.current ? Font.DemiBold : Font.Normal
                            }
                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.section = entry.index
                            }
                        }
                    }
                }
            }
        }

        Text {
            textFormat: Text.PlainText
            anchors.left: parent.left
            anchors.leftMargin: 18
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 14
            text: "Esc — " + Strings.t("закрыть", "close")
            color: Theme.textMuted
            font.family: Theme.fontMono
            font.pixelSize: 11
        }
    }

    Rectangle {
        anchors.left: side.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Theme.borderWidth
        color: Theme.hover
    }

    // --- Settings of the chosen section ---
    Flickable {
        id: scroll
        anchors.left: side.right
        anchors.leftMargin: 1
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        clip: true
        contentWidth: width
        contentHeight: page.implicitHeight + 40
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: page
            x: 28
            y: 20
            width: scroll.width - 56

            Text {
                textFormat: Text.PlainText
                text: root.sections[root.section].title
                color: Theme.fg
                font.family: Theme.displayFont(text)
                font.pixelSize: 24
                bottomPadding: 8
            }

            // System pages (own files)
            TransferPage { visible: root.page === "transfer"; width: parent.width }
            HomePage { visible: root.page === "home"; width: parent.width; onGo: id => root.goto(id) }
            SoundPage { visible: root.page === "sound"; width: parent.width }
            DisplayPage { visible: root.page === "display"; width: parent.width }
            NetworkPage { visible: root.page === "network"; width: parent.width }
            BluetoothPage { visible: root.page === "bluetooth"; width: parent.width }
            KeyboardPage { visible: root.page === "keyboard"; width: parent.width }

            // 01 Appearance
            Column {
                visible: root.page === "appearance"
                width: parent.width
                ChoiceRow {
                    custom: true
                    current: Theme.profileColors.mode
                    onChosen: value => Theme.setMode(value)
                    title: Strings.t("Тема", "Theme")
                    description: Strings.t("Последний выбранный тёмный или светлый профиль.", "The dark or light profile you used last.")
                    options: [["dark", Strings.t("Тёмная", "Dark")], ["light", Strings.t("Светлая", "Light")]]
                }
                Column {
                    width: parent.width
                    spacing: 8
                    topPadding: 4
                    bottomPadding: 12

                    Text {
                        textFormat: Text.PlainText
                        text: Strings.t("Цветовой профиль", "Colour profile")
                        color: Theme.fg
                        font.family: Theme.fontSans
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }
                    Text {
                        textFormat: Text.PlainText
                        width: parent.width
                        wrapMode: Text.Wrap
                        text: Strings.t("Меняется сразу у панели, блокировки и программ (kitty, btop, GTK, Qt).", "Changes the bar, lock screen and programs (kitty, btop, GTK, Qt) at once.")
                        color: Theme.fgVariant
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                    }
                    ProfilePicker {
                        width: parent.width
                        showMood: true
                    }
                }
                SwitchRow {
                    key: "appearance.themeFromWallpaper"
                    title: Strings.t("Цвета из обоев", "Colours from the wallpaper")
                    description: Strings.t("Penrose подбирает один из этих профилей под вашу картинку, когда вы её меняете. Со встроенными обоями ничего не делает. Выключите, и вернётся прежний профиль.", "Penrose picks one of these profiles to suit your own picture when you change it. Does nothing with the built-in wallpapers. Switch off to get your previous profile back.")
                }
                SwitchRow {
                    custom: true
                    current: Theme.pixel
                    forceLocked: Theme.pixelLocked
                    onFlipped: value => Theme.setPixel(value)
                    title: Strings.t("Пиксельный вид", "Pixel look")
                    description: Strings.t("Ступенчатые углы, жёсткие тени, полосы вместо плавных шкал." + (Theme.pixelLocked ? " Задано переменной PENROSE_PIXEL." : ""), "Stepped corners, hard shadows, segmented meters." + (Theme.pixelLocked ? " Set by PENROSE_PIXEL." : ""))
                }
                SwitchRow {
                    visible: Theme.pixel
                    custom: true
                    current: Theme.pixelFont
                    forceLocked: Theme.pixelFontLocked
                    onFlipped: value => Theme.setPixelFont(value)
                    title: Strings.t("Пиксельный шрифт", "Pixel font")
                    description: Strings.t("Только в пиксельном виде. Кириллица остаётся обычным шрифтом, если в пиксельном её нет.", "Only inside the pixel look.")
                }
                ChoiceRow {
                    visible: NightMode.available
                    custom: true
                    current: NightMode.temperature
                    onChosen: value => NightMode.set(value)
                    title: Strings.t("Ночной режим", "Night mode")
                    description: Strings.t("Тёплые цвета экрана. Выключается при перезапуске оболочки. Нужен wlsunset или gammastep.", "Warmer screen colours. Starts off after a shell restart. Needs wlsunset or gammastep.")
                    options: [[0, Strings.t("Выкл", "Off")], [4500, Strings.t("Мягкий", "Soft")], [3500, Strings.t("Тёплый", "Warm")]]
                }
                SwitchRow {
                    key: "appearance.reduceMotion"
                    title: Strings.t("Без анимаций", "No animations")
                    description: Strings.t("Всё появляется сразу. В Penrose и так ничего не мигает.", "Everything appears at once. Nothing in Penrose blinks anyway.")
                }
                ChoiceRow {
                    key: "appearance.language"
                    title: Strings.t("Язык", "Language")
                    description: Strings.t("Авто — как в системе.", "Auto follows the system.")
                    options: [["auto", Strings.t("Авто", "Auto")], ["ru", "Русский"], ["en", "English"]]
                }
            }

            // 02 Bar
            Column {
                visible: root.page === "bar"
                width: parent.width
                SettingRow {
                    title: Strings.t("Что показывать на панели", "What the bar shows")
                    description: Strings.t("Часы, рабочие столы и логотип остаются всегда. Некоторые части сами прячутся, когда не нужны (батарея на ПК, Wi-Fi без адаптера).", "Clock, workspaces and logo always stay. Some parts hide themselves when not needed (battery on a desktop PC, Wi-Fi without an adapter).")
                }
                SwitchRow { key: "module.claude"; title: Strings.t("Лимиты Claude", "Claude limits") }
                SwitchRow { key: "claude.fetch"; title: Strings.t("Лимиты Claude: спрашивать у Anthropic (токен Claude Code)", "Claude limits: ask Anthropic (Claude Code token)") }
                SwitchRow { key: "module.music"; title: Strings.t("Музыка", "Music") }
                SwitchRow { key: "module.tray"; title: Strings.t("Значки программ (трей)", "App icons (tray)") }
                SwitchRow {
                    key: "tray.overflow"
                    title: Strings.t("Прятать фоновые значки под стрелку", "Keep background icons under an arrow")
                    description: Strings.t("На панели остаются закреплённые значки и те, что просят внимания. Закрепить или спрятать значок: правый клик по нему.", "The bar keeps pinned icons and those asking for attention. To pin or hide an icon, right-click it.")
                }
                SettingRow {
                    visible: TrayPrefs.hidden.length > 0
                    title: Strings.t("Спрятанные значки", "Hidden icons")
                    description: Strings.t("Сейчас спрятано: ", "Hidden now: ") + TrayPrefs.hidden.length
                    FlatButton {
                        text: Strings.t("Вернуть все", "Show all")
                        onClicked: TrayPrefs.showAll()
                    }
                }
                SwitchRow { key: "module.layout"; title: Strings.t("Раскладка клавиатуры", "Keyboard layout") }
                SwitchRow { key: "module.wifi"; title: "Wi-Fi" }
                SwitchRow { key: "module.sound"; title: Strings.t("Звук", "Sound") }
                SwitchRow { key: "module.cpu"; title: Strings.t("Процессор", "Processor") }
                SwitchRow { key: "module.memory"; title: Strings.t("Память", "Memory") }
                SwitchRow { key: "module.battery"; title: Strings.t("Батарея", "Battery") }
                SwitchRow { key: "module.quick"; title: Strings.t("Быстрая панель", "Quick panel") }
                SwitchRow { key: "module.bell"; title: Strings.t("Колокольчик уведомлений", "Notification bell") }
            }

            // 03 Clipboard
            Column {
                visible: root.page === "clipboard"
                width: parent.width
                SwitchRow {
                    key: "clipboard.enabled"
                    title: Strings.t("Запоминать историю", "Keep history")
                    description: Strings.t("Всё скопированное (текст и картинки) сохраняется, пока включено. Нужны cliphist и wl-clipboard. Выкл — ничего не записывается, старая история остаётся.", "Everything you copy (text and pictures) is saved while on. Needs cliphist and wl-clipboard. Off records nothing; old history stays.")
                }
                StepRow {
                    key: "clipboard.limitGb"
                    title: Strings.t("Размер истории", "History size")
                    description: Strings.t("Когда истории больше этого, самые старые записи удаляются.", "When the history grows past this, the oldest entries are removed.")
                    from: 0.25
                    to: 10
                    step: 0.25
                    suffix: Strings.t("ГБ", "GB")
                }
                SettingRow {
                    title: Strings.t("Очистить историю", "Clear history")
                    description: Strings.t("Стирает всё сохранённое без возможности вернуть.", "Erases everything saved. This cannot be undone.")
                    ConfirmButton {
                        text: Strings.t("Очистить", "Clear")
                        onConfirmed: Clipboard.wipe()
                    }
                }
            }

            // 04 Notifications
            Column {
                visible: root.page === "notifications"
                width: parent.width
                SwitchRow {
                    key: "notifications.dnd"
                    title: Strings.t("Не беспокоить", "Do not disturb")
                    description: Strings.t("Карточки не показываются, но уведомления собираются в списке за колокольчиком. Срочные всё равно приходят.", "No cards appear, but notifications still collect in the list behind the bell. Urgent ones still come through.")
                }
            }

            // 05 Screenshots
            Column {
                visible: root.page === "screenshots"
                width: parent.width
                ChoiceRow {
                    custom: true
                    current: Screenshot.clickEmpty
                    onChosen: value => {
                        Screenshot.clickEmpty = value;
                        Screenshot.saveSettings();
                    }
                    title: Strings.t("Простой щелчок", "Plain click")
                    description: Strings.t("Что снимать, если просто щёлкнуть там, где нет окна.", "What to capture when you just click where there is no window.")
                    options: [["screen", Strings.t("Весь экран", "Full screen")], ["active", Strings.t("Активное окно", "Active window")]]
                }
                SettingRow {
                    title: Strings.t("Папка для снимков", "Save folder")
                    description: Strings.t("Выбирается самой программой снимков.", "Chosen by the screenshot tool itself.")
                    Text {
                        textFormat: Text.PlainText
                        text: Screenshot.folder || Strings.t("по умолчанию", "default")
                        color: Theme.fgVariant
                        font.family: Theme.fontMono
                        font.pixelSize: 12
                    }
                }
            }

            // 06 Power and lock
            Column {
                visible: root.page === "power"
                width: parent.width
                StepRow {
                    key: "power.lockAfterMin"
                    title: Strings.t("Блокировать через", "Lock after")
                    description: Strings.t("Если ничего не нажимать. Видео и звонки не считаются бездействием.", "When nothing is pressed. Video and calls do not count as idle.")
                    from: 0
                    to: 120
                    step: 1
                    suffix: Strings.t("мин", "min")
                    zeroLabel: Strings.t("никогда", "never")
                }
                StepRow {
                    key: "power.screenOffAfterMin"
                    title: Strings.t("Гасить экран через", "Turn the screen off after")
                    description: Strings.t("Любая клавиша включает экран обратно.", "Any key turns it back on.")
                    from: 0
                    to: 120
                    step: 1
                    suffix: Strings.t("мин", "min")
                    zeroLabel: Strings.t("никогда", "never")
                }
                SwitchRow {
                    key: "power.lockOnSleep"
                    title: Strings.t("Блокировать перед сном", "Lock before sleep")
                    description: Strings.t("Крышка ноутбука и меню сеанса сначала блокируют экран. Выключи, если это делает другая блокировка.", "Closing the lid or using the session menu locks the screen first. Turn off if another lock does this.")
                }
                SettingRow {
                    title: Strings.t("Заблокировать сейчас", "Lock now")
                    FlatButton {
                        text: Strings.t("Заблокировать", "Lock")
                        onClicked: {
                            root.closeRequested();
                            Session.lock();
                        }
                    }
                }
            }

            // 07 System windows
            Column {
                visible: root.page === "system"
                width: parent.width
                SwitchRow {
                    key: "system.osd"
                    title: Strings.t("Уровень звука и яркости", "Sound and brightness level")
                    description: Strings.t("Полоска внизу экрана после смены. Выключи, если её рисует Noctalia.", "The bar at the bottom of the screen after a change. Turn off if Noctalia draws it.")
                }
                SwitchRow {
                    key: "system.polkit"
                    title: Strings.t("Окно пароля администратора", "Administrator password window")
                    description: Strings.t("Только одна программа может его показывать. Выключи, если им занят Noctalia.", "Only one program can show it. Turn off if Noctalia has it.")
                }
            }

            // 08 Widgets
            Column {
                visible: root.page === "widgets"
                width: parent.width
                SettingRow {
                    title: Strings.t("Виджеты на рабочем столе", "Desktop widgets")
                    description: Strings.t("Лежат под окнами и ничего не закрывают. Перетащи за верхнюю полоску, место запоминается. Новые виджеты можно ставить из маркета плагинов.", "They sit under the windows and cover nothing. Drag by the top strip; the place is remembered. More widgets come from the plugin market.")
                }
                SwitchRow {
                    key: "desktop.enabled"
                    title: Strings.t("Показывать виджеты", "Show widgets")
                    description: Strings.t("Главный выключатель: выкл убирает весь слой виджетов. Или переменная PENROSE_WIDGETS=off.", "Master switch: off removes the whole widget layer. Or set PENROSE_WIDGETS=off.")
                }
                SwitchRow { key: "desktop.clock"; title: Strings.t("Часы и дата", "Clock and date") }
                SwitchRow { key: "desktop.system"; title: Strings.t("Нагрузка: процессор и память", "System load: processor and memory") }
                SwitchRow {
                    key: "desktop.notes"
                    title: Strings.t("Заметка", "Note")
                    description: Strings.t("Нажми внутрь и пиши, Esc выходит из поля. Хранится в ~/.local/share/penrose/notes.txt.", "Click inside and type; Esc leaves the field. Kept in ~/.local/share/penrose/notes.txt.")
                }
                SwitchRow { key: "desktop.media"; title: Strings.t("Плеер", "Player") }
                SwitchRow { key: "desktop.claude"; title: Strings.t("Лимиты Claude", "Claude limits") }
                Repeater {
                    model: Plugins.installed.filter(p => p.type === "desktop")
                    SwitchRow {
                        required property var modelData
                        custom: true
                        current: modelData.enabled
                        onFlipped: value => Plugins.setEnabled(modelData.id, value)
                        title: Plugins.tr(modelData.name)
                        description: Strings.t("Плагин", "Plugin") + " · " + modelData.author
                    }
                }
                SwitchRow {
                    key: "desktop.locked"
                    title: Strings.t("Закрепить виджеты", "Lock the widgets in place")
                    description: Strings.t("Тогда их нельзя случайно сдвинуть.", "So they cannot be dragged by accident.")
                }
                SettingRow {
                    title: Strings.t("Расставить заново", "Arrange again")
                    description: Strings.t("Забыть места: виджеты выстроятся у правого края.", "Forget the places: widgets line up along the right edge.")
                    FlatButton {
                        text: Strings.t("Сбросить места", "Reset places")
                        onClicked: DesktopState.resetAll()
                    }
                }
            }

            // 09 Plugins
            Column {
                visible: root.page === "plugins"
                width: parent.width
                SettingRow {
                    title: Strings.t("Плагины", "Plugins")
                    description: Strings.t("Установленные плагины, их выключатели и свои настройки (например город для погоды). Новые ставятся из маркета.", "Installed plugins, their switches and their own settings (for example the city for weather). Get more from the market.")
                    FlatButton {
                        text: Strings.t("Маркет", "Market")
                        onClicked: {
                            root.closeRequested();
                            Plugins.windowOpen = true;
                        }
                    }
                }
                SettingRow {
                    visible: Plugins.installed.length === 0
                    title: Strings.t("Пока ничего не установлено", "Nothing installed yet")
                    description: Strings.t("Открой маркет, чтобы поставить первый плагин.", "Open the market to install your first plugin.")
                }
                Repeater {
                    model: Plugins.installed

                    Column {
                        id: pcard
                        required property var modelData
                        width: page.width

                        SwitchRow {
                            custom: true
                            current: pcard.modelData.enabled
                            onFlipped: value => Plugins.setEnabled(pcard.modelData.id, value)
                            title: Plugins.tr(pcard.modelData.name) + "  ·  " + (pcard.modelData.type === "bar" ? Strings.t("панель", "bar") : Strings.t("рабочий стол", "desktop"))
                            description: Plugins.tr(pcard.modelData.description)
                        }
                        Repeater {
                            model: pcard.modelData.enabled ? pcard.modelData.settings : []
                            PluginSettingRow {
                                required property var modelData
                                pluginId: pcard.modelData.id
                                def: modelData
                                width: pcard.width - 24
                                x: 24
                            }
                        }
                    }
                }
            }

            // 10 Keys
            Column {
                visible: root.page === "keys"
                width: parent.width
                SettingRow {
                    title: Strings.t("Шпаргалка по клавишам", "Key cheat sheet")
                    description: Strings.t("Нарисованная клавиатура со всеми твоими сочетаниями.", "A drawn keyboard with all your key combinations.")
                    FlatButton {
                        text: Strings.t("Открыть", "Open")
                        onClicked: {
                            root.closeRequested();
                            Quickshell.execDetached(["qs", "-c", "penrose", "ipc", "call", "keys", "toggle"]);
                        }
                    }
                }
                SettingRow {
                    title: Strings.t("Это окно", "This window")
                    description: Strings.t("Открывается из меню на логотипе и командой ниже. Свою клавишу можно добавить в config.kdl Niri.", "Opens from the logo menu and with the command below. Add your own key in Niri's config.kdl.")
                    Text {
                        textFormat: Text.PlainText
                        text: "qs -c penrose ipc call settings toggle"
                        color: Theme.fgVariant
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                    }
                }
            }

            // 11 About
            Column {
                visible: root.page === "about"
                width: parent.width
                SettingRow {
                    title: "Penrose " + SystemInfo.version
                    description: Strings.t("Оболочка для Niri в стиле SIGNALIS.", "A SIGNALIS-style shell for Niri.")
                    FlatButton {
                        text: "GitHub"
                        onClicked: Quickshell.execDetached(["xdg-open", "https://github.com/OlanandaYT-commits/signalis-penrose-rice"])
                    }
                }
                SettingRow {
                    title: Strings.t("Окно первого запуска", "First-run window")
                    description: Strings.t("Язык, цвета и основные клавиши.", "Language, colours and the main keys.")
                    FlatButton {
                        text: Strings.t("Открыть", "Open")
                        onClicked: {
                            root.closeRequested();
                            Settings.welcomeOpen = true;
                        }
                    }
                }
                SettingRow {
                    title: Strings.t("Идеи и ошибки", "Ideas and bugs")
                    description: Strings.t("Открывает форму на GitHub в браузере. Нужен аккаунт GitHub. Данные о компьютере сами не отправляются.", "Opens a form on GitHub in your browser. Needs a GitHub account. Nothing about your computer is sent by itself.")
                    Row {
                        spacing: 8
                        FlatButton {
                            text: Strings.t("Предложить улучшение", "Suggest an improvement")
                            onClicked: Quickshell.execDetached(["xdg-open", "https://github.com/OlanandaYT-commits/signalis-penrose-rice/issues/new?template=" + Strings.t("1-idea-ru.yml", "3-idea-en.yml")])
                        }
                        FlatButton {
                            text: Strings.t("Сообщить об ошибке", "Report a bug")
                            onClicked: Quickshell.execDetached(["xdg-open", "https://github.com/OlanandaYT-commits/signalis-penrose-rice/issues/new?template=" + Strings.t("2-bug-ru.yml", "4-bug-en.yml")])
                        }
                    }
                }
                SettingRow {
                    title: Strings.t("Файл настроек", "Settings file")
                    description: Settings.path
                    FlatButton {
                        text: Strings.t("Открыть папку", "Open folder")
                        onClicked: Quickshell.execDetached(["xdg-open", Settings.dir])
                    }
                }
                SettingRow {
                    title: Strings.t("Вернуть всё как было", "Reset everything")
                    description: Strings.t("Все настройки станут стандартными. Историю буфера это не трогает.", "All settings go back to defaults. Clipboard history is untouched.")
                    ConfirmButton {
                        text: Strings.t("Сбросить", "Reset")
                        onConfirmed: Settings.resetAll()
                    }
                }
            }
        }
    }
}
