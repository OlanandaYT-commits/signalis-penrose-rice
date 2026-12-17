#!/usr/bin/env bash
# shellcheck disable=SC2016  # stub bodies are meant for the stub, not this shell
# Tests the shell's helper scripts in quickshell/penrose/bin with stub tools.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
bin="$root/quickshell/penrose/bin"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
stub() { # stub NAME 'shell body'
    printf '#!/usr/bin/env bash\necho "%s $*" >> "%s/calls"\n%s\n' "$1" "$tmp" "$2" > "$tmp/stubs/$1"
    chmod +x "$tmp/stubs/$1"
}
mkdir -p "$tmp/stubs"
export PATH="$tmp/stubs:$PATH"

echo "== penrose-session: never sleeps unlocked"
lock_qml="$root/quickshell/penrose/lock.qml"
stub qs "[[ \$1 == list ]] && echo '  Config path: $lock_qml'; exit 0"
for t in noctalia loginctl systemctl notify-send; do stub "$t" 'exit 0'; done
stub pgrep 'exit 1'
: > "$tmp/calls"; "$bin/penrose-session" suspend
grep -q "ipc call lock lock" "$tmp/calls" || fail "Penrose lock not asked"
grep -q "systemctl suspend" "$tmp/calls" || fail "did not suspend after locking"

stub qs '[[ $1 == list ]] && echo none; exit 0'
stub noctalia 'exit 0'
: > "$tmp/calls"; "$bin/penrose-session" suspend
grep -q "noctalia msg session lock" "$tmp/calls" || fail "Noctalia lock not tried"
grep -q "systemctl suspend" "$tmp/calls" || fail "did not suspend after Noctalia locked"

stub noctalia 'exit 1'
: > "$tmp/calls"
if "$bin/penrose-session" suspend 2>/dev/null; then fail "reported success with no lock screen"; fi
grep -q "systemctl suspend" "$tmp/calls" && fail "suspended without a lock screen"

echo "== penrose-wifi-connect: password never on a command line"
stub nmcli '
if [[ "$*" == *"connection show"* ]]; then printf "Home:802-11-wireless\n"; fi
for ((i = 1; i <= $#; i++)); do
    if [[ "${!i}" == passwd-file ]]; then j=$((i + 1)); cp "${!j}" "'"$tmp"'/secrets"; stat -c %a "${!j}" > "'"$tmp"'/mode"; fi
done
[[ "$*" == *"up id Cafe"* ]] && exit 4
exit 0'
export XDG_RUNTIME_DIR="$tmp/run"; mkdir -p "$XDG_RUNTIME_DIR"
secret='s3cret pass:word'
: > "$tmp/calls"
printf '%s\n' "$secret" | "$bin/penrose-wifi-connect" Home
grep -qF "$secret" "$tmp/calls" && fail "password appeared in nmcli arguments"
grep -qxF "802-11-wireless-security.psk:$secret" "$tmp/secrets" || fail "password not passed in the secrets file"
[[ "$(cat "$tmp/mode")" == 600 ]] || fail "secrets file is not private"
[[ -z "$(ls -A "$XDG_RUNTIME_DIR")" ]] || fail "secrets file left behind"

: > "$tmp/calls"
if printf 'x12345678\n' | "$bin/penrose-wifi-connect" Cafe sae; then fail "failed connection reported success"; fi
grep -q "wifi-sec.key-mgmt sae" "$tmp/calls" || fail "WPA3 network not added with SAE"
grep -q "connection delete id Cafe" "$tmp/calls" || fail "failed new profile not removed"

: > "$tmp/calls"; printf '\n' | "$bin/penrose-wifi-connect" Home
grep -q "connection up id Home$" "$tmp/calls" || fail "saved network not brought up by name"

echo "== penrose-logind-watch: events arrive as words"
session=/org/freedesktop/login1/session/_7
stub loginctl 'echo 7'
stub gdbus "
if [[ \$1 == call ]]; then echo \"(objectpath '$session',)\"; exit 0; fi
echo '/org/freedesktop/login1: org.freedesktop.login1.Manager.PrepareForSleep (true,)'
echo '$session: org.freedesktop.login1.Session.Lock ()'
echo '/org/freedesktop/login1/session/_9: org.freedesktop.login1.Session.Lock ()'
echo '/org/freedesktop/login1: org.freedesktop.login1.Manager.PrepareForSleep (false,)'"
stub setpriv 'while [[ $1 == --* ]]; do shift 2; done; exec "$@"'
out="$(XDG_SESSION_ID=7 "$bin/penrose-logind-watch" | tr '\n' ' ')"
[[ "$out" == "sleep lock wake " ]] || fail "expected 'sleep lock wake', got '$out'"

echo "script tests passed"
