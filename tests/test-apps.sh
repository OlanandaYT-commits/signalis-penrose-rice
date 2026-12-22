#!/usr/bin/env bash
# themes/apply.sh into a scratch HOME: colours go in, uninstall restores the
# user's own config files byte for byte and leaves nothing behind.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
home="$tmp/home"
mkdir -p "$tmp/bin" "$home/.config/kitty" "$home/.config/qt6ct" "$home/.config/btop" "$home/.config/gtk-4.0"
fail() { echo "FAIL: $*" >&2; exit 1; }

for t in kitty btop; do printf '#!/bin/sh\nexit 0\n' > "$tmp/bin/$t"; done
# shellcheck disable=SC2016  # the $1 is for the stand-in script, not this one
# A stand-in gsettings: the real one would write ~/.cache/dconf in the scratch HOME.
printf '#!/bin/sh\n[ "$1" = get ] && echo "'"'"'default'"'"'"\nexit 0\n' > "$tmp/bin/gsettings"
chmod +x "$tmp/bin/"*

printf 'font_size 12\n' > "$home/.config/kitty/kitty.conf"
printf '[Appearance]\nstyle=Fusion\n' > "$home/.config/qt6ct/qt6ct.conf"
printf 'color_theme = "Default"\nupdate_ms = 2000\n' > "$home/.config/btop/btop.conf"
printf 'window { border-radius: 0; }\n' > "$home/.config/gtk-4.0/gtk.css"
cp -R "$home" "$tmp/before"

apply() { env -i PATH="$tmp/bin:/usr/bin:/bin" HOME="$home" bash "$root/themes/apply.sh" "$@"; }

echo "== install"
apply install > /dev/null
grep -qx 'include penrose.conf' "$home/.config/kitty/kitty.conf" || fail "kitty include missing"
grep -q 'color_theme = "penrose"' "$home/.config/btop/btop.conf" || fail "btop theme not selected"
grep -q "update_ms = 2000" "$home/.config/btop/btop.conf" || fail "btop's other settings lost"
[[ "$(sed -n 2p "$home/.config/gtk-4.0/gtk.css")" == "@import 'penrose.css';" ]] || fail "gtk import not first"
grep -q "window { border-radius: 0; }" "$home/.config/gtk-4.0/gtk.css" || fail "user's gtk.css lost"
grep -q '^custom_palette=true' "$home/.config/qt6ct/qt6ct.conf" || fail "qt6ct palette not enabled"
[[ "$(apply status)" == on ]] || fail "status not on"
[[ -f "$home/.local/share/icons/Penrose-penrose/index.theme" ]] || fail "icon theme not installed"

echo "== switching profile"
apply profile amber > /dev/null
cmp -s "$root/themes/amber/kitty.conf" "$home/.config/kitty/penrose.conf" || fail "kitty profile not switched"
cmp -s "$root/themes/amber/gtk.css" "$home/.config/gtk-4.0/penrose.css" || fail "gtk profile not switched"
[[ -f "$home/.local/share/icons/Penrose-amber/scalable/places/folder.svg" ]] || fail "icons not switched"
apply profile frost > /dev/null
cmp -s "$root/themes/frost/btop.theme" "$home/.config/btop/themes/penrose.theme" || fail "btop profile not switched"
[[ "$(grep -c '^include penrose.conf' "$home/.config/kitty/kitty.conf")" == 1 ]] || fail "kitty include repeated"

echo "== install twice, uninstall once"
apply install > /dev/null
apply uninstall > /dev/null
[[ "$(apply status)" == off ]] || fail "status not off"
cmp -s <(cd "$tmp/before" && find . -type f -exec md5sum {} + | sort -k2) \
       <(cd "$home" && find . -type f ! -path './.local/*' -exec md5sum {} + | sort -k2) \
    || fail "files differ after uninstall"
[[ -z "$(find "$home" -type f -path '*/.local/*')" ]] || fail "files left in .local"

echo "== apps that are not installed are skipped, nothing breaks"
rm -rf "${home:?}" "${tmp:?}/bin"
mkdir -p "$home" "$tmp/bin"
apply install > /dev/null
apply uninstall > /dev/null

echo "== profile switch without installed colours does nothing"
apply profile medbay > /dev/null
[[ -z "$(find "$home" -type f)" ]] || fail "profile switch wrote files by itself"

echo "apps test passed"
