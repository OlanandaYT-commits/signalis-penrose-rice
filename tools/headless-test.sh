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
    sway grim ninja-build cmake g++ pkg-config git curl bzip2 libwayland-dev wayland-protocols \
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

run() {
  XDG_RUNTIME_DIR=$(mktemp -d); chmod 700 "$XDG_RUNTIME_DIR"; export XDG_RUNTIME_DIR
  export WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman
  export QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software LANG=C.UTF-8
  export LD_LIBRARY_PATH=$QT/lib QT_PLUGIN_PATH=$QT/lib/qt6/plugins QML_IMPORT_PATH=$QT/lib/qt6/qml
  export PATH=$OPT/qs/bin:$PATH
  mkdir -p "$OUT"; cp /dev/null "$OUT/qs.log"
  echo 'output HEADLESS-1 resolution 1920x1080' > "$XDG_RUNTIME_DIR/sway.conf"
  sway -c "$XDG_RUNTIME_DIR/sway.conf" >"$OUT/sway.log" 2>&1 & SWAY=$!
  trap 'kill ${QS:-} $SWAY 2>/dev/null || true' EXIT
  for _ in $(seq 20); do [ -S "$XDG_RUNTIME_DIR/wayland-1" ] && break; sleep 0.5; done
  export WAYLAND_DISPLAY=wayland-1
  local S=$HERE/quickshell/penrose/shell.qml
  quickshell -p "$S" >"$OUT/qs.log" 2>&1 & QS=$!
  sleep 12
  grim "$OUT/bar.png"
  for n in launcher power keys settings; do
    quickshell -p "$S" ipc call "$n" toggle >/dev/null 2>&1 || echo "ipc failed: $n"
    sleep 3; grim "$OUT/$n.png"
    quickshell -p "$S" ipc call "$n" toggle >/dev/null 2>&1 || true; sleep 1
  done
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

case ${1:-run} in setup) setup;; run) run;; *) echo "usage: $0 setup|run"; exit 2;; esac
