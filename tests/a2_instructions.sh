#!/bin/sh
# Compares A2 with GNU as. For RISC-V and ARM both write the same bytes. For x86-64 as chooses shorter forms of some
# numbers, so the bytes and the addresses of jumps differ, but both must disassemble to the same instructions.
# usage: a2_instructions.sh BUILD_DIRECTORY
set -eu
build=$1
here=$(dirname "$0")
processor=$(basename "$build")
source=$here/$processor/a2_instructions.s
$RUN "$build/a2" < "$here/a2_instructions.a2" > "$build/a2_instructions.bin"
options=
case $processor in
riscv64)
    tool=riscv64-elf-
    command -v ${tool}as > /dev/null || tool=riscv64-linux-gnu-
    options=-march=rv64im ;;
aarch64) tool=aarch64-linux-gnu- ;;
esac
if [ "$processor" != x86_64 ]; then
    ${tool}as $options -o "$build/a2_instructions.o" "$source"
    ${tool}ld --no-relax -Ttext=0 -e 0 -o "$build/a2_instructions.elf" "$build/a2_instructions.o"
    ${tool}objcopy -O binary -j .text "$build/a2_instructions.elf" "$build/a2_instructions.as"
    cmp "$build/a2_instructions.as" "$build/a2_instructions.bin"
    exit
fi
as -o "$build/a2_instructions.o" "$source"
objcopy -O binary -j .text "$build/a2_instructions.o" "$build/a2_instructions.as"
list() {
    objdump -D -b binary -m i386:x86-64 -M intel "$1" | sed -n 's/^ *[0-9a-f]*:\t[0-9a-f ]*\t//p' |
        sed -E 's/^(j[a-z]+|call) +0x[0-9a-f]+/\1 NAME/; s/rip[+-]0x[0-9a-f]+\].*/rip NAME]/; s/[+]riz[*]1//; s/ +/ /g; s/ $//'
}
list "$build/a2_instructions.bin" > "$build/a2_instructions.got"
list "$build/a2_instructions.as" > "$build/a2_instructions.expected"
diff "$build/a2_instructions.expected" "$build/a2_instructions.got"
