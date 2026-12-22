#!/usr/bin/env bash
# Turns the Penrose bar on in place of the Noctalia bar, and back.
#
#   penrose-shell.sh wallpaper  wallpaper of the current colour profile
#   penrose-shell.sh on       Penrose bar, notifications and wallpaper, Noctalia keeps the rest
#   penrose-shell.sh off      everything back as it was
#   penrose-shell.sh status
#   penrose-shell.sh pixel on|off   pixel look (stepped corners, hard shadows) or smooth
#   penrose-shell.sh pixel-font on|off   pixel font (Tiny5) inside the pixel look
#   penrose-shell.sh noctalia off   Penrose does everything: lock screen (also
#                                   before sleep and on lid close), launcher,
#                                   password window, wallpaper; Noctalia stops
#   penrose-shell.sh noctalia on    Noctalia comes back as before
#   penrose-shell.sh polkit on      the Penrose administrator password window
#                                   in place of another agent (hyprpolkitagent...)
#   penrose-shell.sh polkit off     the other agent comes back
#   penrose-shell.sh settings export|import FILE   settings to a file and back
#   penrose-shell.sh settings undo   as before the last import
#   penrose-shell.sh remove   "off", then delete the installed copy and this command
#
# The first install shows a short first-run window once; an update never does.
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
# Present while "noctalia off" is in effect.
noctalia_off_mark="$state/noctalia-off"
noctalia_spawn_mark='// penrose-shell noctalia off: '
lock_qml="$qs_dir/lock.qml"
# Present while "polkit on" is in effect; holds the agent services it stopped.
polkit_mark="$state/polkit-penrose"
polkit_units=(hyprpolkitagent.service polkit-gnome-authentication-agent-1.service plasma-polkit-agent.service polkit-kde-authentication-agent-1.service lxpolkit.service mate-polkit.service)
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
# Like the clipboard switch, passed on only when set, so the settings
# window can change it otherwise.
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

# Setting from settings.json (string value), "" when missing.
setting_str() {
    grep -o "\"$1\" *: *\"[^\"]*\"" "${XDG_CONFIG_HOME:-$HOME/.config}/penrose/settings.json" 2>/dev/null \
        | head -n1 | sed 's/^[^:]*: *"\(.*\)"$/\1/' || true
}

pick_wallpaper() {
    local prof="${1:-penrose}" suffix="" style custom
    style="$(setting_str wallpaper.style)"
    custom="$(setting_str wallpaper.custom)"
    # Own picture: used as it is while the file exists.
    if [[ "$style" == custom && -f "$custom" ]]; then
        echo "$custom"
        return
    fi
    # Pick the asset closest to the screen's aspect ratio.
    local size w h
    size="$(niri msg --json outputs 2>/dev/null | grep -o '"width":[0-9]*,"height":[0-9]*' | head -n1 || true)"
    w="${size#*\"width\":}"; w="${w%%,*}"; h="${size##*:}"
    if [[ -n "$w" && -n "$h" && "$h" -gt 0 ]] && (( w * 10 / h < 16 )); then
        suffix="-2160x1440"   # 3:2
    fi
    case "$style" in grid|radar|scan|plain|orbit|tower|bulkhead|tribar)
        echo "$src/assets/wallpapers/$style-$prof$suffix.png"
        return ;;
    esac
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

# Screenshot keys. Only keys that no niri config of yours uses yet are added,
# so your own shortcuts stay as they are (niri refuses two binds on one key).
# Print, Ctrl+Print, Alt+Print and Mod+Shift+S stay with whatever they do now.
shot_keys=(
    "Mod+Print|menu|Screenshot menu"
    "Mod+Shift+Print|region|Screenshot: area, window, tools"
    "Mod+Ctrl+Print|text|Screenshot: read text"
    "Mod+Alt+Print|qr|Screenshot: read QR code"
)

