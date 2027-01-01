#!/bin/sh
# Regression: a vending machine's coin return can be checked once
# (wild_vending.c: VEND_COINS). Seed 2's holds 22 gold; seed 3's only lint.
# A second look finds it empty, also after a save and restore.
# Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
HOME_DIR=$(mktemp -d /tmp/ularn_coinret_XXXX)

# object 101 = vending machine, placed under the player
out=$(./play.sh --seed 2 --wizard '=o101\n0\n' c 2>&1) || true
echo "$out" | grep -q "forgot their change: 22 gold" || fail "seed 2's coin return held no change: adjust the seed"
echo "$out" | tail -3 | grep -q "gold=22 " || fail "the change did not reach the purse"

out=$(./play.sh --seed 3 --wizard '=o101\n0\n' c 2>&1) || true
echo "$out" | grep -q "Nothing but lint" || fail "seed 3's coin return was not empty: adjust the seed"
echo "$out" | tail -3 | grep -q "gold=0 " || fail "an empty coin return paid out"

# l h steps off and back on: the second look finds nothing
out=$(./play.sh --seed 2 --wizard '=o101\n0\n' c l h c 2>&1) || true
echo "$out" | grep -q "already emptied it" || fail "the coin return paid twice"
echo "$out" | tail -3 | grep -q "gold=22 " || fail "expected 22 gold after two looks"

# saved after the look; restored on the machine, its prompt is already up
out=$(./play.sh --seed 2 --wizard --home "$HOME_DIR" '=o101\n0\n' c S 2>&1) || true
[ -f "$HOME_DIR/ularn_player.sav" ] || fail "no save file"
out=$(./play.sh --home "$HOME_DIR" c 2>&1) || true
echo "$out" | grep -q "already emptied it" || fail "the checked coin return did not survive a save and restore"

rm -rf "$HOME_DIR"
echo "coin_return.sh: OK"
