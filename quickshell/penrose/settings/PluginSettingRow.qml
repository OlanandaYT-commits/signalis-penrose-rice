import QtQuick
import qs.config
import qs.services
import qs.popups

// One setting that a plugin declared in plugin.json ("settings"). The value is
// kept by Plugins in ~/.config/penrose/plugin-settings.json and pushed to the
// plugin live. Types: text (Enter saves), switch, choice, number.
SettingRow {
    id: root

    required property string pluginId
    required property var def

    readonly property var values: Plugins.settingsOf(pluginId)
    readonly property var current: values[def.key]

    title: Plugins.tr(def.label)
    description: def.description ? Plugins.tr(def.description) : ""

    // text
    Rectangle {
        visible: root.def.type === "text"
        width: 220
        height: 34
        color: Theme.panel
        border.width: Theme.borderWidth
        border.color: input.activeFocus ? Theme.primary : Theme.outline

        TextInput {
            id: input
            anchors.fill: parent
            anchors.margins: 8
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: Theme.fg
            font.family: Theme.fontMono
            font.pixelSize: 13
            maximumLength: 80
            selectByMouse: true
            // A still caret: nothing in Penrose blinks.
            cursorDelegate: Item {}
            text: root.current
            onAccepted: Plugins.setSetting(root.pluginId, root.def.key, text)
            onEditingFinished: Plugins.setSetting(root.pluginId, root.def.key, text)
            Keys.onEscapePressed: event => { text = root.current; event.accepted = false; }

            Rectangle {
                visible: input.activeFocus
                x: input.cursorRectangle.x
                y: input.cursorRectangle.y
                width: 2
                height: input.cursorRectangle.height
                color: Theme.primary
            }
            Text {
                textFormat: Text.PlainText
                visible: input.text === "" && !input.activeFocus
                text: root.def.placeholder || ""
                color: Theme.textMuted
                font: input.font
            }
        }
    }

    // switch
    ToggleSwitch {
        visible: root.def.type === "switch"
        checked: root.current === true
        onToggled: value => Plugins.setSetting(root.pluginId, root.def.key, value)
    }

    // choice
    Row {
        visible: root.def.type === "choice"
        spacing: 6
        Repeater {
            model: root.def.type === "choice" ? root.def.options : []
            FlatButton {
                required property var modelData
                text: Plugins.tr(modelData.label)
                selected: root.current === modelData.value
                onClicked: Plugins.setSetting(root.pluginId, root.def.key, modelData.value)
            }
        }
    }

    // number
    Row {
        visible: root.def.type === "number"
        spacing: 6
        FlatButton {
            text: "−"
            width: 34
            onClicked: Plugins.setSetting(root.pluginId, root.def.key, root.current - root.def.step)
        }
        Text {
            textFormat: Text.PlainText
            width: 70
            height: 34
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: String(root.current)
            color: Theme.fg
            font.family: Theme.fontSans
            font.pixelSize: 13
        }
        FlatButton {
            text: "+"
            width: 34
            onClicked: Plugins.setSetting(root.pluginId, root.def.key, root.current + root.def.step)
        }
    }
}
