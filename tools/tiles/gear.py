#!/usr/bin/env python3
"""Wild Edition "visible gear": generates the player tiles that show what the
character wears and wields. build_sheet.py calls gear_tiles().

Every class uses one base body per sex: the original barbarian sprites (172
female, 188 male), the only ones that stand square with the arms clear of the
torso and the legs apart, with the painted sword taken out. On it:
  BODY_FIRST   + sex * 11 + a   the body; a = 0 no armour, else armour object
                                - OPLATE + 1 (the OSHIELD slot is unused)
  WEAPON_FIRST + sex * 12 + w   overlay: weapon w (object - OSWORDofSLASHING)
  SHIELD_FIRST + sex            overlay: the shield
The ids are mirrored in compat/wild.c.

Armour recolours the body parts it covers (PARTS per sprite), keeping the
shading: leather covers the torso, chain adds the arms, plate goes to the
boots.

Run directly to write a preview:  gear.py preview.png
"""
import os, sys
from PIL import Image

BODY_FIRST, WEAPON_FIRST, SHIELD_FIRST = 448, 470, 494
BG = (0x42, 0x6b, 0x6b, 255)
PLAYER_TILES = [172, 188]   # by sex


def rgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


# ---- weapons: drawn pointing up, held in the hand on the viewer's left.
# "grip" is the row the fist holds; the column is always 2. ----
WPAL = {"W": "ffffff", "S": "d0d0d0", "G": "909090", "D": "606060", "B": "804000", "b": "603000",
        "Y": "f2c44d", "y": "c0a040", "R": "c00000", "C": "67dff7", "P": "8f8fd7", "p": "53538f",
        "N": "000f6f", "g": "9fcfac", "E": "e8f7f7", "K": "202020"}
WEAPONS = [  # in object order from OSWORDofSLASHING
    ("slashing", ["..E.."] + [".Eg.."] * 9 + ["YYYY.", "..y..", "..Y.."], 11),
    ("hammer", ["SSSSS", "WYYYG", "WYYYG", "SSSSS"] + ["..B.."] * 8, 9),
    ("sword", ["..W.."] + [".WS.."] * 7 + ["YYYY.", "..B..", "..y.."], 9),
    ("2sword", ["..W.."] + [".WSG."] * 11 + ["YYYYY", "..B..", "..B..", "..Y.."], 13),
    ("spear", ["..W..", ".WSS.", ".WSS.", "..S.."] + ["..B.."] * 12, 12),
    ("dagger", ["..W..", "..S..", ".WS..", ".WS..", ".YYY.", "..B.."], 5),
    ("battleaxe", ["WSbSW", "WSBSW", "WSBSW", ".SbS."] + ["..B.."] * 9, 10),
    ("longsword", ["..W.."] + [".WS.."] * 10 + ["CCCC.", "..B..", "..C.."], 12),
    ("flail", ["GWG..", "WSG..", "GGG..", ".D...", "..D.."] + ["..B.."] * 7, 9),
    ("lance", ["..W..", "..W..", "..S..", "..S.."] + ["..S..", "..R.."] * 5 + [".SSS.", "SSSSS", "..B..", "..B.."], 16),
    ("vorpal", ["..W..", ".WC..", ".WC..", "WCC..", "WC...", "WC...", "WCC..", ".WC..", ".WC..", ".PPP.", "..N..", "..P.."], 10),
    ("slayer", ["..P.."] + [".Pp.."] * 10 + ["RRRR.", "..K..", "..R.."], 12),
]

SPAL = {"G": "606060", "S": "d0d0d0", "W": "ffffff", "R": "c00000", "r": "800000", "Y": "f2c44d"}
SHIELD = [".GGGGGGG.",
          "GWSSYSSSG",
          "GSRRYRRSG",
          "GSRRYRrSG",
          "GYYYYYYYG",
          "GSRRYRrSG",
          "GSRRYrrSG",
          ".GSRYrSG.",
          "..GSYSG..",
          "...GGG..."]

