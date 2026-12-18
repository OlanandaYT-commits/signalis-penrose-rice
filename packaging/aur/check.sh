#!/usr/bin/env bash
# Static check of the AUR files without Arch: syntax, then runs package() into a
# scratch folder and checks the result. Usage: packaging/aur/check.sh
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$here/../.." && pwd)"
pk="$here/penrose-shell-git"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
fail=0; bad() { echo "FAIL: $*"; fail=1; }

bash -n "$pk/PKGBUILD"; bash -n "$pk/penrose-shell.install"
( source "$pk/PKGBUILD"
  for v in pkgname pkgver pkgrel pkgdesc arch url license source sha256sums; do [[ -n "${!v:-}" ]] || bad "$v is empty"; done
  declare -F package >/dev/null || bad "no package()"
  [[ -f "$pk/$install" ]] || bad "install file missing"
  (( ${#source[@]} == ${#sha256sums[@]} )) || bad "source/sha256sums count differs"
  # Fake the clone: srcdir/pkgname is a copy of the working tree.
  srcdir="$tmp/src"; pkgdir="$tmp/pkg"; mkdir -p "$srcdir" "$pkgdir"
  mkdir "$srcdir/$pkgname"; ( cd "$repo" && git ls-files -z | xargs -0 cp --parents -t "$srcdir/$pkgname" )
  package
  [[ -x "$pkgdir/usr/share/penrose-shell/install.sh" ]] || bad "install.sh not executable"
  [[ -x "$pkgdir/usr/share/penrose-shell/quickshell/penrose/penrose-shell.sh" ]] || bad "penrose-shell.sh not executable"
  [[ -f "$pkgdir/usr/share/licenses/$pkgname/LICENSE" ]] || bad "no license"
  [[ "$(readlink "$pkgdir/usr/bin/penrose-shell")" == /usr/share/penrose-shell/quickshell/penrose/penrose-shell.sh ]] || bad "bad link"
  [[ -f "$pkgdir$(readlink "$pkgdir/usr/bin/penrose-install")" ]] || bad "penrose-install link points nowhere"
  [[ -z "$(find "$pkgdir" -path '*/docs/*')" ]] || bad "docs folder leaked in"
  echo "package size: $(du -sh "$pkgdir" | cut -f1)"
  exit $fail
)
# The packaged copy must run: help and a dry run in an empty home.
root="$tmp/pkg/usr/share/penrose-shell"
HOME="$tmp/home" "$root/install.sh" --help >/dev/null
mkdir -p "$tmp/home/.config/niri"; echo 'binds {}' > "$tmp/home/.config/niri/config.kdl"
HOME="$tmp/home" "$root/install.sh" --dry-run --yes --lang en --no-shell --no-apps >/dev/null
HOME="$tmp/home" "$root/quickshell/penrose/penrose-shell.sh" status >/dev/null || true
echo "OK"
