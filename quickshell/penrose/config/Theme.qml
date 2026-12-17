pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Penrose design tokens.
// Colours come from the same Penrose.json palette that Noctalia uses, so both
// shells stay in sync while Noctalia is being replaced piece by piece.
// The defaults below mirror noctalia/palettes/Penrose.json and are used until
// the file loads, or when it is missing.
Singleton {
    id: root

    // Palette lookup order:
    //   1. $PENROSE_PALETTE (explicit override)
    //   2. $XDG_CONFIG_HOME/noctalia/palettes/<paletteName>.json, where
    //      paletteName follows Noctalia's custom colour scheme (Penrose by
    //      default; the system menu can switch it)
    readonly property string paletteDir: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        const base = xdg ? xdg : Quickshell.env("HOME") + "/.config";
        return base + "/noctalia/palettes";
    }
    property string paletteName: "Penrose"
    readonly property string paletteStateFile: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/signalis-penrose/palette"
    readonly property string palettePath: {
        const override = Quickshell.env("PENROSE_PALETTE");
        if (override)
            return override;
        return root.paletteDir + "/" + root.paletteName + ".json";
    }
    // Names of the palettes in paletteDir, for the theme switcher.
    property var paletteNames: []

    // Switch the colours of the bar and Noctalia together. Instant, no fade.
    function setPalette(name) {
        if (!name || name === root.paletteName)
            return;
        root.paletteName = name;
        // Remembered here too, for when Noctalia does not run.
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf 'custom %s\\n' \"$2\" > \"$1\"; command -v noctalia >/dev/null && noctalia msg color-scheme-set custom \"$2\"", "sh", root.paletteStateFile, name]);
    }

    // Follow the scheme Noctalia uses ("custom <name>") at start-up.
    Process {
        running: !Quickshell.env("PENROSE_PALETTE")
        command: ["sh", "-c", "noctalia msg color-scheme-get 2>/dev/null || cat \"$2\" 2>/dev/null; echo; ls -1 \"$1\" 2>/dev/null | sed -n 's/\\.json$//p' | sed 's/^/palette /'", "sh", root.paletteDir, root.paletteStateFile]
        stdout: StdioCollector {
            onStreamFinished: {
                const names = [];
                let current = "";
                for (const line of text.split("\n")) {
                    const parts = line.trim().split(" ");
                    if (parts[0] === "palette" && parts[1])
                        names.push(line.trim().slice(8));
                    else if (parts[0] === "custom" && parts[1])
                        current = line.trim().slice(7);
                }
                root.paletteNames = names;
                if (current !== "" && names.indexOf(current) >= 0)
                    root.paletteName = current;
            }
        }
    }

    property var _palette: ({})

    function _pick(key, fallback) {
        const value = root._palette[key];
        return value ? value : fallback;
    }

    // Material-style roles from Penrose.json ("dark" section).
    // Note: QML forbids property names like "onSurface" (they parse as signal
    // handlers), so on_* roles are exposed as fg*.
    readonly property color primary: _pick("primary", "#DF6056")
    readonly property color fgOnPrimary: _pick("on_primary", "#101413")
    readonly property color secondary: _pick("secondary", "#ABBBB4")
    readonly property color tertiary: _pick("tertiary", "#B8B786")
    readonly property color error: _pick("error", "#F4977C")
    readonly property color surface: _pick("surface", "#101413")
    readonly property color fg: _pick("on_surface", "#E4DFD3")
    readonly property color surfaceContainer: _pick("surface_container", "#19201E")
    readonly property color fgVariant: _pick("on_surface_variant", "#ADB9B1")
    readonly property color outline: _pick("outline_variant", "#45534C")
    readonly property color hover: _pick("hover", "#303B35")
    readonly property color shadow: _pick("shadow", "#000000")
    // Not in Penrose.json roles; taken from its terminal section.
    readonly property color fgFaint: "#788780"          // terminal bright black
    readonly property color borderInactive: "#3B4741"   // terminal selection_bg

    // Dimmed text that is still readable on the surface: terminal bright
    // black, 4.9:1 on #101413 (the palette's outline is only ~2.3:1).
    readonly property color textMuted: fgFaint

    // Typography (design "Протокол"):
    //   Plex Sans for text, Plex Sans Condensed for large figures (clock),
    //   Plex Mono only for paths, commands and key caps.
    readonly property string fontSans: "IBM Plex Sans"
    readonly property string fontCondensed: "IBM Plex Sans Condensed"
    readonly property string fontMono: "IBM Plex Mono"

    // Plex Sans Condensed has Latin only. Cyrillic set in it falls back to
    // whatever fontconfig picks (a pixel font on some systems), so text that
    // may be Russian goes through this and gets regular Plex Sans instead.
    function displayFont(text) {
        return /[^\u0000-\u024F\u2000-\u206F]/.test(text ?? "") ? fontSans : fontCondensed;
    }
    readonly property int fontSize: 13
    readonly property int fontSizeSmall: 11
    readonly property int clockSize: 18

    // Geometry.
    readonly property int barHeight: 40
    readonly property int barPadding: 14
    readonly property int spacing: 12
    readonly property int logoSize: 20
    readonly property int radius: 0
    readonly property int borderWidth: 1
    // Red marks only "current/selected": a 2 px underline (active workspace)
    // or a 3 px left stripe (selected row).
    readonly property int activeUnderline: 2
    readonly property int selectedStripe: 3

    // Motion. Nothing ever moves or blinks on its own (photosensitivity).
    // Animations only answer user actions and can be turned off with
    // PENROSE_REDUCE_MOTION=1.
    readonly property bool motion: Quickshell.env("PENROSE_REDUCE_MOTION") !== "1"
    readonly property int animFast: motion ? 120 : 0
    readonly property int animNormal: motion ? 200 : 0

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
        onLoadFailed: error => console.warn("Penrose: palette not found, using built-in colours:", root.palettePath)
    }
}
