#!/bin/sh
# Regression: smoke.sh, wild_monsters.sh and edge_gold.sh run clean under AddressSanitizer
# and UndefinedBehaviorSanitizer. They used to stop at pack reads outside
# iven[] (player.c: recalc() read iven[26]; monster.c: hitplayer() read
# iven[-1] when a demon lord hit an unarmed player). Leaves out/ularn_host
# built with the sanitizers; the next test's build.sh rebuilds it plainly.
# Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
export HOST_CFLAGS="-fsanitize=address,undefined -fno-omit-frame-pointer"
export ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=print_stacktrace=1
for t in smoke.sh wild_monsters.sh edge_gold.sh; do
  out=$(sh "$t" 2>&1) || { echo "$out"; echo "FAIL: $t failed under the sanitizers"; exit 1; }
  if echo "$out" | grep -q "runtime error\|ERROR: AddressSanitizer"; then
    echo "$out" | grep -A12 "runtime error\|ERROR: AddressSanitizer"
    echo "FAIL: sanitizer report in $t"; exit 1
  fi
done
echo "sanitize.sh: OK"
