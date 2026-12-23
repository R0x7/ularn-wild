#!/bin/sh
# Regression: the Mana Spring perk (bit 13) gives back 1 spell point every 15
# turns. Takes every perk (fourteen level-ups), casts protection eight times (Bookworm makes some free; enough are paid),
# then runs 30 wild_turn() ticks without the game's own regen: exactly 2
# spell points come back. With the perks feature off the same ticks give
# nothing. Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
sp() { echo "$out" | grep '^POS:' | tail -"$1" | head -1 | sed 's/.* sp=\([0-9]*\)\/.*/\1/'; }

out=$(./play.sh --seed 5 --wizard --class f '{14:=x}' '.' '{14:a}' '=h' '{8:cpro}' '=t30\n') || true
echo "$out" | grep -q "EVENT: WILD_PERK(13,0," || fail "Mana Spring was not among the fourteen perks"
before=$(sp 2); after=$(sp 1); [ "$before" -le 10 ] || fail "the casts left $before of 12 spell points: too few spent"
[ $((after - before)) = 2 ] || fail "30 turns gave back $((after - before)) spell points, expected 2"

out=$(./play.sh --seed 5 --wizard --class f --wild 3839 '{14:=x}' '=h' '{8:cpro}' '=t30\n') || true
before=$(sp 2); after=$(sp 1)
[ "$after" = "$before" ] || fail "30 turns gave back $((after - before)) spell points with the perks feature off"
echo "mana_spring.sh: OK"
