#!/usr/bin/env bash
# SIGNALIS Penrose installer for Niri + Noctalia.
#
#   ./install.sh                 ask for the language, then install
#   ./install.sh --lang ru       install the Russian profile
#   ./install.sh --vscodium      also install the VSCodium theme
#   ./install.sh --dry-run       show what would change, change nothing
#   ./install.sh --uninstall     remove Penrose and restore what it replaced
#   ./install.sh --yes           do not ask questions (language from $LANG)
#   ./install.sh --penrose-keys  let Penrose keys replace yours (default: yours stay)
#   ./install.sh --shell         also turn on the Penrose bar (needs Quickshell)
#   ./install.sh --no-shell      keep the Noctalia bar, do not ask
#   ./install.sh --apps          also colour GTK, Qt/KDE, kitty and btop apps
#   ./install.sh --no-apps       leave app colours alone, do not ask
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
state="${XDG_STATE_HOME:-$HOME/.local/state}/signalis-penrose"
niri_cfg="$cfg/niri/config.kdl"
include_line='include "penrose.kdl"'
include_re='^[[:space:]]*include[[:space:]]+"penrose\.kdl"'
include_marker='// SIGNALIS Penrose (added by install.sh)'
vscodium_dir="$HOME/.vscode-oss/extensions/local.signalis-penrose-1.0.0"

# Source file -> destination. The language-specific sources are filled in later.
dest_palette="$cfg/noctalia/palettes/Penrose.json"
dest_theme="$cfg/noctalia/90-penrose.toml"
dest_lang="$cfg/noctalia/91-penrose-language.toml"
dest_niri="$cfg/niri/penrose.kdl"
# The other colour profiles (Medbay, Amber, Poster, Frost) sit beside Penrose.
extra_palettes=(Medbay Amber Poster Frost)
destinations=("$dest_palette" "$dest_theme" "$dest_lang" "$dest_niri")
for n in "${extra_palettes[@]}"; do destinations+=("$cfg/noctalia/palettes/$n.json"); done

lang=""
mode="install"
dry_run=0
assume_yes=0
with_vscodium=0
penrose_keys=0
with_shell=""      # "" = ask (yes without a terminal), 1 = --shell, 0 = --no-shell
with_apps=""       # same for --apps / --no-apps
apps_tool="$root/themes/apply.sh"
warnings=0
shell_tool="$root/quickshell/penrose/penrose-shell.sh"
installed_shell_tool="$HOME/.local/bin/penrose-shell"

# ---------- output ----------

if [[ -t 1 ]]; then
    c_red=$'\e[38;2;223;96;86m'; c_dim=$'\e[38;2;128;143;136m'; c_ok=$'\e[38;2;166;191;171m'
    c_warn=$'\e[38;2;207;188;140m'; c_off=$'\e[0m'
else
    c_red=""; c_dim=""; c_ok=""; c_warn=""; c_off=""
fi

# msg "English text" "Русский текст"
msg() { if [[ "$lang" == ru ]]; then printf '%s' "$2"; else printf '%s' "$1"; fi; }
step() { printf '%s▌%s %s\n' "$c_red" "$c_off" "$(msg "$1" "$2")"; }
ok()   { printf '  %s✓%s %s\n' "$c_ok" "$c_off" "$(msg "$1" "$2")"; }
info() { printf '  %s%s%s\n' "$c_dim" "$(msg "$1" "$2")" "$c_off"; }
warn() { printf '  %s!%s %s\n' "$c_warn" "$c_off" "$(msg "$1" "$2")"; warnings=$((warnings + 1)); }
die()  { printf '%s✗ %s%s\n' "$c_red" "$(msg "$1" "$2")" "$c_off" >&2; exit 1; }

run() {
    if (( dry_run )); then
        printf '  %s$ %s%s\n' "$c_dim" "$*" "$c_off"
    else
        "$@"
    fi
}

ask_yes() { # ask_yes "question en" "вопрос ru" -> 0 for yes
    (( assume_yes )) && return 0
    [[ -t 0 ]] || return 0
    local answer
    read -r -p "  $(msg "$1 [Y/n] " "$2 [Д/н] ")" answer
    case "$answer" in
        ""|[Yy]*|Д*|д*) return 0 ;;
        *) return 1 ;;
    esac
}

usage() {
    sed -n '2,14p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
    exit "${1:-0}"
}

# ---------- arguments ----------

