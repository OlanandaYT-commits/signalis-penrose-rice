#!/usr/bin/env bash
# shellcheck disable=SC2016  # stub bodies are meant for the stub, not this shell
# "penrose-shell on" in a scratch HOME with stub niri/qs/noctalia: the first-run
# window is asked for only on a new install, and a missing ~/.config/noctalia
# does not stop the install.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tool="$root/quickshell/penrose/penrose-shell.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

mkdir -p "$tmp/bin"
for name in niri qs noctalia; do
    printf '#!/usr/bin/env bash\nexit 0\n' > "$tmp/bin/$name"
done
printf '#!/usr/bin/env bash\nexit 1\n' > "$tmp/bin/pgrep"
chmod +x "$tmp/bin"/*
export PATH="$tmp/bin:$PATH" PENROSE_LANG=en
unset NIRI_SOCKET XDG_CONFIG_HOME XDG_STATE_HOME XDG_DATA_HOME

# new_home NAME: an empty HOME with only a niri config (no noctalia folder).
new_home() {
    export HOME="$tmp/$1"
    mkdir -p "$HOME/.config/niri"
    echo 'binds { }' > "$HOME/.config/niri/config.kdl"
    flag="$HOME/.local/state/signalis-penrose/welcome-pending"
}
on() { bash "$tool" on > "$tmp/out" 2>&1 || { cat "$tmp/out"; fail "penrose-shell on failed ($1)"; }; }

echo "== new install without ~/.config/noctalia"
new_home fresh
on fresh
[[ -f "$flag" ]] || fail "first-run window not asked for on a new install"

echo "== running it again does not bring a closed window back"
rm "$flag"
on again
[[ ! -e "$flag" ]] || fail "window asked for again after it was closed"

echo "== someone with settings from before"
new_home old
mkdir -p "$HOME/.config/penrose"; echo '{"appearance.theme":"amber"}' > "$HOME/.config/penrose/settings.json"
cp "$HOME/.config/penrose/settings.json" "$tmp/before"
on old
[[ ! -e "$flag" ]] || fail "window asked for although settings exist"
cmp -s "$tmp/before" "$HOME/.config/penrose/settings.json" || fail "settings changed"

echo "== new install with Noctalia off and no noctalia folder"
new_home off
mkdir -p "$HOME/.local/state/signalis-penrose"; touch "$HOME/.local/state/signalis-penrose/noctalia-off"
on noctalia-off

echo "OK"
