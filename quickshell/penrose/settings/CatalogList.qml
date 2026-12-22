import QtQuick
import qs.config
import qs.services
import qs.popups

// Signalis pictures from the internet. Closed until asked for; a row either
// downloads the picture from its original address and sets it, or opens the
// author's page.
Column {
    id: root

    property string target: ""
    property bool open: false

    spacing: 8

    FlatButton {
        text: root.open ? Strings.t("Скрыть картинки Signalis", "Hide Signalis pictures")
                        : Strings.t("Картинки Signalis из интернета…", "Signalis pictures from the internet…")
        onClicked: root.open = !root.open
    }

    Text {
        textFormat: Text.PlainText
        width: parent.width
        wrapMode: Text.Wrap
        visible: root.open
        text: Strings.t("Картинки не входят в Penrose и принадлежат авторам: ставь их только себе. Пока не нажмёшь кнопку, ничего не скачивается. Если автор не даёт прямую ссылку, откроется его страница: сохрани картинку там и добавь кнопкой «Добавить картинку».",
                        "These pictures are not part of Penrose and belong to their authors: use them for yourself. Nothing is downloaded until you press a button. Without a direct link the author's page opens: save the picture there and add it with “Add a picture”.")
        color: Theme.fgVariant
        font.family: Theme.fontSans
        font.pixelSize: 12
    }

    Repeater {
        model: root.open ? WallpaperCatalog.items : []

        Item {
            id: row
            required property var modelData
            readonly property bool direct: modelData.download !== ""
            readonly property bool busy: WallpaperCatalog.busyId === modelData.id
            readonly property bool failed: WallpaperCatalog.failedId === modelData.id

            width: root.width
            height: 40

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - buttons.width - 12
                Text {
                    textFormat: Text.PlainText
                    width: parent.width
                    elide: Text.ElideRight
                    text: Strings.t(row.modelData.title.ru, row.modelData.title.en)
                    color: Theme.fg
                    font.family: Theme.fontSans
                    font.pixelSize: 13
                }
                Text {
                    textFormat: Text.PlainText
                    width: parent.width
                    elide: Text.ElideRight
                    text: row.failed
                        ? Strings.t("Не скачалось. Проверь интернет или открой страницу.", "Download failed. Check the network or open the page.")
                        : row.modelData.author + ", "
                          + (row.modelData.kind === "official" ? Strings.t("официальное", "official") : Strings.t("фан-арт", "fan art"))
                          + (row.modelData.width && row.modelData.height ? ", " + row.modelData.width + "×" + row.modelData.height : "")
                    color: row.failed ? Theme.fg : Theme.fgVariant
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                }
            }

            Row {
                id: buttons
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                FlatButton {
                    compact: true
                    textSize: 12
                    visible: row.direct
                    enabled: WallpaperCatalog.busyId === ""
                    text: row.busy ? Strings.t("Скачиваю…", "Downloading…") : Strings.t("Скачать и поставить", "Download and use")
                    onClicked: WallpaperCatalog.get(row.modelData.id, root.target)
                }
                FlatButton {
                    compact: true
                    textSize: 12
                    text: Strings.t("Страница", "Page")
                    onClicked: WallpaperCatalog.openPage(row.modelData.page)
                }
            }
        }
    }
}
