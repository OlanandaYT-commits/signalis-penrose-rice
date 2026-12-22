#!/usr/bin/env bash
# Colours GTK, Qt/KDE, kitty and btop apps with the Penrose palette, sets the
# Penrose icon theme of the profile, and back.
#
#   themes/apply.sh install [--dry-run] [profile]
#   themes/apply.sh profile <name>     switch to another colour profile (only
#                                      when the colours are installed)
#   themes/apply.sh uninstall [--dry-run]
#   themes/apply.sh status
#
# Profiles: penrose (default), medbay, amber, poster, frost. The files in the
# apps keep the same names whatever the profile, so switching is a copy.
#
# Every config file it changes is copied first to
# ~/.local/state/signalis-penrose/apps/; "uninstall" puts those copies back
# and deletes the files it added. Apps that are not installed are skipped.
set -euo pipefail

here="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
state="${XDG_STATE_HOME:-$HOME/.local/state}/signalis-penrose/apps"
manifest="$state/manifest"
marker="SIGNALIS Penrose (added by themes/apply.sh)"
dry_run=0
# The profile chosen in the shell (settings.json), else penrose.
profile="$(grep -o '"appearance.theme" *: *"[a-z]*"' "$cfg/penrose/settings.json" 2>/dev/null | sed 's/.*: *"\(.*\)"/\1/' || true)"
case "$profile" in medbay|amber|poster|frost) ;; *) profile=penrose ;; esac

msg() {
    local l="${PENROSE_LANG:-${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}}"
    if [[ "$l" == ru* ]]; then printf '%s' "$2"; else printf '%s' "$1"; fi
}
say() { printf '  %s\n' "$(msg "$1" "$2")"; }
have() { command -v "$1" >/dev/null 2>&1; }

# ---------- bookkeeping ----------

recorded() { [[ -f "$manifest" ]] && awk -F '\t' -v p="$1" '$3 == p { found = 1 } END { exit !found }' "$manifest"; }

# Remember how a file looked before the first change: a copy, or "absent".
remember() {
    local path="$1"
    recorded "$path" && return 0
    (( dry_run )) && return 0
    mkdir -p "$state/orig"
    if [[ -e "$path" ]]; then
        local copy
        copy="$state/orig/$(printf '%s' "$path" | md5sum | cut -c1-16)"
        cp -p "$path" "$copy"
        printf 'backup\t%s\t%s\n' "$copy" "$path" >> "$manifest"
    else
        printf 'absent\t-\t%s\n' "$path" >> "$manifest"
    fi
}

put() { # put SRC DEST: copy a theme file into place
    remember "$2"
    if (( dry_run )); then echo "    + $2"; return; fi
    install -Dm644 "$1" "$2"
}

edit() { # edit FILE: remember, then the caller rewrites it
    remember "$1"
    (( dry_run )) && echo "    ~ $1"
    return 0
}

