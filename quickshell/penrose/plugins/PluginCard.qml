import QtQuick
import qs.config
import qs.services
import qs.ui

// One plugin in a list: name, version, who made it, what it may do, where it
// comes from, and the buttons (put as children of `actions`).
Box {
    id: root

    property var info                 // manifest-like object
    property string note: ""          // status line under the text
    default property alias actions: actionRow.data

    readonly property var permLabels: ({
        "run-commands": Strings.t("запускает команды", "runs commands"),
        "network": Strings.t("выходит в сеть", "uses the network"),
        "files": Strings.t("читает файлы", "reads files")
    })

    color: Theme.panel
    bevel: "raised"
    radius: Theme.radiusSmall
    implicitHeight: col.implicitHeight + 28

    Column {
        id: col
        x: 16
        y: 14
        width: root.width - 32
        spacing: 6

        Row {
            spacing: 10
            Text {
                textFormat: Text.PlainText
                text: Plugins.tr(root.info.name)
                color: Theme.fg
                font.family: Theme.fontSans
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }
            Text {
                textFormat: Text.PlainText
                anchors.baseline: parent.children[0].baseline
                text: "v" + root.info.version + " · " + (root.info.type === "bar" ? Strings.t("панель", "bar") : Strings.t("рабочий стол", "desktop"))
                color: Theme.textMuted
                font.family: Theme.fontMono
                font.pixelSize: 11
            }
        }
        Text {
            textFormat: Text.PlainText
            width: parent.width
            wrapMode: Text.Wrap
            text: Plugins.tr(root.info.description)
            color: Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: 13
        }
        Text {
            textFormat: Text.PlainText
            width: parent.width
            wrapMode: Text.Wrap
            text: Strings.t("Автор: ", "Author: ") + root.info.author
                  + (root.info.repo ? "  ·  " + Strings.t("источник: ", "source: ") + "github.com/" + root.info.repo
                                      + (root.info.commit ? " @" + root.info.commit.substring(0, 7) : "")
                                    : "  ·  " + Strings.t("источник: своя папка", "source: local folder"))
            color: Theme.textMuted
            font.family: Theme.fontMono
            font.pixelSize: 11
        }
        Text {
            textFormat: Text.PlainText
            width: parent.width
            wrapMode: Text.Wrap
            text: Strings.t("Права: ", "Rights: ")
                  + (root.info.permissions.length === 0 ? Strings.t("никаких, только рисует", "none, only draws")
                     : root.info.permissions.map(p => root.permLabels[p] ?? p).join(", "))
            color: root.info.permissions.length === 0 ? Theme.fgVariant : Theme.tertiary
            font.family: Theme.fontSans
            font.pixelSize: 12
        }
        Text {
            visible: root.note !== ""
            textFormat: Text.PlainText
            width: parent.width
            wrapMode: Text.Wrap
            text: root.note
            color: Theme.fgVariant
            font.family: Theme.fontSans
            font.pixelSize: 12
        }
        Row {
            id: actionRow
            spacing: 8
            topPadding: 4
        }
    }
}
