#!/bin/sh
# Check ci-changed.sh against fixed lists of changed paths. Usage: ./ci-changed-test.sh (exits non-zero on a failure).
cd "$(dirname "$0")" || exit 1
fails=0
# check <name> <changed paths, one per line> <expected output>
check() {
  got=$(printf '%s\n' "$2" | ./ci-changed.sh -)
  want=$(printf "%s\n" "$3")  # $() drops trailing newlines from both sides alike
  if [ "$got" = "$want" ]; then echo "ok   $1"; else
    printf 'FAIL %s\n  expected: %s\n  got:      %s\n' "$1" "$want" "$got"; fails=$((fails + 1))
  fi
}
nl='
'
check "docs only builds nothing" "README.md${nl}DESIGN.md" "$nl"
check "one package" "pkgs/homestead-wallpapers/PKGBUILD${nl}README.md" "pkgs/homestead-wallpapers/$nl"
check "two files of one package build it once" "pkgs/dex/PKGBUILD${nl}pkgs/dex/dex.install" "pkgs/dex/$nl"
check "dependency change rebuilds its dependent after it" "pkgs/xlibre-xserver-homestead/PKGBUILD" \
  "pkgs/xlibre-xserver-homestead/${nl}pkgs/xlibre-input-libinput-homestead/"
check "dependency and dependent both changed" "pkgs/xlibre-input-libinput-homestead/PKGBUILD${nl}pkgs/xlibre-xserver-homestead/PKGBUILD" \
  "pkgs/xlibre-xserver-homestead/${nl}pkgs/xlibre-input-libinput-homestead/"
check "dependent alone builds against the published dependency" "pkgs/xlibre-input-libinput-homestead/PKGBUILD" \
  "pkgs/xlibre-input-libinput-homestead/$nl"
check "build.sh means full" "pkgs/dex/PKGBUILD${nl}build.sh" "full"
check "mirror-cachyos.sh means full" "mirror-cachyos.sh" "full"
check "keys/ means full" "keys/cachyos.asc" "full"
check "the workflow means full" ".github/workflows/repo.yml" "full"
check "nightly.yml builds nothing" ".github/workflows/nightly.yml" "$nl"
check "a removed package dir means full" "pkgs/no-such-package/PKGBUILD" "full"
for base in "" 0000000000000000000000000000000000000000; do
  got=$(./ci-changed.sh "$base")
  [ "$got" = full ] && echo "ok   base '$base' means full" || { echo "FAIL base '$base': $got"; fails=$((fails + 1)); }
done
echo "$fails failed"
[ "$fails" -eq 0 ]
