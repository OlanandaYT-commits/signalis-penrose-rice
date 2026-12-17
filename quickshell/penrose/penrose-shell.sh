#!/usr/bin/env bash
# Turns the Penrose bar on in place of the Noctalia bar, and back.
#
#   penrose-shell.sh wallpaper  wallpaper of the current colour profile
#   penrose-shell.sh on       Penrose bar, notifications and wallpaper, Noctalia keeps the rest
#   penrose-shell.sh off      everything back as it was
#   penrose-shell.sh status
#   penrose-shell.sh remove   "off", then delete the installed copy and this command
#
# "on" copies this folder to ~/.config/quickshell/penrose and installs itself as
# ~/.local/bin/penrose-shell, so "penrose-shell off" works from any terminal.
# Noctalia keeps running for the lock screen, the launcher and the password
# window; its bar, sound/brightness level and notifications are turned off.
# PENROSE_NOTIFICATIONS=off penrose-shell.sh on   leaves notifications to Noctalia.
# PENROSE_CLIPBOARD=off penrose-shell.sh on       keeps no clipboard history.
# PENROSE_CLIPBOARD_LIMIT_GB=3 penrose-shell.sh on  history size limit (default 2 GB).
set -euo pipefail

src="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
# Run as ~/.local/bin/penrose-shell: the shell files are in the installed copy.
[[ -f "$src/shell.qml" ]] || src="$cfg/quickshell/penrose"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
state="${XDG_STATE_HOME:-$HOME/.local/state}/signalis-penrose"
qs_dir="$cfg/quickshell/penrose"
noctalia_file="$cfg/noctalia/zzzzzz-penrose-shell.toml"
niri_cfg="$cfg/niri/config.kdl"
niri_file="$cfg/niri/penrose-shell.kdl"
include_line='include "penrose-shell.kdl"'
include_marker='// Penrose bar (added by penrose-shell.sh)'
wallpaper="$data/signalis-penrose/penrose-wallpaper.png"
saved_wallpaper="$state/wallpaper-before-penrose-shell"
bin="$HOME/.local/bin/penrose-shell"
# Penrose shows notifications unless PENROSE_NOTIFICATIONS=off is set for "on".
notifications="${PENROSE_NOTIFICATIONS:-on}"
[[ "$notifications" == off ]] || notifications=on
# The bar keeps a clipboard history (cliphist) unless PENROSE_CLIPBOARD=off.
# The variable is only passed on when it is "off": an "on" would lock the
# switch in the settings window (~/.config/penrose/settings.json).
clipboard_env=""
[[ "${PENROSE_CLIPBOARD:-on}" != off ]] || clipboard_env="PENROSE_CLIPBOARD=off"
clipboard="${PENROSE_CLIPBOARD:-on}"
[[ "$clipboard" == off ]] || clipboard=on
# Size limit of the clipboard history in GB (default 2); the oldest entries go first.
clip_limit_env=""
[[ "${PENROSE_CLIPBOARD_LIMIT_GB:-}" =~ ^[0-9]+([.][0-9]+)?$ ]] && clip_limit_env="PENROSE_CLIPBOARD_LIMIT_GB=$PENROSE_CLIPBOARD_LIMIT_GB"

# Icon theme for tray and app icons. Without one Quickshell only finds the
# few icons in hicolor and draws the rest as a checkerboard.
icon_theme() {
    local t d
    for t in ${PENROSE_ICON_THEME:-} Papirus-Dark Papirus breeze-dark breeze Adwaita; do
        for d in "${XDG_DATA_HOME:-$HOME/.local/share}/icons" /usr/local/share/icons /usr/share/icons; do
            [[ -f "$d/$t/index.theme" ]] && { printf '%s' "$t"; return; }
        done
    done
    printf 'hicolor'
}
icons="$(icon_theme)"

say() { printf '▌ %s\n' "$*"; }
# msg "English" "Русский": follows PENROSE_LANG, then the locale.
msg() {
    local l="${PENROSE_LANG:-${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}}"
    if [[ "$l" == ru* ]]; then printf '%s' "$2"; else printf '%s' "$1"; fi
}
die() { printf '✗ %s\n' "$*" >&2; exit 1; }

