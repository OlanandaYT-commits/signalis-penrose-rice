#!/usr/bin/env bash
# Tests the plugin manager (quickshell/penrose/bin/penrose-plugin): the market
# install path with a local list and archive, and the refusals.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tool="$root/quickshell/penrose/bin/penrose-plugin"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
export XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/conf" XDG_CACHE_HOME="$tmp/cache"

echo "== the example plugins pass the checks"
for d in "$root"/plugins/examples/*/; do
    "$tool" validate "$d" > /dev/null || fail "$d does not validate"
done

echo "== refusals"
bad() { # bad NAME EXPECTED-TEXT  (folder $tmp/bad/NAME)
    local out
    out="$("$tool" validate "$tmp/bad/$1" 2>&1)" && fail "$1 was accepted"
    grep -q "$2" <<< "$out" || fail "$1: expected '$2', got: $out"
}
mk() { mkdir -p "$tmp/bad/$1"; printf '{"api":1,"id":"x-%s","name":"n","description":"d","version":"1.0.0","author":"a","type":"bar","permissions":%s}' "$1" "${2:-[]}" > "$tmp/bad/$1/plugin.json"; }
mk undeclared; printf 'import QtQuick\nItem { Process { } }\n' > "$tmp/bad/undeclared/Main.qml"
bad undeclared "run-commands"
mk network; printf 'import QtQuick\nItem { Component.onCompleted: { var x = new XMLHttpRequest() } }\n' > "$tmp/bad/network/Main.qml"
bad network "network"
mk shell; printf 'Item {}\n' > "$tmp/bad/shell/Main.qml"; printf '#!/bin/sh\n' > "$tmp/bad/shell/run.sh"
bad shell "not allowed"
mk link; printf 'Item {}\n' > "$tmp/bad/link/Main.qml"; ln -s /etc/passwd "$tmp/bad/link/a.txt"
bad link "link"
mk qs; printf 'import qs.config\nItem {}\n' > "$tmp/bad/qs/Main.qml"
bad qs "do not import shell modules"
mk noentry
bad noentry "entry file"

echo "== market install, hash check, remove"
mkdir -p "$tmp/arc/repo-1"; cp -r "$root/plugins/examples/uptime" "$tmp/arc/repo-1/uptime"
tar czf "$tmp/ok.tgz" -C "$tmp/arc" repo-1
hash="$("$tool" hash "$root/plugins/examples/uptime")"
cat > "$tmp/list.json" <<JSON
{"plugins":[{"id":"uptime","name":"Uptime","description":"d","version":"1.0.0","author":"Penrose","type":"bar",
"permissions":["files"],"repo":"a/b","commit":"$(printf 'a%.0s' {1..40})","sha256":"$hash","path":"uptime"}]}
JSON
export PENROSE_PLUGIN_CATALOG="$tmp/list.json"
# Downloads are https only; the tests swap the download function.
run() { python3 -I - "$@" <<PY
import importlib.machinery, importlib.util, sys
l = importlib.machinery.SourceFileLoader("pp", "$tool"); s = importlib.util.spec_from_loader("pp", l)
m = importlib.util.module_from_spec(s); l.exec_module(m)
m.fetch_bytes = lambda url, limit=0: open(sys.argv[1], "rb").read()
try:
    getattr(m, sys.argv[2])(*sys.argv[3:])
except m.Fail as e:
    print("REFUSED:", e); sys.exit(1)
PY
}
run "$tmp/ok.tgz" cmd_install uptime > /dev/null || fail "install failed"
[[ -f "$XDG_DATA_HOME/penrose/plugins/uptime/Main.qml" ]] || fail "files not installed"
"$tool" list | grep -q '"enabled": true' || fail "not enabled after install"
"$tool" disable uptime > /dev/null; "$tool" list | grep -q '"enabled": false' || fail "disable"
"$tool" remove uptime > /dev/null; [[ ! -d "$XDG_DATA_HOME/penrose/plugins/uptime" ]] || fail "not removed"

echo "// changed" >> "$tmp/arc/repo-1/uptime/Main.qml"
tar czf "$tmp/changed.tgz" -C "$tmp/arc" repo-1
res="$(run "$tmp/changed.tgz" cmd_install uptime 2>&1 || true)"
grep -q "hash does not match" <<< "$res" || fail "changed code was not refused: $res"
[[ ! -d "$XDG_DATA_HOME/penrose/plugins/uptime" ]] || fail "changed plugin was installed"

mkdir -p "$tmp/evil"; python3 -I - "$tmp/evil/e.tgz" <<'PY'
import io, sys, tarfile
with tarfile.open(sys.argv[1], "w:gz") as t:
    d = b"x"; i = tarfile.TarInfo("repo/../../escape.txt"); i.size = 1; t.addfile(i, io.BytesIO(d))
PY
res="$(run "$tmp/evil/e.tgz" cmd_install uptime 2>&1 || true)"
grep -q "unsafe path" <<< "$res" || fail "path escape not refused: $res"
[[ ! -e "$tmp/escape.txt" ]] || fail "file escaped"
echo "plugin tests: ok"
