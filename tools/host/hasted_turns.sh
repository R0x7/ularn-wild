#!/bin/sh
# Regression: what the Wild features do "every N turns" by the game clock
# happens once per game turn, also while the player is hasted (regen() then
# moves gtime only on every other action, but wild_turn() runs after each).
# A pet is hatched and roughed up by a troglodyte, the player drinks a Fizz
# (haste) and rests: the pet must heal 1 HP per 15th game turn passed, as
# without haste, not 1 per action on that turn. Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
# "time pet_hp" of each state line
states() { echo "$out" | grep '^POS:' | sed -n 's/.*time=\([0-9]*\).*petinfo=[0-9]*:\([0-9]*\)\/\([0-9]*\).*/\1 \2 \3/p'; }

out=$(./play.sh --seed 9 --wizard --class f '=o111\n0\nt' '=t300\n' '.' '=m10\n' '{8:.}' \
  '=o102\n0\n' 'e' '{24:.}') || true
echo "$out" | grep -q "EVENT: WILD_PET(0," || fail "the egg did not hatch"
echo "$out" | grep -q "Everything speeds up" || fail "the Fizz was not drunk"
set -- $(states | tail -4 | head -1)   # just before the Fizz
t0=$1 hp0=$2
set -- $(states | tail -1)
t1=$1 hp1=$2 max=$3
[ "$hp1" -lt "$max" ] || fail "the pet got back to full health: the test can't count its healing"
want=$((t1 / 15 - t0 / 15))
[ "$want" -ge 1 ] || fail "no 15th turn passed between time $t0 and $t1: adjust the steps"
[ $((hp1 - hp0)) = "$want" ] ||
  fail "hasted, the pet healed $((hp1 - hp0)) HP from time $t0 to $t1, expected $want"
echo "hasted_turns.sh: OK (time $t0 -> $t1, pet $hp0 -> $hp1 HP)"
