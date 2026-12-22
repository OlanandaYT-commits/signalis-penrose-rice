#!/usr/bin/env bash
# Screen capture sign, battery time and sound output choice in the headless
# shell, with stand-ins: a fake niri (casts), a fake UPower (python3-dbusmock)
# and real PipeWire with two silent outputs.
#   tools/headless-test.sh setup          # first: builds Quickshell
#   apt-get install pipewire wireplumber dbus python3-dbusmock
#   tools/headless/media-test.sh          # shots in headless-shots/media
set -euo pipefail
HERE=$(cd "$(dirname "$0")/../.." && pwd)
OPT=${PENROSE_HEADLESS_DIR:-/opt/penrose-headless}
# The distro python that has dbus and dbusmock (another python3 may be first on PATH).
PY=python3; for p in python3.12 /usr/bin/python3; do "$(command -v $p || echo false)" -c "import dbus, dbusmock" 2>/dev/null && { PY=$(command -v $p); break; }; done
OUT=${PENROSE_SHOTS:-$HERE/headless-shots}/media
QT=$OPT/mamba/envs/qt
mkdir -p "$OUT"
for t in sway grim pipewire wireplumber pw-metadata dbus-daemon; do
  command -v "$t" >/dev/null || { echo "missing: $t"; exit 2; }
done

XDG_RUNTIME_DIR=$(mktemp -d); chmod 700 "$XDG_RUNTIME_DIR"; export XDG_RUNTIME_DIR
T=$(mktemp -d); export XDG_CONFIG_HOME=$T/conf XDG_DATA_HOME=$T/data XDG_CACHE_HOME=$T/cache XDG_STATE_HOME=$T/state
mkdir -p "$XDG_CONFIG_HOME/penrose" "$XDG_CONFIG_HOME/pipewire/pipewire.conf.d" "$T/bin"
export LANG=C.UTF-8 PENROSE_LANG=ru
PIDS=()
trap 'kill "${PIDS[@]}" 2>/dev/null || true' EXIT
fail() { echo "FAIL: $*"; exit 1; }

# Private buses: the test never talks to the real session or system bus.
DBUS_SESSION_BUS_ADDRESS=$(dbus-daemon --session --fork --print-address=1 --print-pid=3 3>"$T/s.pid"); export DBUS_SESSION_BUS_ADDRESS
DBUS_SYSTEM_BUS_ADDRESS=$(dbus-daemon --session --fork --print-address=1 --print-pid=3 3>"$T/y.pid"); export DBUS_SYSTEM_BUS_ADDRESS
PIDS+=("$(cat "$T/s.pid")" "$(cat "$T/y.pid")")

# Battery: 63 %, discharging, 2 h 25 min left.
"$PY" -m dbusmock --system --template upower >"$OUT/upower.log" 2>&1 & PIDS+=($!)
sleep 2
"$PY" - <<'PY'
import dbus
o = dbus.SystemBus().get_object('org.freedesktop.UPower', '/org/freedesktop/UPower')
m = dbus.Interface(o, 'org.freedesktop.DBus.Mock')
m.AddDischargingBattery('BAT0', 'Test battery', 63.0, 8700)
m.SetupDisplayDevice(2, 2, 63.0, 31.5, 50.0, 13.0, 8700, 0, True, 'battery-good-symbolic', 1)
d = dbus.SystemBus().get_object('org.freedesktop.UPower', '/org/freedesktop/UPower/devices/DisplayDevice')
dbus.Interface(d, 'org.freedesktop.DBus.Mock').AddProperty('org.freedesktop.UPower.Device', 'PowerSupply', True)
PY

# Sound: two silent outputs.
cat > "$XDG_CONFIG_HOME/pipewire/pipewire.conf.d/test-sinks.conf" <<'PW'
context.objects = [
  { factory = adapter args = { factory.name = support.null-audio-sink node.name = test-speakers
      node.description = "Колонки ноутбука" media.class = Audio/Sink audio.position = [ FL FR ] priority.session = 2000 } }
  { factory = adapter args = { factory.name = support.null-audio-sink node.name = test-headphones
      node.description = "Наушники" media.class = Audio/Sink audio.position = [ FL FR ] priority.session = 1000 } }
]
PW
# No bluetooth (it needs logind, without it wireplumber quits).
mkdir -p "$XDG_CONFIG_HOME/wireplumber/bluetooth.lua.d"
echo "-- off in the test" > "$XDG_CONFIG_HOME/wireplumber/bluetooth.lua.d/90-enable-all.lua"
pipewire >"$OUT/pipewire.log" 2>&1 & PIDS+=($!)
for _ in $(seq 20); do [ -S "$XDG_RUNTIME_DIR/pipewire-0" ] && break; sleep 0.5; done
wireplumber >"$OUT/wireplumber.log" 2>&1 & PIDS+=($!)

