#!/usr/bin/env python3
"""Wild Edition "visible gear": generates the player tiles that show what the
character wears and wields. build_sheet.py calls gear_tiles(); nothing here is
hand-drawn per tile, so the 16 characters stay consistent.

For each of the 16 characters (class * 2 + sex, sprites 165.. / 181.. of the
original sheet) it makes:
  BODY_FIRST   + ch * 11 + a   the body; a = 0 no armour, else armour object
                               - OPLATE + 1 (the OSHIELD slot is unused)
  WEAPON_FIRST + ch * 12 + w   overlay: weapon w (object - OSWORDofSLASHING)
                               in that character's hand
  SHIELD_FIRST + ch            overlay: the shield on that character's arm
The ids are mirrored in compat/wild_gear.c.

The original sprites have a weapon (and some a shield) painted in. CHARS says,
per sprite, how to take those out ("erase", "paint"), which pixels are the
painted shield (it becomes that character's shield overlay), where the torso
is (armour recolours it, keeping the shading) and where the hands are.

Run directly to write a preview:  gear.py preview.png
"""
import os, sys
from PIL import Image

BODY_FIRST, WEAPON_FIRST, SHIELD_FIRST = 448, 624, 816
BG = (0x42, 0x6b, 0x6b, 255)
PLAYER_TILES = [165, 181, 166, 182, 167, 183, 168, 184, 169, 185, 170, 186, 171, 187, 172, 188]


def rgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


# ---- weapons: drawn pointing up, held in a hand on the viewer's left (the
# blade's extra column is on the left); mirrored for a right hand. "grip" is
# the row the fist holds; the column is always 2. ----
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

# ---- armour: (name, 5-colour ramp dark..light, pattern) in object order from
# OPLATE; None = the OSHIELD slot. ----
ARMOURS = [
    ("plate mail", ["182030", "485878", "7890b0", "a8c0d8", "e0f0ff"], None),
    ("chain mail", ["282828", "505050", "808080", "a8a8a8", "d0d0d0"], "checker"),
    ("leather", ["2b1608", "5a3210", "8a5420", "b07838", "d09c58"], None),
    ("ring mail", ["30281c", "5a5040", "8a7a60", "b0a080", "d8c8a0"], "checker"),
    ("studded leather", ["2b1608", "5a3210", "8a5420", "b07838", "d09c58"], "studs"),
    ("splint mail", ["282828", "505050", "808080", "a8a8a8", "d0d0d0"], "stripes"),
    ("plate armor", ["30281c", "6a6a72", "9a9aa4", "c8c8d0", "f4f4f8"], "trim"),
    ("stainless plate", ["404858", "8090a0", "b8c8d0", "e0ecf0", "ffffff"], "shine"),
    None,
    ("elven chain", ["103018", "206038", "40a060", "80d090", "c8f8d0"], "checker"),
]

SKIN = ["ffb691", "e5a282", "ca8f72", "ffd3af", "f79f89", "d98e68", "a5765e"]
WHITE = ["f0f0f0", "e0e0e0", "b0b0b0", "d0d0d0", "ffffff"]

# Per sprite:
#   erase: (x0, y0, x1, y1, colours or None) -> background
#   paint: (x0, y0, x1, y1, colour)
#   shield_cut: (x0, y0, x1, y1, colours or None): the painted shield, moved
#               to the shield overlay; shield: centre of the generic one instead
#   torso: rects armour recolours; torso_skip: colours inside them left alone
#   weapon: (column, grip row, "L" | "R" hand side, optional "ul" = slanted
#           up-left like the wizard's staff)
STEEL165 = ["67dff7", "6f6fa7", "000f6f", "afafd3", "cfcfcf", "ffffff"]
DWARF = dict(
    erase=[(0, 0, 10, 10, None), (3, 11, 4, 14, None), (2, 15, 3, 15, None)],
    paint=[(2, 16, 3, 16, "0000c0"), (2, 17, 2, 17, "0000c0"),
           # the arm and cape that were behind the shield
           (25, 14, 26, 14, "0000ff"), (24, 15, 27, 15, "0000c0"), (24, 16, 27, 16, "0000c0"),
           (23, 17, 27, 17, "0000a0"), (23, 18, 26, 18, "000080"), (23, 19, 25, 19, "e5a282"),
           (23, 20, 26, 20, "c00000"), (23, 21, 27, 21, "c00000"), (23, 22, 28, 22, "c00000"),
           (23, 23, 29, 23, "a00000"), (24, 24, 30, 24, "c00000"), (24, 25, 30, 25, "c00000"),
           (25, 26, 29, 26, "a00000")],
    shield_cut=[(25, 14, 29, 14, None), (24, 15, 30, 16, None), (23, 17, 31, 23, None),
                (24, 24, 30, 25, None), (25, 26, 29, 26, None)],
    torso=[(7, 12, 12, 24), (20, 12, 22, 24), (13, 20, 19, 24)],
    torso_skip=["f2c44d", "c0a040", "aa8834", "807020"],
    weapon=(3, 16, "L"))
