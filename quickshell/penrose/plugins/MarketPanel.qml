import QtQuick
import qs.config
import qs.services
import qs.ui

// Plugin market and the list of installed plugins.
Rectangle {
    id: root

    signal closeRequested()

    property string tab: "market"

    color: Theme.surface
    focus: true
    Component.onCompleted: {
        forceActiveFocus();
        Plugins.reload();
        Plugins.loadCatalog();
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            root.closeRequested();
            event.accepted = true;
        }
    }

    Column {
        id: head
        x: 24
        y: 20
        width: root.width - 48
        spacing: 12

        Row {
            spacing: 14
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: Strings.t("Плагины", "Plugins")
                color: Theme.fg
                font.family: Theme.displayFont(text)
                font.pixelSize: 22
            }
            Segmented {
                anchors.verticalCenter: parent.verticalCenter
                compact: true
                current: root.tab
                model: [["market", Strings.t("Маркет", "Market")],
                        ["installed", Strings.t("Установленные", "Installed") + " (" + Plugins.installed.length + ")"]]
                onPicked: value => root.tab = value
            }
        }
        Text {
            textFormat: Text.PlainText
            width: parent.width
            wrapMode: Text.Wrap
            text: Strings.t("Плагин — это код: после установки он работает с вашими правами. Ставьте только то, чему доверяете: автор и источник указаны у каждого, версия закреплена и проверяется по хэшу.",
                            "A plugin is code: once installed it runs with your rights. Install only what you trust: author and source are shown for each, the version is pinned and checked by hash.")
            color: Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: 12
        }
        Text {
            visible: Plugins.error !== ""
            textFormat: Text.PlainText
            width: parent.width
            wrapMode: Text.Wrap
            text: Strings.t("Не получилось: ", "Failed: ") + Plugins.error
            color: Theme.error
            font.family: Theme.fontSans
            font.pixelSize: 13
        }
    }

    Flickable {
        anchors.top: head.bottom
        anchors.topMargin: 14
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        contentHeight: list.implicitHeight + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: list
            width: parent.width
            spacing: 10

            Text {
                visible: root.tab === "market" && Plugins.catalogLoading && Plugins.catalog.length === 0
                textFormat: Text.PlainText
                text: Strings.t("Загрузка списка…", "Loading the list…")
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: 13
            }
            Text {
                visible: root.tab === "market" && Plugins.catalogError !== ""
                textFormat: Text.PlainText
                width: parent.width
                wrapMode: Text.Wrap
                text: Strings.t("Список не загрузился (показан последний сохранённый): ", "The list did not load (showing the last saved): ") + Plugins.catalogError
                color: Theme.tertiary
                font.family: Theme.fontSans
                font.pixelSize: 12
            }
            Text {
                visible: root.tab === "market" && !Plugins.catalogLoading && Plugins.catalog.length === 0 && Plugins.catalogError === ""
                textFormat: Text.PlainText
                text: Strings.t("В маркете пока пусто", "The market is empty so far")
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: 13
            }
            Text {
                visible: root.tab === "installed" && Plugins.installed.length === 0
                textFormat: Text.PlainText
                width: parent.width
                wrapMode: Text.Wrap
                text: Strings.t("Ничего не установлено. Свой плагин из папки: penrose-plugin install-local ПАПКА", "Nothing installed. Your own plugin from a folder: penrose-plugin install-local FOLDER")
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: 13
            }

            // ---- market
            Repeater {
                model: root.tab === "market" ? Plugins.catalog : []

                PluginCard {
                    required property var modelData
                    width: list.width
                    info: modelData
                    note: modelData.update ? Strings.t("Есть новая версия (стоит " + modelData.installedVersion + ")", "A new version is available (installed " + modelData.installedVersion + ")") : ""
                    Button {
                        compact: true
                        accent: !modelData.installed || modelData.update
                        enabled: Plugins.busyId === ""
                        visible: !modelData.installed || modelData.update
                        text: Plugins.busyId === modelData.id ? Strings.t("Ставлю…", "Installing…")
                              : modelData.update ? Strings.t("Обновить", "Update") : Strings.t("Установить", "Install")
                        onClicked: Plugins.install(modelData.id)
                    }
                    Text {
                        visible: modelData.installed && !modelData.update
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: Strings.t("Установлен", "Installed")
                        color: Theme.fgVariant
                        font.family: Theme.fontSans
                        font.pixelSize: 13
                    }
                }
            }

            // ---- installed
            Repeater {
                model: root.tab === "installed" ? Plugins.installed : []

                PluginCard {
                    required property var modelData
                    width: list.width
                    info: modelData
                    Button {
                        compact: true
                        selected: modelData.enabled
                        text: modelData.enabled ? Strings.t("Включён", "On") : Strings.t("Выключен", "Off")
                        onClicked: Plugins.setEnabled(modelData.id, !modelData.enabled)
                    }
                    Button {
                        compact: true
                        enabled: Plugins.busyId === ""
                        text: Strings.t("Удалить", "Remove")
                        onClicked: Plugins.remove(modelData.id)
                    }
                }
            }
        }
    }
}
