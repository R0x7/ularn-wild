#!/bin/sh
# Visible gear (wild.c: wild_gear_tile(), tools/tiles/gear.py): the player's
# tile follows the armour worn, and the weapon and shield overlays follow what
# is wielded and worn. Character 1 (class 0, male): body 448 + 11, weapons
# 624 + 12, shield 816 + 1. Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
gear() { ./play.sh --seed 3 --wizard "$@" 2>&1 | grep -o 'gear=[0-9/]*' | tail -1; }
want() { [ "$1" = "$2" ] || { echo "FAIL: $3: got $1, want $2"; exit 1; }; }
# objects 39 = dagger, 26 = leather armor, 32 = shield; slot c is the first free one
want "$(gear)" gear=459/0/0 "nothing worn"
want "$(gear '=o39\n0\n' t w c)" gear=459/641/0 "dagger wielded"
want "$(gear '=o26\n0\n' t W c)" gear=462/0/0 "leather armor worn"
want "$(gear '=o32\n0\n' t W c)" gear=459/0/817 "shield worn"
echo "gear.sh: OK"
