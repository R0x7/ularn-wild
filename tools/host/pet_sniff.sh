#!/bin/sh
# Regression: a pet at your side sniffs out hidden traps near it
# (wild_pets.c: pet_sniff()), but never the one you stand on (a found trap
# always goes off, and lookforobject() runs after wild_turn()). An egg is
# hatched in town, a hidden dart trap (OIVDARTRAP 88) is placed under you:
# 40 turns standing on it find nothing; one step off and 40 more turns must
# turn it into a dart trap (ODARTRAP 89) on the map. With the pets feature
# off, or while you are blind, nobody sniffs. Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
steps="'=o111\n0\nt' '=t300\n' '.' 'l' '=o88\n0\n' '=t40\n' '!items' 'h' '=t40\n'"

out=$(eval ./play.sh --seed 9 --wizard --class f --wild 3567 "$steps") || true
echo "$out" | grep -q "EVENT: WILD_PET(0," || fail "the egg did not hatch"
echo "$out" | grep -q "hit by a dart" && fail "the dart trap went off: adjust the seed"
before=$(echo "$out" | sed '/^>> h$/q')
echo "$before" | grep -q "EVENT: WILD_PET(6," && fail "sniffed out the trap you stand on"
echo "$out" | grep -q "EVENT: WILD_PET(6,[0-9]*,89)" || fail "the pet never sniffed out the dart trap"
echo "$out" | grep -q "sniffs at the floor and growls: a dart trap!" || fail "a sniff without its message"

# blind (a potion of blindness, OPOTION 56 arg 13, drunk off the trap): no sniff
out=$(eval ./play.sh --seed 9 --wizard --class f --wild 3567 "'=o111\n0\nt' '=t300\n' '.' 'l' '=o88\n0\n' 'h' '=o56\n13\nt' 'qc' '=t40\n'") || true
echo "$out" | grep -q "You can't see anything" || fail "the blindness potion was not drunk"
echo "$out" | grep -q "sniffs at" && fail "a sniff while you are blind"

# pets off (3567 without bit 7): no sniff
out=$(eval ./play.sh --seed 9 --wizard --class f --wild 3439 "$steps") || true
echo "$out" | grep -q "sniffs at" && fail "a sniff with the pets feature off"
echo "pet_sniff.sh: OK"
