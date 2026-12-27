#!/bin/sh
# Tests of a stage with the programs in tests/:
#   NAME.SUFFIX                 has to give NAME.expected, with NAME.input as input if there is one.
#                               NAME.expected comes from the usual compiler of the language.
#   rejected_NAME.SUFFIX        has to be rejected with status 1 and a message
#   stopped_NAME.SUFFIX         has to stop with status 2 and a message
# usage: stage.sh COMPILER A2 SUFFIX, with the variable RUN as the command that starts a program
set -u
compiler=$1 a2=$2 suffix=$3
runtime=$(dirname "$0")/runtime.a2
work=$compiler.tests
mkdir -p "$work"
passed=0 failed=0
for source in tests/*."$suffix"; do
    name=$(basename "$source" ".$suffix")
    program=$work/$name
    expected=/dev/null input=/dev/null status=0 wanted=0
    [ -f "tests/$name.expected" ] && expected=tests/$name.expected
    [ -f "tests/$name.input" ] && input=tests/$name.input
    case $name in
    rejected_*) wanted=1 ;;
    stopped_*) wanted=2 ;;
    esac
    $RUN "$compiler" < "$source" > "$program.a2" 2> "$program.error" || status=$?
    if [ $wanted = 1 ]; then
        [ $status = 1 ] && [ -s "$program.error" ]
    else
        [ $status = 0 ] && cat "$program.a2" "$runtime" | $RUN "$a2" > "$program" && {
            timeout 20 $RUN "$program" < "$input" > "$program.output" 2> "$program.error"
            [ $? = $wanted ]
        } && cmp -s "$program.output" "$expected" && { [ $wanted = 0 ] || [ -s "$program.error" ]; }
    fi
    if [ $? = 0 ]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL: $name (status $status) $(head -c 300 "$program.error")"; fi
done
echo "$passed passed, $failed failed"
[ $failed = 0 ] && [ $passed != 0 ]
