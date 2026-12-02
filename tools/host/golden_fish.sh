#!/bin/sh
# Regression: fishing can, rarely, reel in a golden fish (wild_fishing.c:
# golden_fish()). It is let go at once, so nothing lands in the pack, and the
# angler gains +1 to one ability, shown on the status line straight away.
# One cast at a fresh fountain on seeds found to land one (perks off, so no
# level-up prompt gets in the way). Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
cast() { ./play.sh --seed "$1" --wild 3839 --wizard --class f '=o112\n0\n' 't' '=o9\n0\n' 'f' 2>&1 || true; }
abil() { echo "$out" | grep '^STATUS' | tail -1 | grep -o "$1=[0-9]*" | cut -d= -f2; }

for case in "39 CHA more_charming" "40 DEX nimbler"; do
  set -- $case
  out=$(cast "$1")
  echo "$out" | grep -q "A golden fish flashes on the hook" || fail "seed $1: no golden fish"
  echo "$out" | grep -q "You feel $(echo $3 | tr _ " ")!" || fail "seed $1: no 'You feel $(echo $3 | tr _ " ")!'"
  echo "$out" | grep -q "EVENT: TAKE(" && echo "$out" | grep "EVENT: TAKE(" | grep -qv "TAKE(112," \
    && fail "seed $1: something landed in the pack"
  for a in STR INT WIS CON DEX CHA; do
    want=12; [ "$a" = "$2" ] && want=13
    [ "$(abil $a)" = "$want" ] || fail "seed $1: $a is $(abil $a), expected $want"
  done
done
echo "golden_fish.sh: OK"
