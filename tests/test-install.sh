#!/usr/bin/env bash
# Installs and uninstalls Penrose into a scratch HOME with stub niri, noctalia
# and qs, then checks that everything is back exactly as before.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
home="$tmp/home"
mkdir -p "$tmp/bin" "$home/.config/niri"

for tool in niri noctalia qs; do
    printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\nexit 0\n' "$tool" "$tmp" > "$tmp/bin/$tool"
done
printf '#!/bin/sh\nexit 1\n' > "$tmp/bin/pgrep"
chmod +x "$tmp/bin/"*

cat > "$home/.config/niri/config.kdl" <<'KDL'
binds {
    Mod+T { spawn "alacritty"; }
    Mod+Return { spawn "foot"; }
}
KDL
cp "$home/.config/niri/config.kdl" "$tmp/config.before"

run() {
    env -i PATH="$tmp/bin:/usr/bin:/bin" HOME="$home" NIRI_SOCKET=/nonexistent LANG="$1" \
        bash "$root/install.sh" "${@:2}"
}
fail() { echo "FAIL: $*" >&2; exit 1; }

for lang in en_US.UTF-8 ru_RU.UTF-8; do
    echo "== install ($lang)"
    run "$lang" --yes --shell > "$tmp/out" 2>&1 || { cat "$tmp/out"; fail "install exited with an error"; }
    cfg="$home/.config"
    [[ -f "$cfg/niri/penrose.kdl" ]] || fail "niri/penrose.kdl not installed"
    [[ -f "$cfg/noctalia/palettes/Penrose.json" ]] || fail "palette not installed"
    [[ "$(tail -n 1 "$cfg/niri/config.kdl")" == 'include "penrose-shell.kdl"' ]] || fail "bar include missing"
    grep -q 'include "penrose.kdl"' "$cfg/niri/config.kdl" || fail "penrose include missing"
    [[ -x "$home/.local/bin/penrose-shell" ]] || fail "penrose-shell not installed"
    [[ -f "$cfg/quickshell/penrose/shell.qml" ]] || fail "shell not copied"
    if grep -Eq '^[[:space:]]*Mod\+(T|Return)[[:space:]{]' "$cfg/niri/penrose.kdl"; then
        fail "a key the user already uses was taken over"
    fi
    grep -q 'enable_daemon = false' "$cfg/noctalia/zzzzzz-penrose-shell.toml" || fail "Noctalia notifications not handed over"

    echo "== uninstall ($lang)"
    run "$lang" --uninstall --yes > "$tmp/out" 2>&1 || { cat "$tmp/out"; fail "uninstall exited with an error"; }
    cmp -s "$tmp/config.before" "$cfg/niri/config.kdl" || { diff "$tmp/config.before" "$cfg/niri/config.kdl"; fail "config.kdl differs after uninstall"; }
    left="$(cd "$cfg" && find . -type f ! -path './niri/config.kdl' | sort)"
    [[ -z "$left" ]] || fail "files left after uninstall: $left"
    [[ ! -e "$home/.local/bin/penrose-shell" ]] || fail "penrose-shell left after uninstall"
    rm -rf "$home/.local/state"
done

echo "== without Noctalia, next to niri's stock waybar line"
rm "$tmp/bin/noctalia"
printf 'spawn-at-startup "waybar"\n' >> "$home/.config/niri/config.kdl"
cp "$home/.config/niri/config.kdl" "$tmp/config.before"
# Stub lock screen: answers once niri was asked to start it.
printf '#!/bin/sh\necho "niri $*" >> "%s/calls"\ncase "$*" in *lock.qml*) touch "%s/lock-up" ;; esac\nexit 0\n' "$tmp" "$tmp" > "$tmp/bin/niri"
printf '#!/bin/sh\ncase "$*" in\n"list --all") [ -f "%s/lock-up" ] && echo "  Config path: %s/.config/quickshell/penrose/lock.qml" ;;\n*"ipc show") echo "target lock" ;;\n*kill*) rm -f "%s/lock-up" ;;\nesac\nexit 0\n' "$tmp" "$home" "$tmp" > "$tmp/bin/qs"
run en_US.UTF-8 --yes --shell > "$tmp/out" 2>&1 || { cat "$tmp/out"; fail "install without Noctalia failed"; }
[[ -f "$home/.local/state/signalis-penrose/noctalia-off" ]] || { cat "$tmp/out"; fail "Penrose was not set up to work without Noctalia"; }
grep -q 'lock.qml' "$home/.config/niri/penrose-shell.kdl" || fail "lock screen is not started at login"
grep -q 'two bars' "$tmp/out" || fail "no warning about waybar"
run en_US.UTF-8 --uninstall --yes > "$tmp/out" 2>&1 || { cat "$tmp/out"; fail "uninstall without Noctalia failed"; }
cmp -s "$tmp/config.before" "$home/.config/niri/config.kdl" || fail "config.kdl differs after uninstall without Noctalia"
[[ ! -e "$home/.config/niri/penrose-shell.kdl" && ! -e "$home/.local/bin/penrose-shell" ]] || fail "leftovers without Noctalia"

echo "== dry run changes nothing"
run en_US.UTF-8 --dry-run --yes > "$tmp/out" 2>&1 || { cat "$tmp/out"; fail "dry run failed"; }
cmp -s "$tmp/config.before" "$home/.config/niri/config.kdl" || fail "dry run changed config.kdl"
[[ ! -e "$home/.config/niri/penrose.kdl" ]] || fail "dry run installed files"

echo "install test passed"
