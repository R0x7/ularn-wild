#!/bin/sh
# Regression: fishing can reel in a purse of wishing coins (wild_fishing.c:
# wishing_coins()). The gold goes straight to the purse, shown on the status
# line at once, and nothing lands in the pack. One cast at a fresh fountain in
# town on seeds found to land one (perks off). Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
cast() { ./play.sh --seed "$1" --wild 3839 --wizard --class f '=o112\n0\n' 't' '=o9\n0\n' 'f' 2>&1 || true; }
gold() { echo "$out" | grep '^STATUS' | tail -1 | grep -o 'Gold: [0-9]*' | cut -d' ' -f2; }

for case in "23 10" "92 12"; do
  set -- $case
  out=$(cast "$1")
  echo "$out" | grep -q "sodden purse full of wishing coins: $2 gold!" || fail "seed $1: no purse of $2 gold"
  echo "$out" | grep -q "EVENT: WILD_FISHING(1,.*,$2)" || fail "seed $1: no catch event"
  echo "$out" | grep -q "EVENT: TAKE(" && echo "$out" | grep "EVENT: TAKE(" | grep -qv "TAKE(112," \
    && fail "seed $1: something landed in the pack"
  [ "$(gold)" = "$2" ] || fail "seed $1: gold is $(gold), expected $2"
done
echo "wishing_coins.sh: OK"
