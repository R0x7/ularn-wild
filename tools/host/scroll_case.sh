#!/bin/sh
# Regression: fishing can reel in a sealed scroll case (wild_fishing.c:
# CATCH_SCROLL). A random scroll (newscroll()) lands in the pack, like the
# potion catch. One cast at a fresh fountain in town on seeds found to land
# one (perks off). Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
cast() { ./play.sh --seed "$1" --wild 3839 --wizard --class f '=o112\n0\n' 't' '=o9\n0\n' 'f' '!inv' 2>&1 || true; }

for seed in 88 120; do
  out=$(cast "$seed")
  echo "$out" | grep -q "You hook a sealed scroll case" || fail "seed $seed: no scroll case"
  arg=$(echo "$out" | grep -o 'EVENT: WILD_FISHING(1,55,[0-9]*)' | grep -o '[0-9]*)$' | tr -d ')')
  [ -n "$arg" ] || fail "seed $seed: no scroll catch event"
  echo "$out" | grep -q "EVENT: TAKE(55,$arg," || fail "seed $seed: the scroll didn't land in the pack"
  echo "$out" | grep -q '^INV: d) .*scroll' || fail "seed $seed: no scroll in the inventory"
done
echo "scroll_case.sh: OK"