# Name of the colour profile in settings.json ("penrose" when unset).
current_profile() {
    local p
    p="$(grep -o '"appearance.theme" *: *"[a-z]*"' "${XDG_CONFIG_HOME:-$HOME/.config}/penrose/settings.json" 2>/dev/null | sed 's/.*: *"\(.*\)"/\1/')"
    case "$p" in medbay|amber|poster|frost) echo "$p" ;; *) echo penrose ;; esac
}

pick_wallpaper() {
    local prof="${1:-penrose}" suffix=""
    # Pick the asset closest to the screen's aspect ratio.
    local size w h
    size="$(niri msg --json outputs 2>/dev/null | grep -o '"width":[0-9]*,"height":[0-9]*' | head -n1 || true)"
    w="${size#*\"width\":}"; w="${w%%,*}"; h="${size##*:}"
    if [[ -n "$w" && -n "$h" && "$h" -gt 0 ]] && (( w * 10 / h < 16 )); then
        suffix="-2160x1440"   # 3:2
    fi
    if [[ "$prof" == penrose ]]; then
        echo "$src/assets/penrose-wallpaper$suffix.png"
    else
        echo "$src/assets/wallpapers/$prof$suffix.png"
    fi
}

strip_include() {
    [[ -f "$niri_cfg" ]] || return 0
    local tmp
    tmp="$(mktemp)"
    grep -Fxv "$include_line" "$niri_cfg" | grep -Fxv "$include_marker" > "$tmp" || true
    sed -e ':a' -e '/^\n*$/{$d;N;ba' -e '}' "$tmp" > "$niri_cfg"
    rm -f "$tmp"
}

# A Quickshell built against an older Qt can crash while quitting; its crash
# handler then starts the bar again. Keep asking until no instance is left, so
# a restart never ends up with two bars.
stop_bar() {
    local quiet=0
    for _ in $(seq 1 30); do
        # A here-string, not a pipe: with pipefail, "qs | grep -q" can report
        # failure when grep stops reading early.
        if grep -Fq "Config path: $qs_dir/shell.qml" <<< "$(qs list --all 2>/dev/null || true)"; then
            quiet=0
            qs -c penrose kill >/dev/null 2>&1 || true
        else
            # The crash handler restarts after a short delay: only trust
            # "nothing running" once it has held for about 3 seconds.
            quiet=$((quiet + 1))
            (( quiet >= 5 )) && return 0
        fi
        sleep 0.6
    done
}

