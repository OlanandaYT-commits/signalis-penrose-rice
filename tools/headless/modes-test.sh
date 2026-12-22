#!/usr/bin/env bash
# Focus, game mode and menu sounds in the real shell with no screen.
# After `tools/headless-test.sh setup`. Needs dbus-run-session, notify-send.
#   tools/headless/modes-test.sh
set -euo pipefail
if [ -z "${MODES_IN_DBUS:-}" ]; then
  MODES_IN_DBUS=1 exec dbus-run-session -- "$0" "$@"
fi
HERE=$(cd "$(dirname "$0")/../.." && pwd)
OPT=${PENROSE_HEADLESS_DIR:-/opt/penrose-headless}
OUT=${PENROSE_SHOTS:-$HERE/headless-shots}/modes; mkdir -p "$OUT"
QT=$OPT/mamba/envs/qt
XDG_RUNTIME_DIR=$(mktemp -d); chmod 700 "$XDG_RUNTIME_DIR"; export XDG_RUNTIME_DIR
export WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman
export QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software LANG=C.UTF-8 PENROSE_LANG=ru
export LD_LIBRARY_PATH=$QT/lib QT_PLUGIN_PATH=$QT/lib/qt6/plugins QML_IMPORT_PATH=$QT/lib/qt6/qml
export PENROSE_NOTIFICATIONS=on
T=$(mktemp -d); export XDG_CONFIG_HOME=$T/conf XDG_DATA_HOME=$T/data XDG_CACHE_HOME=$T/cache
mkdir -p "$XDG_CONFIG_HOME/penrose" "$XDG_DATA_HOME/penrose" "$XDG_CACHE_HOME/penrose" "$T/bin"
# pw-play stand-in: writes down what would have been played
# shellcheck disable=SC2016  # $1 belongs to the written script
printf '#!/bin/sh\nbasename "$1" >> "%s/played"\n' "$T" > "$T/bin/pw-play"; chmod +x "$T/bin/pw-play"
export PATH=$T/bin:$OPT/qs/bin:$PATH
CONF=$XDG_CONFIG_HOME/penrose/settings.json
echo '{"claude.fetch":false}' > "$CONF"
echo 'output HEADLESS-1 resolution 1440x960' > "$XDG_RUNTIME_DIR/sway.conf"
sway -c "$XDG_RUNTIME_DIR/sway.conf" >"$OUT/sway.log" 2>&1 & SWAY=$!
trap 'kill ${QS:-} $SWAY 2>/dev/null || true' EXIT
for _ in $(seq 20); do [ -S "$XDG_RUNTIME_DIR/wayland-1" ] && break; sleep 0.5; done
export WAYLAND_DISPLAY=wayland-1
S=$HERE/quickshell/penrose/shell.qml
quickshell -p "$S" >"$OUT/qs.log" 2>&1 & QS=$!
sleep 12
ipc() { quickshell -p "$S" ipc call "$@"; }
fail() { echo "FAIL: $*"; exit 1; }
played() { sleep 1; { tr '\n' ' ' < "$T/played"; } 2>/dev/null || true; }

[ "$(ipc modes status)" = off ] || fail "a mode is on at start"
grim "$OUT/1-off.png"
ipc launcher toggle; sleep 2; ipc launcher toggle
[ -z "$(played)" ] || fail "sound played although sounds are off by default"

echo '{"claude.fetch":false,"sound.ui":true}' > "$CONF"; sleep 2
ipc launcher toggle; sleep 2
grep -q open.wav "$T/played" || fail "no sound when the launcher opened"
wtype -s 300 ":сердце"; sleep 1; wtype -s 200 -k Down; sleep 1
grep -q tick.wav "$T/played" || fail "no sound when the selection moved"
ipc launcher toggle; sleep 1
grep -q close.wav "$T/played" || fail "no sound when the launcher closed"
before=$(md5sum < "$CONF")

ipc modes focus 25
[ "$(ipc modes status)" = "focus 25" ] || fail "focus did not start: $(ipc modes status)"
notify-send "Обычное" "в фокусе молчит"; sleep 2; grim "$OUT/2-focus.png"
notify-send -u critical "Заряд 5 %" "срочное проходит"; sleep 3; grim "$OUT/3-focus-urgent.png"
ipc notifications clear; sleep 1
ipc popup toggle quick; sleep 3; grim "$OUT/4-quick-panel.png"; ipc popup hide
ipc modes off

ipc modes toggleGame; sleep 2
: > "$T/played"
ipc launcher toggle; sleep 2; ipc launcher toggle
[ -z "$(played)" ] || fail "sound played in game mode"
notify-send "Обычное" "в игре молчит"; sleep 2; grim "$OUT/5-game.png"
ipc popup toggle quick; sleep 3; grim "$OUT/6-game-panel.png"; ipc popup hide
ipc modes toggleGame; sleep 3
[ "$(ipc modes status)" = off ] || fail "game mode did not turn off"
grim "$OUT/7-after-game.png"
[ "$(md5sum < "$CONF")" = "$before" ] || fail "modes changed settings.json"

# A one-minute session ends by itself and says so.
ipc modes focus 1; sleep 72
[ "$(ipc modes status)" = off ] || fail "focus did not end: $(ipc modes status)"
grim "$OUT/8-focus-over.png"

if sed 's/\x1b\[[0-9;]*m//g' "$OUT/qs.log" | grep -E "ERROR|TypeError|ReferenceError|is not installed" \
    | grep -vE "pipewire.loop|Failed to create pipewire context"; then
  fail "QML errors above"
fi
echo "OK: focus, game mode and sounds; shots in $OUT"
