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

    // Switch profile. Instant, no fade (nothing may flash). Programs that
    // follow the profile (kitty, btop, GTK, Qt) are told after the shell.
    function setProfile(id) {
        if (!Profiles.table[id] || id === root.profile)
            return;
        Settings.set("appearance.theme", id);
        Quickshell.execDetached(["sh", "-c",
            "tool=$(cat \"${XDG_STATE_HOME:-$HOME/.local/state}/signalis-penrose/apps/apply-path\" 2>/dev/null); " +
            "[ -n \"$tool\" ] && [ -x \"$tool\" ] && \"$tool\" profile \"$1\"; " +
            "command -v noctalia >/dev/null 2>&1 && noctalia msg color-scheme-set custom \"$2\"; " +
            "command -v penrose-shell >/dev/null 2>&1 && penrose-shell wallpaper \"$1\"; true",
            "sh", id, Profiles.table[id].name[1]]);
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

    // The lock-screen card ("access pass"): paper, ink on it, a softer ink for
    // labels, and a dark field for the password. Not the same as fg and
    // surface, because on light profiles the card must not turn dark.
    readonly property color paper: profileColors.card.paper
    readonly property color ink: profileColors.card.ink
    readonly property color inkSoft: profileColors.card.soft
    readonly property color inkLabel: profileColors.card.label
    readonly property color paperDim: profileColors.card.dim
    readonly property color paperHead: profileColors.card.head
    readonly property color paperHeadFg: profileColors.card.head_fg
    readonly property color inkWarn: profileColors.card.ink_warn
    readonly property color inkAccent: profileColors.card.ink_accent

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
    readonly property bool motion: !Settings.reduceMotion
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
        onLoadFailed: error => {
            if (root.palettePath)
                console.warn("Penrose: palette not found:", root.palettePath);
        }
    }
}