CHARS = {
    165: dict(
        erase=[(9, 18, 14, 28, STEEL165)],
        paint=[(12, 23, 12, 24, "975f00"), (12, 25, 12, 25, "2f0f07"), (13, 26, 13, 28, "2f0f07"),
               (14, 27, 14, 28, "5f3b0f")],
        torso=[(12, 11, 19, 21)], weapon=(8, 17, "L"), shield=(22, 16)),
    166: dict(
        erase=[(20, 12, 31, 22, ["808080", "c0c0c0", "ffffff"])],
        torso=[(13, 6, 17, 11), (12, 14, 19, 21)], weapon=(24, 16, "R"), shield=(9, 16)),
    167: dict(
        erase=[(1, 17, 5, 25, ["e8f7f7", "9fcfac"])],
        shield_cut=[(22, 10, 25, 17, ["c72919"])],
        torso=[(11, 9, 19, 18)], weapon=(4, 16, "L")),
    168: dict(
        erase=[(0, 0, 31, 31, ["c09000", "604800", "476c6c"]), (23, 16, 30, 26, ["e0e0e0", "a0a0a0", "909090"]),
               (23, 15, 25, 15, None), (23, 16, 23, 16, None)],
        torso=[(11, 7, 19, 19), (9, 7, 10, 9)], weapon=(5, 17, "L"), shield=(24, 14)),
    169: dict(
        erase=[(7, 11, 11, 13, None)],
        torso=[(19, 9, 23, 13), (14, 14, 25, 20)], weapon=(11, 12, "L"), shield=(26, 9)),
    170: dict(
        erase=[(3, 11, 11, 21, ["476c6c"]), (22, 16, 30, 30, ["b0b0b0", "e0e0e0"]),
               (21, 15, 23, 15, None), (21, 16, 22, 16, None), (20, 17, 21, 17, None)],
        paint=[(9, 12, 9, 13, "ffd3af"), (10, 12, 10, 13, "ffb691"), (10, 14, 10, 15, "e5a282"),
               (10, 16, 10, 16, "ca8f72")],
        shield_cut=[(3, 11, 10, 21, ["0000ff", "0000c0", "0000a0", "aa8834", "c0a040", "f2c44d"])],
        torso=[(11, 11, 18, 22)], weapon=(21, 16, "R")),
    171: DWARF,
    172: dict(
        erase=[(10, 17, 15, 28, ["67dff7", "6f6fa7", "000f6f", "afafd3", "cfcfcf", "ffffff"])],
        paint=[(13, 22, 13, 23, "eba377"), (14, 25, 14, 26, "2f0f07"), (15, 26, 15, 26, "2f0f07"),
               (14, 27, 15, 27, "2f0f07")],
        torso=[(13, 11, 19, 19)], weapon=(8, 17, "L"), shield=(23, 15)),
    181: dict(torso=[(12, 9, 20, 15)], weapon=(10, 16, "L"), shield=(24, 13)),
    182: dict(
        erase=[(0, 12, 6, 16, ["a02800", "601800", "e03800"])],
        paint=[],
        recolour=[(7, 17, 20, 26, ["a02800", "601800", "e03800"], "a0a0a0")],
        torso=[(9, 12, 13, 17), (8, 18, 19, 27)], torso_skip=SKIN,
        weapon=(11, 18, "L", "ul"), shield=(24, 15)),
    183: dict(
        shield_cut=[(23, 7, 31, 19, ["401000", "300c00", "802000"])],
        torso=[(11, 13, 21, 22)], torso_skip=SKIN + ["a00000", "802000", "600000", "800000"],
        weapon=(6, 20, "L")),
    184: dict(
        erase=[(3, 12, 3, 13, None), (1, 16, 4, 16, None), (3, 17, 3, 30, ["eeb1d7"])],
        shield_cut=[(16, 11, 24, 25, ["0000c6", "0000ff", "000084", "00e400", "108400"])],
        fill=[(16, 11, 18, 21, "837e6c"), (16, 22, 18, 25, "0c2431"), (19, 11, 21, 25, "063146"),
              (22, 11, 24, 25, "0c2431")],
        torso=[(11, 10, 18, 21)], weapon=(3, 15, "L")),
    185: dict(
        erase=[(5, 9, 8, 15, ["e0e0e0", "ffffff", "60c0c0"])],
        torso=[(12, 10, 21, 21)], torso_skip=SKIN + WHITE, weapon=(6, 14, "L"), shield=(24, 15)),
    186: dict(
        erase=[(23, 16, 30, 29, ["b099a8"])],
        shield_cut=[(6, 8, 7, 8, None), (5, 9, 9, 9, None), (4, 10, 10, 10, None), (4, 11, 11, 11, None),
                    (3, 12, 11, 16, None), (4, 17, 10, 18, None), (5, 19, 10, 19, None), (5, 20, 9, 20, None),
                    (6, 21, 8, 21, None), (7, 22, 7, 22, None)],
        paint=[(9, 10, 9, 10, "837e6c"), (10, 10, 10, 10, "b099a8"),
               (9, 11, 9, 16, "525252"), (10, 11, 10, 16, "837e6c"), (11, 11, 11, 15, "b099a8"),
               (11, 16, 11, 16, "837e6c"), (10, 17, 10, 18, "eedc37")],
        torso=[(12, 9, 20, 20)], weapon=(26, 15, "R")),
    188: dict(
        erase=[(8, 17, 16, 29, ["ffffff", "f2c44d", "c0a040", "fcfc99", "cfcfcf", "6f6fa7"])],
        paint=[(11, 19, 11, 19, "cb833b"), (12, 20, 12, 22, "cb833b"), (13, 22, 13, 22, "fbcbb3"),
               (12, 23, 13, 23, "fbcbb3"), (12, 24, 12, 24, "cb833b"), (13, 24, 13, 24, "fbcbb3"),
               (14, 24, 14, 24, "cb833b"), (13, 25, 13, 25, "fbcbb3"), (14, 25, 14, 26, "cb833b"),
               (14, 27, 14, 27, "5f3b0f")],
        torso=[(11, 8, 21, 16)], weapon=(7, 17, "L"), shield=(24, 15)),
}
CHARS[187] = DWARF


