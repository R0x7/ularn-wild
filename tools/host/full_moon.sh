#!/bin/sh
# Regression: every eighth night is a full moon, starting with the third
# (wild_weather.c: full_moon()), announced at dusk; at midnight under it a
# pack of hounds comes for the player (moon_pack(), event
# WILD_WEATHER(state,0,4)). 13,000 turns in town (wizard "(t)urns") cover
# nights 0-10: exactly two full moons (nights 2 and 10) and two packs, at
# midnight. None underground or with the Weather feature off. Perks and
# LarnCoin are off, as in shooting_star.sh. Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
ticks=""; i=0
while [ $i -lt 13 ]; do ticks="$ticks =t1000\\n"; i=$((i + 1)); done
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
packs() { echo "$out" | grep -c "EVENT: WILD_WEATHER([0-9]*,[0-9]*,4)" || true; }
MASK=3823   # 4095 without WILDF_PERKS (1<<8) and WILDF_COIN (1<<4)

# not before the third night: 3000 turns end before its dusk (turn 3050)
out=$(./play.sh --seed 5 --wild $MASK --wizard --quiet '=t1000\n' '=t1000\n' '=t1000\n') || true
echo "$out" | grep -q "full moon" && fail "a full moon before the third night"
out=$(./play.sh --seed 5 --wild $MASK --wizard --quiet '=t1000\n' '=t1000\n' '=t1000\n' '=t300\n') || true
echo "$out" | grep -q "A full moon rises over Larn" || fail "no full moon announced at the third dusk"

out=$(./play.sh --seed 5 --wild $MASK --wizard --quiet $ticks) || true
[ "$(packs)" = 2 ] || fail "expected 2 packs in 13000 turns, got $(packs)"
echo "$out" | grep "EVENT: WILD_WEATHER([0-9]*,[0-9]*,4)" | grep -qv ",0,4)" && fail "a pack away from midnight"
echo "$out" | grep -q "The pack is hunting you!" || fail "a pack without its message"

# underground (object 79 = the dungeon entrance): no moon to howl at
out=$(./play.sh --seed 5 --wild $MASK --wizard --quiet '=o79\n0\ng' $ticks) || true
echo "$out" | grep -q "EVENT: NEW_LEVEL(1" || fail "never reached level 1"
[ "$(packs)" = 0 ] || fail "a pack while underground"

# Weather feature (1<<9) off
out=$(./play.sh --seed 5 --wild $((MASK & ~512)) --wizard --quiet $ticks) || true
echo "$out" | grep -q "full moon" && fail "a full moon with the Weather feature off"
echo "full_moon.sh: OK"
