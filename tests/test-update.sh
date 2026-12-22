#!/usr/bin/env bash
# shellcheck disable=SC2016  # stub bodies are meant for the stub, not this shell
# Tests penrose-update with stub qs/niri in a scratch HOME: a good update, a new
# version that does not start (must roll back), a locked screen (must change
# nothing), a download from a tar.gz, and --rollback.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tool="$root/quickshell/penrose/bin/penrose-update"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
home="$tmp/home"; qsd="$home/.config/quickshell/penrose"
state="$home/.local/state/signalis-penrose"
mkdir -p "$tmp/bin" "$qsd" "$home/.config/niri" "$home/.config/penrose" "$state"

# qs stub: the bar "answers" while $tmp/bar-up exists; the lock state is a file.
cat > "$tmp/bin/qs" <<STUB
#!/usr/bin/env bash
echo "qs \$*" >> "$tmp/calls"
case "\$1" in
    list) [[ -f "$tmp/bar-up" ]] && echo "  Config path: $qsd/shell.qml"
          [[ -f "$tmp/locked" ]] && echo "  Config path: $qsd/lock.qml"; exit 0 ;;
    -c) [[ "\$2" == penrose && "\$3" == ipc && "\$4" == show ]] && [[ -f "$tmp/bar-up" ]]; exit \$? ;;
    -p) if [[ "\$3" == ipc && "\$4" == call ]]; then
            [[ -f "$tmp/locked" ]] && echo true || echo false; fi
        exit 0 ;;
esac
exit 0
STUB
chmod +x "$tmp/bin/qs"
export PATH="$tmp/bin:$PATH" HOME="$home" PENROSE_UPDATE_SETTLE=1 PENROSE_UPDATE_WAIT=3 \
       PENROSE_LANG=en XDG_CONFIG_HOME="$home/.config" XDG_STATE_HOME="$home/.local/state"
unset NIRI_SOCKET

# make_src DIR LABEL BEHAVIOUR: a fake shell folder whose penrose-shell.sh copies
# itself into place, like the real one, and starts the bar unless BEHAVIOUR=broken.
make_src() {
    mkdir -p "$1/bin"
    echo "$2" > "$1/shell.qml"; : > "$1/lock.qml"
    cat > "$1/penrose-shell.sh" <<SH
#!/usr/bin/env bash
src="\$(cd "\$(dirname "\$(readlink -f "\${BASH_SOURCE[0]}")")" && pwd)"
echo "on from \$(cat "\$src/shell.qml") env=\${PENROSE_NOTIFICATIONS:-}" >> "$tmp/calls"
[[ "\$src" == "$qsd" ]] || { rm -rf "$qsd"; cp -R "\$src" "$qsd"; touch "$qsd/.penrose-shell"; }
[[ "$3" == broken ]] && rm -f "$tmp/bar-up" || touch "$tmp/bar-up"
SH
    chmod +x "$1/penrose-shell.sh"
}

make_src "$qsd" v1 good; touch "$qsd/.penrose-shell" "$tmp/bar-up"
echo '{"x": 1}' > "$home/.config/penrose/settings.json"
printf 'spawn-at-startup "env" "PENROSE_NOTIFICATIONS=off" "qs"\n' > "$home/.config/niri/penrose-shell.kdl"
mkdir -p "$state/update"; echo v1sha > "$state/update/version"
cp "$home/.config/penrose/settings.json" "$tmp/settings.before"

echo "== good update"
make_src "$tmp/new-good" v2 good
: > "$tmp/calls"
"$tool" --from "$tmp/new-good" > "$tmp/out" 2>&1 || { cat "$tmp/out"; fail "good update failed"; }
[[ "$(cat "$qsd/shell.qml")" == v2 ]] || fail "new version not installed"
grep -q 'env=off' "$tmp/calls" || fail "notification setting was not carried over"
[[ "$(cat "$state/update/previous/shell.qml")" == v1 ]] || fail "old version not saved"
cmp -s "$tmp/settings.before" "$home/.config/penrose/settings.json" || fail "settings changed"

echo "== broken update rolls back"
make_src "$tmp/new-bad" v3 broken
if "$tool" --from "$tmp/new-bad" > "$tmp/out" 2>&1; then cat "$tmp/out"; fail "broken update reported success"; fi
[[ "$(cat "$qsd/shell.qml")" == v2 ]] || fail "old version not restored after failure"
[[ -f "$tmp/bar-up" ]] || fail "bar not running after rollback"

echo "== locked screen changes nothing"
touch "$tmp/locked"
echo marker > "$qsd/marker"; : > "$tmp/calls"
if "$tool" --from "$tmp/new-good" > "$tmp/out" 2>&1; then fail "ran while locked"; fi
grep -q 'on from' "$tmp/calls" && fail "penrose-shell.sh was run while locked"
[[ -f "$qsd/marker" ]] || fail "files changed while locked"
if "$tool" --rollback > "$tmp/out" 2>&1; then fail "rollback ran while locked"; fi
rm -f "$tmp/locked" "$qsd/marker"

echo "== download from a tarball"
mkdir -p "$tmp/tar/signalis-penrose-rice-main/quickshell"
make_src "$tmp/tar/signalis-penrose-rice-main/quickshell/penrose" v4 good
tar -czf "$tmp/main.tar.gz" -C "$tmp/tar" signalis-penrose-rice-main
export PENROSE_UPDATE_URL="file://$tmp/main.tar.gz"
printf 'abc123\n' > "$tmp/sha"; export PENROSE_UPDATE_SHA_URL="file://$tmp/sha"
"$tool" > "$tmp/out" 2>&1 || { cat "$tmp/out"; fail "download update failed"; }
[[ "$(cat "$qsd/shell.qml")" == v4 ]] || fail "downloaded version not installed"
[[ "$(cat "$state/update/version")" == abc123 ]] || fail "version not recorded"
"$tool" > "$tmp/out" 2>&1; grep -q 'Already' "$tmp/out" || fail "second run should say up to date"
"$tool" --check | grep -q 'Up to date' || fail "--check wrong"

echo "== --rollback"
"$tool" --rollback > "$tmp/out" 2>&1 || { cat "$tmp/out"; fail "rollback failed"; }
[[ "$(cat "$qsd/shell.qml")" == v2 ]] || fail "rollback did not restore previous"

echo "== archive with a symlink is refused"
ln -s /etc "$tmp/tar/signalis-penrose-rice-main/quickshell/penrose/evil"
tar -czf "$tmp/main.tar.gz" -C "$tmp/tar" signalis-penrose-rice-main
printf 'def456\n' > "$tmp/sha"
if "$tool" > "$tmp/out" 2>&1; then cat "$tmp/out"; fail "symlink archive accepted"; fi
[[ "$(cat "$qsd/shell.qml")" == v2 ]] || fail "files changed by refused archive"

echo "update test passed"
