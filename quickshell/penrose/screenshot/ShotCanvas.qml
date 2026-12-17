import QtQuick
import Quickshell
import Quickshell.Io
import qs.bar
import qs.config
import qs.services
import qs.ui

// Everything on one screen while a screenshot is taken: the frozen picture,
// the shade, the selection with its look, the loupe, the marks and the tool
// bar. Only the picture and the marks end up in the screenshot.
//
// Stages: "pick" (nothing selected yet), "drag" (drawing the area),
// "edit" (area chosen: move it, resize it, draw on it, then an action).
FocusScope {
    id: root

    property string screenName: ""
    property string frame: ""
    readonly property url frameUrl: frame ? "file://" + frame : ""
    readonly property bool isActive: Screenshot.activeScreen === screenName
    // Real pixels per logical pixel, from the picture grim took.
    readonly property real ratio: picture.implicitWidth > 0 && width > 0 ? picture.implicitWidth / width : 1

    property string stage: "pick"
    property real selX: 0
    property real selY: 0
    property real selW: 0
    property real selH: 0
    readonly property bool hasSelection: stage !== "pick" && selW >= 1 && selH >= 1

    // Pointer.
    property real mx: -1000
    property real my: -1000
    property bool pointerInside: false

    // Windows on this screen: [{ x, y, w, h, title, floating, focused }]
    property var windowRects: []
    readonly property var hoverWindow: {
        if (stage !== "pick" || !pointerInside)
            return null;
        for (const w of windowRects)
            if (mx >= w.x && mx < w.x + w.w && my >= w.y && my < w.y + w.h)
                return w;
        return null;
    }

    // ----- drawing
    property string tool: "move"
    readonly property var colors: [Theme.primary, Theme.fg, Theme.surface, Theme.tertiary, Theme.secondary]
    property color ink: Theme.primary
    property int sizeIndex: 2
    readonly property real strokeSize: [2, 4, 7][sizeIndex - 1]
    property var marks: []
    property var undone: []
    property var draft: null
    property int nextStep: 1
    // Text being typed: { x, y } in selection coordinates, or null.
    property var typing: null

    readonly property string look: Screenshot.frameStyle
    readonly property real shade: look === "corners" ? 0.40 : (look === "marks" ? 0.68 : (look === "crosshair" ? 0.50 : 0.55))
    readonly property bool instant: Screenshot.mode === "quick" || Screenshot.mode === "text" || Screenshot.mode === "qr"

    function setTool(name) {
        commitText();
        tool = name;
    }

    function undo() {
        commitText();
        if (marks.length === 0)
            return;
        const last = marks[marks.length - 1];
        undone = undone.concat([last]);
        marks = marks.slice(0, -1);
        if (last.type === "step")
            nextStep = Math.max(1, nextStep - 1);
    }

    function redo() {
        if (undone.length === 0)
            return;
        const m = undone[undone.length - 1];
        undone = undone.slice(0, -1);
        marks = marks.concat([m]);
        if (m.type === "step")
            nextStep++;
    }

    function addMark(m) {
        marks = marks.concat([m]);
        undone = [];
    }

    function commitText() {
        if (!typing)
            return;
        const text = textInput.text;
        if (text.trim() !== "")
            addMark({ type: "text", color: ink, size: sizeIndex, x1: typing.x, y1: typing.y, x2: typing.x, y2: typing.y, text: text });
        typing = null;
        textInput.text = "";
        root.forceActiveFocus();
    }

    function select(x, y, w, h) {
        const x0 = Math.max(0, Math.min(width, x));
        const y0 = Math.max(0, Math.min(height, y));
        selX = Math.round(x0);
        selY = Math.round(y0);
        selW = Math.round(Math.max(0, Math.min(width, x + w) - x0));
        selH = Math.round(Math.max(0, Math.min(height, y + h) - y0));
    }

    function selectAll() {
        select(0, 0, width, height);
    }

    // Called when the area is chosen: either the tools appear, or (quick,
    // text, QR) the action runs at once.
    function chosen() {
        if (selW < 2 || selH < 2) {
            stage = "pick";
            return;
        }
        stage = "edit";
        if (Screenshot.mode === "quick")
            finish(Screenshot.afterCapture);
        else if (Screenshot.mode === "text")
            finish("text");
        else if (Screenshot.mode === "qr")
            finish("qr");
    }

    function finish(purpose) {
        if (!hasSelection)
            return;
        commitText();
        Screenshot.lastRect = { screen: screenName, x: selX, y: selY, w: selW, h: selH };
        Screenshot.saveSettings();
        // Hide the chrome so nothing waits on it while the picture is taken.
        stage = "done";
        Screenshot.deliver(output, selW * ratio, selH * ratio, purpose, selW, selH);
    }

    // Which edge or corner of the selection is under (x, y), for resizing.
    function zoneAt(x, y) {
        if (!hasSelection)
            return "";
        const m = 8;
        const inX = x >= selX - m && x <= selX + selW + m;
        const inY = y >= selY - m && y <= selY + selH + m;
        if (!inX || !inY)
            return "";
        let z = "";
        if (Math.abs(y - selY) <= m) z += "t";
        else if (Math.abs(y - (selY + selH)) <= m) z += "b";
        if (Math.abs(x - selX) <= m) z += "l";
        else if (Math.abs(x - (selX + selW)) <= m) z += "r";
        if (z !== "")
            return z;
        return x > selX && x < selX + selW && y > selY && y < selY + selH ? "move" : "";
    }

    function cursorFor(zone) {
        switch (zone) {
        case "t": case "b": return Qt.SizeVerCursor;
        case "l": case "r": return Qt.SizeHorCursor;
        case "tl": case "br": return Qt.SizeFDiagCursor;
        case "tr": case "bl": return Qt.SizeBDiagCursor;
        case "move": return Qt.SizeAllCursor;
        default: return Qt.CrossCursor;
        }
    }

    function nudge(dx, dy, resize) {
        if (!hasSelection)
            return;
        if (resize) {
            selW = Math.max(2, Math.min(width - selX, selW + dx));
            selH = Math.max(2, Math.min(height - selY, selH + dy));
        } else {
            selX = Math.max(0, Math.min(width - selW, selX + dx));
            selY = Math.max(0, Math.min(height - selH, selY + dy));
        }
    }

    // ----- windows on this screen, fresh from niri (positions change while
    // scrolling and the event stream copy does not track them).
    Process {
        running: true
        command: ["niri", "msg", "--json", "windows"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list;
                try {
                    list = JSON.parse(text);
                } catch (e) {
                    return;
                }
                const ws = Niri.workspaces.find(w => w.output === root.screenName && w.is_active);
                if (!ws)
                    return;
                const rects = [];
                for (const w of list) {
                    const l = w.layout;
                    if (w.workspace_id !== ws.id || !l || !l.tile_pos_in_workspace_view)
                        continue;
                    rects.push({
                        x: l.tile_pos_in_workspace_view[0] + l.window_offset_in_tile[0],
                        y: l.tile_pos_in_workspace_view[1] + l.window_offset_in_tile[1],
                        w: l.window_size[0],
                        h: l.window_size[1],
                        title: w.title ?? "",
                        floating: !l.pos_in_scrolling_layout,
                        focused: w.is_focused
                    });
                }
                // Floating windows are drawn above tiled ones; the focused
                // one is on top of the floating ones.
                rects.sort((a, b) => (b.floating - a.floating) || (b.focused - a.focused));
                root.windowRects = rects;
            }
        }
    }

    Component.onCompleted: {
        if (Screenshot.mode === "last" && Screenshot.lastRect) {
            const r = Screenshot.lastRect;
            const here = r.screen === root.screenName
                || (root.isActive && !Quickshell.screens.some(s => s.name === r.screen));
            if (here) {
                root.select(r.x, r.y, r.w, r.h);
                root.stage = "edit";
                Screenshot.activeScreen = root.screenName;
                lastShot.start();
            }
        }
        if (root.isActive)
            root.forceActiveFocus();
    }

    // The picture must be drawn once before it can be grabbed.
    Timer {
        id: lastShot
        interval: 60
        onTriggered: root.finish(Screenshot.afterCapture)
    }

    // A press on another screen moves the work there.
    onIsActiveChanged: {
        if (!isActive && stage !== "done") {
            stage = "pick";
            marks = [];
            typing = null;
        }
    }

    // ----- the frozen picture
    Image {
        id: picture
        anchors.fill: parent
        source: root.frameUrl
        smooth: true
        cache: true
        asynchronous: false
    }

    // What becomes the screenshot: the area of the picture and the marks.
    Item {
        id: output
        x: root.selX
        y: root.selY
        width: Math.max(1, root.selW)
        height: Math.max(1, root.selH)
        clip: true
        visible: root.hasSelection || root.stage === "done"

        Image {
            id: outputPicture
            x: -root.selX
            y: -root.selY
            width: root.width
            height: root.height
            source: root.frameUrl
            smooth: true
            cache: true
        }

        Repeater {
            model: root.marks
            AnnotationItem {
                required property var modelData
                spec: modelData
                source: outputPicture
                originX: root.selX
                originY: root.selY
            }
        }
        AnnotationItem {
            spec: root.draft
            source: outputPicture
            originX: root.selX
            originY: root.selY
        }
    }

    // ----- chrome (never in the screenshot)
    Item {
        id: chrome
        anchors.fill: parent
        visible: root.stage !== "done"

        // Shade outside the selection (all over while nothing is chosen).
        readonly property color shadeColor: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, root.shade)
        Rectangle { x: 0; y: 0; width: parent.width; height: root.hasSelection || root.stage === "drag" ? root.selY : parent.height; color: chrome.shadeColor }
        Rectangle {
            visible: root.hasSelection || root.stage === "drag"
            x: 0; y: root.selY + root.selH; width: parent.width; height: parent.height - y; color: chrome.shadeColor
        }
        Rectangle {
            visible: root.hasSelection || root.stage === "drag"
            x: 0; y: root.selY; width: root.selX; height: root.selH; color: chrome.shadeColor
        }
        Rectangle {
            visible: root.hasSelection || root.stage === "drag"
            x: root.selX + root.selW; y: root.selY; width: parent.width - x; height: root.selH; color: chrome.shadeColor
        }

        // Window under the pointer, while nothing is selected.
        Rectangle {
            visible: root.hoverWindow !== null
            x: (root.hoverWindow?.x ?? 0) - 1
            y: (root.hoverWindow?.y ?? 0) - 1
            width: (root.hoverWindow?.w ?? 0) + 2
            height: (root.hoverWindow?.h ?? 0) + 2
            radius: Theme.radius
            color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.06)
            border.width: 2
            border.color: Theme.fg
        }

        // Crosshair guides through the pointer.
        Rectangle {
            visible: root.look === "crosshair" && root.stage !== "edit" && root.pointerInside
            x: Math.round(root.mx); y: 0; width: 1; height: parent.height
            color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.45)
        }
        Rectangle {
            visible: root.look === "crosshair" && root.stage !== "edit" && root.pointerInside
            x: 0; y: Math.round(root.my); width: parent.width; height: 1
            color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.45)
        }

        SelectionFrame {
            visible: root.hasSelection || root.stage === "drag"
            look: root.look
            rx: root.selX
            ry: root.selY
            rw: root.selW
            rh: root.selH
            ratio: root.ratio
        }

        // Resize handles in "Select" mode.
        Repeater {
            model: root.stage === "edit" && root.tool === "move" ? ["tl", "t", "tr", "r", "br", "b", "bl", "l"] : []
            // Round grips (square in the pixel look): paper with a dark ring,
            // corners a little bigger than the sides.
            Rectangle {
                required property string modelData
                readonly property real d: modelData.length === 2 ? 11 : 9
                width: d
                height: d
                radius: Theme.pixel ? 0 : d / 2
                x: (modelData.indexOf("l") >= 0 ? root.selX : (modelData.indexOf("r") >= 0 ? root.selX + root.selW : root.selX + root.selW / 2)) - d / 2
                y: (modelData.indexOf("t") >= 0 ? root.selY : (modelData.indexOf("b") >= 0 ? root.selY + root.selH : root.selY + root.selH / 2)) - d / 2
                color: Theme.fg
                border.width: 2
                border.color: Theme.surface
            }
        }

        // Window title while hovering, so you know what a click takes.
        Box {
            visible: root.hoverWindow !== null && (root.hoverWindow?.title ?? "") !== ""
            x: Math.max(4, Math.min(parent.width - width - 4, (root.hoverWindow?.x ?? 0) + 8))
            y: Math.max(4, (root.hoverWindow?.y ?? 0) + 8)
            width: Math.min(420, titleText.implicitWidth + 24)
            height: titleText.implicitHeight + 10
            radius: Theme.pixel ? 0 : height / 2
            color: Theme.panel
            bevel: "raised"
            shadow: true

            Text {
                textFormat: Text.PlainText
                id: titleText
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 24
                elide: Text.ElideRight
                text: root.hoverWindow?.title ?? ""
                color: Theme.fg
                font.family: Theme.fontSans
                font.pixelSize: 12
            }
        }

        Loupe {
            visible: Screenshot.loupe && root.isActive && root.pointerInside && (root.stage === "pick" || root.stage === "drag")
            source: root.frameUrl
            px: root.mx
            py: root.my
            ratio: root.ratio
            areaW: root.width
            areaH: root.height
        }

        // Typing a label.
        Item {
            visible: root.typing !== null
            x: root.selX + (root.typing?.x ?? 0)
            y: root.selY + (root.typing?.y ?? 0)
            width: Math.max(40, textInput.contentWidth + 6)
            height: textInput.contentHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: -4
                radius: Theme.radiusSmall
                color: "transparent"
                border.width: 1
                border.color: Theme.fg
            }
            TextInput {
                id: textInput
                anchors.fill: parent
                color: root.ink
                font.family: Theme.fontSans
                font.pixelSize: 12 + root.sizeIndex * 3
                font.weight: Font.DemiBold
                cursorDelegate: Item {}
                selectionColor: Theme.borderInactive
                Keys.onReturnPressed: root.commitText()
                Keys.onEnterPressed: root.commitText()
                Keys.onEscapePressed: {
                    textInput.text = "";
                    root.typing = null;
                    root.forceActiveFocus();
                }
            }
            // Static cursor: nothing blinks.
            Rectangle {
                x: textInput.cursorRectangle.x
                y: textInput.cursorRectangle.y
                width: 2
                height: textInput.cursorRectangle.height
                color: Theme.primary
                visible: textInput.activeFocus
            }
        }

        // Hint while choosing: a floating pill with the mode's glyph.
        Box {
            id: hint
            visible: root.isActive && root.stage === "pick" && !(root.pointerInside && root.my < height + 40 && Math.abs(root.mx - parent.width / 2) < width / 2 + 20)
            anchors.horizontalCenter: parent.horizontalCenter
            y: 20
            width: hintRow.implicitWidth + 36
            height: hintRow.implicitHeight + 20
            radius: Theme.pixel ? 0 : height / 2
            color: Theme.panel
            bevel: "raised"
            shadow: true

            Row {
                id: hintRow
                anchors.centerIn: parent
                spacing: 16

                ShotGlyph {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 22
                    kind: ["window", "screen", "text", "qr", "quick", "last"].indexOf(Screenshot.mode) >= 0 ? Screenshot.mode : "region"
                    active: true
                }

                Text {
                    textFormat: Text.PlainText
                    anchors.verticalCenter: parent.verticalCenter
                    text: {
                        switch (Screenshot.mode) {
                        case "window": return Strings.t("Щёлкните по окну", "Click a window");
                        case "text": return Strings.t("Выделите текст, чтобы распознать его", "Select the text to read");
                        case "qr": return Strings.t("Выделите QR-код или щёлкните, чтобы искать по всему экрану", "Select the QR code, or click to search the whole screen");
                        case "quick": return Strings.t("Выделите область, она сразу скопируется", "Select an area, it is copied at once");
                        default: return Strings.t("Выделите область или щёлкните по окну", "Select an area or click a window");
                        }
                    }
                    color: Theme.fg
                    font.family: Theme.fontSans
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }

                Repeater {
                    model: [
                        ["F", Strings.t("Весь экран", "Whole screen")],
                        ["Tab", Screenshot.frameStyleName(root.look)],
                        ["M", Strings.t("Лупа", "Loupe")],
                        ["Esc", Strings.t("Выйти", "Close")]
                    ]

                    Row {
                        required property var modelData
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Keycap {
                            anchors.verticalCenter: parent.verticalCenter
                            text: parent.modelData[0]
                        }
                        Text {
                            textFormat: Text.PlainText
                            anchors.verticalCenter: parent.verticalCenter
                            text: parent.modelData[1]
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 12
                        }
                    }
                }
            }
        }
    }

    // ----- pointer
    MouseArea {
        id: mouse

        property real startX: 0
        property real startY: 0
        property real origX: 0
        property real origY: 0
        property real origW: 0
        property real origH: 0
        property string zone: ""
        property bool moved: false

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: {
            if (root.stage === "edit" && root.tool === "move")
                return root.cursorFor(root.zoneAt(root.mx, root.my));
            if (root.stage === "edit" && root.tool === "text")
                return Qt.IBeamCursor;
            return Qt.CrossCursor;
        }

        onEntered: root.pointerInside = true
        onExited: root.pointerInside = false

        onPressed: event => {
            root.pointerInside = true;
            root.mx = event.x;
            root.my = event.y;
            if (event.button === Qt.RightButton) {
                // Right click: back one step (marks, then the area, then out).
                if (root.typing)
                    root.commitText();
                else if (root.stage === "edit" && root.marks.length > 0)
                    root.undo();
                else if (root.stage === "edit")
                    root.stage = "pick";
                else
                    Screenshot.cancel();
                return;
            }
            if (!root.isActive) {
                Screenshot.activeScreen = root.screenName;
                root.forceActiveFocus();
            }
            startX = event.x;
            startY = event.y;
            moved = false;
            zone = "";

            if (root.stage === "edit" && root.tool !== "move") {
                const inside = event.x >= root.selX && event.x <= root.selX + root.selW
                    && event.y >= root.selY && event.y <= root.selY + root.selH;
                if (!inside)
                    return;
                const lx = event.x - root.selX;
                const ly = event.y - root.selY;
                root.commitText();
                if (root.tool === "text") {
                    root.typing = { x: lx, y: ly - (12 + root.sizeIndex * 3) / 2 };
                    textInput.forceActiveFocus();
                } else if (root.tool === "step") {
                    root.addMark({ type: "step", color: root.ink, size: root.sizeIndex, x1: lx, y1: ly, x2: lx, y2: ly, n: root.nextStep });
                    root.nextStep++;
                } else {
                    root.draft = { type: root.tool, color: root.ink, size: root.strokeSize, x1: lx, y1: ly, x2: lx, y2: ly, points: [Qt.point(lx, ly)] };
                }
                return;
            }

            if (root.stage === "edit") {
                zone = root.zoneAt(event.x, event.y);
                if (zone !== "") {
                    origX = root.selX;
                    origY = root.selY;
                    origW = root.selW;
                    origH = root.selH;
                    return;
                }
            }
            // A new area.
            root.marks = [];
            root.undone = [];
            root.nextStep = 1;
            root.stage = "drag";
            root.select(event.x, event.y, 0, 0);
        }

        onPositionChanged: event => {
            root.mx = Math.max(0, Math.min(root.width - 1, event.x));
            root.my = Math.max(0, Math.min(root.height - 1, event.y));
            if (!pressed)
                return;
            if (Math.abs(event.x - startX) > 3 || Math.abs(event.y - startY) > 3)
                moved = true;

            if (root.draft) {
                const lx = Math.max(0, Math.min(root.selW, event.x - root.selX));
                const ly = Math.max(0, Math.min(root.selH, event.y - root.selY));
                const d = Object.assign({}, root.draft, { x2: lx, y2: ly });
                if (d.type === "pen")
                    d.points = root.draft.points.concat([Qt.point(lx, ly)]);
                // Shift keeps lines and arrows straight, boxes square.
                if (event.modifiers & Qt.ShiftModifier) {
                    if (d.type === "arrow") {
                        if (Math.abs(lx - d.x1) > Math.abs(ly - d.y1)) d.y2 = d.y1; else d.x2 = d.x1;
                    } else if (d.type !== "pen") {
                        const s = Math.max(Math.abs(lx - d.x1), Math.abs(ly - d.y1));
                        d.x2 = d.x1 + Math.sign(lx - d.x1 || 1) * s;
                        d.y2 = d.y1 + Math.sign(ly - d.y1 || 1) * s;
                    }
                }
                root.draft = d;
                return;
            }

            if (root.stage === "drag") {
                if (Screenshot.mode === "window")
                    return;
                let w = event.x - startX;
                let h = event.y - startY;
                if (event.modifiers & Qt.ShiftModifier) {
                    const s = Math.max(Math.abs(w), Math.abs(h));
                    w = Math.sign(w || 1) * s;
                    h = Math.sign(h || 1) * s;
                }
                root.select(Math.min(startX, startX + w), Math.min(startY, startY + h), Math.abs(w), Math.abs(h));
                return;
            }

            if (root.stage === "edit" && zone !== "") {
                const dx = event.x - startX;
                const dy = event.y - startY;
                if (zone === "move") {
                    root.selX = Math.round(Math.max(0, Math.min(root.width - origW, origX + dx)));
                    root.selY = Math.round(Math.max(0, Math.min(root.height - origH, origY + dy)));
                    return;
                }
                let l = origX, t = origY, r = origX + origW, b = origY + origH;
                if (zone.indexOf("l") >= 0) l = Math.min(r - 2, origX + dx);
                if (zone.indexOf("r") >= 0) r = Math.max(l + 2, origX + origW + dx);
                if (zone.indexOf("t") >= 0) t = Math.min(b - 2, origY + dy);
                if (zone.indexOf("b") >= 0) b = Math.max(t + 2, origY + origH + dy);
                root.select(l, t, r - l, b - t);
            }
        }

        onReleased: event => {
            if (event.button === Qt.RightButton)
                return;
            if (root.draft) {
                const d = root.draft;
                root.draft = null;
                const big = Math.abs(d.x2 - d.x1) > 2 || Math.abs(d.y2 - d.y1) > 2 || (d.type === "pen" && d.points.length > 2);
                if (big)
                    root.addMark(d);
                return;
            }
            if (root.stage !== "drag")
                return;
            if (!moved || Screenshot.mode === "window") {
                // A click: the window under it, or (QR, or no window) the whole screen.
                const w = root.windowRects.find(r => event.x >= r.x && event.x < r.x + r.w && event.y >= r.y && event.y < r.y + r.h);
                // No window under the click: what the setting says.
                const active = root.windowRects.find(r => r.focused);
                if (w && Screenshot.mode !== "qr")
                    root.select(w.x, w.y, w.w, w.h);
                else if (Screenshot.mode !== "qr" && Screenshot.clickEmpty === "active" && active)
                    root.select(active.x, active.y, active.w, active.h);
                else
                    root.selectAll();
            }
            root.chosen();
        }

        onWheel: wheel => {
            // Wheel over the area changes the thickness while drawing.
            if (root.stage === "edit" && root.tool !== "move")
                root.sizeIndex = Math.max(1, Math.min(3, root.sizeIndex + (wheel.angleDelta.y > 0 ? 1 : -1)));
        }
    }

    // ----- tool bar, under the area (above it, or inside, when there is no room)
    ShotToolbar {
        id: toolbar
        canvas: root
        visible: root.stage === "edit" && !root.instant && root.isActive
        readonly property real below: root.selY + root.selH + 38
        readonly property real above: root.selY - height - 14
        x: Math.max(8, Math.min(root.width - width - 8, root.selX + root.selW / 2 - width / 2))
        y: below + height < root.height - 8 ? below : (above > 8 ? above : root.height - height - 16)
        width: implicitWidth
        height: implicitHeight
    }

    // ----- keys
    Keys.onPressed: event => {
        const ctrl = event.modifiers & Qt.ControlModifier;
        const shift = event.modifiers & Qt.ShiftModifier;
        const step = shift && !ctrl ? 10 : 1;
        const k = event.key;
        event.accepted = true;

        if (k === Qt.Key_Escape) {
            if (root.stage === "edit" && Screenshot.mode !== "last" && root.marks.length === 0 && root.tool !== "move")
                root.setTool("move");
            else
                Screenshot.cancel();
        } else if (k === Qt.Key_Tab) {
            Screenshot.nextFrameStyle();
        } else if (k === Qt.Key_M && !ctrl) {
            Screenshot.loupe = !Screenshot.loupe;
            Screenshot.saveSettings();
        } else if (k === Qt.Key_F && !ctrl && root.stage === "pick") {
            root.selectAll();
            root.stage = "drag";
            root.chosen();
        } else if ((k === Qt.Key_Return || k === Qt.Key_Enter) && root.hasSelection) {
            root.finish(Screenshot.afterCapture);
        } else if (root.stage === "edit") {
            if (ctrl && k === Qt.Key_C) root.finish("copy");
            else if (ctrl && k === Qt.Key_S) root.finish("save");
            else if (ctrl && shift && k === Qt.Key_Z) root.redo();
            else if (ctrl && k === Qt.Key_Z) root.undo();
            else if (ctrl && k === Qt.Key_Y) root.redo();
            else if (ctrl && k === Qt.Key_A) { root.selectAll(); }
            else if (k === Qt.Key_T) root.finish("text");
            else if (k === Qt.Key_Q) root.finish("qr");
            else if (k === Qt.Key_P) root.finish("pin");
            else if (k === Qt.Key_V) root.setTool("move");
            else if (k >= Qt.Key_1 && k <= Qt.Key_8) root.setTool(toolbar.toolList[k - Qt.Key_0][0]);
            else if (k === Qt.Key_BracketLeft) root.sizeIndex = Math.max(1, root.sizeIndex - 1);
            else if (k === Qt.Key_BracketRight) root.sizeIndex = Math.min(3, root.sizeIndex + 1);
            else if (k === Qt.Key_Left) root.nudge(-step, 0, ctrl);
            else if (k === Qt.Key_Right) root.nudge(step, 0, ctrl);
            else if (k === Qt.Key_Up) root.nudge(0, -step, ctrl);
            else if (k === Qt.Key_Down) root.nudge(0, step, ctrl);
            else event.accepted = false;
        } else {
            event.accepted = false;
        }
    }
}
