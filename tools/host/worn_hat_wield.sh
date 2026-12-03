#!/bin/sh
# Regression: the hat on your head can't be wielded too (action.c: wield()),
# just like worn armour or a shield. It used to end up "(weapon in hand) (on
# your head)" at once. Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }
# object 106 = traffic cone; slot c is the first free one
out=$(./play.sh --seed 3 --wizard --quiet '=o106\n0\n' t W c w c '!inv') || true
echo "$out" | grep -q "You put the traffic cone on your head" || fail "the cone was not put on"
echo "$out" | grep -q "You can't wield your hat while you're wearing it" || fail "wielding the worn hat was not refused"
echo "$out" | grep '^INV: c) a traffic cone' | grep -q "in hand" && fail "the worn hat was wielded as well"
# the hat that is not on your head can still be wielded
out=$(./play.sh --seed 3 --wizard --quiet '=o106\n0\n' t w c '!inv') || true
echo "$out" | grep '^INV: c) a traffic cone' | grep -q "in hand" || fail "a hat in the pack could not be wielded"
echo "worn_hat_wield.sh: OK"