def cells(rects):
    for r in rects:
        for y in range(r[1], r[3] + 1):
            for x in range(r[0], r[2] + 1):
                yield x, y, r


def lum(p):
    return (p[0] * 3 + p[1] * 6 + p[2]) // 10


def make_body(src, d):
    """-> (bare body, painted-shield overlay or None)"""
    body = src.copy()
    px = body.load()
    shield = None
    if "shield_cut" in d:
        shield = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        sp = shield.load()
        for x, y, r in cells(d["shield_cut"]):
            if px[x, y] != BG and (r[4] is None or px[x, y] in [rgb(h) for h in r[4]]):
                sp[x, y] = px[x, y]
                px[x, y] = BG
    for x, y, r in cells(d.get("erase", [])):
        if r[4] is None or px[x, y] in [rgb(h) for h in r[4]]:
            px[x, y] = BG
    for x, y, r in cells(d.get("recolour", [])):
        if px[x, y] in [rgb(h) for h in r[4]]:
            px[x, y] = rgb(r[5])
    for x, y, r in cells(d.get("fill", [])):   # only where the cut left a hole
        if px[x, y] == BG and shield is not None and shield.getpixel((x, y))[3]:
            px[x, y] = rgb(r[4])
    for x, y, r in cells(d.get("paint", [])):
        px[x, y] = rgb(r[4])
    return body, shield


