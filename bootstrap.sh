#!/bin/sh
# From the digits of the seed to F0, into build/ARCH. Nothing is needed but a shell with cat, cmp, sed and cksum.
#   sh bootstrap.sh            for this processor
#   sh bootstrap.sh riscv64    for another one, in an emulator (qemu-user). RUN may be another command that runs a program
# Only the function `bytes` is a tool that is not built here: it turns digits into bytes, which the seed then checks.
set -eu
cd "$(dirname "$0")"
host=$(uname -m)
[ "$host" = arm64 ] && host=aarch64
arch=${1:-$host}
[ -d "$arch" ] || { echo "no files for the processor $arch" >&2; exit 1; }
place=build/$arch
run=${RUN:-$PWD/$place/starter}
[ "$arch" = "$host" ] || run=${RUN:-qemu-$arch $run}
state="$run $(cat bootstrap.sh a2.a2 f0.a2 "$arch"/* | cksum)"
[ "$(cat $place/state 2> /dev/null)" = "$state" ] && exit

mkdir -p $place
new=$(mktemp -d $place/new.XXXXXX)
trap 'rm -rf "$new"' EXIT
bytes() {
  for byte in $(sed 's/!.*//' "$1"); do printf "\\$(printf %o 0x"$byte")"; done > "$2"
  chmod +x "$2"
}
translate() {                                        # RESULT COMPILER SOURCES
  result=$1 compiler=$2
  shift 2
  cat "$@" | $run "$compiler" > "$new/$result"
}
bytes "$arch/starter.hex" "$new/starter"
mv "$new/starter" $place/starter
bytes "$arch/seed.hex" "$new/seed"
translate seed.again "$new/seed" "$arch/seed.hex"
translate starter.again "$new/seed" "$arch/starter.hex"
cmp "$new/seed.again" "$new/seed"
cmp "$new/starter.again" $place/starter
translate a1 "$new/seed" "$arch/a1.hex"
# A1 translates A2 once, with longer instructions. That one translates A2 again, and the result translates itself to the same bytes
translate a2.first "$new/a1" "$arch/instructions.a1" a2.a2 "$arch/table.a2"
translate a2 "$new/a2.first" a2.a2 "$arch/table.a2"
translate a2.again "$new/a2" a2.a2 "$arch/table.a2"
cmp "$new/a2.again" "$new/a2"
translate f0 "$new/a2" f0.a2
rm "$new"/*.again "$new/a2.first"
mv "$new"/* $place
echo "$run" > $place/run
echo "$state" > $place/state
