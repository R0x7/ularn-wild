# Visible gear

Your character is drawn with what they have equipped: the armor worn recolours
the torso (nine looks, plate mail to elven chain), and the wielded weapon
(twelve) and the shield sit in that character's own hands. Wielding something
that is not a weapon shows nothing. It is always on; there is no setting.

The original 16 character sprites had a weapon, and some a shield, painted in.
Those are taken out, so a character holding nothing has empty hands. The six
characters that had a painted shield get that same shield back when they wear
one.

## How it is made

`tools/tiles/gear.py` generates every tile (ids 448-831) from the original
sprites; `build_sheet.py` runs it. Per character it holds what to erase, where
the torso is and where the hands are; the weapons, the shield and the armor
colours are defined once at the top. To preview all of it:
`python3 tools/tiles/gear.py preview.png`.

`wild.c: wild_gear_tile()` picks the body tile and publishes the two overlay
tiles; `GameView.kt` draws shield, weapon, then hat. Test:
`tools/host/gear.sh`.
