pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Penrose design tokens.
// Colours come from the colour profile (config/Profiles.qml, generated from
// tools/profiles.py by tools/build-themes.py).
Singleton {
    id: root

    // Colour profile: one of Profiles.order (penrose, medbay, amber, poster,
    // frost). Chosen in the quick menu or the settings window, stored in
    // settings.json as "appearance.theme", and followed live by every part of
    // the shell, including the lock screen process.
    readonly property string profile: {
        const id = Settings.value("appearance.theme");
        return Profiles.table[id] ? id : "penrose";
    }
    readonly property var profileColors: Profiles.table[profile]
    readonly property bool light: profileColors.mode === "light"
    readonly property var profileIds: Profiles.order

    // Display name and one-line mood of a profile, in the interface language.
    function profileName(id) {
        return Strings.t(Profiles.table[id].name[0], Profiles.table[id].name[1]);
    }
    function profileMood(id) {
        return Strings.t(Profiles.table[id].mood[0], Profiles.table[id].mood[1]);
    }

    // Switch profile. On niri the old picture cross-fades into the new one
    // (never with "No animations"). Programs that follow the profile (kitty,
    // btop, GTK, Qt) are told after the shell.
    // Between dark and light at most one switch a second, so a held or mashed
    // key cannot make the whole screen flash (photosensitivity).
    function setProfile(id) {
        if (!Profiles.table[id] || id === (switcher.pending || root.profile))
            return;
        if (Profiles.table[id].mode !== Profiles.table[switcher.pending || root.profile].mode) {
            if (modeCooldown.running)
                return;
            modeCooldown.start();
        }
        switcher.pending = id;
        if (!root.motion)
            root._applyProfile();
        else if (!switcher.running)
            switcher.running = true;
    }

    function _applyProfile() {
        const id = switcher.pending;
        switcher.pending = "";
        if (!id || id === root.profile)
            return;
        // Remember the last dark and the last light profile for setMode().
        root._rememberProfile(root.profile);
        root._rememberProfile(id);
        Settings.set("appearance.theme", id);
        root.notifyPrograms(id);
    }

    // Tells programs and the wallpaper about a profile that is already saved.
    function notifyPrograms(id) {
        if (!Profiles.table[id])
            return;
        Quickshell.execDetached(["sh", "-c",
            "tool=$(cat \"${XDG_STATE_HOME:-$HOME/.local/state}/signalis-penrose/apps/apply-path\" 2>/dev/null); " +
            "[ -n \"$tool\" ] && [ -x \"$tool\" ] && \"$tool\" profile \"$1\"; " +
            "command -v noctalia >/dev/null 2>&1 && noctalia msg color-scheme-set custom \"$2\"; " +
            "command -v penrose-shell >/dev/null 2>&1 && penrose-shell wallpaper \"$1\"; true",
            "sh", id, Profiles.table[id].name[1]]);
    }

    function _rememberProfile(id) {
        Settings.set(Profiles.table[id].mode === "light" ? "appearance.lastLight" : "appearance.lastDark", id);
    }

    // "dark" or "light": the profile last used in that mode.
    function setMode(mode) {
        const current = switcher.pending || root.profile;
        if ((mode !== "dark" && mode !== "light") || Profiles.table[current].mode === mode)
            return;
        let id = Settings.value(mode === "light" ? "appearance.lastLight" : "appearance.lastDark");
        if (!Profiles.table[id] || Profiles.table[id].mode !== mode)
            id = mode === "light" ? "poster" : "penrose";
        root.setProfile(id);
    }
    function toggleMode() {
        root.setMode(Profiles.table[switcher.pending || root.profile].mode === "light" ? "dark" : "light");
    }

    // niri keeps the old frame on screen for the delay, then cross-fades.
    Process {
        id: switcher
        property string pending: ""
        command: ["sh", "-c", "niri msg action do-screen-transition --delay-ms 400 >/dev/null 2>&1; true"]
        onExited: root._applyProfile()
    }
    Timer {
        id: modeCooldown
        interval: 1000
    }

    // qs -c penrose ipc call theme toggle     (or: theme set dark|light, theme get)
    IpcHandler {
        target: "theme"

        function toggle(): void {
            root.toggleMode();
        }
        function set(mode: string): void {
            root.setMode(mode.toLowerCase());
        }
        function get(): string {
            return root.profileColors.mode;
        }
    }

    // PENROSE_PALETTE=file.json still loads a Noctalia-style palette over the
    // profile (for trying colours by hand).
    readonly property string palettePath: Quickshell.env("PENROSE_PALETTE")
    property var _palette: ({})

    function _pick(key, fallback) {
        const value = root._palette[key];
        return value ? value : fallback;
    }

    // Roles. Note: QML forbids property names like "onSurface" (they parse as
    // signal handlers), so on_* roles are exposed as fg*.
    readonly property color primary: _pick("primary", profileColors.accent)
    readonly property color fgOnPrimary: _pick("on_primary", profileColors.on_accent)
    readonly property color secondary: _pick("secondary", profileColors.secondary)
    readonly property color tertiary: _pick("tertiary", profileColors.tertiary)
    readonly property color error: _pick("error", profileColors.warn)
    readonly property color surface: _pick("surface", profileColors.bg)
    readonly property color fg: _pick("on_surface", profileColors.fg)
    readonly property color surfaceContainer: _pick("surface_container", profileColors.panel)
    readonly property color fgVariant: _pick("on_surface_variant", profileColors.fg2)
    readonly property color outline: _pick("outline_variant", profileColors.line)
    readonly property color hover: _pick("hover", profileColors.hover)
    readonly property color shadow: "#000000"
    readonly property color fgFaint: profileColors.faint
    readonly property color borderInactive: profileColors.sel

    // Dimmed text that is still readable on the surface (4.5:1 or more in
    // every profile, checked by tools/profiles.py).
    readonly property color textMuted: profileColors.muted

    // Typography (design "Протокол"):
    //   Plex Sans for text, Plex Sans Condensed for large figures (clock),
    //   Plex Mono only for paths, commands and key caps.
    // In the pixel look with the pixel font on, Sans and Condensed become
    // Tiny5 (OFL, bundled in assets/fonts, has Cyrillic). Mono stays Plex
    // Mono so paths and commands stay easy to read.
    readonly property string fontSans: pixelText ? tiny5.name : "IBM Plex Sans"
    readonly property string fontCondensed: pixelText ? tiny5.name : "IBM Plex Sans Condensed"
    readonly property string fontMono: "IBM Plex Mono"

    // Plex Sans Condensed has Latin only. Cyrillic set in it falls back to
    // whatever fontconfig picks (a pixel font on some systems), so text that
    // may be Russian goes through this and gets regular Plex Sans instead.
    function displayFont(text) {
        return pixelText || /[^\u0000-\u024F\u2000-\u206F]/.test(text ?? "") ? fontSans : fontCondensed;
    }
    readonly property int fontSize: 13
    readonly property int fontSizeSmall: 11
    readonly property int clockSize: 18

    // Look. Smooth by default: soft corners, a light lip on top of raised
    // surfaces, a soft shadow under floating panels. The pixel look (idea from
    // angelOS, see CREDITS.md) swaps them for stepped corners, full bevels,
    // hard offset shadows and segmented meters. It never moves or blinks.
    //   PENROSE_PIXEL=on|off  wins when set;
    //   otherwise $XDG_CONFIG_HOME/penrose/look.json {"pixel": true}, which
    //   `penrose-shell pixel on|off` and the quick panel write. Live.
    // Inside the pixel look the pixel font is a second switch, off by default:
    //   PENROSE_PIXEL_FONT=on|off, or {"pixelFont": true} in look.json.
    readonly property string configDir: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        return (xdg ? xdg : Quickshell.env("HOME") + "/.config") + "/penrose";
    }
    readonly property string lookPath: configDir + "/look.json"
    readonly property string _pixelEnv: (Quickshell.env("PENROSE_PIXEL") ?? "").toLowerCase()
    readonly property bool pixelLocked: _pixelEnv !== ""
    property bool _pixelFile: false
    readonly property bool pixel: pixelLocked ? ["on", "1", "yes", "true"].indexOf(_pixelEnv) >= 0 : _pixelFile

    readonly property string _fontEnv: (Quickshell.env("PENROSE_PIXEL_FONT") ?? "").toLowerCase()
    readonly property bool pixelFontLocked: _fontEnv !== ""
    property bool _pixelFontFile: false
    readonly property bool pixelFont: pixelFontLocked ? ["on", "1", "yes", "true"].indexOf(_fontEnv) >= 0 : _pixelFontFile
    // The pixel font is used only inside the pixel look, once it has loaded.
    readonly property bool pixelText: pixel && pixelFont && tiny5.status === FontLoader.Ready

    function _writeLook() {
        // The folder may not exist yet; the file watcher picks the change up.
        lookWriter.command = ["sh", "-c", 'mkdir -p "$1" && printf "%s\\n" "$2" > "$1/look.json"', "sh", root.configDir,
                              JSON.stringify({ pixel: root._pixelFile, pixelFont: root._pixelFontFile })];
        lookWriter.running = true;
    }
    function setPixel(on) {
        root._pixelFile = on;
        root._writeLook();
    }
    function setPixelFont(on) {
        root._pixelFontFile = on;
        root._writeLook();
    }

    FontLoader {
        id: tiny5
        source: Qt.resolvedUrl("../assets/fonts/Tiny5-Regular.ttf")
    }
    FontLoader {
        source: Qt.resolvedUrl("../assets/fonts/Tiny5-Bold.ttf")
    }

    Process {
        id: lookWriter
    }

    // qs -c penrose ipc call look pixel on|off   (or: look toggle)
    // qs -c penrose ipc call look font on|off    (pixel font inside the pixel look)
    IpcHandler {
        target: "look"

        function pixel(on: string): void {
            root.setPixel(["on", "1", "yes", "true"].indexOf(on.toLowerCase()) >= 0);
        }
        function toggle(): void {
            root.setPixel(!root.pixel);
        }
        function font(on: string): void {
            root.setPixelFont(["on", "1", "yes", "true"].indexOf(on.toLowerCase()) >= 0);
        }
    }

    // One "art pixel": the step of corners and bevels in the pixel look.
    readonly property int px: pixel ? 2 : 1
    // Stepped corners (pixel look) or round ones (smooth look).
    readonly property int cornerStep: pixel ? 3 : 0
    readonly property int radius: pixel ? 0 : 8
    readonly property int radiusSmall: pixel ? 0 : 5

    // Mix two palette colours; every surface tone below is a blend of
    // Penrose.json roles, so a new palette restyles them too.
    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t);
    }
    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
    // Surfaces, from deepest to highest.
    readonly property color well: mix(surface, shadow, light ? 0.12 : 0.35) // inputs, tracks, sunken
    readonly property color panel: surfaceContainer                     // panels, popups
    readonly property color strip: mix(surfaceContainer, fg, 0.045)     // title strip of a panel
    readonly property color face: mix(surfaceContainer, fg, 0.06)       // buttons, keys
    readonly property color faceHover: hover
    readonly property color faceSelected: mix(hover, fg, 0.06)
    readonly property color lip: alpha(fg, pixel ? 0.16 : 0.07)          // light top edge
    readonly property color shade: alpha(shadow, pixel ? 0.55 : 0.0)     // dark bottom edge (pixel look)
    readonly property color edge: pixel ? mix(outline, shadow, 0.35) : outline
    readonly property color divider: alpha(outline, 0.7)

    // Geometry.
    readonly property int barHeight: 40
    readonly property int barPadding: 14
    readonly property int spacing: 12
    readonly property int logoSize: 20
    readonly property int borderWidth: 1
    // Red marks only "current/selected": a 2 px underline (active workspace)
    // or a 3 px left stripe (selected row).
    readonly property int activeUnderline: 2
    readonly property int selectedStripe: 3

    // Motion. Nothing ever moves or blinks on its own (photosensitivity).
    // Animations only answer user actions and can be turned off with
    // PENROSE_REDUCE_MOTION=1.
    readonly property bool motion: !Settings.reduceMotion && !Modes.game
    readonly property int animFast: motion ? 120 : 0
    readonly property int animNormal: motion ? 200 : 0

    FileView {
        id: lookFile
        path: root.lookPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const look = JSON.parse(text());
                root._pixelFile = look.pixel === true;
                root._pixelFontFile = look.pixelFont === true;
            } catch (e) {
                root._pixelFile = false;
                root._pixelFontFile = false;
            }
        }
    }

    FileView {
        id: paletteFile
        path: root.palettePath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const parsed = JSON.parse(text());
                root._palette = parsed.dark ? parsed.dark : parsed;
            } catch (e) {
                console.warn("Penrose: cannot parse palette", root.palettePath, e);
            }
        }
        onLoadFailed: error => {
            if (root.palettePath)
                console.warn("Penrose: palette not found:", root.palettePath);
        }
    }
}
