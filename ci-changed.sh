#!/bin/sh
# Decide what a CI push run builds: everything ("full"), or only the pkgs/ dirs changed since <base>, the
# commit the published release "repo" was built from (its notes say "built from <sha>"). See README "CI".
# Prints "full", or two lines of space-separated build.sh arguments (either may be empty):
#   1. changed package dirs;
#   2. dirs that build against a package of line 1 (BUILDDEPS): CI builds them after line 1, never
#      against the old published package.
# Usage: ./ci-changed.sh <base-commit>   or   ./ci-changed.sh - < paths   (changed paths, one per line;
# ci-changed-test.sh uses that form). No or unknown base (no release, notes without a commit, rewritten
# history) means full.
cd "$(dirname "$0")" || exit 1
# "dependency:dependent" pairs where the dependent's files depend on the dependency's at build time:
# xlibre-input-libinput-homestead builds against xlibre-xserver-homestead's SDK and its input ABI.
# The other zpt-artix dependencies are runtime only (meta-packages, homestead-hidpi on homestead-theme,
# obmenu-generator on perl-linux-desktopfiles, scx-tools adds scx-scheds in package()): a dependent's
# built files don't change with them, so it is not rebuilt.
# lean: a hand-kept list, one level deep; add a pair when a PKGBUILD starts building against another
# package of this repo (a chain would need pass 3).
BUILDDEPS="xlibre-xserver-homestead:xlibre-input-libinput-homestead"
if [ "$1" = - ]; then
  paths=$(cat)
elif [ -n "$1" ] && git cat-file -e "$1^{commit}" 2>/dev/null; then
  paths=$(git diff --name-only "$1" HEAD) || exit 1
else
  echo full; exit 0
fi
dirs=
while IFS= read -r p; do
  case $p in
    # Shared build scripts, keys and this workflow change how every package is built or signed.
    build.sh|container-build.sh|mirror-cachyos.sh|ci-changed.sh|zpt-artix.asc|keys/*|.github/workflows/repo.yml)
      echo full; exit 0 ;;
    pkgs/*/*)
      d=${p#pkgs/}; d=${d%%/*}
      # A removed or renamed dir: only a full run drops its packages from the release.
      [ -d "pkgs/$d" ] || { echo full; exit 0; }
      case " $dirs " in *" $d "*) ;; *) dirs="$dirs $d" ;; esac ;;
    # Anything else (docs, nightly.yml, test-openrc.sh) is in no package.
  esac
done <<EOF
$paths
EOF
pass2=
for pair in $BUILDDEPS; do
  case " $dirs " in *" ${pair%%:*} "*) pass2="$pass2 ${pair#*:}" ;; esac
done
pass1=
for d in $dirs; do
  case " $pass2 " in *" $d "*) ;; *) pass1="$pass1 pkgs/$d/" ;; esac
done
out2=
for d in $pass2; do out2="$out2 pkgs/$d/"; done
echo ${pass1# }
echo ${out2# }
