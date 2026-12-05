#!/bin/sh
# Regression: the tax auditor garnishes 10% of the carried gold, but never
# more than the tax bill, and the gold it takes is what the bill goes down by.
# The bill comes from the winners' scoreboard, so the run starts with a board
# on which this user won and owes 5 gp. With 1000 gold the auditor (monster
# 59) once took 100 gp for a 5 gp bill; it must take 5 and then leave.
# Exit code != 0 on failure.
set -e
cd "$(dirname "$0")"
sh build.sh >/dev/null
fail() { echo "$out"; echo "FAIL: $1"; exit 1; }

board=$(mktemp)
trap 'rm -f "$board"' EXIT
# The layout of scores.c's header, score_type and win_score_type, as the host
# compiler lays them out (ctypes follows the same C alignment rules).
python3 - "$board" <<'EOF'
import ctypes as C, os, sys
class Header(C.Structure):
    _fields_ = [("id", C.c_char * 4), ("format", C.c_int)]
class Score(C.Structure):
    _fields_ = [("score", C.c_long), ("suid", C.c_int), ("reason", C.c_int),
                ("what", C.c_short), ("level", C.c_short), ("hardlev", C.c_short),
                ("order", C.c_short), ("who", C.c_char * 41), ("cls", C.c_char * 20),
                ("sciv", C.c_short * 2 * 26)]
class Win(C.Structure):
    _fields_ = [("score", C.c_long), ("timeused", C.c_short), ("taxes", C.c_long),
                ("suid", C.c_int), ("hardlev", C.c_short), ("order", C.c_short),
                ("who", C.c_char * 41), ("cls", C.c_char * 20)]
scores, wins = (Score * 25)(), (Win * 25)()
wins[0] = Win(score=1, timeused=1, taxes=5, suid=os.getuid(), who=b"Tester", cls=b"Ogre")
with open(sys.argv[1], "wb") as f:
    f.write(bytes(Header(b"ulsb", 1)) + bytes(scores) + bytes(wins))
EOF

out=$(./play.sh --seed 1 --scores "$board" --wizard '=g' '=m59\n' '{40:.}') || true
echo "$out" | grep -q "garnishes" || fail "the auditor never garnished: pick another seed"
echo "$out" | grep -q "garnishes 5 gp" || fail "the auditor should take the 5 gp owed, not 10% of 1000"
echo "$out" | grep -q "stamps your file PAID" || fail "the auditor should leave once the 5 gp are paid"
echo "$out" | grep '^POS:' | tail -1 | grep -q "gold=995 " || fail "1000 gold less the 5 gp owed should leave 995"
echo "tax_audit.sh: OK"
