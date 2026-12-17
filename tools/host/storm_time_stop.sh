#!/bin/sh
# Regression: the weather's chance events (storm lightning, a lemming
# migration, a shooting star) roll once per game turn, so none happens while
# time is stopped. wild_weather_turn() rolled them after every action, and
# with time stopped lightning kept striking (and twice a turn while hasted).
# A debug-mode character waits for a storm in town, then casts Stop Time and
# rests, five times over. No lightning may strike during the rests that
# certainly fall inside Stop Time. Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
# A level-100 cast stops time for 201..220 actions (spell.c: 2 * level +
# rnd(20)): the three 50-rest steps after it are all in stopped time, and the
# 80-rest step lets it run out so Stop Time can be cast again.
frozen=$(printf '.%.0s' $(seq 50))
thaw=$(printf '.%.0s' $(seq 80))
steps=""
for i in 1 2 3 4 5; do steps="$steps cstp $frozen $frozen $frozen $thaw"; done
# seed 6: 300 turns in, a storm rages over the town (weather 0x3..)
out=$(./play.sh --seed 6 --wizard --class f --wild 3823 '`' '=t300\n' $steps) || true
[ "$(echo "$out" | grep -c "EVENT: SPELL(29,")" = 5 ] || fail "Stop Time was not cast 5 times"
echo "$out" | grep -q "didn't seem to work" && fail "Stop Time was cast while time was still stopped"
echo "$out" | grep "^POS:" | grep -q "weather=0x3" || fail "no storm at turn 300: pick another seed"
# lightning during a 50-rest step, and during an 80-rest step (time moving)
set -- $(echo "$out" | awk '
  /^>> / { len = length($2) }
  /^EVENT: WILD_WEATHER\(3,[0-9]+,1\)/ { if (len == 50) bad++; else if (len == 80) ok++ }
  END { print bad + 0, ok + 0 }')
bad=$1 ok=$2
[ "$bad" = 0 ] || fail "$bad lightning strike(s) while time was stopped"
echo "storm_time_stop.sh: OK (750 actions in stopped time without lightning, $ok strike(s) while time ran)"
