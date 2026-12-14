#!/bin/sh
# Regression: the Wild countdowns stand still while time is stopped, like
# every timer regen() keeps (it returns early under c[TIMESTOP]). A carried
# egg kept incubating, a Glitch Realm kept running out and the LarnCoin price
# kept stepping on each action of a Stop Time spell.
# Debug mode teaches Stop Time; the player carries an egg, reads a scroll of
# segfault, casts it and rests 12 actions: egg, glitch and price must not
# move. Perks are off so no perk prompt eats the keys. Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
out=$(./play.sh --seed 3 --wizard --class f --wild $((4095 & ~256)) --quiet \
  '`' '=o111\n0\nt' '=o55\n24\nr' 'cstp' '=f' '{12:.}' '=f') || true
echo "$out" | grep -q "Reality flickers" || fail "the scroll of segfault was not read"
echo "$out" | grep -q "EVENT: SPELL(29," || fail "Stop Time was not cast"
# "egg N ... price N glitch N" of each (f)lags line
vals=$(echo "$out" | grep '^MSG: wild flags' | sed -n 's/.* egg \([0-9]*\) .* price \([0-9]*\) glitch \([0-9]*\).*/\1 \2 \3/p' | uniq)
[ "$(echo "$vals" | wc -l)" = 1 ] || fail "with time stopped, egg/price/glitch went from $(echo "$vals" | head -1) to $(echo "$vals" | tail -1)"
set -- $vals
[ "$1" -gt 0 ] && [ "$3" -gt 0 ] || fail "no egg or no glitch to watch: $vals"
echo "time_stop.sh: OK (egg $1, price $2, glitch $3 held while time stood still)"
