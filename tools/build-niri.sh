#!/usr/bin/env bash
# Builds niri/<lang>.kdl from niri/penrose.kdl.in and niri/lang/<lang>.txt.
# Usage: tools/build-niri.sh            rebuild every language
#        tools/build-niri.sh --check    fail if a committed file is out of date
#        tools/build-niri.sh --stdout LANG
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
template="$root/niri/penrose.kdl.in"

render() {
    local strings="$root/niri/lang/$1.txt"
    [[ -f "$strings" ]] || { echo "build-niri: no strings file for '$1'" >&2; return 1; }
    awk -v strings="$strings" '
        BEGIN {
            while ((getline line < strings) > 0) {
                if (line ~ /^[[:space:]]*(#|$)/) continue
                eq = index(line, "=")
                if (eq == 0) { printf "build-niri: bad line in %s: %s\n", strings, line > "/dev/stderr"; bad = 1; continue }
                key = substr(line, 1, eq - 1); val = substr(line, eq + 1)
                gsub(/\\/, "\\\\", val); gsub(/"/, "\\\"", val)
                s[key] = val; unused[key] = 1
            }
            close(strings)
        }
        {
            out = ""; rest = $0
            while (match(rest, /\{\{[a-z_]+\}\}/)) {
                key = substr(rest, RSTART + 2, RLENGTH - 4)
                if (!(key in s)) { printf "build-niri: %s has no \"%s\"\n", strings, key > "/dev/stderr"; bad = 1 }
                delete unused[key]
                out = out substr(rest, 1, RSTART - 1) s[key]
                rest = substr(rest, RSTART + RLENGTH)
            }
            print out rest
        }
        END {
            for (k in unused) printf "build-niri: unused key \"%s\" in %s\n", k, strings > "/dev/stderr"
            exit bad
        }
    ' "$template"
}

header() {
    printf '// Generated from niri/penrose.kdl.in and niri/lang/%s.txt by tools/build-niri.sh.\n' "$1"
    printf '// Edit those files, not this one.\n\n'
}

langs=()
for f in "$root"/niri/lang/*.txt; do langs+=("$(basename "$f" .txt)"); done

case "${1:-}" in
    --stdout)
        header "$2"; render "$2" ;;
    --check)
        status=0
        for l in "${langs[@]}"; do
            if ! diff -q <(header "$l"; render "$l") "$root/niri/$l.kdl" >/dev/null; then
                echo "build-niri: niri/$l.kdl is out of date, run tools/build-niri.sh" >&2
                status=1
            fi
        done
        exit "$status" ;;
    "")
        for l in "${langs[@]}"; do
            tmp="$(mktemp)"
            { header "$l"; render "$l"; } > "$tmp"
            mv "$tmp" "$root/niri/$l.kdl"
            chmod 644 "$root/niri/$l.kdl"
            echo "wrote niri/$l.kdl"
        done ;;
    *)
        echo "usage: $0 [--check | --stdout LANG]" >&2; exit 2 ;;
esac