# Sets key=value in [section] of an ini file (adds both when missing).
ini_set() {
    local file="$1" section="$2" key="$3" value="$4" tmp
    tmp="$(mktemp)"
    awk -v s="[$section]" -v k="$key" -v v="$value" '
        BEGIN { done = 0 }
        $0 == s { insec = 1; print; next }
        /^\[/ { if (insec && !done) { print k "=" v; done = 1 } insec = 0 }
        insec && index($0, k "=") == 1 { if (!done) print k "=" v; done = 1; next }
        { print }
        END { if (!done) { if (!insec) print "\n" s; print k "=" v } }
    ' "$file" > "$tmp"
    cat "$tmp" > "$file"
    rm -f "$tmp"
}

# ---------- apps ----------

do_kitty() {
    have kitty || return 0
    say "kitty" "kitty"
    put "$here/$profile/kitty.conf" "$cfg/kitty/penrose.conf"
    local conf="$cfg/kitty/kitty.conf"
    if [[ ! -f "$conf" ]] || ! grep -Fxq "include penrose.conf" "$conf"; then
        edit "$conf"
        if (( ! dry_run )); then
            mkdir -p "$(dirname "$conf")"
            printf '\n# %s\ninclude penrose.conf\n' "$marker" >> "$conf"
        fi
    fi
    # Running kitty windows reload their config on SIGUSR1.
    (( dry_run )) || pkill -USR1 -x kitty 2>/dev/null || true
}

do_btop() {
    have btop || return 0
    say "btop" "btop"
    put "$here/$profile/btop.theme" "$cfg/btop/themes/penrose.theme"
    local conf="$cfg/btop/btop.conf"
    edit "$conf"
    (( dry_run )) && return 0
    mkdir -p "$(dirname "$conf")"
    if [[ -f "$conf" ]] && grep -q '^color_theme' "$conf"; then
        sed -i 's|^color_theme *=.*|color_theme = "penrose"|' "$conf"
    else
        printf 'color_theme = "penrose"\n' >> "$conf"
    fi
}

do_gtk() {
    say "GTK 3 and 4" "GTK 3 и 4"
    local v css
    for v in 3.0 4.0; do
        put "$here/$profile/gtk.css" "$cfg/gtk-$v/penrose.css"
        css="$cfg/gtk-$v/gtk.css"
        if [[ ! -f "$css" ]] || ! grep -Fq "@import 'penrose.css';" "$css"; then
            edit "$css"
            if (( ! dry_run )); then
                # @import has to come before any rule, so it goes on top.
                local tmp; tmp="$(mktemp)"
                { printf "/* %s */\n@import 'penrose.css';\n" "$marker"; [[ -f "$css" ]] && cat "$css"; } > "$tmp"
                mkdir -p "$(dirname "$css")"
                cat "$tmp" > "$css"; rm -f "$tmp"
            fi
        fi
    done
    if have gsettings; then
        local old scheme=prefer-dark
        [[ "$profile" == poster || "$profile" == frost ]] && scheme=prefer-light
        if ! recorded "gsettings:color-scheme"; then
            old="$(gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null || true)"
            if [[ -n "$old" ]]; then
                if (( dry_run )); then
                    echo "    ~ gsettings color-scheme $scheme"
                else
                    printf 'gsettings\t%s\tgsettings:color-scheme\n' "$old" >> "$manifest"
                fi
            fi
        fi
        if recorded "gsettings:color-scheme" && (( ! dry_run )); then
            gsettings set org.gnome.desktop.interface color-scheme "$scheme" || true
        fi
    fi
}

do_qt() {
    say "Qt (qt6ct) and KDE apps" "Qt (qt6ct) и программы KDE"
    put "$here/$profile/qt6ct.conf" "$cfg/qt6ct/colors/Penrose.conf"
    local qconf="$cfg/qt6ct/qt6ct.conf"
    if [[ -f "$qconf" ]]; then
        edit "$qconf"
        if (( ! dry_run )); then
            ini_set "$qconf" Appearance custom_palette true
            ini_set "$qconf" Appearance color_scheme_path "$cfg/qt6ct/colors/Penrose.conf"
        fi
    fi

    put "$here/$profile/kde.colors" "$data/color-schemes/Penrose.colors"
    local writer=""
    have kwriteconfig6 && writer=kwriteconfig6
    [[ -z "$writer" ]] && have kwriteconfig5 && writer=kwriteconfig5
    if [[ -z "$writer" ]]; then
        say "kwriteconfig6 not found: KDE apps keep their colours" \
            "kwriteconfig6 не найден: программы KDE оставят свои цвета"
        return 0
    fi
    edit "$cfg/kdeglobals"
    (( dry_run )) && return 0
    local group="" line key value
    while IFS= read -r line; do
        case "$line" in
            \#*|"") continue ;;
            \[*\]) group="${line#[}"; group="${group%]}" ;;
            *=*) key="${line%%=*}"; value="${line#*=}"
                 "$writer" --file "$cfg/kdeglobals" --group "$group" --key "$key" "$value" ;;
        esac
    done < "$here/$profile/kde.colors"
}