key_taken() {
    # True when a bind for this key (case-insensitive) is in any .kdl under niri/
    # other than the file this script writes.
    local key="$1" f
    for f in "$cfg"/niri/*.kdl; do
        [[ -f "$f" && "$f" != "$niri_file" ]] || continue
        grep -Eiq "^[[:space:]]*${key//+/\\+}([[:space:]]|\{)" "$f" && return 0
    done
    return 1
}

noctalia_off() { [[ -f "$noctalia_off_mark" ]]; }

# Keys that start Noctalia actions in your niri config, pointed at Penrose
# instead. Only keys found there are bound, with their own options
# (allow-when-locked and so on); keys already in bind_lines are left alone.
add_noctalia_binds() {
    local f line key opts args cmd taken
    for f in "$cfg"/niri/*.kdl; do
        [[ -f "$f" && "$f" != "$niri_file" ]] || continue
        while IFS= read -r line; do
            [[ "$line" == *'spawn "noctalia" "msg"'* ]] || continue
            line="${line#"${line%%[![:space:]]*}"}"
            [[ "$line" == //* ]] && continue
            key="${line%%[[:space:]\{]*}"
            opts="${line#"$key"}"; opts="${opts%%\{*}"
            args="${line#*\"msg\"}"; args="${args%%;*}"
            args="$(grep -o '"[^"]*"' <<< "$args" | tr -d '"' | tr '\n' ' ')"
            args="${args% }"
            case "$args" in
                "panel-toggle launcher") cmd='"qs" "-c" "penrose" "ipc" "call" "launcher" "toggle"' ;;
                "session lock") cmd="\"$qs_dir/bin/penrose-session\" \"lock\"" ;;
                "session lock-and-suspend") cmd="\"$qs_dir/bin/penrose-session\" \"suspend\"" ;;
                "panel-toggle session") cmd='"qs" "-c" "penrose" "ipc" "call" "power" "toggle"' ;;
                "settings-toggle")
                    if [[ -d "$qs_dir/settings" ]]; then cmd='"qs" "-c" "penrose" "ipc" "call" "settings" "toggle"'
                    else cmd='"qs" "-c" "penrose" "ipc" "call" "popup" "toggle" "system"'; fi ;;
                "panel-toggle clipboard") cmd='"qs" "-c" "penrose" "ipc" "call" "clipboard" "toggle"' ;;
                theme-mode-toggle) cmd='"qs" "-c" "penrose" "ipc" "call" "theme" "toggle"' ;;
                "theme-mode-set dark") cmd='"qs" "-c" "penrose" "ipc" "call" "theme" "set" "dark"' ;;
                "theme-mode-set light") cmd='"qs" "-c" "penrose" "ipc" "call" "theme" "set" "light"' ;;
                volume-up) cmd='"wpctl" "set-volume" "-l" "1.0" "@DEFAULT_AUDIO_SINK@" "5%+"' ;;
                volume-down) cmd='"wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "5%-"' ;;
                volume-mute) cmd='"wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle"' ;;
                mic-mute) cmd='"wpctl" "set-mute" "@DEFAULT_AUDIO_SOURCE@" "toggle"' ;;
                "media next") cmd='"playerctl" "next"' ;;
                "media previous") cmd='"playerctl" "previous"' ;;
                "media toggle") cmd='"playerctl" "play-pause"' ;;
                "media pause") cmd='"playerctl" "pause"' ;;
                "media stop") cmd='"playerctl" "stop"' ;;
                brightness-up) cmd='"qs" "-c" "penrose" "ipc" "call" "osd" "brightnessUp"' ;;
                brightness-down) cmd='"qs" "-c" "penrose" "ipc" "call" "osd" "brightnessDown"' ;;
                screenshot-region|screenshot-fullscreen|screenshot-window)
                    [[ -d "$qs_dir/screenshot" ]] || continue
                    case "$args" in
                        screenshot-region) cmd='"qs" "-c" "penrose" "ipc" "call" "shot" "region"' ;;
                        screenshot-fullscreen) cmd='"qs" "-c" "penrose" "ipc" "call" "shot" "screen"' ;;
                        *) cmd='"qs" "-c" "penrose" "ipc" "call" "shot" "window"' ;;
                    esac ;;
                *) continue ;;   # nothing like it in Penrose: the key stays as it is
            esac
            taken=0
            for l in "${bind_lines[@]}"; do [[ "${l%% *}" == "$key" ]] && taken=1; done
            (( taken )) && continue
            opts="$(sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//; s/ Noctalia"/"/' <<< "$opts")"
            # A held key must not keep switching between dark and light.
            [[ "$args" == theme-mode-* && "$opts" != *repeat=* ]] && opts="repeat=false${opts:+ $opts}"
            bind_lines+=("$key${opts:+ $opts} { spawn $cmd; }")
        done < "$f"
    done
}

# The lid: when it is closed, Penrose locks and then sleeps, but only where
# the old lid action went through Noctalia (otherwise logind already sleeps
# and Penrose locks before that on its own).
write_lid() {
    grep -Eqs '^[[:space:]]*lid-close[[:space:]].*noctalia' "$cfg"/niri/*.kdl || return 0
    printf '\nswitch-events {\n    lid-close { spawn "%s" "suspend"; }\n}\n' "$qs_dir/bin/penrose-session" >> "$niri_file"
}

lock_running() { grep -Fq "Config path: $lock_qml" <<< "$(qs list --all 2>/dev/null || true)"; }

start_lock() {
    lock_running && return 0
    niri msg action spawn -- qs -n -p "$lock_qml" >/dev/null
    for _ in $(seq 1 25); do
        sleep 0.4
        lock_running && grep -q 'target lock' <<< "$(qs -p "$lock_qml" ipc show 2>/dev/null)" && return 0
    done
    return 1
}

# The list of all open windows. Mod+Tab stays niri's own overview; this key
# is only added when no niri config of yours uses it.
add_window_list_bind() {
    local key="Mod+Alt+Tab"
    if key_taken "$key"; then
        say "Key $key is already yours, the window list has no key (use: qs -c penrose ipc call windows toggle)" >&2
        return 0
    fi
    bind_lines+=("$key repeat=false hotkey-overlay-title=\"$(msg "Window list" "Список окон")\" { spawn \"qs\" \"-c\" \"penrose\" \"ipc\" \"call\" \"windows\" \"toggle\"; }")
}

# The key cheatsheet, on Mod+F1 when that key is free.
add_cheatsheet_bind() {
    local key="Mod+F1"
    if key_taken "$key"; then
        say "Key $key is already yours, the key cheatsheet has no key (use: qs -c penrose ipc call keys toggle)" >&2
        return 0
    fi
    bind_lines+=("$key repeat=false hotkey-overlay-title=\"$(msg "Key cheatsheet" "Шпаргалка клавиш")\" { spawn \"qs\" \"-c\" \"penrose\" \"ipc\" \"call\" \"keys\" \"toggle\"; }")
}

add_shot_binds() {
    local entry key action title added=()
    for entry in "${shot_keys[@]}"; do
        IFS='|' read -r key action title <<< "$entry"
        if key_taken "$key"; then
            say "Key $key is already yours, screenshot '$action' has no key (use: qs -c penrose ipc call shot $action)" >&2
            continue
        fi
        bind_lines+=("$(printf '%s repeat=false hotkey-overlay-title="%s" { spawn "qs" "-c" "penrose" "ipc" "call" "shot" "%s"; }' "$key" "$title" "$action")")
        added+=("$key")
    done
    (( ${#added[@]} == 0 )) || say "$(msg "Screenshot keys: ${added[*]}" "Клавиши снимков экрана: ${added[*]}")"
}

# Focus and game mode keys, added only when your configs leave them free.
mode_keys=(
    "Mod+Alt+F|toggleFocus|Focus (25 min)|Фокус (25 мин)"
    "Mod+Alt+G|toggleGame|Game mode|Игровой режим"
)

add_mode_binds() {
    local entry key action en ru added=()
    for entry in "${mode_keys[@]}"; do
        IFS='|' read -r key action en ru <<< "$entry"
        if key_taken "$key"; then
            say "Key $key is already yours, '$en' has no key (use: qs -c penrose ipc call modes $action)" >&2
            continue
        fi
        bind_lines+=("$key repeat=false hotkey-overlay-title=\"$(msg "$en" "$ru")\" { spawn \"qs\" \"-c\" \"penrose\" \"ipc\" \"call\" \"modes\" \"$action\"; }")
        added+=("$key")
    done
    (( ${#added[@]} == 0 )) || say "$(msg "Focus and game mode keys: ${added[*]}" "Клавиши фокуса и игрового режима: ${added[*]}")"
}

# True while the Penrose lock screen holds the session locked. Killing the
# lock process then leaves niri locked with nothing to type a password into,
# and niri starts no programs while locked: nothing may be restarted.
screen_locked() {
    lock_running || return 1
    [[ "$(qs -p "$lock_qml" ipc call lock locked 2>/dev/null)" == true ]]
}

stop_lock() {
    screen_locked && die "the screen is locked; run this again after unlocking"
    for _ in $(seq 1 10); do
        lock_running || return 0
        qs -p "$lock_qml" kill >/dev/null 2>&1 || true
        sleep 0.5
    done
}

# The line in config.kdl that starts Noctalia: commented out and back.
noctalia_spawn_hide() {
    sed -i -E "s|^([[:space:]]*)(spawn-at-startup[[:space:]]+\"noctalia\".*)$|\1$noctalia_spawn_mark\2|" "$niri_cfg"
}
noctalia_spawn_show() {
    sed -i "s|$noctalia_spawn_mark||" "$niri_cfg"
}

# With Noctalia: it keeps the password window (two polkit agents would
# fight) and the wallpaper. Without it Penrose does both, and the lock.
bar_env() {
    polkit_env="PENROSE_POLKIT=off"; wall_env=""; notif="$notifications"
    if noctalia_off; then
        polkit_env="PENROSE_POLKIT=on"; wall_env="PENROSE_WALLPAPER=$wallpaper"; notif=on
        # Another password agent already running (hyprpolkitagent, polkit-gnome,
        # KDE's...) keeps the job: only one can be registered.
        if other_agent_running; then
            polkit_env="PENROSE_POLKIT=off"
        fi
    fi
    [[ -f "$polkit_mark" ]] && polkit_env="PENROSE_POLKIT=on"
    return 0
}

other_agent_running() {
    # Process names (at most 15 characters), not command lines: a command
    # line that only mentions an agent is not one.
    pgrep -x 'hyprpolkitagent|polkit-gnome-au|polkit-kde-auth|polkit-mate-aut|lxpolkit|mate-polkit' >/dev/null 2>&1
}

# True when the running bar logged that its password agent could not register.
bar_polkit_failed() {
    local id log
    id="$(qs list --all 2>/dev/null | awk -v p="Config path: $qs_dir/shell.qml" '/^Instance/ {i=$2} index($0, p) {print i}' | tr -d ':' | tail -n1)"
    [[ -n "$id" ]] || return 0
    log="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/quickshell/by-id/$id/log.qslog"
    grep -q 'polkit.*failed to register' <<< "$(qs log "$log" 2>/dev/null)"
}

# The Penrose password window instead of another agent. The other agent's
# user service is stopped first and only disabled once the Penrose one has
# registered; if it does not, the old agent is started again.
polkit_penrose() {
    [[ -f "$polkit_mark" ]] && { say "The Penrose password window is already on"; return 0; }
    [[ -f "$niri_file" ]] || die "Turn the Penrose bar on first: penrose-shell on"
    local u stopped=()
    for u in "${polkit_units[@]}"; do
        systemctl --user is-active --quiet "$u" 2>/dev/null && stopped+=("$u")
    done
    mkdir -p "$state"
    printf '%s\n' "${stopped[@]}" > "$polkit_mark"
    (( ${#stopped[@]} )) && { say "Stopping ${stopped[*]}"; systemctl --user stop "${stopped[@]}"; }
    for _ in $(seq 1 10); do other_agent_running || break; sleep 0.5; done
    if other_agent_running; then
        rm -f "$polkit_mark"
        (( ${#stopped[@]} )) && systemctl --user start "${stopped[@]}"
        die "another password agent still runs (not as a user service); nothing changed"
    fi
    say "Restarting the bar with the password window"
    if ! ( turn_on ) >/dev/null || { sleep 4; bar_polkit_failed; }; then
        rm -f "$polkit_mark"
        (( ${#stopped[@]} )) && systemctl --user start "${stopped[@]}"
        ( turn_on ) >/dev/null || true
        die "the Penrose password window could not register; the old one is back"
    fi
    (( ${#stopped[@]} )) && systemctl --user disable --quiet "${stopped[@]}"
    say "Done. To bring the old window back: penrose-shell polkit off"
}

polkit_other() {
    [[ -f "$polkit_mark" ]] || { say "The Penrose password window is not on"; return 0; }
    local units=()
    mapfile -t units < <(grep -v '^$' "$polkit_mark")
    rm -f "$polkit_mark"
    if (( ${#units[@]} )); then
        say "Starting ${units[*]}"
        systemctl --user enable --now --quiet "${units[@]}"
    fi
    # After the other agent runs, so the bar sees it and leaves the job to it.
    if [[ "${1:-}" != keep-off && -f "$niri_file" ]]; then
        say "Restarting the bar without the password window"
        sleep 1
        ( turn_on ) >/dev/null || true
    fi
    say "Done"
}

start_bar() {
    bar_env
    niri msg action spawn -- env "$polkit_env" PENROSE_NOTIFICATIONS="$notif" ${clipboard_env:+"$clipboard_env"} ${clip_limit_env:+"$clip_limit_env"} ${wall_env:+"$wall_env"} QS_ICON_THEME="$icons" qs -n -c penrose >/dev/null
}

# Before 1.0 the shell asked Anthropic for the Claude limits by default. New
# installs start with that off; where it was already working (an older copy and
# a Claude Code sign-in) it stays on. A choice already in settings.json wins.
keep_claude_fetch() {
    [[ -f "$qs_dir/.penrose-shell" && ! -f "$qs_dir/VERSION" ]] || return 0
    [[ -f "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/.credentials.json" ]] || return 0
    python3 - "$cfg/penrose/settings.json" <<'PY' || true
import json, os, sys
path = sys.argv[1]
try:
    with open(path) as f:
        data = json.load(f)
except FileNotFoundError:
    data = {}
except (OSError, ValueError):
    sys.exit(0)  # a file we cannot read is left as it is
if not isinstance(data, dict) or "claude.fetch" in data:
    sys.exit(0)
data["claude.fetch"] = True
os.makedirs(os.path.dirname(path), exist_ok=True)
with open(path + ".tmp", "w") as f:
    json.dump(data, f, indent=2)
os.replace(path + ".tmp", path)
PY
}

turn_on() {
    command -v qs >/dev/null || die "Quickshell (qs) is not installed"
    noctalia_off || command -v noctalia >/dev/null || die "Noctalia is not installed"
    [[ -f "$niri_cfg" ]] || die "$niri_cfg not found"
    screen_locked && die "the screen is locked; run this again after unlocking"
    mkdir -p "$state" "$(dirname "$wallpaper")" "$HOME/.local/bin"
    # A new install: no copy of the shell and no settings yet. The shell shows
    # the first-run window while this file exists and removes it on closing.
    [[ -e "$qs_dir" || -f "$cfg/penrose/settings.json" ]] || touch "$state/welcome-pending"

    keep_claude_fetch   # before the old copy is replaced

    # Stop a running bar first: it watches its files and would reload half-copied ones.
    stop_bar
    say "$(msg "Copying the shell to $qs_dir" "Копирую оболочку в $qs_dir")"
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
    ln -sf "$qs_dir/bin/penrose-plugin" "$(dirname "$bin")/penrose-plugin"
    ln -sf "$qs_dir/bin/penrose-update" "$(dirname "$bin")/penrose-update"

    say "$(msg "Starting the bar with Niri" "Запускаю панель вместе с Niri")"
    bar_env
    [[ -f "$niri_file" ]] && cp -p "$niri_file" "$state/penrose-shell.kdl.previous"
    printf '%s\n%s\n' "// Written by penrose-shell.sh; \"penrose-shell off\" removes it." \
        "spawn-at-startup \"env\" \"$polkit_env\" \"PENROSE_NOTIFICATIONS=$notif\" ${clipboard_env:+\"$clipboard_env\"} ${clip_limit_env:+\"$clip_limit_env\"} ${wall_env:+\"$wall_env\"} \"QS_ICON_THEME=$icons\" \"qs\" \"-n\" \"-c\" \"penrose\"" > "$niri_file"
    if noctalia_off; then
        printf 'spawn-at-startup "qs" "-n" "-p" "%s"\n' "$lock_qml" >> "$niri_file"
    fi
    # Mod+V opens the Penrose clipboard. This file is included last, so this
    # bind wins over an older Mod+V; "off" removes it and the old one is back.
    if [[ "$clipboard" == on ]]; then
        bind_lines+=("Mod+V repeat=false hotkey-overlay-title=\"$(msg "Clipboard" "Буфер обмена")\" { spawn \"qs\" \"-c\" \"penrose\" \"ipc\" \"call\" \"clipboard\" \"toggle\"; }")
    fi
    add_window_list_bind
    add_cheatsheet_bind
    add_shot_binds
    add_mode_binds
    if noctalia_off; then
        add_noctalia_binds
        write_lid
    fi
    write_binds
    if ! grep -Fxq "$include_line" "$niri_cfg"; then
        cp -p "$niri_cfg" "$state/config.kdl.before-penrose-shell"
        printf '\n%s\n%s\n' "$include_marker" "$include_line" >> "$niri_cfg"
    fi
    if ! niri validate -c "$niri_cfg" >/dev/null 2>&1; then
        # Put the last working file back, so the bar starts as before.
        if [[ -f "$state/penrose-shell.kdl.previous" ]]; then
            cp -p "$state/penrose-shell.kdl.previous" "$niri_file"
            niri msg action spawn -- sh -c "$(sed -n 's/^spawn-at-startup "env" /env /p' "$niri_file" | head -n1 | tr -d '"')" >/dev/null 2>&1 || true
        else
            strip_include; rm -f "$niri_file"
        fi
        die "niri does not accept the new config, the old one stays"
    fi

    command -v noctalia >/dev/null && say "$(msg "Hiding the Noctalia bar" "Прячу панель Noctalia")"
    # Without Noctalia there may be no config folder for it at all.
    mkdir -p "$(dirname "$noctalia_file")"
    # Written in both modes, so "noctalia on" brings Noctalia back without its bar.
    # The Penrose bar draws its own sound/brightness level, so Noctalia's is off too.
    printf '%s\n%s\n%s\n\n%s\n%s\n' "# Written by penrose-shell.sh; \"penrose-shell off\" removes it." \
        "[bar.default]" "enabled = false" "[osd]" "enabled = false" > "$noctalia_file"
    # Only one notification daemon can run: Noctalia lets go of it on reload.
    if [[ "$notifications" == on ]]; then
        printf '\n%s\n%s\n' "[notification]" "enable_daemon = false" >> "$noctalia_file"
    fi
    noctalia_off || noctalia msg config-reload >/dev/null 2>&1 || true

    say "$(msg "Setting the Penrose wallpaper" "Ставлю обои Penrose")"
    if [[ ! -f "$saved_wallpaper" ]] && ! noctalia_off; then
        noctalia msg wallpaper-get 2>/dev/null > "$saved_wallpaper" || true
    fi
    cp "$(pick_wallpaper "$(current_profile)")" "$wallpaper"
    noctalia_off || noctalia msg wallpaper-set "$wallpaper" >/dev/null 2>&1 || true

    stop_bar
    start_bar
    # The lock process read the old files (and saw them half-copied): start
    # it again. Only reached from a command typed in an unlocked session.
    if noctalia_off; then
        stop_lock
        start_lock || say "The Penrose lock screen did not start; run: penrose-shell noctalia on"
    fi
    if command -v noctalia >/dev/null; then say "$(msg "Done. To go back to the Noctalia bar: penrose-shell off" "Готово. Вернуть панель Noctalia: penrose-shell off")"; else say "$(msg "Done. The Penrose bar is running." "Готово. Панель Penrose работает.")"; fi
}

turn_off() {
    # The other password agent comes back first: never leave none.
    if [[ -f "$polkit_mark" ]]; then
        polkit_other keep-off
    fi
    if noctalia_off; then
        noctalia_back
    fi
    say "$(msg "Stopping the Penrose bar" "Останавливаю панель Penrose")"
    stop_bar
    strip_include
    rm -f "$niri_file"

    if command -v noctalia >/dev/null; then say "$(msg "Showing the Noctalia bar" "Возвращаю панель Noctalia")"; fi
    rm -f "$noctalia_file"
    noctalia msg config-reload >/dev/null 2>&1 || true

    if [[ -s "$saved_wallpaper" ]]; then
        say "$(msg "Putting the old wallpaper back" "Возвращаю прежние обои")"
        noctalia msg wallpaper-set "$(head -n1 "$saved_wallpaper")" >/dev/null 2>&1 || true
    fi
    rm -f "$saved_wallpaper"
    [[ "${1:-}" == removing ]] && return 0
    say "$(msg "Done. The Penrose files stay in $qs_dir; \"penrose-shell on\" turns the bar on again." "Готово. Файлы Penrose остались в $qs_dir; \"penrose-shell on\" включит панель снова.")"
}

# Penrose takes over from Noctalia. The lock screen has to answer before
# Noctalia (and its lock) stops; if it does not, nothing changes.
noctalia_away() {
    [[ -f "$lock_qml" || -f "$src/lock.qml" ]] || die "lock.qml not found"
    noctalia_off && { say "Noctalia is already off"; return 0; }
    mkdir -p "$state"
    cp -p "$niri_cfg" "$state/config.kdl.before-noctalia-off"
    touch "$noctalia_off_mark"
    if ! ( turn_on ); then
        rm -f "$noctalia_off_mark"
        die "could not turn the Penrose bar on, Noctalia stays"
    fi
    say "$(msg "Starting the Penrose lock screen" "Запускаю блокировку Penrose")"
    if ! start_lock; then
        rm -f "$noctalia_off_mark"
        ( turn_on ) || true
        die "the Penrose lock screen did not start, Noctalia stays"
    fi
    noctalia_spawn_hide
    if ! niri validate -c "$niri_cfg" >/dev/null 2>&1; then
        noctalia_spawn_show
        die "niri does not accept the config with Noctalia off; run: penrose-shell noctalia on"
    fi
    say "$(msg "Stopping Noctalia" "Останавливаю Noctalia")"
    pkill -x noctalia 2>/dev/null || true
    for _ in $(seq 1 10); do pgrep -x noctalia >/dev/null || break; sleep 0.5; done
    # Restart the bar: its password window could not register while
    # Noctalia's was still there.
    stop_bar
    start_bar
    local back
    back="$(msg "To bring Noctalia back: penrose-shell noctalia on" "Вернуть Noctalia: penrose-shell noctalia on")"
    command -v noctalia >/dev/null || back="$(msg "To turn Penrose off: penrose-shell off" "Выключить Penrose: penrose-shell off")"
    say "$(msg "Done. Lock: Mod+Alt+L or the logo menu. $back" "Готово. Блокировка: Mod+Alt+L или меню на логотипе. $back")"
}

noctalia_back() {
    if command -v noctalia >/dev/null; then say "$(msg "Bringing Noctalia back" "Возвращаю Noctalia")"; fi
    rm -f "$noctalia_off_mark"
    noctalia_spawn_show
    # The bar's password window goes first, so Noctalia's can register.
    stop_bar
    stop_lock
    # Never installed (Penrose was set up without it): nothing to start.
    command -v noctalia >/dev/null || return 0
    pgrep -x noctalia >/dev/null || niri msg action spawn -- noctalia >/dev/null 2>&1 || true
    # Noctalia needs a moment before it answers messages.
    for _ in $(seq 1 20); do noctalia msg config-reload >/dev/null 2>&1 && break; sleep 0.5; done
}

case "${1:-}" in
    on) turn_on ;;
    noctalia)
        case "${2:-}" in
            off) noctalia_away ;;
            on)
                noctalia_off || { say "Noctalia is already on"; exit 0; }
                command -v noctalia >/dev/null || die "Noctalia is not installed; to turn Penrose off: penrose-shell off"
                noctalia_back
                if [[ -f "$niri_file" ]]; then turn_on; else start_bar; fi
                ;;
            *) die "Usage: penrose-shell noctalia on|off" ;;
        esac
        ;;
    polkit)
        case "${2:-}" in
            on) polkit_penrose ;;
            off) polkit_other ;;
            *) die "Usage: penrose-shell polkit on|off" ;;
        esac
        ;;
    off) turn_off ;;
    remove)
        turn_off removing
        if [[ -f "$qs_dir/.penrose-shell" ]]; then
            say "$(msg "Removing $qs_dir and $bin" "Удаляю $qs_dir и $bin")"
            rm -rf "$qs_dir"
        fi
        rm -f "$state/welcome-pending"
        rm -f "$bin" "$(dirname "$bin")/penrose-plugin" "$(dirname "$bin")/penrose-update"
        ;;
    settings)
        shift
        "$src/bin/penrose-settings" "$@"
        # A running bar follows the files by itself; programs need telling.
        if [[ "${1:-}" == import || "${1:-}" == undo ]]; then
            "$0" wallpaper || true
        fi
        ;;
    wallpaper)
        # Follow the colour profile (the shell calls this when it changes).
        # Without Noctalia the shell draws the wallpaper itself and follows the profile.
        noctalia_off && exit 0
        [[ -f "$saved_wallpaper" ]] || exit 0
        prof="${2:-$(current_profile)}"
        case "$prof" in penrose|medbay|amber|poster|frost) ;; *) exit 2 ;; esac
        picked="$(pick_wallpaper "$prof")"
        # The name carries the picture, so Noctalia reloads when only the style changes.
        target="${wallpaper%.png}-$prof-$(printf '%s' "$picked" | md5sum | cut -c1-8).${picked##*.}"
        cp "$picked" "$target"
        noctalia_off || noctalia msg wallpaper-set "$target" >/dev/null 2>&1 || true
        ;;
    status)
        if [[ -f "$noctalia_file" ]]; then echo "Penrose bar: on"; else echo "Penrose bar: off"; fi
        if noctalia_off; then echo "Noctalia: off (Penrose lock, launcher, wallpaper)"; fi
        if [[ -f "$polkit_mark" ]]; then echo "Password window: Penrose"; fi ;;
    pixel|pixel-font)
        case "${2:-}" in
            on) value=true ;;
            off) value=false ;;
            *) die "Usage: penrose-shell $1 on|off" ;;
        esac
        look_dir="${XDG_CONFIG_HOME:-$HOME/.config}/penrose"
        look_file="$look_dir/look.json"
        mkdir -p "$look_dir"
        # Keep the other switch as it is.
        pixel=false pixel_font=false
        grep -q '"pixel": *true' "$look_file" 2>/dev/null && pixel=true
        grep -q '"pixelFont": *true' "$look_file" 2>/dev/null && pixel_font=true
        if [[ "$1" == pixel ]]; then pixel=$value; else pixel_font=$value; fi
        printf '{"pixel": %s, "pixelFont": %s}\n' "$pixel" "$pixel_font" > "$look_file"
        # A running bar switches at once; otherwise the next start reads the file.
        if [[ "$1" == pixel ]]; then
            qs -c penrose ipc call look pixel "$2" >/dev/null 2>&1 || true
        else
            qs -c penrose ipc call look font "$2" >/dev/null 2>&1 || true
        fi
        say "$1: $2"
        ;;
    *) sed -n '2,26p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
