pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// The music or video player shown in the bar (MPRIS). A playing player
// wins; otherwise the one picked last, otherwise the first with a track.
Singleton {
    id: root

    readonly property var players: Array.prototype.slice.call(Mpris.players.values)
    property var picked: null

    readonly property var player: {
        const playing = root.players.find(p => p.isPlaying);
        if (playing)
            return playing;
        if (root.picked && root.players.indexOf(root.picked) >= 0)
            return root.picked;
        return root.players.find(p => p.trackTitle !== "") ?? root.players[0] ?? null;
    }
    readonly property bool hasTrack: player !== null && (player.trackTitle ?? "") !== ""

    // "Title — Artist", or just the title.
    function label(p) {
        if (!p)
            return "";
        const artist = p.trackArtist ?? "";
        return artist !== "" ? p.trackTitle + " — " + artist : p.trackTitle;
    }

    function duration(seconds) {
        if (!seconds || seconds <= 0)
            return "";
        const s = Math.round(seconds);
        const m = Math.floor(s / 60);
        const h = Math.floor(m / 60);
        const ss = String(s % 60).padStart(2, "0");
        return h > 0 ? h + ":" + String(m % 60).padStart(2, "0") + ":" + ss : m + ":" + ss;
    }
}
