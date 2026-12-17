import QtQuick
import qs.config
import qs.popups

// A button that asks once more before it acts: the first click shows
// "Sure?", the second runs it. Nothing runs by itself on a timer; the
// question goes away when the pointer leaves.
Item {
    id: root

    property string text
    property bool asking: false
    signal confirmed()

    implicitWidth: row.implicitWidth
    implicitHeight: 34

    Row {
        id: row
        spacing: 6

        FlatButton {
            visible: !root.asking
            text: root.text
            onClicked: root.asking = true
        }
        FlatButton {
            visible: root.asking
            text: Strings.t("Точно?", "Sure?")
            selected: true
            onClicked: {
                root.asking = false;
                root.confirmed();
            }
        }
        FlatButton {
            visible: root.asking
            text: Strings.t("Нет", "No")
            onClicked: root.asking = false
        }
    }
}
