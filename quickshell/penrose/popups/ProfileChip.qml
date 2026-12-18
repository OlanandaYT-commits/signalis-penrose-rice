import QtQuick
import qs.config
import qs.services

// One colour profile as a small card in its own colours: name, optional
// mood line and four colour dots. The current one has a 3 px stripe in the
// accent colour of the profile (red marks "current") and a bolder name.
Rectangle {
    id: root

    required property string profileId
    property bool showMood: false
    readonly property var colors: Profiles.table[profileId]
    readonly property bool current: Theme.profile === profileId
    signal clicked()

    implicitHeight: showMood ? 52 : 36
    implicitWidth: 150
    color: colors.bg
    border.width: current ? 2 : Theme.borderWidth
    border.color: current ? Theme.primary : (mouse.containsMouse ? Theme.fg : Theme.outline)

    Rectangle {
        visible: root.current
        width: Theme.selectedStripe
        height: parent.height
        color: root.colors.accent
    }

    Column {
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.right: dots.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            textFormat: Text.PlainText
            width: parent.width
            elide: Text.ElideRight
            text: Theme.profileName(root.profileId)
            color: root.colors.fg
            font.family: Theme.fontSans
            font.pixelSize: 13
            font.weight: root.current ? Font.DemiBold : Font.Normal
        }
        Text {
            textFormat: Text.PlainText
            visible: root.showMood
            width: parent.width
            elide: Text.ElideRight
            text: Theme.profileMood(root.profileId)
            color: root.colors.muted
            font.family: Theme.fontSans
            font.pixelSize: 11
        }
    }

    Row {
        id: dots
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Repeater {
            model: [root.colors.accent, root.colors.fg, root.colors.secondary, root.colors.tertiary]

            Rectangle {
                required property string modelData
                width: 8
                height: 8
                color: modelData
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
