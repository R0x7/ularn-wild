#!/bin/sh
# Regression: a pet at your side now and then brings you gold
# (wild_pets.c: pet_fetch()). An egg is hatched in town, then 1000
# wild_turn() ticks pass with nothing to fight (LarnCoin and weather are off
# so their events don't flood the ring): the pet must fetch at least once,
# and the gold carried must grow by exactly what the WILD_PET(5,...) events
# say. With the pets feature off nobody fetches. Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
gold() { echo "$out" | grep '^POS:' | tail -1 | sed 's/.* gold=\([0-9]*\) .*/\1/'; }

out=$(./play.sh --seed 9 --wizard --class f --wild 3567 '=o111\n0\nt' '=t300\n' '.' '=t500\n' '=t500\n') || true
echo "$out" | grep -q "EVENT: WILD_PET(0," || fail "the egg did not hatch"
n=$(echo "$out" | grep -c "EVENT: WILD_PET(5,") || true
[ "$n" -ge 1 ] || fail "the pet never fetched in 1000 turns: adjust the seed"
sum=$(echo "$out" | sed -n 's/^EVENT: WILD_PET(5,[0-9]*,\([0-9]*\))$/\1/p' | paste -sd+ | bc)
[ "$(gold)" = "$sum" ] || fail "gold is $(gold), the fetch events add up to $sum"
echo "$out" | grep -q "brings you [0-9]* gold piece" || fail "a fetch without its message"

# pets off (3567 without bit 7): no fetch
out=$(./play.sh --seed 9 --wizard --class f --wild 3439 '=o111\n0\nt' '=t300\n' '.' '=t1000\n') || true
echo "$out" | grep -q "brings you" && fail "a fetch with the pets feature off"
echo "pet_fetch.sh: OK ($n fetches, $sum gold)"
