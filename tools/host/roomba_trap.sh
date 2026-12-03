#!/bin/sh
# Regression: a roomba that wanders into a pit (or trap door, elevator or a
# trap that kills it) leaves what it ate behind. mmove() took it off the map
# without hitm(), so its meal, possibly the potion of cure dianthroritis or
# the Eye of Larn, was gone for good.
#  The player wears a propeller beanie (flies over pits), leaves a can of
#  Fizz for a roomba to eat, then stands on a pit and steps straight away
#  from the roomba, so its dumb move takes it onto the pit. Back on the pit
#  (the cells around it are seen again), the can must lie next to it.
# Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }

# object 107 = propeller beanie, 102 = can of Fizz, 6 = pit; monster 60 = roomba
out=$(./play.sh --seed 3 --wizard --quiet j j j '=o107\n0\n' t W c \
  '=o102\n0\n' i '=m60\n' i y . . '=h' '=o6\n0\n' y . n '!tiles')
echo "$out" | grep -q "EVENT: WILD_VENDING(3,102," || fail "the roomba never ate the can: adjust the steps"
echo "$out" | grep -q "The roomba fell into a pit" || fail "the roomba did not walk into the pit: adjust the steps"
# around the player (on the pit): grass (191) but for the player and the can
n=$(echo "$out" | grep "^TILES:" | tr ' ' '\n' | grep '^[0-9][0-9]*$' | grep -vc '^191$')
[ "$n" = 2 ] || fail "expected the player and the can on the grass, found $n non-grass tiles"
echo "roomba_trap.sh: OK"
