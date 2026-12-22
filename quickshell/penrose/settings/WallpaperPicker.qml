import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.popups
import qs.ui

// Wallpaper choice: built-in styles (drawn in the colours of the current
// profile) and the user's own pictures. Pick where it goes (all screens, one
// monitor, the lock screen), then click a tile.
Column {
    id: root

    spacing: 10

    // "" every screen, "@lock" the lock screen, else a monitor name.
    property string target: ""
    readonly property var screenNames: Quickshell.screens.map(s => s.name)
    // A monitor that is unplugged while chosen falls back to all screens.
    onScreenNamesChanged: if (target !== "" && target !== "@lock" && screenNames.indexOf(target) < 0) target = ""

    readonly property bool monitorTarget: target !== "" && target !== "@lock"
    // What is chosen for the target now; "" = a monitor that follows the rest.
    readonly property string chosen: target === "" ? Wallpapers.commonChoice
        : target === "@lock" ? Wallpapers.lockChoice
        : (Wallpapers.outputs[target] ?? "")
    readonly property var overridden: screenNames.filter(n => (Wallpapers.outputs[n] ?? "") !== "")

    component Tile: Rectangle {
        id: tile
        property alias source: img.source
        property string label
        property bool current: false
        property bool removable: false
        signal clicked()
        signal removeRequested()

        width: 140
        height: 106
        color: Theme.surface
        border.width: current ? 2 : Theme.borderWidth
        border.color: current ? Theme.primary : (mouse.containsMouse ? Theme.fg : Theme.outline)

        Image {
            id: img
            x: 4
            y: 4
            width: parent.width - 8
            height: 74
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 280
            cache: false
        }
        Text {
            textFormat: Text.PlainText
            x: 8
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            width: parent.width - 16 - (tile.removable ? 20 : 0)
            elide: Text.ElideRight
            text: tile.label
            color: tile.current ? Theme.fg : Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: 12
            font.weight: tile.current ? Font.DemiBold : Font.Normal
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.clicked()
        }
        // Removing sits on its own small square so a click on the tile never deletes.
        Rectangle {
            visible: tile.removable
            width: 20
            height: 20
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            color: removeMouse.containsMouse ? Theme.hover : "transparent"
            Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: "×"
                color: Theme.fgVariant
                font.family: Theme.fontSans
                font.pixelSize: 15
            }
            MouseArea {
                id: removeMouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: tile.removeRequested()
            }
        }
    }

    Text {
        textFormat: Text.PlainText
        width: parent.width
        wrapMode: Text.Wrap
        text: Strings.t("Встроенные обои рисуются в цветах текущего профиля и меняются вместе с ним.", "Built-in wallpapers are drawn in the colours of the current profile and change with it.")
        color: Theme.fgVariant
        font.family: Theme.fontSans
        font.pixelSize: 12
    }

    Segmented {
        model: [["", Strings.t("Все экраны", "All screens")]]
            .concat(root.screenNames.length > 1 || root.overridden.length > 0 ? root.screenNames.map(n => [n, n]) : [])
            .concat([["@lock", Strings.t("Блокировка", "Lock screen")]])
        current: root.target
        compact: true
        textSize: 12
        onPicked: value => root.target = value
    }

    Row {
        spacing: 6
        visible: root.target === "" && root.overridden.length > 0
        Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            text: Strings.t("Своя картинка у: ", "Own picture on: ") + root.overridden.join(", ")
            color: Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: 12
        }
        FlatButton {
            text: Strings.t("Везде одинаково", "Same everywhere")
            onClicked: Settings.set("wallpaper.outputs", ({}))
        }
    }

    Row {
        spacing: 6
        visible: root.target !== ""
        FlatButton {
            text: root.target === "@lock" ? Strings.t("Как на рабочем столе", "Same as the desktop")
                                          : Strings.t("Как на всех экранах", "Same as all screens")
            selected: root.chosen === (root.target === "@lock" ? "desktop" : "")
            onClicked: Wallpapers.choose(root.target, root.target === "@lock" ? "desktop" : "")
        }
    }

    Flow {
        width: parent.width
        spacing: 8

        Repeater {
            model: Wallpapers.styles

            Tile {
                required property var modelData
                source: Wallpapers.builtinUrl(modelData.id, Theme.profile, "")
                label: Strings.t(modelData.ru, modelData.en)
                current: root.chosen === modelData.id
                onClicked: Wallpapers.choose(root.target, modelData.id)
            }
        }
    }

    Text {
        textFormat: Text.PlainText
        width: parent.width
        wrapMode: Text.Wrap
        text: Strings.t("Свои картинки (остаются на этом компьютере)", "Your pictures (they stay on this computer)")
        color: Theme.fg
        font.family: Theme.fontSans
        font.pixelSize: 13
        font.weight: Font.DemiBold
    }

    Flow {
        width: parent.width
        spacing: 8

        Repeater {
            model: Wallpapers.userFiles

            Tile {
                required property string fileName
                required property string filePath
                source: "file://" + encodeURI(filePath)
                label: fileName
                removable: true
                current: root.chosen === "custom:" + filePath
                onClicked: Wallpapers.choose(root.target, "custom:" + filePath)
                onRemoveRequested: Wallpapers.removePicture(filePath)
            }
        }
    }

    Row {
        spacing: 6
        FlatButton {
            text: Strings.t("Добавить картинку…", "Add a picture…")
            onClicked: Wallpapers.addPicture(root.target)
        }
        FlatButton {
            text: Strings.t("Открыть папку", "Open folder")
            onClicked: Wallpapers.openFolder()
        }
    }
    Text {
        textFormat: Text.PlainText
        width: parent.width
        wrapMode: Text.Wrap
        visible: Wallpapers.userFiles.count === 0
        text: Strings.t("Пока пусто. Кнопка «Добавить» открывает окно выбора файла (нужен zenity, kdialog или yad); без них положи картинки в папку сам.", "Empty for now. “Add” opens a file dialog (needs zenity, kdialog or yad); without one, drop pictures into the folder yourself.")
        color: Theme.fgVariant
        font.family: Theme.fontSans
        font.pixelSize: 12
    }

    CatalogList {
        width: parent.width
        target: root.target
    }
}
