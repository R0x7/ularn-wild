#!/bin/sh
# Regression: a bought snack can snag on the vending machine's coil
# (wild_vending.c: VEND_STUCK). Nothing lands in the pack; a kick then shakes
# it loose, or the next purchase knocks it down too (two for one), and the
# stuck snack survives a save and restore. Seed 23's first purchase snags.
# Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
HOME_DIR=$(mktemp -d /tmp/ularn_stuck_XXXX)
takes() { echo "$out" | grep -c "EVENT: TAKE(" || true; }

# object 101 = vending machine, placed under the player; l h steps off and on
out=$(./play.sh --seed 23 --wizard '=g' '=o101\n0\n' b 2>&1) || true
echo "$out" | grep -q "snags on the coil" || fail "seed 23's purchase did not snag: adjust the seed"
[ "$(takes)" = 0 ] || fail "a snagged snack landed in the pack"

# a kick shakes it loose: one item, no wobble or topple
out=$(./play.sh --seed 23 --wizard '=g' '=o101\n0\n' b l h k 2>&1) || true
echo "$out" | grep -q "The stuck snack shakes loose!" || fail "the kick did not free the snack"
[ "$(takes)" = 1 ] || fail "expected 1 item from the kick, got $(takes)"

# saved while stuck; restored, the next purchase brings down two
out=$(./play.sh --seed 23 --wizard --home "$HOME_DIR" '=g' '=o101\n0\n' b S 2>&1) || true
[ -f "$HOME_DIR/ularn_player.sav" ] || fail "no save file"
# (restored on the machine, its prompt is already up; the knock-loose line
# scrolls off before the screen is dumped, so count what lands in the pack)
out=$(./play.sh --home "$HOME_DIR" b 2>&1) || true
[ "$(takes)" = 2 ] || fail "the stuck snack did not survive a save and restore: expected 2 items from the purchase, got $(takes)"

rm -rf "$HOME_DIR"
echo "stuck_snack.sh: OK"
