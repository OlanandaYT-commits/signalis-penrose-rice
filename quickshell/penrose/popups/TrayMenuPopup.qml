import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services

// A tray item's menu drawn as a Penrose card. Submenus open in place with
// a "Back" row; checkboxes and radio items show a square mark.
Card {
    id: root

    required property var item
    property var stack: []
    readonly property var menuHandle: stack.length > 0 ? stack[stack.length - 1] : item?.menu ?? null

    title: item?.tooltipTitle || item?.title || item?.id || ""
    width: 300

    QsMenuOpener {
        id: opener
        menu: root.menuHandle
    }

    Column {
        width: parent.width
        spacing: 0

        // Back row inside a submenu.
        Rectangle {
            visible: root.stack.length > 0
            width: parent.width
            height: 30
            color: backMouse.containsMouse ? Theme.hover : "transparent"

            PopupText {
                anchors.verticalCenter: parent.verticalCenter
                x: 8
                text: "‹  " + Strings.back
                color: Theme.fgVariant
            }

            MouseArea {
                id: backMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.stack = root.stack.slice(0, -1)
            }
        }

        Repeater {
            model: opener.children

            Item {
                id: entryItem
                required property QsMenuEntry modelData
                width: parent.width
                height: modelData.isSeparator ? 9 : 30

                Rectangle {
                    visible: entryItem.modelData.isSeparator
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 1
                    color: Theme.outline
                }

                Rectangle {
                    visible: !entryItem.modelData.isSeparator
                    anchors.fill: parent
                    color: rowMouse.containsMouse && entryItem.modelData.enabled ? Theme.hover : "transparent"
                }

                // Check mark for checkbox / radio entries.
                Rectangle {
                    id: mark
                    visible: !entryItem.modelData.isSeparator && entryItem.modelData.buttonType !== QsMenuButtonType.None
                    anchors.verticalCenter: parent.verticalCenter
                    x: 8
                    width: 10
                    height: 10
                    color: entryItem.modelData.checkState === Qt.Checked ? Theme.primary : "transparent"
                    border.width: 1
                    border.color: entryItem.modelData.checkState === Qt.Checked ? Theme.primary : Theme.fgVariant
                }

                IconImage {
                    id: entryIcon
                    // App menu icons are often missing from the icon theme and draw as
                    // a magenta checkerboard; Penrose menus are text only.
                    visible: false
                    anchors.verticalCenter: parent.verticalCenter
                    x: mark.visible ? 26 : 8
                    implicitSize: 16
                    source: entryItem.modelData.icon
                }

                PopupText {
                    visible: !entryItem.modelData.isSeparator
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: entryIcon.visible ? entryIcon.right : (mark.visible ? mark.right : parent.left)
                    anchors.leftMargin: entryIcon.visible || mark.visible ? 8 : 8
                    anchors.right: arrow.left
                    anchors.rightMargin: 6
                    // Menus use "_" for mnemonics; drop it.
                    text: entryItem.modelData.text.replace(/_([^_])/g, "$1")
                    color: entryItem.modelData.enabled ? Theme.fg : Theme.textMuted
                }

                PopupText {
                    id: arrow
                    visible: !entryItem.modelData.isSeparator && entryItem.modelData.hasChildren
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    width: visible ? implicitWidth : 0
                    text: "›"
                    color: Theme.fgVariant
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    enabled: !entryItem.modelData.isSeparator && entryItem.modelData.enabled
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const e = entryItem.modelData;
                        if (e.hasChildren) {
                            root.stack = root.stack.concat([e]);
                        } else {
                            e.triggered();
                            Popups.close();
                        }
                    }
                }
            }
        }
    }
}