# ---- armour: (name, 5-colour ramp dark..light, pattern, parts covered) in
# object order from OPLATE; None = the OSHIELD slot. ----
T, A, L, B = "torso", "arms", "legs", "boots"
STEEL = ["282828", "505050", "808080", "a8a8a8", "d0d0d0"]
HIDE = ["2b1608", "5a3210", "8a5420", "b07838", "d09c58"]
ARMOURS = [
    ("plate mail", ["182030", "485878", "7890b0", "a8c0d8", "e0f0ff"], None, [T, A, L]),
    ("chain mail", STEEL, "checker", [T, A]),
    ("leather", HIDE, None, [T]),
    ("ring mail", ["30281c", "5a5040", "8a7a60", "b0a080", "d8c8a0"], "checker", [T]),
    ("studded leather", HIDE, "studs", [T]),
    ("splint mail", STEEL, "stripes", [T, A, L]),
    ("plate armor", ["30281c", "6a6a72", "9a9aa4", "c8c8d0", "f4f4f8"], "trim", [T, A, L, B]),
    ("stainless plate", ["404858", "8090a0", "b8c8d0", "e0ecf0", "ffffff"], "shine", [T, A, L, B]),
    None,
    ("elven chain", ["103018", "206038", "40a060", "80d090", "c8f8d0"], "checker", [T, A]),
]

# Per sprite:
#   erase: (x0, y0, x1, y1, colours) -> background (the painted sword)
#   paint: (x0, y0, x1, y1, colour): the leg that was behind it
#   parts: rects of each body part armour can cover
#   weapon: (column, grip row); shield: centre
SWORD = ["67dff7", "6f6fa7", "000f6f", "afafd3", "cfcfcf", "ffffff", "f2c44d", "c0a040", "fcfc99"]
CHARS = {
    172: dict(
        erase=[(10, 17, 15, 28, SWORD)],
        paint=[(13, 22, 13, 23, "eba377"), (14, 25, 14, 26, "2f0f07"), (15, 26, 15, 26, "2f0f07"),
               (14, 27, 15, 27, "2f0f07")],
        parts={T: [(13, 11, 19, 18)], A: [(9, 11, 11, 16), (21, 11, 23, 16)],
               L: [(13, 19, 20, 23)], B: [(11, 24, 21, 30)]},
        weapon=(8, 17), shield=(23, 15)),
    188: dict(
        erase=[(8, 17, 16, 29, SWORD)],
        paint=[(9, 17, 9, 17, "eba377"), (11, 19, 11, 19, "cb833b"), (12, 20, 12, 22, "cb833b"),
               (13, 22, 13, 22, "fbcbb3"), (12, 23, 13, 23, "fbcbb3"), (12, 24, 12, 24, "cb833b"),
               (13, 24, 13, 24, "fbcbb3"), (14, 24, 14, 24, "cb833b"), (13, 25, 13, 25, "fbcbb3"),
               (14, 25, 14, 26, "cb833b"), (14, 27, 14, 27, "5f3b0f")],
        parts={T: [(11, 8, 21, 18)], A: [(8, 9, 10, 16), (22, 9, 24, 16)],
               L: [(11, 19, 21, 25)], B: [(10, 26, 22, 31)]},
        weapon=(7, 17), shield=(24, 15)),
}


def cells(rects):
    for r in rects:
        for y in range(r[1], r[3] + 1):
            for x in range(r[0], r[2] + 1):
                yield x, y, r


def lum(p):
    return (p[0] * 3 + p[1] * 6 + p[2]) // 10


def make_body(src, d):
    body = src.copy()
    px = body.load()
    for x, y, r in cells(d["erase"]):
        if px[x, y] in [rgb(h) for h in r[4]]:
            px[x, y] = BG
    for x, y, r in cells(d["paint"]):
        px[x, y] = rgb(r[4])
    return body


