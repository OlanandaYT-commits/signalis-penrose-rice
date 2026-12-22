#!/usr/bin/env bash
# How much RAM does Penrose take? Runs the real shell and the lock with no
# screen (the setup of tools/headless-test.sh), opens and closes every window
# and prints PSS of both processes after each step. Fails past the limits.
#   tools/headless-test.sh setup   # one time
#   tools/memory-test.sh           # about 3 minutes
# PSS counts shared libraries once, split between their users (unlike RSS).
# These are software-rendering numbers: compare them with each other, not with
# a laptop, where the GPU driver adds its own memory.
#   PENROSE_MEM_IDLE=300     seconds of rest before the last reading
#   PENROSE_MEM_PICTURE=1    use a 6000x4000 wallpaper of the user's own
#   PENROSE_MEM_SHELL_MB=130 PENROSE_MEM_LOCK_MB=45   limits (PSS, MB) at rest
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
OPT=${PENROSE_HEADLESS_DIR:-/opt/penrose-headless}
QT=$OPT/mamba/envs/qt
OUT=${PENROSE_SHOTS:-$HERE/headless-shots}/memory
[ -x "$OPT/qs/bin/quickshell" ] || { echo "run tools/headless-test.sh setup first"; exit 2; }

XDG_RUNTIME_DIR=$(mktemp -d); chmod 700 "$XDG_RUNTIME_DIR"; export XDG_RUNTIME_DIR
export WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman
export QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software LANG=C.UTF-8
export LD_LIBRARY_PATH=$QT/lib QT_PLUGIN_PATH=$QT/lib/qt6/plugins QML_IMPORT_PATH=$QT/lib/qt6/qml
export PATH=$OPT/qs/bin:$PATH
T=$(mktemp -d); export XDG_CONFIG_HOME=$T/conf XDG_DATA_HOME=$T/data XDG_CACHE_HOME=$T/cache XDG_STATE_HOME=$T/state
mkdir -p "$XDG_CONFIG_HOME/penrose" "$XDG_DATA_HOME/penrose/wallpapers" "$XDG_CACHE_HOME/penrose" "$OUT"
export PENROSE_WALLPAPER=$HERE/quickshell/penrose/assets/penrose-wallpaper.png
if [ -n "${PENROSE_MEM_PICTURE:-}" ]; then
  python3 - "$XDG_DATA_HOME/penrose/wallpapers/big.png" <<'PY'
import struct, sys, zlib
w, h = 6000, 4000
row = b"\0" + bytes((x * 255 // w, 40, 60)[c] for x in range(w) for c in range(3))
def chunk(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
open(sys.argv[1], "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    + chunk(b"IDAT", zlib.compress(row * h, 1)) + chunk(b"IEND", b""))
PY
  echo "{\"wallpaper.style\":\"custom\",\"wallpaper.lock\":\"desktop\",\"wallpaper.custom\":\"$XDG_DATA_HOME/penrose/wallpapers/big.png\"}" \
    > "$XDG_CONFIG_HOME/penrose/settings.json"
fi

echo 'output HEADLESS-1 resolution 1920x1080' > "$XDG_RUNTIME_DIR/sway.conf"
sway -c "$XDG_RUNTIME_DIR/sway.conf" >"$OUT/sway.log" 2>&1 & SWAY=$!
QS='' LK=''
trap 'kill $QS $LK $SWAY 2>/dev/null || true; rm -rf "$T"' EXIT
for _ in $(seq 20); do [ -S "$XDG_RUNTIME_DIR/wayland-1" ] && break; sleep 0.5; done
export WAYLAND_DISPLAY=wayland-1
S=$HERE/quickshell/penrose/shell.qml L=$HERE/quickshell/penrose/lock.qml
quickshell -p "$S" >"$OUT/qs.log" 2>&1 & QS=$!
quickshell -p "$L" >"$OUT/lock.log" 2>&1 & LK=$!

# MB of one field of a process, from the kernel's own sum
mb() { awk -v f="$2:" '$1 == f { printf "%.0f", $2 / 1024 }' "/proc/$1/smaps_rollup"; }
row() {
  if ! kill -0 $QS 2>/dev/null || ! kill -0 $LK 2>/dev/null; then echo "FAIL: Penrose stopped (see $OUT)"; exit 1; fi
  SHELL_MB=$(mb $QS Pss) LOCK_MB=$(mb $LK Pss)
  printf '%-22s shell PSS %4s (own %4s)   lock PSS %4s (own %4s)\n' \
    "$1" "$SHELL_MB" "$(mb $QS Private_Dirty)" "$LOCK_MB" "$(mb $LK Private_Dirty)"
}
ipc() { quickshell -p "$S" ipc call "$@" >/dev/null 2>&1 || echo "ipc failed: $*"; }
window() { # name, open..., then "--", close...
  local name=$1 open=(); shift
  while [ "$1" != -- ]; do open+=("$1"); shift; done; shift
  ipc "${open[@]}"; sleep 3; row "$name open"
  ipc "$@"; sleep 3; row "$name closed"
}

sleep 15; row "start"; START=$SHELL_MB; grim "$OUT/start.png"
window launcher launcher toggle -- launcher toggle
window power power toggle -- power toggle
window keys keys toggle -- keys toggle
for p in battery sound calendar system quick; do window "popup $p" popup toggle $p -- popup toggle $p; done
window clipboard clipboard toggle -- clipboard toggle
window plugins plugins toggle -- plugins toggle
window "window list" windows toggle -- windows toggle
ipc settings open; sleep 3; row "settings open"
for p in display appearance keys about; do ipc settings page $p; sleep 2; row "settings $p"; done
ipc settings hide; sleep 3; row "settings closed"
# the same windows again: what grows now is a leak, not a first load
for n in launcher power keys; do ipc $n toggle; sleep 2; ipc $n toggle; sleep 1; done
ipc settings open; sleep 3; ipc settings hide; sleep 3; row "second round"
sleep "${PENROSE_MEM_IDLE:-120}"; row "after rest"
END=$SHELL_MB LOCK_IDLE=$LOCK_MB
quickshell -p "$L" ipc call lock lock >/dev/null 2>&1 || echo "ipc failed: lock"
sleep 5; row "screen locked"; grim "$OUT/locked.png"

if sed 's/\x1b\[[0-9;]*m//g' "$OUT/qs.log" "$OUT/lock.log" | grep -E "ERROR|TypeError|ReferenceError|is not installed" \
    | grep -vE "pipewire.loop|Failed to create pipewire context"; then
  echo "FAIL: QML errors above"; exit 1
fi
echo "shell: start $START MB, after all windows and rest $END MB; lock: $LOCK_IDLE MB at rest, $LOCK_MB MB locked"
fail=0
[ "$END" -le "${PENROSE_MEM_SHELL_MB:-130}" ] || { echo "FAIL: shell over the limit"; fail=1; }
[ "$LOCK_IDLE" -le "${PENROSE_MEM_LOCK_MB:-45}" ] || { echo "FAIL: lock over the limit"; fail=1; }
[ $fail = 0 ] && echo OK
exit $fail