while (( $# )); do
    case "$1" in
        --lang) [[ $# -ge 2 ]] || usage 2; lang="$2"; shift ;;
        --lang=*) lang="${1#--lang=}" ;;
        --vscodium) with_vscodium=1 ;;
        --dry-run|-n) dry_run=1 ;;
        --uninstall) mode="uninstall" ;;
        --yes|-y) assume_yes=1 ;;
        --penrose-keys) penrose_keys=1 ;;
        --shell) with_shell=1 ;;
        --no-shell) with_shell=0 ;;
        --apps) with_apps=1 ;;
        --no-apps) with_apps=0 ;;
        -h|--help) usage 0 ;;
        *) echo "unknown option: $1" >&2; usage 2 ;;
    esac
    shift
done

choose_language() {
    local guess=en
    [[ "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" == ru* ]] && guess=ru
    if [[ -n "$lang" ]]; then
        :
    elif (( assume_yes )) || [[ ! -t 0 ]] || [[ "$mode" == uninstall ]]; then
        lang="$guess"
    else
        echo "Language / Язык:"
        echo "  1) English"
        echo "  2) Русский"
        local default_choice=1 choice
        [[ "$guess" == ru ]] && default_choice=2
        read -r -p "[$default_choice] " choice
        case "${choice:-$default_choice}" in
            1|en|EN) lang=en ;;
            2|ru|RU) lang=ru ;;
            *) echo "1 / 2?" >&2; exit 2 ;;
        esac
    fi
    [[ -f "$root/niri/$lang.kdl" && -f "$root/noctalia/$lang.toml" ]] \
        || { echo "unsupported language: $lang (en, ru)" >&2; exit 2; }
}

# ---------- checks ----------

check_tools() {
    step "Checking the system" "Проверка системы"
    local missing_core=0
    for tool in niri noctalia; do
        if command -v "$tool" >/dev/null; then
            ok "$tool found" "$tool найден"
        elif [[ "$tool" == noctalia && "$with_shell" != 0 ]] && command -v qs >/dev/null; then
            # Not needed: the Penrose shell then does its job as well.
            info "noctalia is not installed: the Penrose shell does its job" \
                 "noctalia не установлена: всё, что делает она, возьмёт на себя Penrose"
        else
            warn "$tool is not installed" "$tool не установлен"
            missing_core=1
        fi
    done
    if (( missing_core )) && ! ask_yes "Continue without it?" "Продолжить без него?"; then
        exit 1
    fi

    if command -v fc-list >/dev/null; then
        for font in "IBM Plex Sans" "IBM Plex Mono"; do
            if grep -qi "^$font\(,\|$\)" <<< "$(fc-list : family)"; then
                ok "font $font" "шрифт $font"
            else
                warn "font $font is missing, the bar falls back to another font" \
                     "нет шрифта $font, панель возьмёт другой шрифт"
            fi
        done
    fi

    local app
    for app in kitty dolphin; do
        command -v "$app" >/dev/null \
            || info "$app not found: its shortcut will do nothing until you change it" \
                    "$app не найден: его сочетание клавиш не сработает, пока вы его не поменяете"
    done

    if [[ -x "$root/tools/build-niri.sh" ]] && ! "$root/tools/build-niri.sh" --check; then
        die "niri/$lang.kdl does not match its template. Run tools/build-niri.sh first." \
            "niri/$lang.kdl не совпадает с шаблоном. Сначала выполните tools/build-niri.sh."
    fi
}

