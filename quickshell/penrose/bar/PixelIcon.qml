import QtQuick
import qs.config

// Small pixel-grid icons in the SIGNALIS terminal style, drawn from text
// maps ('#' = lit pixel, '+' = dim pixel). Crisp at any scale, one colour.
//   kind: "cpu", "memory", "speaker", "wifi", "bell", "note", "sliders", "claude"
//   level: 0..1 for "speaker" (waves) and "wifi" (bars); off crosses them out
Canvas {
    id: root

    property string kind: "cpu"
    property real level: 1
    property bool off: false
    property color ink: Theme.fgVariant
    property color dim: Theme.borderInactive
    property real pixel: 1.5

    readonly property var map: {
        switch (kind) {
        case "cpu": return [
            "...#.#.#...",
            "...#.#.#...",
            ".#########.",
            "##.......##",
            ".#.#####.#.",
            "##.#...#.##",
            ".#.#####.#.",
            "##.......##",
            ".#########.",
            "...#.#.#...",
            "...#.#.#..."];
        case "claude": return [
            ".....#.....",
            ".#...#...#.",
            "..#..#..#..",
            "...#.#.#...",
            "....###....",
            "###########",
            "....###....",
            "...#.#.#...",
            "..#..#..#..",
            ".#...#...#.",
            ".....#....."];
        case "memory": return [
            ".............",
            "#############",
            "#...........#",
            "#.##.##.##..#",
            "#.##.##.##..#",
            "#...........#",
            "######.######",
            "#.#.#...#.#.#",
            "............."];
        case "speaker": {
            // Body, then waves lit by level, or a cross when muted.
            const rows = [
                ".....#......",
                "....##......",
                "..####......",
                "######......",
                "######......",
                "######......",
                "######......",
                "######......",
                "..####......",
                "....##......",
                ".....#......"].map(r => r.split(""));
            const put = (x, y, c) => { rows[y][x] = c; };
            if (off) {
                for (let i = 0; i < 4; i++) { put(8 + i, 3 + i, "#"); put(11 - i, 3 + i, "#"); }
                put(8, 7, "#"); put(11, 7, "#");
            } else {
                const waves = [[7, 4, 6], [9, 3, 7], [11, 2, 8]];
                waves.forEach((w, i) => {
                    const lit = level > i / 3 + 0.01;
                    for (let y = w[1]; y <= w[2]; y++) put(w[0], y, lit ? "#" : "+");
                });
            }
            return rows.map(r => r.join(""));
        }
        case "claude": return [
            ".....#.....",
            ".#...#...#.",
            "..#..#..#..",
            "...#.#.#...",
            "....###....",
            "###########",
            "....###....",
            "...#.#.#...",
            "..#..#..#..",
            ".#...#...#.",
            ".....#....."];
        case "note": return [
            "....#######",
            "....#######",
            "....#.....#",
            "....#.....#",
            "....#.....#",
            "....#.....#",
            "..###...###",
            ".####..####",
            ".####..####",
            "..##....##.",
            "..........."];
        case "sliders": return [
            "..#........",
            "#####......",
            "..#........",
            "...........",
            "......#....",
            "###########",
            "......#....",
            "...........",
            "...#.......",
            "#######....",
            "...#......."];
        case "bell": {
            const rows = [
                ".....#.....",
                "....###....",
                "...#####...",
                "..#######..",
                "..#######..",
                "..#######..",
                "..#######..",
                ".#########.",
                "###########",
                "...........",
                "....###...."].map(r => r.split(""));
            // Do not disturb: dim bell, crossed out.
            if (off) {
                for (const r of rows)
                    for (let x = 0; x < r.length; x++)
                        if (r[x] === "#") r[x] = "+";
                for (let i = 0; i < 11; i++) rows[i][i] = "#";
            }
            return rows.map(r => r.join(""));
        }
        case "wifi": {
            const rows = [];
            for (let y = 0; y < 11; y++) rows.push("...........".split(""));
            const bars = [[0, 8], [3, 6], [6, 4], [9, 1]];
            bars.forEach((b, i) => {
                const lit = !off && level > i / 4;
                for (let y = b[1]; y < 11; y++) { rows[y][b[0]] = lit ? "#" : "+"; rows[y][b[0] + 1] = lit ? "#" : "+"; }
            });
            if (off) { rows[0][0] = "#"; rows[1][1] = "#"; rows[2][2] = "#"; rows[0][2] = "#"; rows[2][0] = "#"; }
            return rows.map(r => r.join(""));
        }
        }
        return [];
    }

    implicitWidth: Math.ceil((map[0]?.length ?? 0) * pixel)
    implicitHeight: Math.ceil(map.length * pixel)

    onMapChanged: requestPaint()
    onInkChanged: requestPaint()
    onDimChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        for (let y = 0; y < map.length; y++) {
            const row = map[y];
            for (let x = 0; x < row.length; x++) {
                const c = row[x];
                if (c === ".")
                    continue;
                ctx.fillStyle = c === "#" ? root.ink : root.dim;
                ctx.fillRect(Math.round(x * pixel), Math.round(y * pixel), Math.ceil(pixel), Math.ceil(pixel));
            }
        }
    }
}
