import QtQuick
import QtQuick.Shapes

// A filled box with cut corners, like a pressed metal pass. In the pixel
// look the cuts are stair steps with hard edges. Static, no motion.
Shape {
    id: root

    property color color: "#45534C"
    property int cut: 18
    // Which corners are cut: top-left, top-right, bottom-right, bottom-left.
    property bool tl: true
    property bool tr: false
    property bool br: true
    property bool bl: false
    property bool pixel: false
    // Number of stair steps per cut in the pixel look.
    property int steps: 4

    antialiasing: !pixel
    preferredRendererType: Shape.CurveRenderer

    function _corner(pts, ax, ay, bx, by, cut) {
        // From point a (on the previous edge) to point b (on the next edge).
        if (!root.pixel || cut <= 0) {
            pts.push(Qt.point(ax, ay), Qt.point(bx, by));
            return;
        }
        const n = Math.max(1, root.steps);
        const dx = (bx - ax) / n, dy = (by - ay) / n;
        // Stairs: alternate a vertical and a horizontal move.
        let x = ax, y = ay;
        pts.push(Qt.point(x, y));
        for (let i = 0; i < n; i++) {
            y += dy; pts.push(Qt.point(x, y));
            x += dx; pts.push(Qt.point(x, y));
        }
    }

    readonly property var _points: {
        const w = width, h = height, c = Math.min(cut, w / 2, h / 2);
        const pts = [];
        // Top-left -> clockwise.
        if (tl) root._corner(pts, 0, c, c, 0, c); else pts.push(Qt.point(0, 0));
        if (tr) root._corner(pts, w - c, 0, w, c, c); else pts.push(Qt.point(w, 0));
        if (br) root._corner(pts, w, h - c, w - c, h, c); else pts.push(Qt.point(w, h));
        if (bl) root._corner(pts, c, h, 0, h - c, c); else pts.push(Qt.point(0, h));
        pts.push(pts[0]);
        return pts;
    }

    ShapePath {
        strokeWidth: -1
        fillColor: root.color
        PathPolyline { path: root._points }
    }
}
