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
    //   2. $XDG_CONFIG_HOME/noctalia/palettes/Penrose.json (where the README installs it)
    //   3. ~/.config/noctalia/palettes/Penrose.json
    readonly property string palettePath: {
        const override = Quickshell.env("PENROSE_PALETTE");
        if (override)
            return override;
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        const base = xdg ? xdg : Quickshell.env("HOME") + "/.config";
        return base + "/noctalia/palettes/Penrose.json";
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

    // Derived: dimmed text that is still readable on the surface (the palette's
    // outline colour is only ~2.3:1, too dim for text).
    readonly property color textMuted: Qt.tint(fgVariant, Qt.rgba(surface.r, surface.g, surface.b, 0.35))

    // Typography (same families as the Noctalia profile).
    readonly property string fontSans: "IBM Plex Sans"
    readonly property string fontMono: "IBM Plex Mono"
    readonly property int fontSize: 11
    readonly property int fontSizeSmall: 9

    // Geometry. Signalis UI is sharp and terminal-like: no rounding.
    readonly property int barHeight: 32
    readonly property int barPadding: 11
    readonly property int spacing: 7
    readonly property int radius: 0
    readonly property int borderWidth: 1

    // Motion.
    readonly property int animFast: 120
    readonly property int animNormal: 220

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