def torso_cells(body, d):
    skip = [rgb(h) for h in d.get("torso_skip", [])]
    px = body.load()
    return sorted({(x, y) for x, y, _ in cells(d["torso"]) if px[x, y] != BG and px[x, y] not in skip})


def armoured(body, d, armour):
    _, ramp, pattern = armour
    ramp = [rgb(h) for h in ramp]
    out = body.copy()
    px = out.load()
    mask = torso_cells(body, d)
    ls = [lum(px[c]) for c in mask if px[c][:3] != (0, 0, 0)]
    lo, hi = min(ls), max(ls) + 1
    inside = set(mask)
    for x, y in mask:
        if px[x, y][:3] == (0, 0, 0):
            continue                      # outlines and shadow stay black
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
        if pattern == "trim" and (x, y - 1) not in inside:
            col = rgb("f2c44d")
        px[x, y] = col
    return out


def weapon_overlay(body, d, weapon):
    _, rows, grip = weapon
    gx, gy, side = d["weapon"][:3]
    slant = len(d["weapon"]) > 3
    out = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    op, bp = out.load(), body.load()
    for r, row in enumerate(rows):
        for c, ch in enumerate(row):
            if ch == ".":
                continue
            dx = (c - 2) * (1 if side == "L" else -1)
            x, y = gx + dx + ((r - grip) if slant else 0), gy + r - grip
            if not (0 <= x < 32 and 0 <= y < 32):
                continue
            if abs(r - grip) <= 1 and bp[x, y] != BG:
                continue                  # the fist stays in front of the grip
            op[x, y] = rgb(WPAL[ch])
    return out


def shield_overlay(d, cut):
    if cut is not None:
        return cut
    out = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    op = out.load()
    cx, cy = d["shield"]
    for r, row in enumerate(SHIELD):
        for c, ch in enumerate(row):
            x, y = cx - 4 + c, cy - 5 + r
            if ch != "." and 0 <= x < 32 and 0 <= y < 32:
                op[x, y] = rgb(SPAL[ch])
    return out


def gear_tiles(base):
    """base: the original sheet (RGBA). -> {tile id: 32x32 image}"""
    tiles = {}
    for ch, tid in enumerate(PLAYER_TILES):
        d = CHARS[tid]
        src = base.crop(((tid % 16) * 32, (tid // 16) * 32, (tid % 16) * 32 + 32, (tid // 16) * 32 + 32))
        body, cut = make_body(src, d)
        for a in range(11):
            arm = ARMOURS[a - 1] if a else None
            tiles[BODY_FIRST + ch * 11 + a] = armoured(body, d, arm) if arm else body
        for w, weapon in enumerate(WEAPONS):
            tiles[WEAPON_FIRST + ch * 12 + w] = weapon_overlay(body, d, weapon)
        tiles[SHIELD_FIRST + ch] = shield_overlay(d, cut)
    return tiles


def preview(path, zoom=4):
    """One row per character: original, bare, then each armour with a
    different weapon and (every other one) the shield."""
    here = os.path.dirname(os.path.abspath(__file__))
    t = gear_tiles(Image.open(os.path.join(here, "base_sheet.png")).convert("RGBA"))
    base = Image.open(os.path.join(here, "base_sheet.png")).convert("RGBA")
    cols = 14
    out = Image.new("RGBA", (cols * 34, 16 * 34), (30, 30, 30, 255))
    for ch, tid in enumerate(PLAYER_TILES):
        row = [base.crop(((tid % 16) * 32, (tid // 16) * 32, (tid % 16) * 32 + 32, (tid // 16) * 32 + 32)),
               t[BODY_FIRST + ch * 11]]
        for w in range(12):
            a = [0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 0, 3][w]
            im = t[BODY_FIRST + ch * 11 + a].copy()
            if w % 2 == 0:
                im.alpha_composite(t[SHIELD_FIRST + ch])
            im.alpha_composite(t[WEAPON_FIRST + ch * 12 + w])
            row.append(im)
        for i, im in enumerate(row):
            out.paste(im, (i * 34 + 1, ch * 34 + 1))
    out.resize((out.width * zoom, out.height * zoom), Image.NEAREST).convert("RGB").save(path)


if __name__ == "__main__":
    preview(sys.argv[1])
