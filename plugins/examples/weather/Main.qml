import QtQuick
import Quickshell
import Quickshell.Io

// Bar widget "Weather". Data: Open-Meteo (free, no key). The city is set in the
// Penrose settings window (section "Plugins"; it arrives here as settings.city).
// Older installs kept it in $XDG_CONFIG_HOME/penrose/weather-city; that file is
// still read when no city is set. Only the city name is sent out, to geocoding-api.open-meteo.com; the coordinates it returns
// go to api.open-meteo.com. Nothing blinks: text just changes every 30 minutes.
Item {
    id: root

    property var theme: ({ "fg": "#E4DFD3", "textMuted": "#788780", "primary": "#C0392B", "surface": "#10141A", "outline": "#2A3038", "fontMono": "monospace" })
    property string lang: "en"
    property string screenName: ""
    property string pluginDir: ""
    property var settings: ({})

    property string legacyCity: ""
    readonly property string city: ((settings && settings.city) ? String(settings.city) : legacyCity).trim()
    readonly property bool fahrenheit: !!settings && settings.units === "f"
    property string place: ""
    property real temp: NaN
    property int code: -1
    property string state: "nocity" // nocity | loading | ok | error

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
        const t = Math.round(fahrenheit ? temp * 9 / 5 + 32 : temp);
        return (t > 0 ? "+" : "") + t + "°  " + describe(code);
    }

    implicitWidth: row.implicitWidth + 16

    onCityChanged: refresh()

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
        onLoaded: root.legacyCity = text().split("\n")[0].trim().substring(0, 80)
        onLoadFailed: root.legacyCity = ""
    }

    Process {
        id: openSettings
        command: ["qs", "-c", "penrose", "ipc", "call", "settings", "plugins"]
    }

    Timer {
        interval: 1800000
        running: root.city !== ""
        repeat: true
        onTriggered: root.refresh()
    }

    Row {
        id: row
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

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: openSettings.running = true
    }
}