# Prints the key of every bind in a KDL file, normalised to lower case, one per line.
bind_keys() {
    awk '
        /^[[:space:]]*\/\// { next }
        /^[[:space:]]*binds[[:space:]]*\{/ { inside = 1; depth = 0 }
        inside {
            line = $0
            if (depth == 1 && match(line, /^[[:space:]]*[A-Za-z0-9_+]+([[:space:]]|\{)/)) {
                key = substr(line, RSTART, RLENGTH); gsub(/[[:space:]{]/, "", key)
                print tolower(key)
            }
            n = gsub(/\{/, "{", line); m = gsub(/\}/, "}", line)
            depth += n - m
            if (depth <= 0 && n + m > 0) inside = 0
        }
    ' "$1" | sort -u
}

# Prints a KDL file without the binds whose key (lower case) is listed in the second file.
without_binds() {
    awk '
        NR == FNR { skip[$0] = 1; next }
        /^[[:space:]]*binds[[:space:]]*\{/ { inside = 1; depth = 0 }
        inside {
            line = $0
            if (depth == 1 && match(line, /^[[:space:]]*[A-Za-z0-9_+]+([[:space:]]|\{)/)) {
                key = substr(line, RSTART, RLENGTH); gsub(/[[:space:]{]/, "", key)
                if (tolower(key) in skip) next
            }
            n = gsub(/\{/, "{", line); m = gsub(/\}/, "}", line)
            depth += n - m
            if (depth <= 0 && n + m > 0) inside = 0
        }
        { print }
    ' "$2" "$1"
}

workspace_names() {
    sed -n 's/^[[:space:]]*workspace[[:space:]]*"\([^"]*\)".*/\1/p' "$1" | sort -u
}

check_niri_config() {
    step "Checking the Niri config" "Проверка конфига Niri"
    if [[ ! -f "$niri_cfg" ]]; then
        die "$niri_cfg does not exist. Start Niri once so it writes its default config, then run this again." \
            "$niri_cfg не найден. Запустите Niri один раз, чтобы он создал конфиг, и повторите."
    fi
    ok "$niri_cfg" "$niri_cfg"

    # niri's default config starts waybar, which would sit on top of the Penrose bar.
    if grep -Eq '^[[:space:]]*spawn-(sh-)?at-startup[[:space:]]+"waybar' "$niri_cfg"; then
        warn "config.kdl starts waybar: put // in front of that line, or you get two bars" \
             "config.kdl запускает waybar: поставьте // перед этой строкой, иначе будет две панели"
    fi

    if grep -Eq "$include_re" "$niri_cfg"; then
        info "already includes penrose.kdl" "penrose.kdl уже подключён"
    fi

    local overlaps
    overlaps="$(comm -12 <(bind_keys "$niri_cfg") <(bind_keys "$root/niri/$lang.kdl") | tr '\n' ' ')"
    if [[ -n "$overlaps" ]] && (( penrose_keys )); then
        warn "these keys are also bound in config.kdl, Penrose will take them over: $overlaps" \
             "эти клавиши уже заняты в config.kdl, Penrose их перехватит: $overlaps"
    elif [[ -n "$overlaps" ]]; then
        ok "your own shortcuts stay; Penrose only adds keys you do not use yet" \
           "ваши сочетания клавиш остаются, Penrose добавит только свободные"
        info "to use the Penrose keys instead, run with --penrose-keys" \
             "чтобы взять клавиши Penrose вместо своих, запустите с --penrose-keys"
    else
        ok "no conflicting shortcuts" "конфликтов клавиш нет"
    fi

    local dup_ws
    dup_ws="$(comm -12 <(workspace_names "$niri_cfg") <(workspace_names "$root/niri/$lang.kdl") | tr '\n' ' ')"
    if [[ -n "$dup_ws" ]]; then
        info "this usually means an older Penrose was pasted into config.kdl by hand" \
             "обычно так бывает, если старый Penrose когда-то вставили в config.kdl вручную"
        die "config.kdl already declares these workspaces, remove them first: $dup_ws" \
            "в config.kdl уже объявлены эти рабочие пространства, сначала удалите их: $dup_ws"
    fi
    local other_ws
    other_ws="$(workspace_names "$niri_cfg" | tr '\n' ' ')"
    [[ -z "$other_ws" ]] || info "your own named workspaces stay: $other_ws" \
                                 "ваши именованные пространства останутся: $other_ws"
}

# ---------- backup and restore ----------

backup_dir=""

make_backup() {
    step "Backing up" "Резервная копия"
    backup_dir="$state/backup-$(date +%Y%m%d-%H%M%S)"
    run mkdir -p "$backup_dir"
    local f
    for f in "${destinations[@]}" "$niri_cfg"; do
        if [[ -f "$f" ]]; then
            run install -Dm644 "$f" "$backup_dir${f#"$cfg"}"
            info "saved ${f/#$HOME/\~}" "сохранено ${f/#$HOME/\~}"
        fi
    done
    (( dry_run )) || printf '%s\n' "${destinations[@]}" > "$backup_dir/installed-files"
    # The first backup holds what Penrose replaced; --uninstall restores from it.
    # Later backups (reinstalls, language switches) already contain Penrose files.
    if (( ! dry_run )) && [[ ! -e "$state/original" ]]; then
        ln -sfn "$backup_dir" "$state/original"
    fi
    ok "${backup_dir/#$HOME/\~}" "${backup_dir/#$HOME/\~}"
}

# Puts every file saved in the backup back and deletes the Penrose files it did not have.
restore_backup() {
    local dir="$1" f
    for f in "${destinations[@]}"; do
        if [[ -f "$dir${f#"$cfg"}" ]]; then
            run install -Dm644 "$dir${f#"$cfg"}" "$f"
        else
            run rm -f "$f"
        fi
    done
    if [[ -f "$dir${niri_cfg#"$cfg"}" ]]; then
        # Written into the existing file, so a symlink (dotfile managers) and
        # the file mode stay as they were.
        if (( dry_run )); then
            run "restore $niri_cfg"
        else
            cat "$dir${niri_cfg#"$cfg"}" > "$niri_cfg"
        fi
    fi
}

# Removes the Penrose include (and the marker comment above it) from config.kdl in place.
strip_include() {
    local tmp
    tmp="$(mktemp)"
    grep -Ev "$include_re" "$niri_cfg" | grep -Fxv "$include_marker" > "$tmp" || true
    # Drop trailing blank lines left behind.
    sed -e ':a' -e '/^\n*$/{$d;N;ba' -e '}' "$tmp" > "$niri_cfg"
    rm -f "$tmp"
}

# ---------- validation ----------

validate() {
    step "Validating" "Проверка конфигов"
    local failed=0
    if command -v niri >/dev/null; then
        if (( dry_run )); then
            # Check the config as it would be after install, in a scratch copy.
            local tmp
            tmp="$(mktemp -d)"
            { grep -Ev "$include_re" "$niri_cfg" | grep -Fxv "$include_marker" || true; } > "$tmp/config.kdl"
            printf '\n%s\n' "$include_line" >> "$tmp/config.kdl"
            if (( penrose_keys )); then
                cp "$root/niri/$lang.kdl" "$tmp/penrose.kdl"
            else
                without_binds "$root/niri/$lang.kdl" <(bind_keys "$niri_cfg") > "$tmp/penrose.kdl"
            fi
            if niri validate -c "$tmp/config.kdl" >/dev/null 2>&1; then
                ok "niri validate would pass" "niri validate пройдёт"
            else
                niri validate -c "$tmp/config.kdl" 2>&1 | tail -n 20
                warn "niri validate would fail with this config" "niri validate не пройдёт с этим конфигом"
            fi
            rm -rf "$tmp"
        elif niri validate -c "$niri_cfg"; then
            ok "niri validate passed" "niri validate пройден"
        else
            failed=1
        fi
    fi
    if command -v noctalia >/dev/null; then
        if (( dry_run )); then
            run noctalia config validate
        elif noctalia config validate; then
            ok "noctalia config validate passed" "noctalia config validate пройден"
        else
            failed=1
        fi
    fi
    return "$failed"
}

reload() {
    if command -v noctalia >/dev/null && pgrep -x noctalia >/dev/null 2>&1; then
        if (( dry_run )); then
            run noctalia msg config-reload
        elif noctalia msg config-reload >/dev/null 2>&1; then
            ok "Noctalia reloaded" "Noctalia перезагружена"
        else
            info "reload Noctalia yourself: noctalia msg config-reload" \
                 "перезагрузите Noctalia вручную: noctalia msg config-reload"
        fi
    fi
    [[ -n "${NIRI_SOCKET:-}" ]] && info "Niri picks up the new config by itself" "Niri подхватит конфиг сам"
    return 0
}

# ---------- install ----------

install_files() {
    step "Installing ($lang)" "Установка ($lang)"
    run install -Dm644 "$root/noctalia/palettes/Penrose.json" "$dest_palette"
    for n in "${extra_palettes[@]}"; do
        run install -Dm644 "$root/noctalia/palettes/$n.json" "$cfg/noctalia/palettes/$n.json"
    done
    run install -Dm644 "$root/noctalia/penrose.toml" "$dest_theme"
    run install -Dm644 "$root/noctalia/$lang.toml" "$dest_lang"
    if (( penrose_keys )); then
        run install -Dm644 "$root/niri/$lang.kdl" "$dest_niri"
    else
        # Leave out every Penrose bind whose key config.kdl already uses.
        local tmp_niri
        tmp_niri="$(mktemp)"
        without_binds "$root/niri/$lang.kdl" <(bind_keys "$niri_cfg") > "$tmp_niri"
        run install -Dm644 "$tmp_niri" "$dest_niri"
        rm -f "$tmp_niri"
    fi
    ok "4 files copied" "скопировано 4 файла"

    # Includes are positional: Penrose binds and layout only win over config.kdl when the
    # include is the last thing in the file. An older manual install put it at the top.
    local last_line
    last_line="$( { grep -Ev '^[[:space:]]*(//.*)?$' "$niri_cfg" || true; } | tail -n 1)"
    if [[ ! "$last_line" =~ ^[[:space:]]*include[[:space:]]+\"penrose\.kdl\" ]]; then
        if grep -Eq "$include_re" "$niri_cfg"; then
            info "moving $include_line to the end of config.kdl so Penrose keys win" \
                 "переношу $include_line в конец config.kdl, чтобы клавиши Penrose работали"
        fi
        if (( dry_run )); then
            run "append '$include_line' to $niri_cfg"
        else
            strip_include
            printf '\n%s\n%s\n' "$include_marker" "$include_line" >> "$niri_cfg"
        fi
        ok "$include_line is at the end of config.kdl" "$include_line стоит в конце config.kdl"
    fi

    if (( with_vscodium )); then
        run mkdir -p "$vscodium_dir/themes"
        run install -Dm644 "$root/vscodium/package.json" "$vscodium_dir/package.json"
        run install -Dm644 "$root/vscodium/themes/penrose.json" "$vscodium_dir/themes/penrose.json"
        ok "VSCodium theme installed, choose «SIGNALIS — Penrose» in Preferences: Color Theme" \
           "тема VSCodium установлена, выберите «SIGNALIS — Penrose» в Preferences: Color Theme"
    fi
}

# ---------- Penrose bar (Quickshell) ----------

install_shell() {
    [[ "$with_shell" == 0 ]] && return 0
    step "Penrose shell" "Оболочка Penrose"
    if ! command -v qs >/dev/null; then
        if [[ "$with_shell" == 1 ]]; then
            warn "Quickshell (qs) is not installed, the Noctalia bar stays" \
                 "Quickshell (qs) не установлен, остаётся панель Noctalia"
        else
            info "Quickshell (qs) is not installed, the Noctalia bar stays" \
                 "Quickshell (qs) не установлен, остаётся панель Noctalia"
        fi
        return 0
    fi
    # Without Noctalia the Penrose shell also has to be the lock screen,
    # launcher and wallpaper: that is "noctalia off" rather than "on".
    local turn=(on) question_en="Use the Penrose bar instead of the Noctalia bar?" \
          question_ru="Поставить панель Penrose вместо панели Noctalia?"
    if ! command -v noctalia >/dev/null; then
        turn=(noctalia off)
        question_en="Turn on the Penrose shell (bar, launcher, lock screen)?"
        question_ru="Включить оболочку Penrose (панель, лаунчер, блокировка)?"
    fi
    if [[ -z "$with_shell" ]] && ! ask_yes "$question_en" "$question_ru"; then
        info "later: quickshell/penrose/penrose-shell.sh ${turn[*]}" \
             "позже: quickshell/penrose/penrose-shell.sh ${turn[*]}"
        return 0
    fi
    if [[ -z "${NIRI_SOCKET:-}" ]]; then
        warn "run this from inside Niri to turn the Penrose bar on" \
             "чтобы включить панель Penrose, запустите установку внутри Niri"
        return 0
    fi
    if (( dry_run )); then
        run "$shell_tool" "${turn[@]}"
        return 0
    fi
    if "$shell_tool" "${turn[@]}"; then
        if [[ "${turn[0]}" == on ]]; then
            ok "Penrose bar is on; penrose-shell off brings the Noctalia bar back" \
               "панель Penrose включена; penrose-shell off вернёт панель Noctalia"
        else
            ok "Penrose shell is on; penrose-shell off turns it off" \
               "оболочка Penrose включена; penrose-shell off выключит её"
        fi
    else
        warn "the Penrose bar did not start, undoing it" \
             "панель Penrose не запустилась, отменяю"
        "$shell_tool" off || true
    fi
}

uninstall_shell() {
    local tool=""
    if [[ -x "$installed_shell_tool" ]]; then
        tool="$installed_shell_tool"
    elif [[ -x "$shell_tool" && -f "$cfg/quickshell/penrose/.penrose-shell" ]]; then
        tool="$shell_tool"
    fi
    [[ -n "$tool" ]] || return 0
    step "Removing the Penrose bar" "Удаление панели Penrose"
    if (( dry_run )); then
        run "$tool" remove
    elif "$tool" remove; then
        ok "the Penrose bar is removed" "панель Penrose убрана"
    else
        warn "could not remove the Penrose bar, run: $tool remove" \
             "не удалось убрать панель Penrose, выполните: $tool remove"
    fi
}

# ---------- app colours ----------

install_apps() {
    [[ "$with_apps" == 0 ]] && return 0
    step "App colours" "Цвета программ"
    if [[ -z "$with_apps" ]] && ! ask_yes "Colour GTK, Qt/KDE, kitty and btop apps in Penrose? (backed up, undone by --uninstall)" \
                                         "Покрасить программы GTK, Qt/KDE, kitty и btop в цвета Penrose? (с резервной копией, откат через --uninstall)"; then
        info "later: themes/apply.sh install" "позже: themes/apply.sh install"
        return 0
    fi
    local args=(install)
    (( dry_run )) && args+=(--dry-run)
    PENROSE_LANG="$lang" "$apps_tool" "${args[@]}" \
        || warn "some app colours were not applied" "часть цветов программ не применилась"
}

uninstall_apps() {
    [[ "$("$apps_tool" status 2>/dev/null)" == on ]] || return 0
    step "App colours" "Цвета программ"
    local args=(uninstall)
    (( dry_run )) && args+=(--dry-run)
    PENROSE_LANG="$lang" "$apps_tool" "${args[@]}" \
        || warn "could not restore all app colours: themes/apply.sh uninstall" \
                "не удалось вернуть все цвета программ: themes/apply.sh uninstall"
}

do_install() {
    check_tools
    check_niri_config
    if (( ! dry_run )) && ! ask_yes "Install Penrose now?" "Установить Penrose?"; then
        exit 0
    fi
    make_backup
    install_files
    if ! validate; then
        printf '\n'
        warn "validation failed, restoring the backup" "проверка не пройдена, возвращаю резервную копию"
        restore_backup "$backup_dir"
        [[ "$(readlink "$state/original" 2>/dev/null)" == "$backup_dir" ]] && rm -f "$state/original"
        die "Nothing was changed. See the errors above." "Ничего не изменено. Ошибки выше."
    fi
    reload
    install_shell
    install_apps
    # penrose-shell and penrose-update live here; not every system looks there.
    if [[ -x "$installed_shell_tool" && ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
        # shellcheck disable=SC2088  # shown to the user as typed, not expanded
        warn "~/.local/bin is not in PATH: run these commands as ~/.local/bin/penrose-shell and ~/.local/bin/penrose-update, or add the folder to PATH" \
             "папки ~/.local/bin нет в PATH: запускайте команды как ~/.local/bin/penrose-shell и ~/.local/bin/penrose-update или добавьте папку в PATH"
    fi
    printf '\n'
    if (( dry_run )); then
        step "Dry run finished, nothing was changed." "Пробный запуск завершён, ничего не изменено."
        return
    fi
    step "Done. Mod+Shift+/ shows all shortcuts." "Готово. Mod+Shift+/ показывает все сочетания клавиш."
    info "Undo with ./install.sh --uninstall" "Откатить: ./install.sh --uninstall"
    (( warnings == 0 )) || info "$warnings warning(s) above" "предупреждений выше: $warnings"
}

do_uninstall() {
    [[ -f "$niri_cfg" ]] || die "$niri_cfg not found" "$niri_cfg не найден"
    # The bar first: it adds its own include to config.kdl and a Noctalia override.
    uninstall_shell
    uninstall_apps
    step "Removing Penrose" "Удаление Penrose"
    local last="$state/original"
    if [[ -d "$last" ]]; then
        info "restoring files from $(readlink "$last")" "восстанавливаю файлы из $(readlink "$last")"
        # The config.kdl in the backup may be older than the user's edits, so only the
        # Penrose files are restored from it and the include line is removed in place.
        local f
        for f in "${destinations[@]}"; do
            if [[ -f "$last${f#"$cfg"}" ]]; then
                run install -Dm644 "$last${f#"$cfg"}" "$f"
            else
                run rm -f "$f"
            fi
        done
    else
        run rm -f "${destinations[@]}"
    fi
    if (( dry_run )); then
        run "remove '$include_line' from $niri_cfg"
    else
        strip_include
    fi
    run rm -f "$state/original"
    ok "removed" "удалено"
    if [[ -d "$vscodium_dir" ]] && ask_yes "Remove the VSCodium theme too?" "Удалить и тему VSCodium?"; then
        run rm -rf "$vscodium_dir"
    fi
    validate || warn "fix the errors above before logging in again" \
                     "исправьте ошибки выше до следующего входа в систему"
    reload
}

choose_language
(( dry_run )) && step "Dry run: nothing will be changed" "Пробный запуск: ничего не меняется"
case "$mode" in
    install) do_install ;;
    uninstall) do_uninstall ;;
esac
