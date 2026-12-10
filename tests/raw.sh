#!/bin/sh
# Dotenv/tests/raw.sh — ingot/dotenv is a RAW package (PACKAGES.md, "Raw
# packages"): its sources must assemble with only its own headers and the
# platform's os.inc — no Ingot header — and link to nothing outside the
# package. On Linux a tiny syscall-only driver (tests/raw/driver.<arch>.s)
# is linked with them and its output compared with tests/raw/expected.txt.
#
#   OS=linux ARCH=x86_64|arm64 [AS=… LD=… RUNNER=…] Dotenv/tests/raw.sh
set -eu
cd "$(dirname "$0")/.."
OS=${OS:-linux} ARCH=${ARCH:-$(uname -m | sed -e 's/^aarch64$/arm64/')}
host=$(uname -m | sed -e 's/^aarch64$/arm64/')
if [ "$ARCH" = "$host" ]; then cross=; elif [ "$ARCH" = arm64 ]; then cross=aarch64-linux-gnu-; else cross=x86_64-linux-gnu-; fi
AS=${RAW_AS:-${cross}as} LD=${RAW_LD:-${cross}ld}
[ "$OS" = linux ] || { echo "  dotenv: raw check runs on Linux targets only"; exit 0; }
# the platform's os.inc: installed (vendor/, `ingot install`) or the sibling
# package folder inside the framework repository
plat=vendor/ingot/platform-linux/include
[ -d "$plat" ] || plat=../PlatformLinux/include
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
objs=
for s in $(find src -path src/Bridge -prune -o \( -name '*.s' ! -name '*.*.s' -o -name "*.$ARCH.s" \) -print | LC_ALL=C sort); do
    o=$out/$(basename "$s" .s).o
    $AS -I include -I include/arch/$ARCH -I $plat -o "$o" "$s"
    objs="$objs $o"
done
undef=$(nm $objs | awk '$1 == "U" { u[$2] = 1 } NF == 3 && $2 ~ /^[TDBRVC]$/ { d[$3] = 1 } $1 == "C" || $2 == "C" { d[$NF] = 1 }
    END { for (s in u) if (!(s in d)) print s }' | sort | tr '\n' ' ')
pass=0 fail=0
if [ -z "$undef" ]; then pass=$((pass + 1)); echo "  ok  dotenv assembles standalone, nothing undefined"
else fail=$((fail + 1)); echo "  FAIL dotenv standalone needs: $undef"; fi
$AS -I include -I include/arch/$ARCH -I $plat -o $out/driver.o tests/raw/driver.$ARCH.s
$LD -static -e _start -o $out/driver $out/driver.o $objs
${RUNNER:-} $out/driver > $out/got.txt
if cmp -s $out/got.txt tests/raw/expected.txt; then pass=$((pass + 1)); echo "  ok  dotenv standalone driver output"
else fail=$((fail + 1)); echo "  FAIL dotenv standalone driver output:"; diff tests/raw/expected.txt $out/got.txt | sed 's/^/      /'; fi
echo "  $pass passed, $fail failed  (dotenv raw, $OS-$ARCH)"
[ $fail = 0 ]
