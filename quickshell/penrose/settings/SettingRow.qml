import QtQuick
import qs.config
import qs.services

// One line of the settings window: title and a short explanation on the
// left, the control on the right. Put the control inside as a child.
// `key` is the settings key; when an old PENROSE_* variable holds it the row
// is locked and says so.
Item {
    id: root

    property string key: ""
    property string title
    property string description
    // The setting is stored but nothing in the shell reads it yet.
    property bool pending: false
    readonly property string lockedBy: root.key !== "" ? Settings.overrideName(root.key) : ""
    readonly property bool locked: lockedBy !== ""
    default property alias control: slot.data

    width: parent ? parent.width : 400
    implicitHeight: Math.max(labels.implicitHeight, slot.childrenRect.height) + 20

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Theme.borderWidth
        color: Theme.hover
    }

    Column {
        id: labels
        anchors.left: parent.left
        anchors.right: slot.left
        anchors.rightMargin: 20
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Row {
            spacing: 8
            Text {
                textFormat: Text.PlainText
                text: root.title
                color: Theme.fg
                font.family: Theme.fontSans
                font.pixelSize: 14
            }
            Text {
                textFormat: Text.PlainText
                visible: root.pending
                text: Strings.t("скоро", "soon")
                color: Theme.textMuted
                font.family: Theme.fontMono
                font.pixelSize: 11
            }
        }
        Text {
            textFormat: Text.PlainText
            visible: text !== ""
            width: parent.width
            wrapMode: Text.WordWrap
            text: root.description
            color: Theme.textMuted
            font.family: Theme.fontSans
            font.pixelSize: 12
        }
        Text {
            textFormat: Text.PlainText
            visible: root.locked
            width: parent.width
            wrapMode: Text.WordWrap
            text: Strings.t("Задано переменной ", "Set by the variable ") + root.lockedBy + Strings.t(" — она главнее этого окна.", ", which wins over this window.")
            color: Theme.tertiary
            font.family: Theme.fontMono
            font.pixelSize: 11
        }
    }

    Item {
        id: slot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }
}
