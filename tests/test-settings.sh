#!/usr/bin/env bash
# Moving settings between computers (bin/penrose-settings) and the choice of
# colour profile after a picture (services/palette.js), in a scratch home.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
tool="$here/quickshell/penrose/bin/penrose-settings"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $*"; exit 1; }
# as <computer> <command...>
as() { local who=$1; shift; HOME="$T/$who" XDG_CONFIG_HOME="$T/$who/.config" XDG_STATE_HOME="$T/$who/.local/state" "$tool" "$@"; }
json() { python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); print(json.dumps(eval(sys.argv[2])))' "$@"; }

a="$T/a/.config/penrose"; b="$T/b/.config/penrose"
mkdir -p "$a" "$b" "$T/a/.local/state/signalis-penrose"
cat > "$a/settings.json" <<'J'
{"appearance.theme":"amber","power.lockAfterMin":12,"module.cpu":false,
 "wallpaper.style":"custom","wallpaper.custom":"/home/a/secret-photo.png",
 "wallpaper.outputs":{"DP-1":"custom:/home/a/x.png"},"wallpaper.lock":"custom:/home/a/y.png",
 "appearance.themeSource":"/home/a/secret-photo.png","lock.card":"plain","lock.picture":"/home/a/me.png",
 "tray.pinned":["discord"],"something.unknown":"zzz"}
J
echo '{"weather":{"city":"Berlin","api_key":"sk-12345","token":"abc","note":"/home/a/file"}}' > "$a/plugin-settings.json"
echo '{"clock":[10,20],"bad":"x"}' > "$a/widgets.json"
echo '{"pixel":true}' > "$a/look.json"
echo '{"clickEmpty":"active","lastRect":{"screen":"DP-1"},"delay":5}' > "$T/a/.local/state/signalis-penrose/screenshot.json"

as a export "$T/out.json" >/dev/null || fail "export"
! grep -Eq 'secret-photo|me\.png|x\.png|y\.png|sk-12345|"abc"|/home/|unknown|lastRect|themeSource' "$T/out.json" || fail "private data in the file: $(cat "$T/out.json")"
[[ $(json "$T/out.json" 'd["settings"]["power.lockAfterMin"]') == 12 ]] || fail "number not exported"
[[ $(json "$T/out.json" 'd["settings"]["module.memory"]') == true ]] || fail "defaults not exported"
[[ $(json "$T/out.json" 'd["plugins"]["weather"]') == '{"city": "Berlin"}' ]] || fail "plugin settings"

echo '{"wallpaper.custom":"/home/b/mine.png","wallpaper.style":"custom","lock.picture":"/home/b/me.png","module.cpu":true,"wallpaper.outputs":{"eDP-1":"custom:/home/b/z.png"}}' > "$b/settings.json"
cp "$b/settings.json" "$T/before.json"
[[ $(as b check "$T/out.json") == *'"ok": true'* ]] || fail "check"
cmp -s "$b/settings.json" "$T/before.json" || fail "check changed something"
as b import "$T/out.json" >/dev/null || fail "import"
[[ $(json "$b/settings.json" 'd["appearance.theme"]') == '"amber"' ]] || fail "theme not imported"
[[ $(json "$b/settings.json" 'd["module.cpu"]') == false ]] || fail "switch not imported"
[[ $(json "$b/settings.json" 'd["wallpaper.style"]') == '"custom"' ]] || fail "own wallpaper lost"
[[ $(json "$b/settings.json" 'd["wallpaper.custom"]') == '"/home/b/mine.png"' ]] || fail "own picture path lost"
[[ $(json "$b/settings.json" 'd["lock.picture"]') == '"/home/b/me.png"' ]] || fail "lock picture lost"
[[ $(json "$b/settings.json" 'd["wallpaper.outputs"]["eDP-1"]') == '"custom:/home/b/z.png"' ]] || fail "monitor picture lost"
[[ $(json "$b/widgets.json" 'd["clock"]') == '[10, 20]' ]] || fail "widgets"
[[ $(as b check "$T/out.json") == *'"changed": 0'* ]] || fail "second load still changes: $(as b check "$T/out.json")"
as b import "$T/out.json" >/dev/null   # nothing to change: no second backup
as b undo >/dev/null || fail "undo"
cmp -s "$b/settings.json" "$T/before.json" || fail "undo did not restore"
[[ ! -e "$b/widgets.json" ]] || fail "undo left a new file"
[[ $(as b undo) == *no-backup* ]] || fail "second undo"

