# For the bootstrap.sh of the other languages: it sets fortseed, the folder of this repository, and reads this with `.`
#   arch, b, run      the processor, which may be the first argument, the folder of the results, and the command that runs a program
#   "$@"              the other arguments
#   build_stage       builds the first two stages
#   build             builds anything else, if something behind it has changed
#   start, all_done   run several commands at the same time
#   place_of, download    the sources of others, at fixed commits and with fixed hashes
arch=$(uname -m)
[ "$arch" = arm64 ] && arch=aarch64
if [ $# -gt 0 ] && [ -f "$fortseed/$1/seed.hex" ]; then arch=$1; shift; fi
b=build/$arch
mkdir -p $b
exec 9> $b/lock                                      # tests that start together build once
command -v flock > /dev/null && flock 9
sh "$fortseed/bootstrap.sh" "$arch"
seed=$fortseed/build/$arch
run=$(cat "$seed/run")
cp "$seed/a2" $b/a2
echo "$run" > $b/run
echo "fortseed $fortseed" > $b/places

# A repository stands in a folder here, as in the archive of a release, where a variable such as FORTRT says, or is fetched at the commit in fpm.toml
place_of() {
  given=$(eval echo "\${$(echo "$1" | tr a-z A-Z):-}")
  revision=$(sed -n "s/^$1 = .*rev = \"\([0-9a-f]*\)\".*/\1/p" fpm.toml)
  if [ -n "$given" ]; then folder=$given
  elif [ -d "$1" ]; then folder=$1
  else
    folder=build/dependencies/$1
    if [ "$(git -C "$folder" rev-parse HEAD 2> /dev/null)" != "$revision" ]; then
      mkdir -p "$folder"
      git -C "$folder" init -q
      git -C "$folder" fetch -q --depth 1 "https://github.com/lazy-fortran/$1" "$revision" >&2
      git -C "$folder" -c advice.detachedHead=false checkout -qf FETCH_HEAD >&2
    fi
  fi
  echo "$1 $folder" >> $b/places
  echo "$folder"
}
download() {                                         # FILE URL SHA256
  [ -f "$1" ] && return
  mkdir -p "$(dirname "$1")"
  curl -fsSL --retry 5 --retry-all-errors -o "$1.new" "$2"
  echo "$3  $1.new" | sha256sum -c -
  mv "$1.new" "$1"
}

# Builds the file $b/NAME with a function, unless the function and the files behind it are as they were. The function gets the name to write to
# and the files. The text that a compiler writes goes to the same name with .a2
#   scripts    the files with the functions
#   behind     other files that a function reads
scripts=bootstrap.sh
behind=
build() {                                            # NAME FUNCTION FILES
  name=$1 function=$2
  shift 2
  now=$({ echo "$*"; sed -n "/^$function() .*}\$/{p;q;};/^$function() /,/^}/p" "$fortseed/language.sh" $scripts
    cat "$seed/state" "$fortseed/runtime.a2" $behind "$@"; } | cksum)
  [ -e "$b/$name" ] && [ "$(cat "$b/$name.state" 2> /dev/null)" = "$now" ] && return
  rm -rf "$b/$name" "$b/$name.new"
  mkdir -p "$(dirname "$b/$name")"
  $function "$b/$name.new" "$@"
  mv "$b/$name.new" "$b/$name"
  echo "$now" > "$b/$name.state"
}
# Runs a command beside the others, at most JOBS at the same time. all_done waits for them
jobs_limit=${JOBS:-$(nproc 2> /dev/null || sysctl -n hw.ncpu)}
running=
count=0
start() { "$@" & running="$running $!" count=$((count + 1)); [ "$count" -lt "$jobs_limit" ] || all_done; }
all_done() { for job in $running; do wait "$job" || exit 1; done; running= count=0; }

assemble() {                                         # RESULT TEXTS
  program=$1
  shift
  cat "$@" | $run "$seed/a2" > "$program"
}
by_f0() {                                            # RESULT SOURCE
  cat "$fortseed/first_stage.f90" "$fortseed/small_language.f90" "$2" | $run "$seed/f0" > "${1%.new}.a2"
  assemble "$1" "${1%.new}.a2" "$fortseed/f0_runtime.a2" "$fortseed/runtime.a2"
}
by() {                                               # RESULT COMPILER SOURCES
  result=$1 compiler=$2
  shift 2
  cat "$@" | $run "$compiler" > "${result%.new}.a2"
  assemble "$result" "${result%.new}.a2" "$fortseed/runtime.a2"
}
build_stage() {                                      # FIRST STAGE SOURCES
  first=$1 stage=$2
  shift 2
  build "$first" by_f0 "$first.f90" "$fortseed/first_stage.f90" "$fortseed/small_language.f90" "$fortseed/f0_runtime.a2"
  build "$stage-by-$first" by "$b/$first" "$@"
  build "$stage" by "$b/$stage-by-$first" "$@"
}
