#!/bin/sh
# Regression: the LarnCoin market steps its price every 10 game turns and
# rolls its news once per game turn, also while the player is hasted (regen()
# then moves gtime only on every other action, but wild_turn() runs after
# each). The player snorts speed (about 200 hasted actions) and rests 200
# actions, which is 100 game turns: about 10 market moves, not 20 as one per
# 10 actions. Perks are off so no perk prompt eats the keys. Exit code != 0
# on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
moves() { echo "$out" | grep -c "EVENT: WILD_COIN([0124]," || true; }

out=$(./play.sh --seed 5 --wizard --class f --wild $((4095 & ~256)) --quiet '{200:.}') || true
plain=$(moves)
[ "$plain" -ge 15 ] || fail "unhasted, the market moved only $plain times in 200 turns: the test can't compare"

out=$(./play.sh --seed 5 --wizard --class f --wild $((4095 & ~256)) --quiet '=o96\n0\ns' '{200:.}') || true
echo "$out" | grep -q "seemtoslowdown" || fail "the speed was not snorted"
hasted=$(moves)
[ "$hasted" -le 12 ] || fail "hasted, the market moved $hasted times in 100 game turns (unhasted 200 turns: $plain)"
echo "coin_haste.sh: OK (market moves: $plain in 200 turns, $hasted in 200 hasted actions)"