# Fake niri, and two stand-in recorders (only their process name matters).
export FAKE_NIRI_EVENTS=$T/events FAKE_NIRI_LOG=$T/niri.log
: > "$FAKE_NIRI_LOG"
echo '{"WindowsChanged":{"windows":[{"id":11,"title":"Signalis - Mozilla Firefox","app_id":"firefox","workspace_id":1,"is_focused":true}]}}' > "$FAKE_NIRI_EVENTS"
cp "$HERE/tools/headless/fake-niri-casts.sh" "$T/bin/niri"
cp "$(command -v sleep)" "$T/bin/wf-recorder"
cp "$(command -v sleep)" "$T/bin/other-recorder"
# A shell starts background jobs with SIGINT ignored; a real recorder gets it.
start_rec() {
  python3 -c 'import os,signal,sys; signal.signal(signal.SIGINT, signal.SIG_DFL); os.execv(sys.argv[1], [sys.argv[1], "600"])' "$T/bin/$1" &
  REC=$!; PIDS+=("$REC")
}
event() { echo "$1" >> "$FAKE_NIRI_EVENTS"; sleep 1.5; }
wlr() { event "{\"CastStartedOrChanged\":{\"cast\":{\"stream_id\":$1,\"session_id\":$1,\"kind\":\"WlrScreencopy\",\"target\":{\"Output\":{\"name\":\"HEADLESS-1\"}},\"is_dynamic_target\":false,\"is_active\":true,\"pid\":$2,\"pw_node_id\":null}}}"; }
pw() { event "{\"CastStartedOrChanged\":{\"cast\":{\"stream_id\":$1,\"session_id\":$2,\"kind\":\"PipeWire\",\"target\":{\"Window\":{\"id\":11}},\"is_dynamic_target\":false,\"is_active\":$3,\"pid\":null,\"pw_node_id\":40}}}"; }
gone() { event "{\"CastStopped\":{\"stream_id\":$1}}"; }

export WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman
export QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software
export LD_LIBRARY_PATH=$QT/lib QT_PLUGIN_PATH=$QT/lib/qt6/plugins QML_IMPORT_PATH=$QT/lib/qt6/qml
export PATH=$T/bin:$OPT/qs/bin:$PATH
B=$OPT/vptr
if [ ! -x "$B/vptr" ]; then
  mkdir -p "$B"
  curl -sfL https://raw.githubusercontent.com/swaywm/wlr-protocols/master/unstable/wlr-virtual-pointer-unstable-v1.xml -o "$B/vp.xml"
  wayland-scanner client-header "$B/vp.xml" "$B/vp.h"; wayland-scanner private-code "$B/vp.xml" "$B/vp.c"
  # shellcheck disable=SC2046  # several flags
  gcc -I"$B" "$HERE/tools/headless/vptr.c" "$B/vp.c" -o "$B/vptr" $(pkg-config --cflags --libs wayland-client)
fi
echo 'output HEADLESS-1 resolution 1920x1080' > "$XDG_RUNTIME_DIR/sway.conf"
sway -c "$XDG_RUNTIME_DIR/sway.conf" >"$OUT/sway.log" 2>&1 & PIDS+=($!)
for _ in $(seq 20); do [ -S "$XDG_RUNTIME_DIR/wayland-1" ] && break; sleep 0.5; done
export WAYLAND_DISPLAY=wayland-1
S=$HERE/quickshell/penrose/shell.qml
quickshell -p "$S" >"$OUT/qs.log" 2>&1 & PIDS+=($!)
sleep 12
click() { "$B/vptr" abs "$1" "$2" sleep 300 down sleep 100 up sleep 1200; }
shot() { grim "$OUT/$1.png"; }
close() { click 900 900; }
[ -z "${PENROSE_TEST_INTERACTIVE:-}" ] || { declare -p XDG_RUNTIME_DIR WAYLAND_DISPLAY FAKE_NIRI_EVENTS FAKE_NIRI_LOG DBUS_SESSION_BUS_ADDRESS T B > "$OUT/env"; shot idle; sleep 900; exit 0; }

# Clicks below are positions in the 1920x1080 test screen, Russian UI.
shot 0-idle
click 1690 20; shot 1-battery; close
click 1485 20; shot 2-sound
click 1344 297; shot 3-sound-switched; close
pw-metadata 0 | grep "'default.audio.sink'" | grep -q test-headphones || fail "output was not switched to the headphones"

pw 1 7 true; shot 4-capture
start_rec wf-recorder; W=$REC; start_rec other-recorder; O=$REC
wlr 2 "$W"; wlr 3 "$O"
click 1221 20; shot 5-capture-card; close
click 1330 20; sleep 1   # Stop in the bar: everything that can be stopped
grep -q "stop-cast --session-id 7" "$FAKE_NIRI_LOG" || fail "niri was not asked to stop the PipeWire cast"
! kill -0 "$W" 2>/dev/null || fail "wf-recorder did not get SIGINT"
kill -0 "$O" 2>/dev/null || fail "an unknown program was signalled"
gone 1; gone 2; shot 6-capture-cannot-stop
echo '{"CastStopped":{"stream_id":3}}' >> "$FAKE_NIRI_EVENTS"
sleep 0.5; shot 7a-capture-just-ended   # still shown: the sign never blinks
sleep 3; shot 7-capture-ended
pw 4 9 false; shot 8-capture-paused

if sed 's/\x1b\[[0-9;]*m//g' "$OUT/qs.log" | grep -E "ERROR|TypeError|ReferenceError|is not installed"; then
  fail "QML errors above"
fi
echo "OK: media shots in $OUT"
