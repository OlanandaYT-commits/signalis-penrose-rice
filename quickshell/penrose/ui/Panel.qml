import QtQuick
import qs.config

// A floating panel with a title strip: the tribar, a title, an optional note
// on the right, a hairline under the strip. Content goes below the strip
// (its top is `contentY`). Red is not used here: it marks only what is
// current or selected inside the panel.
Box {
    id: root

    property string title
    property string note
    property bool strip: title !== ""
    property int stripHeight: 40
    readonly property int contentY: strip ? stripHeight + border : border
    // Extra items on the right of the strip, before the note.
    property alias stripTools: tools.data

    color: Theme.panel
    bevel: "raised"
    shadow: true

    Item {
        visible: root.strip
        x: root.border
        y: root.border
        width: root.width - 2 * root.border
        height: root.stripHeight

        Stepped {
            width: parent.width
            height: parent.height
            radius: root._innerRadius
            color: Theme.strip
        }
        Rectangle {
            y: parent.height / 2
            width: parent.width
            height: parent.height / 2
            color: Theme.strip
        }
        Rectangle {
            y: parent.height - 1
            width: parent.width
            height: 1
            color: Theme.divider
        }
        // the lip again, over the strip
        Rectangle {
            visible: !Theme.pixel
            x: root._innerRadius * 0.6
            width: parent.width - 2 * x
            height: 1
            color: Theme.lip
        }

        Image {
            id: logo
            x: 15
            anchors.verticalCenter: parent.verticalCenter
            source: Qt.resolvedUrl("../assets/penrose-logo.svg")
            sourceSize.height: 20
            height: 20
            width: 17
            smooth: !Theme.pixel
            opacity: 0.9
        }
        Text {
            textFormat: Text.PlainText
            id: heading
            anchors.left: logo.right
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -1
            text: root.title
            color: Theme.fg
            font.family: Theme.fontSans
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Item {
                id: tools
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: childrenRect.width
                implicitHeight: childrenRect.height
                width: implicitWidth
                height: implicitHeight
            }
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                visible: root.note !== ""
                text: root.note
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: 12
            }
        }
    }
}
