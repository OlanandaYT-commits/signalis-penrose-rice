pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Screenshot tool: state, settings, jobs and IPC.
//
//   qs -c penrose ipc call shot region     area (or a click on a window), then tools
//   qs -c penrose ipc call shot window     click a window
//   qs -c penrose ipc call shot screen     the whole screen under the pointer's output
//   qs -c penrose ipc call shot quick      area, copied and saved on release
//   qs -c penrose ipc call shot text       area, text recognised (Russian, English)
//   qs -c penrose ipc call shot qr         area (or click = whole screen), QR read
//   qs -c penrose ipc call shot last       the same area as last time
//   qs -c penrose ipc call shot menu       all of the above, with delay and frame look
//   qs -c penrose ipc call shot delayed region 5
//   qs -c penrose ipc call shot cancel
//
// The screen is captured with grim right away (so menus that close on the
// key press are still in the picture), shown frozen, and the selection is
// cropped from that picture inside the shell. bin/penrose-shot does the
// clipboard, saving, tesseract and zbarimg parts. Every tool is optional;
// what is missing is said in a card with the command that installs it.
Singleton {
    id: root

    readonly property string tool: Quickshell.shellPath("bin/penrose-shot")
    // Only inside the user's private runtime folder; without it the tool
    // refuses to work rather than put pictures in a shared /tmp.
    readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") ? Quickshell.env("XDG_RUNTIME_DIR") + "/penrose-shot" : ""
    readonly property string stateFile: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/signalis-penrose/screenshot.json"

    // "" idle, "countdown", "freezing", "select"
    property string phase: ""
    // region, window, screen, quick, text, qr, last
    property string mode: "region"
    property int countdown: 0
    property bool menuOpen: false
    // Output the selection is on; set by the first press.
    property string activeScreen: ""
    // screen name -> file path of the frozen frame
    property var frames: ({})
    property int _tag: 0

    // Tools found by `penrose-shot check`.
    property var tools: ({})
    property bool checked: false
    property string folder: ""

    // ----- settings (kept in ~/.local/state/signalis-penrose/screenshot.json)
    // How the selection looks: "frame", "corners", "crosshair", "marks".
    property string frameStyle: "frame"
    // What Enter (and quick mode) does: "copy,save", "copy" or "save".
    property string afterCapture: "copy,save"
    property bool loupe: true
    // A plain click where there is no window: "screen" or "active" window.
    property string clickEmpty: "screen"
    property int delay: 0
    // { screen, x, y, w, h } in logical pixels.
    property var lastRect: null

    readonly property var frameStyles: ["frame", "corners", "crosshair", "marks"]

    function frameStyleName(style) {
        switch (style) {
        case "corners": return Strings.t("Уголки", "Corners");
        case "crosshair": return Strings.t("Прицел", "Crosshair");
        case "marks": return Strings.t("Метки обреза", "Crop marks");
        default: return Strings.t("Рамка", "Frame");
        }
    }

    function nextFrameStyle() {
        const i = frameStyles.indexOf(frameStyle);
        frameStyle = frameStyles[(i + 1) % frameStyles.length];
        saveSettings();
    }

    function afterName(value) {
        switch (value) {
        case "copy": return Strings.t("Только скопировать", "Copy only");
        case "save": return Strings.t("Только сохранить", "Save only");
        default: return Strings.t("Скопировать и сохранить", "Copy and save");
        }
    }

    // ----- results shown as cards, bottom right
    // { id, kind: "shot"|"text"|"qr"|"error", title, text, path, file, w, h, sticky }
    property var results: []
    property int _resultId: 0
    // Pictures pinned on top: { id, file, w, h }
    property var pins: []

    function addResult(r) {
        r.id = ++root._resultId;
        root.results = root.results.concat([r]).slice(-4);
    }
    function dismiss(id) {
        root.results = root.results.filter(r => r.id !== id);
    }
    function pinFile(file, w, h) {
        root.pins = root.pins.concat([{ id: ++root._resultId, file: file, w: w, h: h }]);
    }
    function unpin(id) {
        root.pins = root.pins.filter(p => p.id !== id);
    }

    // ----- starting and stopping

    function start(mode, delaySeconds) {
        if (root.phase !== "")
            return;
        root.menuOpen = false;
        root.mode = mode;
        const wait = delaySeconds === undefined ? 0 : delaySeconds;
        if (wait > 0) {
            root.countdown = wait;
            root.phase = "countdown";
            countdownTimer.restart();
        } else {
            // Let a menu that just closed leave the screen first.
            root.phase = "freezing";
            freezeDelay.restart();
        }
    }

    // The frozen screen pictures are private; remove them as soon as the
    // selection is over (cropped shots live on in out-*.png for the cards).
    function _dropFrames() {
        const files = Object.values(root.frames);
        root.frames = ({});
        if (files.length > 0)
            Quickshell.execDetached(["rm", "-f", "--"].concat(files));
    }

    onPhaseChanged: if (phase !== "select" && phase !== "freezing") root._dropFrames()

    function cancel() {
        countdownTimer.stop();
        freezeDelay.stop();
        root.phase = "";
        root.activeScreen = "";
    }

    function missingTool(name) {
        if (!root.checked)
            return false;
        return root.tools[name] !== true;
    }

    function installHint(name) {
        switch (name) {
        case "grim": return "sudo pacman -S grim";
        case "wl-copy": return "sudo pacman -S wl-clipboard";
        case "tesseract": return "sudo pacman -S tesseract tesseract-data-rus tesseract-data-eng";
        case "zbarimg": return "sudo pacman -S zbar";
        default: return "sudo pacman -S " + name;
        }
    }

    function _error(title, text) {
        root.addResult({ kind: "error", title: title, text: text, sticky: true });
    }

    function _focusedOutput() {
        const ws = Niri.workspaces.find(w => w.is_focused);
        return ws ? ws.output : (Quickshell.screens[0]?.name ?? "");
    }

    function _freeze() {
        if (root.runtimeDir === "") {
            root.phase = "";
            root._error(Strings.t("Снимок не сделан", "No screenshot taken"),
                        Strings.t("Нет папки XDG_RUNTIME_DIR для временных файлов.", "XDG_RUNTIME_DIR is not set, no private folder for temporary files."));
            return;
        }
        if (root.missingTool("grim")) {
            root.phase = "";
            root._error(Strings.t("Снимок не сделан", "No screenshot taken"),
                        Strings.t("Для снимков нужен grim: ", "Screenshots need grim: ") + root.installHint("grim"));
            return;
        }
        root._tag++;
        const names = Quickshell.screens.map(s => s.name);
        const frames = {};
        for (const n of names)
            frames[n] = root.runtimeDir + "/" + root._tag + "-" + n + ".png";
        root.activeScreen = root._focusedOutput();
        root._run([root.tool, "freeze", root.runtimeDir, String(root._tag)].concat(names), "", (code, out, err) => {
            if (root.phase !== "freezing")
                return;
            if (code !== 0) {
                root.phase = "";
                root._error(Strings.t("Снимок не сделан", "No screenshot taken"), err.trim() || ("grim: " + code));
                return;
            }
            root.frames = frames;
            if (root.mode === "screen") {
                // No selection needed: the frame of the focused output is the shot.
                // This frame becomes the shot itself, so it must not be
                // removed with the others (see _dropFrames).
                const shot = frames[root.activeScreen] ?? frames[names[0]];
                const others = names.map(n => frames[n]).filter(f => f !== shot);
                root.frames = ({});
                root.phase = "";
                if (others.length > 0)
                    Quickshell.execDetached(["rm", "-f", "--"].concat(others));
                root._finishFile(shot, root.afterCapture, 0, 0);
            } else {
                root.phase = "select";
            }
        });
    }

    // ----- after the overlay cropped the picture

    // purpose: "copy,save" | "copy" | "save" | "text" | "qr" | "pin"
    // item: the Item to grab, at pixel size (pw, ph); w, h its logical size.
    function deliver(item, pw, ph, purpose, w, h) {
        root._resultId++;
        const file = root.runtimeDir + "/out-" + root._resultId + ".png";
        // Text is read better from a larger picture.
        const k = purpose === "text" ? (ph < 400 ? 3 : 2) : 1;
        const ok = item.grabToImage(result => {
            root.phase = "";
            root.activeScreen = "";
            if (!result.saveToFile(file)) {
                root._error(Strings.t("Снимок не сделан", "No screenshot taken"),
                            Strings.t("Не удалось записать ", "Could not write ") + file);
                return;
            }
            if (purpose === "text")
                root._ocr(file);
            else if (purpose === "qr")
                root._qr(file);
            else if (purpose === "pin")
                root.pinFile(file, w, h);
            else
                root._finishFile(file, purpose, w, h);
        }, Qt.size(Math.max(1, Math.round(pw * k)), Math.max(1, Math.round(ph * k))));
        if (!ok) {
            root.phase = "";
            root._error(Strings.t("Снимок не сделан", "No screenshot taken"),
                        Strings.t("Не удалось взять картинку с экрана.", "Could not grab the picture."));
        }
    }

    function _finishFile(file, actions, w, h) {
        const wantsCopy = actions.indexOf("copy") >= 0;
        root._run([root.tool, "finish", file, actions], "", (code, out, err) => {
            if (code !== 0) {
                root._error(Strings.t("Снимок не сохранён", "Screenshot not saved"), err.trim() || ("penrose-shot: " + code));
                return;
            }
            const saved = out.trim();
            let title;
            if (saved && wantsCopy)
                title = Strings.t("Скопировано и сохранено", "Copied and saved");
            else if (saved)
                title = Strings.t("Сохранено", "Saved");
            else
                title = Strings.t("Скопировано", "Copied");
            let note = saved ? saved.replace(Quickshell.env("HOME"), "~") : Strings.t("Вставьте через Ctrl+V", "Paste with Ctrl+V");
            if (wantsCopy && root.missingTool("wl-copy"))
                note = Strings.t("Не скопировано, нужен wl-clipboard: ", "Not copied, needs wl-clipboard: ") + root.installHint("wl-copy");
            root.addResult({ kind: "shot", title: title, text: note, path: saved, file: file, w: w, h: h, sticky: false });
        });
    }

    function _ocr(file) {
        if (root.missingTool("tesseract")) {
            root._error(Strings.t("Текст не распознан", "No text read"),
                        Strings.t("Для распознавания нужен tesseract: ", "Text recognition needs tesseract: ") + root.installHint("tesseract"));
            return;
        }
        root._run([root.tool, "ocr", file], "", (code, out, err) => {
            if (code === 1) {
                root.addResult({ kind: "text", title: Strings.t("Текст не найден", "No text found"), text: "", sticky: false });
                return;
            }
            if (code !== 0) {
                root._error(Strings.t("Текст не распознан", "No text read"), err.trim() || ("tesseract: " + code));
                return;
            }
            const copied = !root.missingTool("wl-copy");
            root.addResult({
                kind: "text",
                title: copied ? Strings.t("Текст скопирован", "Text copied") : Strings.t("Распознанный текст", "Recognised text"),
                text: out.replace(/\n+$/, ""),
                sticky: true
            });
        });
    }

    function _qr(file) {
        if (root.missingTool("zbarimg")) {
            root._error(Strings.t("Код не прочитан", "No code read"),
                        Strings.t("Для QR-кодов нужен zbar: ", "QR codes need zbar: ") + root.installHint("zbarimg"));
            return;
        }
        root._run([root.tool, "qr", file], "", (code, out, err) => {
            if (code === 1) {
                root.addResult({ kind: "qr", title: Strings.t("QR-код не найден", "No QR code found"), text: "", sticky: false });
                return;
            }
            if (code !== 0) {
                root._error(Strings.t("Код не прочитан", "No code read"), err.trim() || ("zbarimg: " + code));
                return;
            }
            const copied = !root.missingTool("wl-copy");
            root.addResult({
                kind: "qr",
                title: copied ? Strings.t("QR-код прочитан и скопирован", "QR code read and copied") : Strings.t("QR-код прочитан", "QR code read"),
                text: out.replace(/\n+$/, ""),
                sticky: true
            });
        });
    }

    function copyText(text) {
        // Through stdin, so the text never shows up in the process list.
        root._run([root.tool, "copy-text"], text, () => {});
    }

    // Only web links (from a QR code) or our own saved file are opened.
    function openLink(url) {
        const first = (url ?? "").split("\n")[0];
        if (/^https?:\/\/[^\s]+$/i.test(first))
            Quickshell.execDetached(["xdg-open", first]);
    }

    function open(path) {
        if (path && path.startsWith("/"))
            Quickshell.execDetached(["xdg-open", path]);
    }

    function openFolder() {
        if (root.folder)
            Quickshell.execDetached(["sh", "-c", "mkdir -p \"$1\" && xdg-open \"$1\"", "sh", root.folder]);
    }

    // ----- small process runner: cmd, stdin text, callback(code, stdout, stderr)

    function _run(cmd, input, done) {
        const job = jobComponent.createObject(root, { command: cmd, input: input, done: done });
        job.running = true;
    }

    Component {
        id: jobComponent

        Process {
            id: job

            property string input: ""
            property var done: null
            property int code: -1
            property int pending: 3

            function _step() {
                if (--pending > 0)
                    return;
                if (done)
                    done(code, out.text, err.text);
                job.destroy();
            }

            stdinEnabled: input !== ""
            stdout: StdioCollector {
                id: out
                onStreamFinished: job._step()
            }
            stderr: StdioCollector {
                id: err
                onStreamFinished: job._step()
            }
            onStarted: {
                if (input !== "") {
                    write(input);
                    stdinEnabled = false;
                }
            }
            onExited: c => {
                code = c;
                _step();
            }
        }
    }

    Timer {
        id: countdownTimer
        interval: 1000
        repeat: true
        onTriggered: {
            root.countdown--;
            if (root.countdown <= 0) {
                stop();
                root.phase = "freezing";
                // The countdown card is gone by now; one more beat for the
                // compositor to draw the screen without it.
                freezeDelay.restart();
            }
        }
    }

    Timer {
        id: freezeDelay
        interval: 180
        onTriggered: root._freeze()
    }

    // ----- settings file

    function saveSettings() {
        settingsFile.setText(JSON.stringify({
            frameStyle: root.frameStyle,
            afterCapture: root.afterCapture,
            loupe: root.loupe,
            clickEmpty: root.clickEmpty,
            delay: root.delay,
            lastRect: root.lastRect
        }, null, 2) + "\n");
    }

    FileView {
        id: settingsFile
        path: root.stateFile
        printErrors: false
        atomicWrites: true
        watchChanges: true           // an imported settings file changes it
        onFileChanged: reload()
        onLoaded: {
            try {
                const s = JSON.parse(text());
                if (root.frameStyles.indexOf(s.frameStyle) >= 0)
                    root.frameStyle = s.frameStyle;
                if (["copy,save", "copy", "save"].indexOf(s.afterCapture) >= 0)
                    root.afterCapture = s.afterCapture;
                if (s.clickEmpty === "screen" || s.clickEmpty === "active")
                    root.clickEmpty = s.clickEmpty;
                if (typeof s.loupe === "boolean")
                    root.loupe = s.loupe;
                if (typeof s.delay === "number")
                    root.delay = s.delay;
                if (s.lastRect && typeof s.lastRect.w === "number")
                    root.lastRect = s.lastRect;
            } catch (e) {
                console.warn("Penrose screenshot: bad settings file", root.stateFile, e);
            }
        }
    }

    Process {
        running: true
        command: ["sh", "-c", "[ -n \"$1\" ] && mkdir -p -m 700 \"$1\"; mkdir -p \"$(dirname \"$2\")\"; exec \"$3\" check", "sh", root.runtimeDir, root.stateFile, root.tool]
        stdout: StdioCollector {
            onStreamFinished: {
                const tools = {};
                for (const line of text.split("\n")) {
                    const sp = line.indexOf(" ");
                    if (sp <= 0)
                        continue;
                    const key = line.slice(0, sp);
                    const value = line.slice(sp + 1);
                    if (key === "folder")
                        root.folder = value;
                    else if (key === "tesseract-langs")
                        tools.langs = value;
                    else
                        tools[key] = value === "yes";
                }
                root.tools = tools;
                root.checked = true;
            }
        }
    }

    IpcHandler {
        target: "shot"

        function region(): void { root.start("region", root.delay); }
        function window(): void { root.start("window", root.delay); }
        function screen(): void { root.start("screen", root.delay); }
        function quick(): void { root.start("quick", 0); }
        function text(): void { root.start("text", 0); }
        function qr(): void { root.start("qr", 0); }
        function last(): void {
            if (root.lastRect)
                root.start("last", 0);
            else
                root.start("region", 0);
        }
        function delayed(mode: string, seconds: int): void { root.start(mode, Math.max(0, Math.min(60, seconds))); }
        function menu(): void {
            if (root.phase === "")
                root.menuOpen = !root.menuOpen;
        }
        function cancel(): void {
            root.menuOpen = false;
            root.cancel();
        }
    }
}
