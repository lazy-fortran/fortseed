#!/bin/sh
# Tests of the translators of the chain. Every folder holds the programs for one of them:
#   NAME.a1 NAME.a2 NAME.f90    is translated. NAME.expected is the output of the program,
#                               for A1 the translation in the format of the seed.
#                               For Fortran it comes from gfortran with all checks.
#   NAME.input, NAME.status     input and status of the program, otherwise empty and 0
#   rejected_NAME.*             has to be rejected with status 1, and the offending text shown
# usage: run.sh BUILD_DIRECTORY
set -u
ulimit -c 0                            # some programs end with a wrong address on purpose
build=$1
here=$(dirname "$0")
work=$build/tests
mkdir -p "$work"
passed=0
failed=0
run() { $RUN "$1"; }
result() { # NAME CONDITION
    if [ "$2" = 0 ]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL: $1"; fi
}
translate() { # SOURCE PROGRAM, errors go to PROGRAM.error
    case $1 in
    *.a1) run "$build/a1" < "$1" > "$2" 2> "$2.error" ;;
    *.a2) run "$build/a2" < "$1" > "$2" 2> "$2.error" ;;
    */f[01]/*) run "$build/$(basename "$(dirname "$1")")" < "$1" > "$2.a2" 2> "$2.error" &&
            cat "$2.a2" chain/runtime.a2 | run "$build/a2" > "$2" 2>> "$2.error" ;;
    esac
}
for source in "$here"/a1/*.a1 "$here/$(basename "$build")"/a1/*.a1 "$here"/a2/*.a2 "$here"/f[01]/*.f90; do
    base=${source%.*}
    name=$(basename "$(dirname "$source")")/$(basename "$base")
    program=$work/$(echo "$name" | tr / _)
    translate "$source" "$program"
    status=$?
    case $name in
    */rejected_*)
        [ $status = 1 ] && [ -s "$program.error" ]
        result "$name" $?
        continue ;;
    esac
    if [ $status != 0 ]; then result "$name: $(cat "$program.error")" 1; continue; fi
    case $source in
    *.a1) run "$build/seed" < "$base.expected" | cmp -s - "$program"; result "$name" $?; continue ;;
    esac
    input=/dev/null
    expected_status=0
    [ -f "$base.input" ] && input=$base.input
    [ -f "$base.status" ] && expected_status=$(cat "$base.status")
    timeout 20 $RUN "$program" < "$input" > "$program.output" 2> "$program.error"
    status=$?
    cmp -s "$program.output" "$base.expected" && [ $status = "$expected_status" ]
    result "$name" $?
done
echo "$passed passed, $failed failed"
[ $failed = 0 ]
