#!/bin/sh
# Regression: the Bounty Hunter perk (bit 11) makes the town crier's bounties
# pay 50% more, everywhere the reward is shown and in the gold paid, and the
# Gold on the status line shows the payout at once. Fourteen level-ups take
# every perk; seed 5 then posts a gnome (monster 2) at 125 * 1.5 = 187 gold,
# which a scroll of annihilation (object 55, arg 21) claims. With the bounty
# board off the perk is never offered. Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }

out=$(./play.sh --seed 5 --wizard '{14:=x}' '.' '{14:a}' '=m2\n' '=o55\n21\n' 'r' '.') || true
echo "$out" | grep -q "EVENT: WILD_PERK(11,0," || fail "Bounty Hunter was not among the fourteen perks"
echo "$out" | grep -q "WANTED, one gnome. Reward: 187 gold" || fail "the poster should offer 187 gold: pick another seed if it is not a gnome"
echo "$out" | grep '^POS:' | grep -q "bounty=2:187g:claimed1" || fail "the side panel should show the 187 gold reward"
echo "$out" | grep -q "counts out your bounty: 187 gold" || fail "the bounty did not pay 187 gold"
echo "$out" | grep '^POS:' | tail -1 | grep -q "gold=187 " || fail "the status line should show the 187 gold right after the payout"

out=$(./play.sh --seed 3 --wild 2047 --wizard --quiet '{14:=x}' '.' '{14:a}' '.') || true
echo "$out" | grep -q "EVENT: WILD_PERK(11," && fail "Bounty Hunter was offered with the bounty board off"
echo "$out" | grep -q "every perk already" || fail "with the board off, thirteen perks should be all there is"
echo "bounty_hunter.sh: OK"
