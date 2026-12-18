import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.ui

// A text note kept in ~/.local/share/penrose/notes.txt. Click inside to type;
// it saves by itself half a second after the last key. Plain text only.
Box {
    id: root
    width: 260
    height: 150
    implicitWidth: 260
    implicitHeight: 150
    color: Theme.well
    bevel: "sunken"
    radius: Theme.radiusSmall

    readonly property string path: {
        const xdg = Quickshell.env("XDG_DATA_HOME");
        return (xdg ? xdg : Quickshell.env("HOME") + "/.local/share") + "/penrose/notes.txt";
    }
    property bool ready: false

    FileView {
        id: file
        path: root.path
        printErrors: false
        onLoaded: {
            edit.text = text();
            root.ready = true;
        }
        onLoadFailed: root.ready = true
    }
    Process {
        id: mk
        command: ["mkdir", "-p", root.path.replace(/\/[^/]*$/, "")]
        running: true
    }

    Flickable {
        anchors.fill: parent
        anchors.margins: 8
        clip: true
        contentWidth: width
        contentHeight: edit.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        TextEdit {
            id: edit
            width: parent.width
            height: Math.max(implicitHeight, 134)
            wrapMode: TextEdit.Wrap
            textFormat: TextEdit.PlainText
            color: Theme.fg
            selectionColor: Theme.primary
            selectedTextColor: Theme.fgOnPrimary
            font.family: Theme.fontSans
            font.pixelSize: 14
            cursorDelegate: Item {}
            onTextChanged: if (root.ready) save.restart()
            Keys.onEscapePressed: focus = false

            // A static bar instead of the blinking cursor.
            Rectangle {
                visible: edit.activeFocus
                x: edit.cursorRectangle.x
                y: edit.cursorRectangle.y
                width: 2
                height: edit.cursorRectangle.height
                color: Theme.primary
            }
        }
    }
    Text {
        visible: edit.text === "" && !edit.activeFocus
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: 8
        textFormat: Text.PlainText
        text: Strings.t("Нажми и пиши заметку", "Click and type a note")
        color: Theme.textMuted
        font.family: Theme.fontSans
        font.pixelSize: 14
    }
    Timer {
        id: save
        interval: 500
        onTriggered: file.setText(edit.text)
    }
}
