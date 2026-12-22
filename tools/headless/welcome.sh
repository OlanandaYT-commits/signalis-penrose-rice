#!/usr/bin/env bash
# First-run window in the real shell with no screen (after
# "tools/headless-test.sh setup" and "run"; also needs wtype). Checks that it opens only
# with the welcome-pending file, that skipping and finishing remove it, and
# that colours change only on "Done". Screenshots go to headless-shots/welcome/.
set -euo pipefail
HERE=$(cd "$(dirname "$0")/../.." && pwd)
OPT=${PENROSE_HEADLESS_DIR:-/opt/penrose-headless}
OUT=${PENROSE_SHOTS:-$HERE/headless-shots}/welcome
QT=$OPT/mamba/envs/qt
fail() { echo "FAIL: $*" >&2; exit 1; }

XDG_RUNTIME_DIR=$(mktemp -d); chmod 700 "$XDG_RUNTIME_DIR"; export XDG_RUNTIME_DIR
export WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman
export QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software LANG=C.UTF-8
export LD_LIBRARY_PATH=$QT/lib QT_PLUGIN_PATH=$QT/lib/qt6/plugins QML_IMPORT_PATH=$QT/lib/qt6/qml
export PATH=$OPT/qs/bin:$PATH
B=$OPT/vptr/vptr   # virtual mouse, built by "tools/headless-test.sh run"
T=$(mktemp -d)
export XDG_CONFIG_HOME=$T/conf XDG_DATA_HOME=$T/data XDG_CACHE_HOME=$T/cache XDG_STATE_HOME=$T/state
mkdir -p "$OUT" "$XDG_CONFIG_HOME/niri" "$XDG_STATE_HOME/signalis-penrose"
flag=$XDG_STATE_HOME/signalis-penrose/welcome-pending
settings=$XDG_CONFIG_HOME/penrose/settings.json
# A niri config like a real one: the default Penrose binds.
cp "$HERE/niri/ru.kdl" "$XDG_CONFIG_HOME/niri/config.kdl"
echo 'output HEADLESS-1 resolution 1280x800' > "$XDG_RUNTIME_DIR/sway.conf"
# sway would tile the window; niri floats a fixed-size one.
echo 'for_window [title="Penrose"] floating enable' >> "$XDG_RUNTIME_DIR/sway.conf"
sway -c "$XDG_RUNTIME_DIR/sway.conf" >"$OUT/sway.log" 2>&1 & SWAY=$!
trap 'kill ${QS:-} $SWAY 2>/dev/null || true' EXIT
for _ in $(seq 20); do [ -S "$XDG_RUNTIME_DIR/wayland-1" ] && break; sleep 0.5; done
export WAYLAND_DISPLAY=wayland-1
S=$HERE/quickshell/penrose/shell.qml
: > "$OUT/qs.log"
start() { quickshell -p "$S" >>"$OUT/qs.log" 2>&1 & QS=$!; sleep 9; }
stop() { kill "$QS" 2>/dev/null || true; wait "$QS" 2>/dev/null || true; }
key() { wtype -s 500 -k "$1"; sleep 1.5; }

# 1. no flag: no window
start; grim "$OUT/0-no-flag.png"; stop

# 2. new install: the window opens; walk through it in Russian
touch "$flag"; start
grim "$OUT/1-language.png"
key Down; grim "$OUT/2-language-en.png"
grep -q '"appearance.language": "en"' "$settings" || fail "language not saved"
key Up
key Return; grim "$OUT/3-colours.png"
key Down; key Down; key Down; grim "$OUT/4-colours-light.png"
! grep -q appearance.theme "$settings" || fail "colours changed before Done"
key Return; grim "$OUT/5-keys.png"
[ -f "$flag" ] || fail "flag removed before the window was closed"
key Return; grim "$OUT/6-done.png"
[ ! -f "$flag" ] || fail "Done did not remove the flag"
grep -q '"appearance.theme": "poster"' "$settings" || fail "chosen colours not applied"

# 3. open again by hand (as Settings does), skip on step 2: nothing changes
cp "$settings" "$T/before"
quickshell -p "$S" ipc call welcome open >/dev/null; sleep 3
key Return; key Up; key Escape
cmp -s "$T/before" "$settings" || fail "skipping changed the settings"

# Settings → About has the button that opens the window again.
quickshell -p "$S" ipc call settings page about >/dev/null; sleep 3; grim "$OUT/settings-about.png"
quickshell -p "$S" ipc call settings hide >/dev/null; sleep 1
stop

# The mouse: pick a profile, Next, Next, Done (window centred on 1280x800).
rm -f "$settings"; touch "$flag"; start
# vptr counts in 1920x1080; take screen pixels of the 1280x800 output.
click() { "$B" abs $(($1 * 3 / 2)) $(($2 * 27 / 20)) sleep 300 down sleep 100 up sleep 1200; }
click 923 674; click 456 431; grim "$OUT/7-mouse.png"; click 923 674; click 923 674
[ ! -f "$flag" ] || fail "mouse: Done did not close the window"
grep -q '"appearance.theme": "poster"' "$settings" || fail "mouse: profile not applied"
stop

# 4. skipping a new install removes the flag too; after a restart no window
rm -f "$settings"; touch "$flag"; start; key Escape
[ ! -f "$flag" ] || fail "skip did not remove the flag"
[ ! -f "$settings" ] || fail "skip wrote settings"
stop

if sed 's/\x1b\[[0-9;]*m//g' "$OUT/qs.log" | grep -E "ERROR|TypeError|ReferenceError|is not installed|unavailable" \
    | grep -vE "pipewire.loop|Failed to create pipewire context"; then
    fail "QML errors above"
fi
echo "OK: shots in $OUT"
