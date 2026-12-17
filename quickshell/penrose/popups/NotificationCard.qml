import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services
import qs.ui

// One notification. As a toast (`toast: true`) it is a framed card that
// hides by itself after the app's timeout; in the list it is a flat row.
//   Left click: the app's default action, otherwise hide the toast.
//   Right click or ×: dismiss it for good.
// Urgent ones get the stripe in the warning colour and never time out.
// Nothing fades or slides: cards appear and go at once.
// A toast is a raised Penrose panel with a shadow; a list row is flat with a
// rounded hover face.
Box {
    id: root

    required property var notification
    property bool toast: false

    readonly property bool urgent: Notifications.isUrgent(notification)
    readonly property var defaultAction: Notifications.defaultAction(notification)
    readonly property var buttons: notification
        ? Array.prototype.filter.call(notification.actions, a => a.identifier !== "default" && a.text !== "")
        : []
    readonly property bool hovered: hover.hovered

    // Picture first (avatar, album art), then the app's icon.
    readonly property string picture: {
        const img = notification?.image ?? "";
        if (img === "")
            return "";
        if (img.startsWith("/"))
            return "file://" + img;
        // Local sources only. A notification can name any URL, and loading a
        // web address would tell its sender when and from where it was read.
        return img.startsWith("file:") || img.startsWith("image://") ? img : "";
    }
    readonly property string appIconSource: {
        const icon = notification?.appIcon ?? "";
        if (icon === "")
            return "";
        if (icon.startsWith("/"))
            return "file://" + icon;
        if (icon.startsWith("file:") || icon.startsWith("image://"))
            return icon;
        if (/^[a-z][a-z0-9+.-]*:/i.test(icon))
            return "";   // http:, ftp:, ...: never fetched
        return Quickshell.iconPath(icon, true);
    }

    signal timedOut()

    color: toast ? Theme.panel : (hovered ? Theme.hover : "transparent")
    border: toast ? Theme.borderWidth : 0
    radius: toast ? Theme.radius : Theme.radiusSmall
    bevel: toast ? "raised" : "none"
    shadow: toast
    implicitHeight: content.implicitHeight + (toast ? 24 : 16)

    HoverHandler {
        id: hover
    }

    // Toasts wait while the pointer rests on them.
    Timer {
        running: root.toast && !root.urgent && !root.hovered
        interval: {
            const t = root.notification?.expireTimeout ?? 0;
            return t > 0 ? Math.max(2000, Math.min(t * 1000, 30000)) : 6000;
        }
        onTriggered: root.timedOut()
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.defaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                Notifications.dismiss(root.notification);
            else if (root.defaultAction)
                Notifications.invoke(root.notification, root.defaultAction);
            else if (root.toast)
                Notifications.hideToast(root.notification);
        }
    }

    // Thin rule between rows in the list.
    Rectangle {
        visible: !root.toast && !root.hovered
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        height: Theme.borderWidth
        color: Theme.hover
    }

    Stepped {
        visible: root.urgent
        x: Theme.pixel ? Theme.px * 2 : 5
        y: 10
        width: Theme.pixel ? Theme.px * 2 : 3
        height: parent.height - 20
        radius: 1.5
        step: 0
        color: Theme.error
    }

    Row {
        id: content
        x: 16
        y: root.toast ? 12 : 8
        width: root.width - 32
        spacing: 12

        Item {
            id: iconBox
            visible: root.picture !== "" || root.appIconSource !== ""
            width: 32
            height: 32

            Image {
                visible: root.picture !== ""
                anchors.fill: parent
                source: root.picture
                sourceSize.width: 64
                sourceSize.height: 64
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }

            IconImage {
                visible: root.picture === "" && root.appIconSource !== ""
                anchors.centerIn: parent
                implicitSize: 24
                source: root.picture === "" ? root.appIconSource : ""
                // Tinted like the launcher, so colourful app icons do not break the palette.
                layer.enabled: true
                layer.effect: MultiEffect {
                    colorization: 1.0
                    colorizationColor: Theme.fgVariant
                }
            }
        }

        Column {
            width: content.width - (iconBox.visible ? iconBox.width + content.spacing : 0)
            spacing: 3

            Item {
                width: parent.width
                height: appName.implicitHeight

                Text {
                    id: appName
                    anchors.left: parent.left
                    anchors.right: when.left
                    anchors.rightMargin: 8
                    text: root.notification?.appName || Strings.t("Уведомление", "Notification")
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: Theme.fontSizeSmall
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }

                Text {
                    textFormat: Text.PlainText
                    id: when
                    anchors.right: close.left
                    anchors.rightMargin: 10
                    readonly property var at: Notifications.arrivedAt(root.notification)
                    text: at ? Qt.formatTime(at, "HH:mm") : ""
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: Theme.fontSizeSmall
                    font.features: { "tnum": 1 }
                }

                Text {
                    textFormat: Text.PlainText
                    id: close
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "×"
                    color: closeMouse.containsMouse ? Theme.fg : Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 16

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Notifications.dismiss(root.notification)
                    }
                }
            }

            Text {
                width: parent.width
                visible: text !== ""
                text: root.notification?.summary ?? ""
                color: Theme.fg
                font.family: Theme.fontSans
                font.pixelSize: 14
                font.weight: Font.DemiBold
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }

            Text {
                width: parent.width
                visible: text !== ""
                text: root.notification?.body ?? ""
                color: Theme.fgVariant
                font.family: Theme.fontSans
                font.pixelSize: Theme.fontSize
                wrapMode: Text.Wrap
                maximumLineCount: root.toast ? 4 : 3
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }

            Item {
                visible: root.buttons.length > 0
                width: 1
                height: 4
            }

            Flow {
                visible: root.buttons.length > 0
                width: parent.width
                spacing: 6

                Repeater {
                    model: root.buttons

                    FlatButton {
                        required property var modelData
                        implicitHeight: 28
                        text: modelData.text
                        onClicked: Notifications.invoke(root.notification, modelData)
                    }
                }
            }
        }
    }
}