# The icon theme of the profile (folders, files, trash), set as the GTK icon
# theme. The other icons come from the themes it inherits (Papirus, Adwaita).
do_icons() {
    local src="$here/icons/Penrose-$profile" dest="$data/icons/Penrose-$profile" old
    [[ -d "$src" ]] || return 0
    say "icons" "иконки"
    if ! recorded "$dest"; then
        if (( dry_run )); then echo "    + $dest/"; else
            printf 'absentdir\t-\t%s\n' "$dest" >> "$manifest"
        fi
    fi
    if (( ! dry_run )); then
        mkdir -p "$data/icons"
        rm -rf "$dest"
        cp -r "$src" "$dest"
    fi
    have gsettings || return 0
    if ! recorded "gsettings:icon-theme"; then
        old="$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null || true)"
        if [[ -n "$old" ]]; then
            if (( dry_run )); then echo "    ~ gsettings icon-theme Penrose-$profile"; else
                printf 'gsettings\t%s\tgsettings:icon-theme\n' "$old" >> "$manifest"
            fi
        fi
    fi
    if recorded "gsettings:icon-theme" && (( ! dry_run )); then
        gsettings set org.gnome.desktop.interface icon-theme "Penrose-$profile" || true
    fi
}

# Removes folders this script left empty, never cfg, data or HOME themselves.
prune() {
    local dir="$1"
    while [[ "$dir" != "$cfg" && "$dir" != "$data" && "$dir" != "$HOME" && "$dir" != / ]] \
          && rmdir "$dir" 2>/dev/null; do
        dir="$(dirname "$dir")"
    done
}

# ---------- commands ----------

do_install() {
    (( dry_run )) || { mkdir -p "$state"; touch "$manifest"; printf '%s\n' "$here/apply.sh" > "$state/apply-path"; }
    do_kitty
    do_btop
    do_gtk
    do_qt
    do_icons
    say "Open apps pick up the colours after a restart." \
        "Открытые программы возьмут цвета после перезапуска."
}

do_uninstall() {
    [[ -f "$manifest" ]] || { say "nothing to undo" "откатывать нечего"; return 0; }
    local kind a path key
    # Newest first, so a file changed twice ends as it began.
    while IFS=$'\t' read -r kind a path; do
        case "$kind" in
            backup)
                if (( dry_run )); then
                    echo "    < $path"
                elif [[ -e "$path" ]]; then
                    # Into the existing file: a symlink (dotfile managers) and the mode stay.
                    cat "$a" > "$path"
                else
                    install -Dm644 "$a" "$path"
                fi ;;
            absent)
                if (( dry_run )); then echo "    - $path"; else rm -f "$path"; prune "$(dirname "$path")"; fi ;;
            absentdir)
                if (( dry_run )); then echo "    - $path/"; else rm -rf "$path"; prune "$(dirname "$path")"; fi ;;
            gsettings)
                # $path is "gsettings:<key>"; $a is the value to put back.
                key="${path#gsettings:}"
                if (( dry_run )); then echo "    < gsettings $key $a"
                else gsettings set org.gnome.desktop.interface "$key" "$a" 2>/dev/null || true; fi ;;
        esac
    done < <(tac "$manifest")
    (( dry_run )) || rm -rf "$state"
    (( dry_run )) || pkill -USR1 -x kitty 2>/dev/null || true
    say "app colours restored" "цвета программ возвращены"
}

cmd="${1:-}"; shift || true
for arg in "$@"; do
    case "$arg" in
        --dry-run) dry_run=1 ;;
        penrose|medbay|amber|poster|frost) profile="$arg" ;;
        *) echo "unknown argument: $arg" >&2; exit 2 ;;
    esac
done
case "$cmd" in
    install) do_install ;;
    profile)
        # Quietly nothing when the app colours were never installed.
        [[ -s "$manifest" ]] || exit 0
        do_install >/dev/null ;;
    uninstall) do_uninstall ;;
    status) if [[ -s "$manifest" ]]; then echo "on"; else echo "off"; fi ;;
    *) sed -n '2,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
