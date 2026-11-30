# Visible gear

Your character is drawn with what they have equipped. The armor worn covers
the body parts it protects (leather the torso, chain mail the arms too, plate
down to the boots; nine looks in all), and the wielded weapon (twelve) and the
shield sit in the character's hands. Wielding something that is not a weapon
shows nothing. It is always on; there is no setting.

Every class is drawn as the same base body, one per sex: the original
barbarian sprites, which stand square with the arms clear of the torso and the
legs apart, with their painted sword taken out. The other original class
sprites are no longer used for the player.

## How it is made

`tools/tiles/gear.py` generates every tile (ids 448-495) from the two base
sprites; `build_sheet.py` runs it. Per sprite it holds where the torso, arms,
legs, boots and hands are; the weapons, the shield and the armor colours and
coverage are defined once at the top. To preview all of it:
`python3 tools/tiles/gear.py preview.png`.

`wild.c: wild_gear_tile()` picks the body tile and publishes the two overlay
tiles; `GameView.kt` draws shield, weapon, then hat. Test:
`tools/host/gear.sh`.
