#!/bin/sh
# Regression: the Troll Blood perk (bit 12) gives back 1 HP every 10 turns.
# Takes every perk (thirteen level-ups), takes a 20 HP blow, then runs 30
# wild_turn() ticks without the game's own regen: exactly 3 HP come back.
# With the perks feature off the same ticks heal nothing. Exit code != 0 on
# failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
hp() { echo "$out" | grep '^POS:' | tail -"$1" | head -1 | sed 's/.* hp=\([0-9]*\)\/.*/\1/'; }

out=$(./play.sh --seed 5 --wizard --class f '{13:=x}' '.' '{13:a}' '=h' '=d20\n' '=t30\n') || true
echo "$out" | grep -q "EVENT: WILD_PERK(12,0," || fail "Troll Blood was not among the thirteen perks"
before=$(hp 2); after=$(hp 1)
[ $((after - before)) = 3 ] || fail "30 turns healed $((after - before)) HP, expected 3"

out=$(./play.sh --seed 5 --wizard --class f --wild 3839 '{13:=x}' '=h' '=d20\n' '=t30\n') || true
before=$(hp 2); after=$(hp 1)
[ "$after" = "$before" ] || fail "30 turns healed $((after - before)) HP with the perks feature off"
echo "troll_blood.sh: OK"