# Binds for penrose-shell.kdl. niri takes only one "binds" block per file,
# so every feature adds its lines here and write_binds writes them once.
bind_lines=()
write_binds() {
    (( ${#bind_lines[@]} )) || return 0
    { printf '\nbinds {\n'; printf '    %s\n' "${bind_lines[@]}"; printf '}\n'; } >> "$niri_file"
}

turn_on() {
    command -v qs >/dev/null || die "Quickshell (qs) is not installed"
    command -v noctalia >/dev/null || die "Noctalia is not installed"
    [[ -f "$niri_cfg" ]] || die "$niri_cfg not found"
    mkdir -p "$state" "$(dirname "$wallpaper")" "$HOME/.local/bin"

    # Stop a running bar first: it watches its files and would reload half-copied ones.
    stop_bar
    say "Copying the shell to $qs_dir"
    if [[ -e "$qs_dir" && ! -f "$qs_dir/.penrose-shell" ]]; then
        die "$qs_dir exists and was not made by this script; move it away first"
    fi
    if [[ "$src" != "$qs_dir" ]]; then
        rm -rf "$qs_dir"
        mkdir -p "$(dirname "$qs_dir")"
        cp -R "$src" "$qs_dir"
    fi
    touch "$qs_dir/.penrose-shell"
    install -m755 "$qs_dir/penrose-shell.sh" "$bin"

    say "Starting the bar with Niri"
    printf '%s\n%s\n' "// Written by penrose-shell.sh; \"penrose-shell off\" removes it." \
        "spawn-at-startup \"env\" \"PENROSE_POLKIT=off\" \"PENROSE_NOTIFICATIONS=$notifications\" ${clipboard_env:+\"$clipboard_env\"} ${clip_limit_env:+\"$clip_limit_env\"} \"QS_ICON_THEME=$icons\" \"qs\" \"-n\" \"-c\" \"penrose\"" > "$niri_file"
    # Mod+V opens the Penrose clipboard. This file is included last, so this
    # bind wins over an older Mod+V; "off" removes it and the old one is back.
    if [[ "$clipboard" == on ]]; then
        bind_lines+=("Mod+V repeat=false hotkey-overlay-title=\"$(msg "Clipboard" "Буфер обмена")\" { spawn \"qs\" \"-c\" \"penrose\" \"ipc\" \"call\" \"clipboard\" \"toggle\"; }")
    fi
    write_binds
    if ! grep -Fxq "$include_line" "$niri_cfg"; then
        cp -p "$niri_cfg" "$state/config.kdl.before-penrose-shell"
        printf '\n%s\n%s\n' "$include_marker" "$include_line" >> "$niri_cfg"
    fi
    if ! niri validate -c "$niri_cfg" >/dev/null 2>&1; then
        strip_include; rm -f "$niri_file"
        die "niri does not accept the config, nothing changed"
    fi

    say "Hiding the Noctalia bar"
    # The Penrose bar draws its own sound/brightness level, so Noctalia's is off too.
    printf '%s\n%s\n%s\n\n%s\n%s\n' "# Written by penrose-shell.sh; \"penrose-shell off\" removes it." \
        "[bar.default]" "enabled = false" "[osd]" "enabled = false" > "$noctalia_file"
    # Only one notification daemon can run: Noctalia lets go of it on reload.
    if [[ "$notifications" == on ]]; then
        printf '\n%s\n%s\n' "[notification]" "enable_daemon = false" >> "$noctalia_file"
    fi
    noctalia msg config-reload >/dev/null 2>&1 || true

    say "Setting the Penrose wallpaper"
    if [[ ! -f "$saved_wallpaper" ]]; then
        noctalia msg wallpaper-get 2>/dev/null > "$saved_wallpaper" || true
    fi
    cp "$(pick_wallpaper "$(current_profile)")" "$wallpaper"
    noctalia msg wallpaper-set "$wallpaper" >/dev/null 2>&1 || true

    stop_bar
    # Noctalia keeps the password window; two polkit agents would fight.
    niri msg action spawn -- env PENROSE_POLKIT=off PENROSE_NOTIFICATIONS="$notifications" ${clipboard_env:+"$clipboard_env"} ${clip_limit_env:+"$clip_limit_env"} QS_ICON_THEME="$icons" qs -n -c penrose >/dev/null
    say "Done. To go back to the Noctalia bar: penrose-shell off"
}

turn_off() {
    say "Stopping the Penrose bar"
    stop_bar
    strip_include
    rm -f "$niri_file"

    say "Showing the Noctalia bar"
    rm -f "$noctalia_file"
    noctalia msg config-reload >/dev/null 2>&1 || true

    if [[ -s "$saved_wallpaper" ]]; then
        say "Putting the old wallpaper back"
        noctalia msg wallpaper-set "$(head -n1 "$saved_wallpaper")" >/dev/null 2>&1 || true
    fi
    rm -f "$saved_wallpaper"
    [[ "${1:-}" == removing ]] && return 0
    say "Done. The Penrose files stay in $qs_dir; \"penrose-shell on\" turns the bar on again."
}

case "${1:-}" in
    on) turn_on ;;
    off) turn_off ;;
    remove)
        turn_off removing
        if [[ -f "$qs_dir/.penrose-shell" ]]; then
            say "Removing $qs_dir and $bin"
            rm -rf "$qs_dir"
        fi
        rm -f "$bin"
        ;;
    wallpaper)
        # Follow the colour profile (the shell calls this when it changes).
        [[ -f "$saved_wallpaper" ]] || exit 0
        prof="${2:-$(current_profile)}"
        case "$prof" in penrose|medbay|amber|poster|frost) ;; *) exit 2 ;; esac
        target="${wallpaper%.png}-$prof.png"
        cp "$(pick_wallpaper "$prof")" "$target"
        noctalia msg wallpaper-set "$target" >/dev/null 2>&1 || true
        ;;
    status)
        if [[ -f "$noctalia_file" ]]; then echo "Penrose bar: on"; else echo "Penrose bar: off"; fi ;;
    *) sed -n '2,15p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