def armoured(body, d, armour):
    _, ramp, pattern, parts = armour
    ramp = [rgb(h) for h in ramp]
    out = body.copy()
    px = out.load()
    # outlines and shadow stay black
    mask = {(x, y) for part in parts for x, y, _ in cells(d["parts"][part]) if px[x, y] not in (BG, (0, 0, 0, 255))}
    ls = [lum(px[c]) for c in mask]
    lo, hi = min(ls), max(ls) + 1
    for x, y in sorted(mask):
        i = 1 + (lum(px[x, y]) - lo) * 4 // (hi - lo)
        if pattern == "checker" and (x + y) % 2:
            i -= 1
        if pattern == "stripes" and x % 2:
            i -= 1
        if pattern == "shine" and (x + y) % 5 == 0:
            i += 1
        col = ramp[max(0, min(4, i))]
        if pattern == "studs" and x % 3 == 0 and (y + x // 3) % 3 == 0:
            col = rgb("d0d0d0")
        if pattern == "trim" and (x, y - 1) not in mask:
            col = rgb("f2c44d")
        px[x, y] = col
    return out


def weapon_overlay(body, d, weapon):
    _, rows, grip = weapon
    gx, gy = d["weapon"]
    out = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    op, bp = out.load(), body.load()
    for r, row in enumerate(rows):
        for c, ch in enumerate(row):
            x, y = gx + c - 2, gy + r - grip
            if ch == "." or not (0 <= x < 32 and 0 <= y < 32):
                continue
            if abs(r - grip) <= 1 and bp[x, y] != BG:
                continue                  # the fist stays in front of the grip
            op[x, y] = rgb(WPAL[ch])
    return out


def shield_overlay(d):
    out = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    op = out.load()
    cx, cy = d["shield"]
    for r, row in enumerate(SHIELD):
        for c, ch in enumerate(row):
            if ch != ".":
                op[cx - 4 + c, cy - 5 + r] = rgb(SPAL[ch])
    return out


def crop(base, tid):
    return base.crop(((tid % 16) * 32, (tid // 16) * 32, (tid % 16) * 32 + 32, (tid // 16) * 32 + 32))


def gear_tiles(base):
    """base: the original sheet (RGBA). -> {tile id: 32x32 image}"""
    tiles = {}
    for sex, tid in enumerate(PLAYER_TILES):
        d = CHARS[tid]
        body = make_body(crop(base, tid), d)
        for a in range(11):
            arm = ARMOURS[a - 1] if a else None
            tiles[BODY_FIRST + sex * 11 + a] = armoured(body, d, arm) if arm else body
        for w, weapon in enumerate(WEAPONS):
            tiles[WEAPON_FIRST + sex * 12 + w] = weapon_overlay(body, d, weapon)
        tiles[SHIELD_FIRST + sex] = shield_overlay(d)
    return tiles


def preview(path, zoom=6):
    """One row per sex: original, bare, then each armour with a different
    weapon and (every other one) the shield."""
    here = os.path.dirname(os.path.abspath(__file__))
    base = Image.open(os.path.join(here, "base_sheet.png")).convert("RGBA")
    t = gear_tiles(base)
    out = Image.new("RGBA", (14 * 34, 2 * 34), (30, 30, 30, 255))
    for sex, tid in enumerate(PLAYER_TILES):
        row = [crop(base, tid), t[BODY_FIRST + sex * 11]]
        for w in range(12):
            im = t[BODY_FIRST + sex * 11 + [0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 0, 3][w]].copy()
            if w % 2 == 0:
                im.alpha_composite(t[SHIELD_FIRST + sex])
            im.alpha_composite(t[WEAPON_FIRST + sex * 12 + w])
            row.append(im)
        for i, im in enumerate(row):
            out.paste(im, (i * 34 + 1, sex * 34 + 1))
    out.resize((out.width * zoom, out.height * zoom), Image.NEAREST).convert("RGB").save(path)


if __name__ == "__main__":
    preview(sys.argv[1])
