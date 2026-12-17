import QtQuick
import Quickshell
import qs.config
import qs.services

// Month calendar from the clock. Today is marked twice: bold and a red
// underline. Buttons move a month back and forth; "Today" comes back.
Card {
    id: root

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property date today: clock.date
    // First day of the month on show.
    property date shown: new Date(today.getFullYear(), today.getMonth(), 1)
    // Qt: 0 = Sunday ... 6 = Saturday; the locale decides the first column.
    readonly property int firstDay: (Strings.locale.firstDayOfWeek ?? 1) % 7
    readonly property int offset: (shown.getDay() - firstDay + 7) % 7
    readonly property int daysInMonth: new Date(shown.getFullYear(), shown.getMonth() + 1, 0).getDate()
    readonly property int rows: Math.ceil((offset + daysInMonth) / 7)
    readonly property bool isThisMonth: shown.getFullYear() === today.getFullYear() && shown.getMonth() === today.getMonth()

    function monthTitle() {
        const name = Strings.locale.standaloneMonthName(shown.getMonth(), Locale.LongFormat);
        return name.charAt(0).toUpperCase() + name.slice(1) + " " + shown.getFullYear();
    }

    function move(delta) {
        root.shown = new Date(shown.getFullYear(), shown.getMonth() + delta, 1);
    }

    title: monthTitle()
    note: Qt.formatDate(today, "d.MM.yyyy")
    width: 320

    Row {
        id: nav
        width: parent.width
        spacing: 6

        FlatButton {
            width: 44
            text: "‹"
            onClicked: root.move(-1)
        }
        FlatButton {
            width: nav.width - 44 * 2 - nav.spacing * 2
            text: Strings.t("Сегодня", "Today")
            enabled: !root.isThisMonth
            opacity: enabled ? 1 : 0.5
            onClicked: root.shown = new Date(root.today.getFullYear(), root.today.getMonth(), 1)
        }
        FlatButton {
            width: 44
            text: "›"
            onClicked: root.move(1)
        }
    }

    Grid {
        id: grid
        width: parent.width
        columns: 7
        readonly property real cell: width / 7

        // Weekday names.
        Repeater {
            model: 7

            Text {
                textFormat: Text.PlainText
                required property int index
                width: grid.cell
                height: 24
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: Strings.locale.dayName((root.firstDay + index) % 7, Locale.ShortFormat)
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: 12
            }
        }

        // Days; leading cells stay empty.
        Repeater {
            model: root.rows * 7

            Item {
                id: day
                required property int index
                readonly property int number: index - root.offset + 1
                readonly property bool inMonth: number >= 1 && number <= root.daysInMonth
                readonly property bool isToday: inMonth && root.isThisMonth && number === root.today.getDate()
                readonly property bool weekend: {
                    const d = (root.firstDay + index % 7) % 7;
                    return d === 0 || d === 6;
                }

                width: grid.cell
                height: 32

                Rectangle {
                    visible: day.isToday
                    anchors.fill: parent
                    anchors.margins: 2
                    color: Theme.hover
                }
                Rectangle {
                    visible: day.isToday
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    anchors.bottomMargin: 2
                    height: Theme.activeUnderline
                    color: Theme.primary
                }
                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    visible: day.inMonth
                    text: day.number
                    color: day.isToday ? Theme.fg : (day.weekend ? Theme.fgVariant : Theme.fg)
                    font.family: Theme.fontSans
                    font.pixelSize: 13
                    font.weight: day.isToday ? Font.DemiBold : Font.Normal
                    font.features: { "tnum": 1 }
                }
            }
        }
    }
}
