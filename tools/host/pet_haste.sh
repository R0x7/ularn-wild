#!/bin/sh
# Regression: a pet fights once per game turn, like the monsters it fights.
# wild_turn() runs after every player action, but while the player is hasted
# the game clock (and movemonst()) moves only on every other one, so a pet
# that bit on each action got two bites per monster turn. A pet is hatched,
# the player (levelled up to survive) drinks a Fizz, and a disenchantress
# (monster 41, plenty of hit points) is created next to them: over the hasted
# rest the pet may bite at most once per game turn passed. Only pets and
# vending are on (mask 132), so no perk prompts. Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
clocks() { echo "$out" | grep '^POS:' | sed -n 's/.* time=\([0-9]*\) .*/\1/p'; }

out=$(./play.sh --seed 9 --wizard --class f --wild 132 '=o111\n0\nt' '=t300\n' \
  '=x' '=x' '=x' '=x' '=x' '=x' '=h' '.' '=o102\n0\n' 'e' '=m41\n' '{8:.}') || true
echo "$out" | grep -q "EVENT: WILD_PET(0," || fail "the egg did not hatch"
echo "$out" | grep -q "Everything speeds up" || fail "the Fizz was not drunk"
echo "$out" | grep -q "EVENT: KILL(41," && fail "the disenchantress died: the test can't count bites"
t0=$(clocks | tail -2 | head -1)   # after creating the disenchantress
t1=$(clocks | tail -1)             # after the hasted rest
bites=$(echo "$out" | sed -n '/Created disenchantress/,$p' | sed '1,/^POS:/d' | grep -c "EVENT: WILD_PET(1,41,") || true
[ $((t1 - t0)) -ge 2 ] || fail "only $((t1 - t0)) game turns passed: adjust the steps"
[ "$bites" -ge 1 ] || fail "the pet never bit: adjust the steps"
[ "$bites" -le $((t1 - t0)) ] ||
  fail "hasted, the pet bit $bites times in $((t1 - t0)) game turns (time $t0 -> $t1)"
echo "pet_haste.sh: OK ($bites bites in $((t1 - t0)) game turns)"
