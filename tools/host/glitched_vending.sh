#!/bin/sh
# Regression: while reality is glitched (a scroll of segfault), a vending
# machine's price reads NaN for one purchase: it vends for free with no gold,
# then charges 50 gold again (wild_vending.c: VEND_GLITCHED). The machine
# remembers this across a save and restore. Without a glitch the price is 50.
# Seed 1's free purchase doesn't snag; perks are off and three levels gained
# so the null pointer can't kill (or a perk prompt stall) the run. Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
GO='--seed 1 --wizard --wild 3839 =x =x =x'
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
HOME_DIR=$(mktemp -d /tmp/ularn_glitchvend_XXXX)
takes() { echo "$out" | grep -c "EVENT: TAKE(" || true; }

# no glitch, no gold: no sale
out=$(./play.sh $GO '=o101\n0\n' b 2>&1) || true
echo "$out" | grep -q "(b)uy for 50 gold" || fail "the unglitched prompt does not say 50 gold"
echo "$out" | grep -q "You don't have 50 gold" || fail "an unglitched machine sold without gold"

# object 55 arg 24 = a scroll of segfault, read at once; then a machine (101)
out=$(./play.sh $GO '=o55\n24\n' r '=o101\n0\n' b 2>&1) || true
echo "$out" | grep -q "(b)uy for NaN gold" || fail "the glitched prompt does not say NaN"
echo "$out" | grep -q "fall for that twice" || fail "the glitched purchase was not free"
[ "$(takes)" = 1 ] || fail "expected 1 free item, got $(takes)"

# saved after the freebie; restored, the same machine wants 50 gold again
out=$(./play.sh $GO --home "$HOME_DIR" '=o55\n24\n' r '=o101\n0\n' b S 2>&1) || true
[ -f "$HOME_DIR/ularn_player.sav" ] || fail "no save file"
out=$(./play.sh --home "$HOME_DIR" l h b 2>&1) || true
echo "$out" | grep -q "(b)uy for 50 gold" || fail "the machine gave a second freebie after a restore"
echo "$out" | grep -q "You don't have 50 gold" || fail "the second purchase was free"

# with the glitch feature off there is no segfault: the price stays 50
out=$(./play.sh --seed 1 --wizard --wild 3807 '=x' '=x' '=x' '=o55\n24\n' r '=o101\n0\n' b 2>&1) || true
echo "$out" | grep -q "fall for that twice" \
  && fail "a machine vended for free with no glitch"

rm -rf "$HOME_DIR"
echo "glitched_vending.sh: OK"
