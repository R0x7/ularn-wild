#!/bin/sh
# Regression: LarnCoin news is now and then an airdrop for a holder
# (wild_coin.c: airdrop()): 10% more coins, at least 1, and the price dips.
# Only LarnCoin is on (the price ticks would flood the event ring otherwise).
# 9 coins are bought at an ATM placed under the player, then 3000
# wild_turn() ticks pass: at least one airdrop, and the coins held must be
# 9 plus what the WILD_COIN(4,...) events say. Holding no coins, the same
# ticks bring no airdrop. Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
ticks=$(for i in $(seq 12); do printf '%s ' '=t250\n'; done)

# shellcheck disable=SC2086
out=$(./play.sh --seed 3 --wild 16 --wizard '=g' '=o117\n0\n' 'b' '9\n' 'h' $ticks '=f') || true
echo "$out" | grep -q "You buy 9 LarnCoin" || fail "the ATM did not sell 9 LarnCoin"
n=$(echo "$out" | grep -c "^EVENT: WILD_COIN(4,") || true
[ "$n" -ge 1 ] || fail "no airdrop in 3000 turns: adjust the seed"
sum=$(echo "$out" | sed -n 's/^EVENT: WILD_COIN(4,[0-9]*,\([0-9]*\))$/\1/p' | paste -sd+ | bc)
echo "$out" | grep -q "Airdrop! You receive 1 free" || fail "an airdrop without its message"
[ "$sum" = "$n" ] || fail "$n airdrops sent events worth $sum coins (each should be 1 below 20 held)"
echo "$out" | grep -q "coins $((9 + sum)) price" || fail "9 coins plus $sum airdropped should make $((9 + sum))"

# no coins held: no airdrop
# shellcheck disable=SC2086
out=$(./play.sh --seed 3 --wild 16 --wizard $ticks) || true
echo "$out" | grep -q "Airdrop" && fail "an airdrop with no coins held"
echo "airdrop.sh: OK ($n airdrops)"
