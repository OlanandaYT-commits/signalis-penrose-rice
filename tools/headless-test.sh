#!/usr/bin/env bash
# Run the real Penrose shell (Quickshell + Qt 6) with no screen: sway headless
# + software rendering, take screenshots with grim, fail on QML errors.
#   tools/headless-test.sh setup   # one time: build Quickshell (Ubuntu/Debian, root)
#   tools/headless-test.sh run     # start shell, shoot windows, check the log
# See docs/headless-test.md. Never touches your real session: own runtime dir.
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
OPT=${PENROSE_HEADLESS_DIR:-/opt/penrose-headless}   # mamba + quickshell live here
OUT=${PENROSE_SHOTS:-$HERE/headless-shots}
QT=$OPT/mamba/envs/qt

setup() {
  mkdir -p "$OPT" && cd "$OPT"
  apt-get update -q && DEBIAN_FRONTEND=noninteractive apt-get install -y -q \
    sway grim wtype ninja-build cmake g++ pkg-config git curl bzip2 libwayland-dev wayland-protocols \
    libpam0g-dev libdrm-dev libgbm-dev libpipewire-0.3-dev libpolkit-agent-1-dev \
    libpolkit-gobject-1-dev libglib2.0-dev libcli11-dev libvulkan-dev spirv-tools
  # Ubuntu's Qt is too old (6.4); Quickshell 0.3 needs 6.6+. conda-forge has 6.9.
  [ -x bin/micromamba ] || { curl -sL https://conda.anaconda.org/conda-forge/linux-64/micromamba-2.9.0-0.tar.bz2 | tar xj bin/micromamba; }
  MAMBA_ROOT_PREFIX=$OPT/mamba bin/micromamba create -y -q -n qt -c conda-forge qt6-main qt6-wayland
  # conda glib wants its own glibconfig.h path; borrow the system one
  mkdir -p "$QT/lib/glib-2.0/include"
  ln -sf /usr/lib/x86_64-linux-gnu/glib-2.0/include/glibconfig.h "$QT/lib/glib-2.0/include/"
  [ -d qs-src ] || git clone --depth 1 https://github.com/quickshell-mirror/quickshell.git qs-src
  cd qs-src
  cmake -GNinja -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH="$QT" \
    -DCMAKE_INSTALL_PREFIX="$OPT/qs" -DCRASH_HANDLER=OFF -DUSE_JEMALLOC=OFF -DNO_PCH=ON \
    -DHYPRLAND=OFF -DX11=OFF -DSERVICE_GREETD=ON -DNETWORK=OFF
  ninja -C build && ninja -C build install
  echo "setup done"
}

build_vptr() {
  local B=$OPT/vptr
  if [ ! -x "$B/vptr" ]; then
    mkdir -p "$B"
    curl -sfL https://raw.githubusercontent.com/swaywm/wlr-protocols/master/unstable/wlr-virtual-pointer-unstable-v1.xml -o "$B/vp.xml"
    wayland-scanner client-header "$B/vp.xml" "$B/vp.h"; wayland-scanner private-code "$B/vp.xml" "$B/vp.c"
    # shellcheck disable=SC2046  # several flags
    gcc -I"$B" "$HERE/tools/headless/vptr.c" "$B/vp.c" -o "$B/vptr" $(pkg-config --cflags --libs wayland-client)
  fi
}

run() {
  local B=$OPT/vptr
  build_vptr
  XDG_RUNTIME_DIR=$(mktemp -d); chmod 700 "$XDG_RUNTIME_DIR"; export XDG_RUNTIME_DIR
  export WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman
  export QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software LANG=C.UTF-8
  export LD_LIBRARY_PATH=$QT/lib QT_PLUGIN_PATH=$QT/lib/qt6/plugins QML_IMPORT_PATH=$QT/lib/qt6/qml
  export PATH=$OPT/qs/bin:$PATH
  mkdir -p "$OUT"; cp /dev/null "$OUT/qs.log"
  # Own config/data/cache, so the test never reads or writes the real ones.
  # All desktop widgets on, with a sample note, fake Claude limits and a plugin widget.
  export PENROSE_SETTINGS_SECTION=widgets   # settings window opens on the Widgets page
  T=$(mktemp -d); export XDG_CONFIG_HOME=$T/conf XDG_DATA_HOME=$T/data XDG_CACHE_HOME=$T/cache
  mkdir -p "$XDG_CONFIG_HOME/penrose" "$XDG_DATA_HOME/penrose" "$XDG_CACHE_HOME/penrose"
  echo '{"desktop.notes":true,"desktop.media":true,"desktop.claude":true,"claude.fetch":false,"wallpaper.style":"radar","appearance.theme":"amber"}' > "$XDG_CONFIG_HOME/penrose/settings.json"
  # Wallpaper layer on (style from settings) and one picture of the user's own in the picker.
  export PENROSE_WALLPAPER=$HERE/quickshell/penrose/assets/penrose-wallpaper.png
  mkdir -p "$XDG_DATA_HOME/penrose/wallpapers"
  cp "$HERE/quickshell/penrose/assets/wallpapers/plain-poster.png" "$XDG_DATA_HOME/penrose/wallpapers/my-picture.png"
  printf 'Buy milk\nFinish the widgets' > "$XDG_DATA_HOME/penrose/notes.txt"
  echo "{\"updated\":$(date +%s),\"five_hour\":{\"used\":37,\"resets_at\":$(( $(date +%s) + 7200 ))},\"seven_day\":{\"used\":62,\"resets_at\":$(( $(date +%s) + 300000 ))}}" > "$XDG_CACHE_HOME/penrose/claude-usage.json"
  "$HERE/quickshell/penrose/bin/penrose-plugin" install-local "$HERE/plugins/examples/desk-clock" >/dev/null || echo "plugin install failed"
  "$HERE/quickshell/penrose/bin/penrose-plugin" install-local "$HERE/plugins/examples/weather" >/dev/null || echo "weather plugin install failed"
  echo Moscow > "$XDG_CONFIG_HOME/penrose/weather-city"   # the cloud has no route to Open-Meteo: expect the "no data" state
  echo 'output HEADLESS-1 resolution 1920x1080' > "$XDG_RUNTIME_DIR/sway.conf"
  sway -c "$XDG_RUNTIME_DIR/sway.conf" >"$OUT/sway.log" 2>&1 & SWAY=$!
  trap 'kill ${QS:-} $SWAY 2>/dev/null || true' EXIT
  for _ in $(seq 20); do [ -S "$XDG_RUNTIME_DIR/wayland-1" ] && break; sleep 0.5; done
  export WAYLAND_DISPLAY=wayland-1
  S=$HERE/quickshell/penrose/shell.qml
  quickshell -p "$S" >"$OUT/qs.log" 2>&1 & QS=$!
  sleep 12
  grim "$OUT/bar.png"
  for n in launcher power keys settings; do
    quickshell -p "$S" ipc call "$n" toggle >/dev/null 2>&1 || echo "ipc failed: $n"
    sleep 3; grim "$OUT/$n.png"
    quickshell -p "$S" ipc call "$n" toggle >/dev/null 2>&1 || true; sleep 1
  done
  # The system pages, one shot each
  for pg in home sound display network bluetooth keyboard; do
    quickshell -p "$S" ipc call settings page "$pg" >/dev/null 2>&1 || echo "ipc failed: settings page $pg"
    sleep 2; grim "$OUT/settings-$pg.png"
  done
  # Wallpaper picker: click the Grid tile, then the user's own picture.
  quickshell -p "$S" ipc call settings page display >/dev/null 2>&1; sleep 2
  "$B/vptr" abs 478 360 sleep 300 down sleep 100 up sleep 1500 || true
  grep -q '"wallpaper.style": "grid"' "$XDG_CONFIG_HOME/penrose/settings.json" || { echo "FAIL: Grid tile did not set the wallpaper style"; exit 1; }
  "$B/vptr" abs 330 500 sleep 300 down sleep 100 up sleep 1500 || true
  grep -q 'my-picture.png' "$XDG_CONFIG_HOME/penrose/settings.json" || { echo "FAIL: own picture was not chosen"; exit 1; }
  sleep 2; grim "$OUT/wallpaper-custom.png"
  # Catalog of pictures from the internet: scroll to the end, open it, shoot.
  # Nothing is pressed inside, so the test does not download anything.
  quickshell -p "$S" ipc call settings page display >/dev/null 2>&1; sleep 2
  for _ in $(seq 8); do "$B/vptr" abs 1200 600 sleep 100 scroll 15 sleep 200 || true; done
  "$B/vptr" abs 390 669 sleep 300 down sleep 100 up sleep 800 || true
  for _ in $(seq 8); do "$B/vptr" abs 1200 600 sleep 100 scroll 15 sleep 200 || true; done
  sleep 1; grim "$OUT/catalog.png"
  # Plugin settings page: the weather city typed into the settings window
  # (wtype types into the focused window, like a real keyboard).
  quickshell -p "$S" ipc call settings plugins >/dev/null 2>&1 || echo "ipc failed: settings plugins"
  sleep 3; grim "$OUT/plugins-settings.png"
  if command -v wtype >/dev/null; then
    # focus the text field: click it, type, Enter
    "$B/vptr" abs 1780 309 sleep 300 down sleep 100 up sleep 500 || true
    sleep 1; wtype -s 500 "Berlin" -k Return || true; sleep 3; grim "$OUT/plugins-city-typed.png"
    grep -q Berlin "$XDG_CONFIG_HOME/penrose/plugin-settings.json" || { echo "FAIL: typed city was not saved"; exit 1; }
  fi
  quickshell -p "$S" ipc call settings hide >/dev/null 2>&1 || true; sleep 1
  # Light and dark: amber (dark) -> poster (light) -> back to amber.
  theme() { quickshell -p "$S" ipc call theme "$@" 2>/dev/null; }
  saved() { grep -q "\"appearance.theme\": \"$1\"" "$XDG_CONFIG_HOME/penrose/settings.json" || { echo "FAIL: theme should be $1"; exit 1; }; }
  # Back to a built-in wallpaper, so the pictures show it following the theme.
  sed -i 's/"wallpaper.style": "custom"/"wallpaper.style": "penrose"/' "$XDG_CONFIG_HOME/penrose/settings.json"; sleep 2
  theme toggle; sleep 2; saved poster; [ "$(theme get)" = light ] || { echo "FAIL: theme get"; exit 1; }
  grim "$OUT/theme-light.png"
  quickshell -p "$S" ipc call settings page appearance >/dev/null 2>&1; sleep 2; grim "$OUT/theme-settings-light.png"
  theme toggle; sleep 2; saved amber; grim "$OUT/theme-settings-dark.png"
  quickshell -p "$S" ipc call settings hide >/dev/null 2>&1 || true; sleep 1; grim "$OUT/theme-dark.png"
  # A mashed key: the second switch inside one second is ignored.
  theme toggle; theme toggle; theme toggle; sleep 2; saved poster
  theme set dark; sleep 2; saved amber
  # Login screen (greeter) in mock mode: its own process, full-screen overlay.
  kill $QS 2>/dev/null || true; wait $QS 2>/dev/null || true
  PENROSE_GREETER_MOCK=1 quickshell -p "$HERE/quickshell/penrose/greeter.qml" >"$OUT/greeter.log" 2>&1 & QS=$!
  sleep 8; grim "$OUT/greeter.png"
  kill $QS 2>/dev/null || true; wait $QS 2>/dev/null || true
  cat "$OUT/greeter.log" >> "$OUT/qs.log"
  # Lock screen is its own process; start it, shoot, unlock is not tested here.
  # QML errors fail the run. Missing D-Bus/niri/pipewire/brightnessctl are expected here.
  if sed 's/\x1b\[[0-9;]*m//g' "$OUT/qs.log" | grep -E "ERROR|TypeError|ReferenceError|is not installed|unavailable" \
      | grep -vE "pipewire.loop|Failed to create pipewire context"; then
    echo "FAIL: QML errors above"; exit 1
  fi
  echo "OK: shots in $OUT"
}

# Launcher search: calculator, emoji (Russian words), open windows.
# A fake `niri` supplies three windows. Types with wtype, one shot per query.
search() {
  XDG_RUNTIME_DIR=$(mktemp -d); chmod 700 "$XDG_RUNTIME_DIR"; export XDG_RUNTIME_DIR
  export WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman
  export QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software LANG=C.UTF-8
  export LD_LIBRARY_PATH=$QT/lib QT_PLUGIN_PATH=$QT/lib/qt6/plugins QML_IMPORT_PATH=$QT/lib/qt6/qml
  export PATH=$OPT/qs/bin:$PATH
  OUT=$OUT/search; mkdir -p "$OUT"; cp /dev/null "$OUT/qs.log"
  T=$(mktemp -d); export XDG_CONFIG_HOME=$T/conf XDG_DATA_HOME=$T/data XDG_CACHE_HOME=$T/cache
  mkdir -p "$XDG_CONFIG_HOME/penrose" "$XDG_DATA_HOME/penrose" "$XDG_CACHE_HOME/penrose" "$T/bin"
  cp "$HERE/tools/headless/fake-niri.sh" "$T/bin/niri"
  # wl-copy stand-in: the "clipboard" is a file, so the test can read what was copied
  printf '#!/bin/sh\ncat > "%s/clip.txt"\n' "$T" > "$T/bin/wl-copy"; chmod +x "$T/bin/wl-copy"
  export PATH=$T/bin:$PATH FAKE_NIRI_LOG=$T/niri.log
  echo 'output HEADLESS-1 resolution 1920x1080' > "$XDG_RUNTIME_DIR/sway.conf"
  sway -c "$XDG_RUNTIME_DIR/sway.conf" >"$OUT/sway.log" 2>&1 & SWAY=$!
  trap 'kill ${QS:-} $SWAY 2>/dev/null || true' EXIT
  for _ in $(seq 20); do [ -S "$XDG_RUNTIME_DIR/wayland-1" ] && break; sleep 0.5; done
  export WAYLAND_DISPLAY=wayland-1
  local S=$HERE/quickshell/penrose/shell.qml
  quickshell -p "$S" >"$OUT/qs.log" 2>&1 & QS=$!
  sleep 12
  ask() {  # name, text, [keys after]
    quickshell -p "$S" ipc call launcher open >/dev/null 2>&1 || echo "ipc failed: launcher open"
    sleep 2; wtype -s 300 "$2"; sleep 2; grim "$OUT/$1.png"
  }
  ask calc "2+2*(3+4)^2"
  wtype -s 300 -k Return; sleep 1
  [ "$(cat "$T/clip.txt" 2>/dev/null)" = "100" ] || { echo "FAIL: calculator answer not copied (got: $(cat "$T/clip.txt" 2>/dev/null))"; exit 1; }
  ask calc-comma "1,5*4"; wtype -s 300 -k Escape; sleep 1
  # shellcheck disable=SC2016  # must stay literal
  ask calc-injection '$(touch /tmp/pwned)+1'; wtype -s 300 -k Escape; sleep 1
  [ ! -e /tmp/pwned ] || { echo "FAIL: calculator ran a command"; exit 1; }
  ask emoji-ru "сердечко"; wtype -s 300 -k Escape; sleep 1
  ask emoji-only ":огонь"; wtype -s 300 -k Return; sleep 1
  [ "$(cat "$T/clip.txt" 2>/dev/null)" = "🔥" ] || { echo "FAIL: emoji not copied (got: $(cat "$T/clip.txt" 2>/dev/null))"; exit 1; }
  ask windows "fire"; wtype -s 300 -k Return; sleep 1
  grep -q "focus-window --id 11" "$T/niri.log" 2>/dev/null || { echo "FAIL: window was not focused (log: $(cat "$T/niri.log" 2>/dev/null))"; exit 1; }
  ask nothing "ъъъъ"; wtype -s 300 -k Escape; sleep 1
  if sed 's/\x1b\[[0-9;]*m//g' "$OUT/qs.log" | grep -E "ERROR|TypeError|ReferenceError|is not installed" \
      | grep -vE "pipewire.loop|Failed to create pipewire context"; then
    echo "FAIL: QML errors above"; exit 1
  fi
  echo "OK: search shots in $OUT"
}

# The list of all open windows: keyboard, search, closing, the mouse, and the
# memory of the shell before, while and after it is open.
windows() {
  XDG_RUNTIME_DIR=$(mktemp -d); chmod 700 "$XDG_RUNTIME_DIR"; export XDG_RUNTIME_DIR
  export WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman
  export QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software LANG=C.UTF-8 PENROSE_LANG=ru
  export LD_LIBRARY_PATH=$QT/lib QT_PLUGIN_PATH=$QT/lib/qt6/plugins QML_IMPORT_PATH=$QT/lib/qt6/qml
  export PATH=$OPT/qs/bin:$PATH
  local B=$OPT/vptr
  if [ ! -x "$B/vptr" ]; then
    mkdir -p "$B"
    curl -sfL https://raw.githubusercontent.com/swaywm/wlr-protocols/master/unstable/wlr-virtual-pointer-unstable-v1.xml -o "$B/vp.xml"
    wayland-scanner client-header "$B/vp.xml" "$B/vp.h"; wayland-scanner private-code "$B/vp.xml" "$B/vp.c"
    # shellcheck disable=SC2046  # several flags
    gcc -I"$B" "$HERE/tools/headless/vptr.c" "$B/vp.c" -o "$B/vptr" $(pkg-config --cflags --libs wayland-client)
  fi
  OUT=$OUT/windows; mkdir -p "$OUT"; cp /dev/null "$OUT/qs.log"
  T=$(mktemp -d); export XDG_CONFIG_HOME=$T/conf XDG_DATA_HOME=$T/data XDG_CACHE_HOME=$T/cache
  mkdir -p "$XDG_CONFIG_HOME/penrose" "$XDG_DATA_HOME/penrose" "$XDG_CACHE_HOME/penrose" "$T/bin"
  cp "$HERE/tools/headless/fake-niri-windows.sh" "$T/bin/niri"
  export PATH=$T/bin:$PATH FAKE_NIRI_LOG=$T/niri.log FAKE_NIRI_EVENTS=$T/events
  : > "$FAKE_NIRI_LOG"; : > "$FAKE_NIRI_EVENTS"
  echo 'output HEADLESS-1 resolution 1920x1080' > "$XDG_RUNTIME_DIR/sway.conf"
  sway -c "$XDG_RUNTIME_DIR/sway.conf" >"$OUT/sway.log" 2>&1 & SWAY=$!
  trap 'kill ${QS:-} $SWAY 2>/dev/null || true; pkill -f "tail -n +1 -f $FAKE_NIRI_EVENTS" || true' EXIT
  for _ in $(seq 20); do [ -S "$XDG_RUNTIME_DIR/wayland-1" ] && break; sleep 0.5; done
  export WAYLAND_DISPLAY=wayland-1
  local S=$HERE/quickshell/penrose/shell.qml
  quickshell -p "$S" >"$OUT/qs.log" 2>&1 & QS=$!
  sleep 12
  mem() { awk '/^(Rss|Pss|Private_Dirty):/ {printf "%s %d KiB  ", $1, $2}' "/proc/$QS/smaps_rollup"; echo; }
  ipc() { quickshell -p "$S" ipc call "$@" >/dev/null 2>&1 || echo "ipc failed: $*"; }
  key() { wtype -s 300 "$@"; sleep 0.7; }
  last() { tail -n1 "$FAKE_NIRI_LOG"; }
  fail() { echo "FAIL: $1 (log: $(cat "$FAKE_NIRI_LOG"))"; exit 1; }
  echo "before:     $(mem)"
  ipc windows open; sleep 3; echo "open:       $(mem)"; grim "$OUT/list.png"
  # Opens on the window used before this one (13).
  key -k Return; [[ "$(last)" == *"focus-window --id 13" ]] || fail "Enter did not go to the previous window"
  ipc windows open; sleep 2; key -k Right -k Return
  [[ "$(last)" == *"focus-window --id 14" ]] || fail "arrow Right"
  ipc windows open; sleep 2; key -k Down -k Return
  [[ "$(last)" != *"--id 13" && "$(last)" != *"--id 14" ]] || fail "arrow Down stayed on the first line"
  ipc windows open; sleep 2; key "кальк"; grim "$OUT/search.png"; key -k Return
  [[ "$(last)" == *"focus-window --id 16" ]] || fail "search"
  ipc windows open; sleep 2; key -k Delete; grim "$OUT/closed-one.png"
  [[ "$(last)" == *"close-window --id 13" ]] || fail "Delete did not close"
  # The selection moved on to the neighbour.
  key -k Return; [[ "$(last)" == *"focus-window --id 14" ]] || fail "selection after closing"
  # Mouse: middle of the first card (id 12) goes to it.
  ipc windows open; sleep 2
  "$B/vptr" abs 400 180 sleep 300 abs 402 182 sleep 500 || true; grim "$OUT/hover.png"
  "$B/vptr" abs 400 180 sleep 200 down sleep 100 up sleep 800 || true
  [[ "$(last)" == *"focus-window --id 12" ]] || fail "click on a card"
  # A title that changes while the list is open updates in place.
  ipc windows open; sleep 2
  echo '{"WindowOpenedOrChanged":{"window":{"id":12,"title":"новое название","app_id":"foot","workspace_id":1,"is_focused":false,"is_floating":false,"layout":{"pos_in_scrolling_layout":[1,1],"tile_size":[940,1000]}}}}' >> "$FAKE_NIRI_EVENTS"
  sleep 2; grim "$OUT/retitled.png"
  key "ъъъ"; grim "$OUT/nothing.png"; key -k Escape; key -k Escape
  for _ in $(seq 10); do ipc windows toggle; sleep 1; ipc windows toggle; sleep 1; done
  sleep 3; echo "after x10:  $(mem)"; grim "$OUT/after.png"
  echo '{"WindowsChanged":{"windows":[]}}' >> "$FAKE_NIRI_EVENTS"
  ipc windows open; sleep 2; grim "$OUT/empty.png"; ipc windows hide
  kill -0 $QS 2>/dev/null || fail "the shell crashed"
  if sed 's/\x1b\[[0-9;]*m//g' "$OUT/qs.log" | grep -E "ERROR|WARN.*qml|TypeError|ReferenceError|is not installed" \
      | grep -vE "pipewire.loop|Failed to create pipewire context"; then
    echo "FAIL: QML errors above"; exit 1
  fi
  echo "OK: window list shots in $OUT"
}

# Several screens: 3 outputs of different size and scale, plugged in and out
# while the shell runs. Checks bar and wallpaper on every screen, popups on
# the focused one, the lock on all, and that nothing crashes on hot-unplug.
multi() {
  XDG_RUNTIME_DIR=$(mktemp -d); chmod 700 "$XDG_RUNTIME_DIR"; export XDG_RUNTIME_DIR
  export WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman
  export QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software LANG=C.UTF-8
  export LD_LIBRARY_PATH=$QT/lib QT_PLUGIN_PATH=$QT/lib/qt6/plugins QML_IMPORT_PATH=$QT/lib/qt6/qml
  export PATH=$OPT/qs/bin:$PATH
  export PENROSE_WALLPAPER=$HERE/quickshell/penrose/assets/penrose-wallpaper.png
  OUT=$OUT/multi; mkdir -p "$OUT"; cp /dev/null "$OUT/qs.log"
  # Own settings: a different picture on two monitors and on the lock screen.
  T=$(mktemp -d); export XDG_CONFIG_HOME=$T/conf XDG_DATA_HOME=$T/data XDG_CACHE_HOME=$T/cache
  mkdir -p "$XDG_CONFIG_HOME/penrose" "$XDG_DATA_HOME/penrose" "$XDG_CACHE_HOME/penrose"
  echo '{"wallpaper.style":"orbit","wallpaper.outputs":{"HEADLESS-2":"tribar","HEADLESS-3":"tower"},"wallpaper.lock":"bulkhead"}' > "$XDG_CONFIG_HOME/penrose/settings.json"
  cat > "$XDG_RUNTIME_DIR/sway.conf" <<CONF
output HEADLESS-1 resolution 1920x1080 position 0 0
CONF
  sway -c "$XDG_RUNTIME_DIR/sway.conf" >"$OUT/sway.log" 2>&1 & SWAY=$!
  trap 'kill ${QS:-} ${LK:-} $SWAY 2>/dev/null || true' EXIT
  for _ in $(seq 20); do [ -S "$XDG_RUNTIME_DIR/wayland-1" ] && break; sleep 0.5; done
  export WAYLAND_DISPLAY=wayland-1
  sleep 1
  SWAYSOCK=$(find "$XDG_RUNTIME_DIR" -maxdepth 1 -name "sway-ipc.*.sock" | head -1); export SWAYSOCK
  swaymsg create_output >/dev/null; swaymsg create_output >/dev/null
  swaymsg output HEADLESS-2 mode 1280x720 scale 1.5 position 1920 0 >/dev/null
  swaymsg output HEADLESS-3 mode 2160x1440 scale 2 position 0 1080 >/dev/null
  swaymsg -t get_outputs | python3 -c 'import json,sys;[print(o["name"],o["rect"]) for o in json.load(sys.stdin)]'
  local S=$HERE/quickshell/penrose/shell.qml
  quickshell -p "$S" >"$OUT/qs.log" 2>&1 & QS=$!
  sleep 12
  shoot() { for o in HEADLESS-1 HEADLESS-2 HEADLESS-3; do grim -o $o "$OUT/$1-$o.png" 2>/dev/null || true; done; }
  ipc() { quickshell -p "$S" ipc call "$@" >/dev/null 2>&1 || echo "ipc failed: $*"; }
  shoot 1-start
  # popups/launcher follow the focused output (no niri here, so screens[0])
  ipc launcher toggle; sleep 3; shoot 2-launcher; ipc launcher toggle; sleep 1
  # hot-unplug the middle screen, then plug a new one
  swaymsg output HEADLESS-2 unplug >/dev/null 2>&1 || swaymsg output HEADLESS-2 disable >/dev/null; sleep 3; shoot 3-unplugged
  ipc power toggle; sleep 3; shoot 4-power-after-unplug; ipc power toggle; sleep 1
  swaymsg create_output >/dev/null; swaymsg output HEADLESS-4 mode 1600x900 position 1920 0 >/dev/null; sleep 4; shoot 5-replugged
  kill -0 $QS 2>/dev/null || { echo "FAIL: shell crashed on hot-plug"; exit 1; }
  # lock on every screen
  quickshell -p "$HERE/quickshell/penrose/lock.qml" >"$OUT/lock.log" 2>&1 & LK=$!
  sleep 6
  quickshell -p "$HERE/quickshell/penrose/lock.qml" ipc call lock lock >/dev/null 2>&1 || echo "ipc failed: lock"
  sleep 4; shoot 6-locked
  swaymsg create_output >/dev/null; swaymsg output HEADLESS-5 mode 1024x768 position 3520 0 >/dev/null; sleep 4
  for o in HEADLESS-1 HEADLESS-3 HEADLESS-4 HEADLESS-5; do grim -o $o "$OUT/7-lock-hotplug-$o.png" 2>/dev/null || true; done
  if sed 's/\x1b\[[0-9;]*m//g' "$OUT/qs.log" "$OUT/lock.log" | grep -E "ERROR|TypeError|ReferenceError|is not installed" \
      | grep -vE "pipewire.loop|Failed to create pipewire context"; then
    echo "FAIL: QML errors above"; exit 1
  fi
  echo "OK: shots in $OUT"
}

# "Colours from the wallpaper" and moving settings to a file, in the running
# shell: a warm own picture turns the profile amber, switching off brings the
# old one back; a loaded file is followed live. Prints the shell's memory.
transfer() {
  local B=$OPT/vptr
  build_vptr
  XDG_RUNTIME_DIR=$(mktemp -d); chmod 700 "$XDG_RUNTIME_DIR"; export XDG_RUNTIME_DIR
  export WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman
  export QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software LANG=ru_RU.UTF-8
  export LD_LIBRARY_PATH=$QT/lib QT_PLUGIN_PATH=$QT/lib/qt6/plugins QML_IMPORT_PATH=$QT/lib/qt6/qml
  export PATH=$OPT/qs/bin:$PATH
  OUT=$OUT/transfer; mkdir -p "$OUT"; cp /dev/null "$OUT/qs.log"
  T=$(mktemp -d); export HOME=$T XDG_CONFIG_HOME=$T/conf XDG_DATA_HOME=$T/data XDG_CACHE_HOME=$T/cache XDG_STATE_HOME=$T/state
  mkdir -p "$XDG_CONFIG_HOME/penrose"
  local cfg=$XDG_CONFIG_HOME/penrose/settings.json W=$HERE/quickshell/penrose/assets/wallpapers
  cp "$W/amber.png" "$T/my warm #1.png"; cp "$W/frost.png" "$T/my-cold.png"
  echo '{"appearance.theme":"medbay"}' > "$cfg"
  echo 'output HEADLESS-1 resolution 1920x1080' > "$XDG_RUNTIME_DIR/sway.conf"
  sway -c "$XDG_RUNTIME_DIR/sway.conf" >"$OUT/sway.log" 2>&1 & SWAY=$!
  trap 'kill ${QS:-} $SWAY 2>/dev/null || true' EXIT
  for _ in $(seq 20); do [ -S "$XDG_RUNTIME_DIR/wayland-1" ] && break; sleep 0.5; done
  export WAYLAND_DISPLAY=wayland-1
  local S=$HERE/quickshell/penrose/shell.qml
  quickshell -p "$S" >"$OUT/qs.log" 2>&1 & QS=$!
  sleep 12
  has() { grep -q "\"$1\": $2" "$cfg" || { echo "FAIL: $3 ($(tr -d '\n' < "$cfg"))"; exit 1; }; }
  put() {  # key value: change settings.json by hand, the shell follows
    python3 -I -c 'import json,sys; p,k,v=sys.argv[1:]; d=json.load(open(p)); d[k]=json.loads(v); open(p,"w").write(json.dumps(d,indent=2))' "$cfg" "$1" "$2"
    sleep 4
  }
  mem() { echo "memory $1: $(awk '/^Pss:/ {print int($2/1024)}' /proc/$QS/smaps_rollup) MB PSS"; }
  mem "shell started, feature off"
  put wallpaper.custom "\"$T/my warm #1.png\""; put wallpaper.style '"custom"'
  has appearance.theme '"medbay"' "profile changed while the feature is off"
  mem "own wallpaper, feature off"
  put appearance.themeFromWallpaper true
  has appearance.theme '"amber"' "warm picture did not give amber"
  mem "after looking at the picture"
  put wallpaper.custom "\"$T/my-cold.png\""
  has appearance.theme '"frost"' "cold light picture did not give frost"
  put appearance.theme '"poster"'; put module.cpu false
  has appearance.theme '"poster"' "a profile chosen by hand was taken back"
  put wallpaper.custom "\"$T/my warm #1.png\""
  has appearance.theme '"amber"' "new picture was not looked at"
  put appearance.themeFromWallpaper false
  has appearance.theme '"medbay"' "switching off did not bring the old profile back"
  quickshell -p "$S" ipc call settings page appearance >/dev/null 2>&1; sleep 2; grim "$OUT/appearance.png"
  # A file from "another computer" loaded while the shell runs.
  echo '{"penrose-settings":1,"settings":{"appearance.theme":"poster","module.memory":false,"appearance.language":"ru"}}' > "$T/in.json"
  "$HERE/quickshell/penrose/bin/penrose-settings" import "$T/in.json"; sleep 4
  quickshell -p "$S" ipc call settings page transfer >/dev/null 2>&1; sleep 3; grim "$OUT/transfer.png"
  has module.memory false "loaded settings were overwritten"
  # The buttons themselves. Without a dialog program the file is
  # ~/penrose-settings.json: save, change something, load it back.
  press() { "$B/vptr" abs "$1" "$2" sleep 300 down sleep 100 up sleep 2500 || true; }
  press 1833 148
  grep -q '"penrose-settings": 1' "$T/penrose-settings.json" 2>/dev/null || { echo "FAIL: Save button wrote no file"; exit 1; }
  grim "$OUT/transfer-saved.png"
  put module.cpu true
  press 1820 202; grim "$OUT/transfer-confirm.png"
  has module.cpu true "choosing a file already changed the settings"
  press 1752 256; sleep 2
  has module.cpu false "Apply did not load the file"
  grim "$OUT/transfer-done.png"
  mem "settings window open, after transfer"
  quickshell -p "$S" ipc call settings hide >/dev/null 2>&1 || true; sleep 2
  if sed 's/\x1b\[[0-9;]*m//g' "$OUT/qs.log" | grep -E "ERROR|TypeError|ReferenceError|is not installed|unavailable|Binding loop" \
      | grep -vE "pipewire.loop|Failed to create pipewire context"; then
    echo "FAIL: QML errors above"; exit 1
  fi
  echo "OK: shots in $OUT"
}

# Mouse on the desktop widgets: a virtual pointer drags the clock card and
# presses outside any card (must do nothing). Guards the input mask.
widgets() {
  XDG_RUNTIME_DIR=$(mktemp -d); chmod 700 "$XDG_RUNTIME_DIR"; export XDG_RUNTIME_DIR
  export WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman
  export QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software LANG=C.UTF-8
  export LD_LIBRARY_PATH=$QT/lib QT_PLUGIN_PATH=$QT/lib/qt6/plugins QML_IMPORT_PATH=$QT/lib/qt6/qml
  export PATH=$OPT/qs/bin:$PATH
  mkdir -p "$OUT"
  local B=$OPT/vptr
  if [ ! -x "$B/vptr" ]; then
    mkdir -p "$B"
    curl -sfL https://raw.githubusercontent.com/swaywm/wlr-protocols/master/unstable/wlr-virtual-pointer-unstable-v1.xml -o "$B/vp.xml"
    wayland-scanner client-header "$B/vp.xml" "$B/vp.h"; wayland-scanner private-code "$B/vp.xml" "$B/vp.c"
    # shellcheck disable=SC2046  # several flags
    gcc -I"$B" "$HERE/tools/headless/vptr.c" "$B/vp.c" -o "$B/vptr" $(pkg-config --cflags --libs wayland-client)
  fi
  T=$(mktemp -d); export XDG_CONFIG_HOME=$T/conf XDG_DATA_HOME=$T/data XDG_CACHE_HOME=$T/cache
  mkdir -p "$XDG_CONFIG_HOME/penrose" "$XDG_DATA_HOME/penrose" "$XDG_CACHE_HOME/penrose"
  echo 'output HEADLESS-1 resolution 1920x1080' > "$XDG_RUNTIME_DIR/sway.conf"
  sway -c "$XDG_RUNTIME_DIR/sway.conf" >"$OUT/sway.log" 2>&1 & SWAY=$!
  trap 'kill ${QS:-} $SWAY 2>/dev/null || true' EXIT
  for _ in $(seq 20); do [ -S "$XDG_RUNTIME_DIR/wayland-1" ] && break; sleep 0.5; done
  export WAYLAND_DISPLAY=wayland-1
  quickshell -p "$HERE/quickshell/penrose/shell.qml" >"$OUT/qs.log" 2>&1 & QS=$!
  sleep 12
  "$B/vptr" abs 500 500 sleep 300 down sleep 200 abs 800 600 sleep 200 up sleep 300
  [ ! -f "$XDG_CONFIG_HOME/penrose/widgets.json" ] || { echo "FAIL: click on empty desktop moved a widget"; exit 1; }
  "$B/vptr" abs 1780 70 sleep 300 down sleep 200 abs 1500 200 sleep 100 abs 1000 400 sleep 200 up sleep 300
  sleep 1; grim "$OUT/widgets-dragged.png"
  grep -q '"clock"' "$XDG_CONFIG_HOME/penrose/widgets.json" 2>/dev/null || { echo "FAIL: widgets do not take the mouse (drag did nothing)"; exit 1; }
  echo "OK: widgets take the mouse, the empty desktop does not"
}

case ${1:-run} in setup) setup;; run) run;; multi) multi;; widgets) widgets;; search) search;; windows) windows;; transfer) transfer;; *) echo "usage: $0 setup|run|multi|widgets|search|windows|transfer"; exit 2;; esac
