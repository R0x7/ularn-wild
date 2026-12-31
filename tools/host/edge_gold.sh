#!/bin/sh
# Regression: gold dropped while the player stands at the map's edge stays
# on the map. createitem() tried the squares around the player for gold
# without a bounds check, so on the town's top row it read item[x][-1] (the
# bottom square of the column to the left; outside the array in a corner)
# and could add the gold to a pile there. Only a sanitizer sees the stray
# read, so sanitize.sh runs this too.
#  The player runs to the top row, makes a gnome (which always carries gold)
#  next to it and kills it, then picks up the gold.
# Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }

# monster 2 = gnome
out=$(./play.sh --seed 3 --wizard --quiet K '=m2\n' n n n n 2>&1)
echo "$out" | grep -q "EVENT: KILL(2,50,1)" || fail "the gnome was not killed next to the top row: adjust the steps"
echo "$out" | grep -q "You find [0-9]* gold pieces" || fail "the gnome's gold was not found next to the player"
if echo "$out" | grep -q "runtime error\|ERROR: AddressSanitizer"; then
  fail "gold dropped at the map's edge read outside the map"
fi
echo "edge_gold.sh: OK"
