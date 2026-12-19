import QtQuick
import Quickshell
import Quickshell.Io

// Bar widget "Weather". Data: Open-Meteo (free, no key). The city is kept in
// $XDG_CONFIG_HOME/penrose/weather-city (usually ~/.config); click the widget to change it. Only the city
// name is sent out, to geocoding-api.open-meteo.com; the coordinates it returns
// go to api.open-meteo.com. Nothing blinks: text just changes every 30 minutes.
Item {
    id: root

    property var theme: ({ "fg": "#E4DFD3", "textMuted": "#788780", "primary": "#C0392B", "surface": "#10141A", "outline": "#2A3038", "fontMono": "monospace" })
    property string lang: "en"
    property string screenName: ""
    property string pluginDir: ""

    property string city: ""
    property string place: ""
    property real temp: NaN
    property int code: -1
    property string state: "nocity" // nocity | loading | ok | error
    property bool editing: false

    readonly property string cityFile: (Quickshell.env("XDG_CONFIG_HOME") || ((Quickshell.env("HOME") ?? "") + "/.config")) + "/penrose/weather-city"

    function ru(a, b) { return lang === "ru" ? a : b; }

    function describe(c) {
        if (c === 0) return ru("ясно", "clear");
        if (c <= 2) return ru("малооблачно", "partly cloudy");
        if (c === 3) return ru("пасмурно", "overcast");
        if (c === 45 || c === 48) return ru("туман", "fog");
        if (c >= 51 && c <= 57) return ru("морось", "drizzle");
        if ((c >= 61 && c <= 67) || (c >= 80 && c <= 82)) return ru("дождь", "rain");
        if ((c >= 71 && c <= 77) || c === 85 || c === 86) return ru("снег", "snow");
        if (c >= 95) return ru("гроза", "thunderstorm");
        return "";
    }

    readonly property string label: {
        if (state === "nocity") return ru("ГОРОД?", "CITY?");
        if (state === "loading") return "…";
        if (state === "error") return ru("нет данных", "no data");
        const t = Math.round(temp);
        return (t > 0 ? "+" : "") + t + "°  " + describe(code);
    }

    implicitWidth: (editing ? field.width : row.implicitWidth) + 16

    function get(url, done) {
        const x = new XMLHttpRequest();
        x.onreadystatechange = () => {
            if (x.readyState !== XMLHttpRequest.DONE)
                return;
            let j = null;
            if (x.status === 200) {
                try { j = JSON.parse(x.responseText); } catch (e) { j = null; }
            }
            done(j);
        };
        x.open("GET", url);
        x.send();
    }

    function refresh() {
        if (city === "") { state = "nocity"; return; }
        state = "loading";
        get("https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(city), g => {
            const r = g && g.results && g.results[0];
            if (!r) { state = "error"; return; }
            place = r.name ?? city;
            get("https://api.open-meteo.com/v1/forecast?current=temperature_2m,weather_code&latitude=" + Number(r.latitude) + "&longitude=" + Number(r.longitude), w => {
                const c = w && w.current;
                if (!c || typeof c.temperature_2m !== "number") { state = "error"; return; }
                temp = c.temperature_2m;
                code = Number(c.weather_code);
                state = "ok";
            });
        });
    }

    FileView {
        id: file
        path: root.cityFile
        printErrors: false
        onLoaded: { root.city = text().split("\n")[0].trim().substring(0, 80); root.refresh(); }
        onLoadFailed: { root.city = ""; root.state = "nocity"; }
    }

    Process {
        id: save
        onExited: file.reload()
    }

    Timer {
        interval: 1800000
        running: root.city !== ""
        repeat: true
        onTriggered: root.refresh()
    }

    Row {
        id: row
        visible: !root.editing
        anchors.centerIn: parent
        spacing: 6
        Text {
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: root.state === "ok" ? root.place.toUpperCase() : ""
            visible: text !== ""
            color: root.theme.textMuted
            font.family: root.theme.fontMono
            font.pixelSize: 11
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: root.label
            color: root.state === "error" ? root.theme.textMuted : root.theme.fg
            font.family: root.theme.fontMono
            font.pixelSize: 13
        }
    }

    TextInput {
        id: field
        visible: root.editing
        anchors.centerIn: parent
        width: 140
        color: root.theme.fg
        font.family: root.theme.fontMono
        font.pixelSize: 13
        maximumLength: 80
        selectByMouse: true
        onAccepted: {
            const c = text.trim();
            root.editing = false;
            if (c !== "") {
                save.command = ["sh", "-c", "d=\"${XDG_CONFIG_HOME:-$HOME/.config}/penrose\"; mkdir -p \"$d\" && printf '%s\\n' \"$1\" > \"$d/weather-city\"", "sh", c];
                save.running = true;
            }
        }
        Keys.onEscapePressed: root.editing = false
        onActiveFocusChanged: if (!activeFocus) root.editing = false
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.bottom
            height: 1
            color: root.theme.primary
        }
    }

    MouseArea {
        anchors.fill: parent
        visible: !root.editing
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            field.text = root.city;
            root.editing = true;
            field.forceActiveFocus();
        }
    }
}