# A hostile file: wrong types, paths, commands, unknown keys.
cat > "$T/evil.json" <<J
{"penrose-settings":1,"settings":{"appearance.theme":"\$(touch $T/pwned)","module.cpu":"yes",
 "wallpaper.style":"custom","wallpaper.lock":"custom:/etc/passwd","clipboard.limitGb":-1,
 "wallpaper.custom":"/etc/passwd","lock.picture":"/etc/shadow","tray.hidden":[1,"ok\nno"],
 "power.lockAfterMin":0,"power.lockOnSleep":false,"spawn":"rm -rf"},
 "plugins":{"../x":{"a":1}},"widgets":{"clock":[1,1e999]},"extra":{"cmd":"x"}}
J
out=$(as b import "$T/evil.json") || fail "hostile file refused whole: $out"
[[ $out == *never-locks* && $out == *no-lock-on-sleep* ]] || fail "no warning about the lock"
! grep -Eq 'pwned|passwd|shadow|rm -rf|yes|spawn' "$b/settings.json" || fail "bad value got in: $(cat "$b/settings.json")"
[[ ! -e "$T/pwned" && ! -e "$b/plugin-settings.json" && ! -e "$b/widgets.json" ]] || fail "hostile file wrote something"
for bad in 'not json' '[1]' '{"settings":{}}'; do
    echo "$bad" > "$T/bad.json"
    [[ $(as b import "$T/bad.json" || true) == *not-penrose* ]] || fail "accepted: $bad"
done
head -c 300000 /dev/zero > "$T/big.json"
[[ $(as b import "$T/big.json" || true) == *too-big* ]] || fail "big file"
[[ $(as b import "$T/none.json" || true) == *no-file* ]] || fail "missing file"
echo '{"keep":1}' > "$T/other.json"
[[ $(as a export "$T/other.json" || true) == *not-ours* ]] || fail "overwrote another file"

# Every setting of the shell is known to the transfer.
n=$(grep -cE '^        "[a-zA-Z]+\.[a-zA-Z.]+":.*,? *(//.*)?$' <(sed -n '/property var defaults: ({/,/^    })/p' "$here/quickshell/penrose/services/Settings.qml"))
m=$(python3 -I -c 'import runpy,sys; print(len(runpy.run_path(sys.argv[1])["defaults"]()) - 1)' "$tool")
[[ $n == "$m" ]] || fail "settings read from Settings.qml: $m of $n"

if command -v node >/dev/null; then
    { sed 's/^\.pragma library//' "$here/quickshell/penrose/services/palette.js"; cat <<'J'
const c = h => ({ r: parseInt(h.slice(0, 2), 16) / 255, g: parseInt(h.slice(2, 4), 16) / 255, b: parseInt(h.slice(4), 16) / 255 });
const cases = { penrose: ["101413", "19201E", "303B35"], medbay: ["0D2427", "153538", "224B4F"], amber: ["130D07", "38250F", "80592A"],
    poster: ["EFE6D0", "E4D9BC", "D4C7A2"], frost: ["E8ECEF", "DBE1E6", "C9D2D9"] };
for (const [want, hex] of Object.entries(cases))
    if (pick(hex.map(c)) !== want) { console.log("FAIL: palette", want, "->", pick(hex.map(c))); process.exit(1); }
if (pick([]) !== "") process.exit(1);
J
    } > "$T/palette-test.js"
    node "$T/palette-test.js" || fail "palette"
fi
echo "OK: settings transfer"
