# Host test harness

Plays the real game (upstream core + the Android front end) on Linux, no
Android SDK needed, driven by a key script. Built for the Wild Edition work
(docs/WILD_EDITION_PLAN.md) but useful for any change to the C side.

```
tools/host/check.sh                 # gcc syntax check of every game source, Android flags
tools/host/build.sh                 # builds tools/host/out/ularn_host
tools/host/play.sh [opts] STEP...   # runs a game, feeding STEPs; prints state after each
tools/host/smoke.sh                 # regression: new game, walk, dungeon, save, restore
tools/host/second_wind.sh           # regression: the Second Wind perk works once per level
tools/host/treasure_map.sh          # regression: bottles hold treasure maps below ground only
tools/host/annihilation.sh          # regression: a scroll of annihilation's victims count as kills
tools/host/pet_growth.sh            # regression: a pet grows after 5 kills of its own, and a save keeps that
tools/host/pet_fetch.sh             # regression: a pet at your side now and then brings you gold, and only with pets on
tools/host/pet_sniff.sh             # regression: a pet at your side sniffs out hidden traps near it, never the one you stand on, nor while you are blind
tools/host/pet_panel.sh             # regression: the pet status the side panel shows, with you and left behind
tools/host/bounty_panel.sh          # regression: the bounty poster the side panel shows, posted, claimed and paid
tools/host/airdrop.sh               # regression: a LarnCoin holder now and then gets an airdrop of 10% more coins, and only a holder
tools/host/coin_panel.sh            # regression: the LarnCoin the side panel shows, right after buying and selling
tools/host/wild_monsters.sh         # regression: a genocided species is never replaced by a Wild monster
tools/host/cartographer.sh          # regression: the Cartographer perk puts a new level's stairs on the map
tools/host/died_event.sh            # regression: DIED reaches the app only when the game is over (not a revive, save or quit)
tools/host/rainbow.sh           # regression: rain clearing over the town by day leaves a pot of gold on the map (not when blind)
tools/host/lightning_hold.sh        # regression: storm lightning leaves the player's hold monster spell alone
tools/host/bounty_hunter.sh         # regression: the Bounty Hunter perk pays bounties 50% more, and only with the board on
tools/host/used_up_wield.sh         # regression: a wielded item that is eaten or hatches leaves nothing in hand
tools/host/worn_hat_wield.sh        # regression: the hat on your head can't be wielded as well
tools/host/golden_fish.sh           # regression: a golden fish is let go for +1 to one ability, nothing carried
tools/host/wishing_coins.sh         # regression: a purse of wishing coins from a fountain goes straight into your gold
tools/host/scroll_case.sh           # regression: a sealed scroll case from a fountain lands a scroll in the pack
tools/host/roomba_trap.sh           # regression: a roomba that falls into a pit leaves what it ate behind
tools/host/gear.sh                  # regression: the player's tile and overlays follow the armour, weapon and shield in use
tools/host/troll_blood.sh           # regression: the Troll Blood perk gives back 1 HP every 10 turns, and only with perks on
tools/host/mana_spring.sh           # regression: the Mana Spring perk gives back 1 spell point every 15 turns, and only with perks on
tools/host/tax_audit.sh             # regression: the tax auditor garnishes no more than the tax bill
tools/host/glitched_vending.sh      # regression: during a glitch each vending machine vends once for free, and remembers it across a save
tools/host/stuck_snack.sh           # regression: a snagged vending snack comes loose with a kick or the next purchase, and survives a save
tools/host/coin_return.sh           # regression: a vending machine's coin return pays out once, and stays empty after a save
tools/host/full_moon.sh            # regression: every 8th night is a full moon, and a pack hunts you at its midnight in town
tools/host/hasted_turns.sh          # regression: "every N turns" Wild effects (pet healing, marching lemmings, the null pointer) happen once per game turn while hasted
tools/host/pet_haste.sh             # regression: a pet bites (and is bitten) once per game turn while hasted
tools/host/time_stop.sh             # regression: the Wild countdowns (egg, glitch, LarnCoin price) stand still while time is stopped
tools/host/storm_time_stop.sh       # regression: storm lightning, lemming migrations and shooting stars roll once per game turn (none in stopped time)
tools/host/coin_haste.sh            # regression: the LarnCoin market and the tax auditor roll once per game turn, also while hasted
tools/host/edge_gold.sh             # regression: gold dropped at the map's edge (the town's top row) stays on the map
tools/host/sanitize.sh              # regression: smoke.sh, wild_monsters.sh and edge_gold.sh run clean under ASan and UBSan (no pack reads outside iven[])
```

`play.sh --help` lists the options. The essentials:

* `--wizard` sends `-` + the wizard password first, so the debug keys work:
  * `=` (Wild Edition, wizard only) opens a debug menu: **(o)** place any
    object by id *under you* (then the game asks to take it), **(m)** create a
    monster by id next to you, **(g)** +1000 gold, **(x)** gain a level,
    **(t)** run N `wild_turn()` ticks without moving, **(h)** heal,
    **(d)** take N damage (a blow through `losehp()`, so it can kill),
    **(f)** print the Wild attribute values, **(w)** stop being a wizard
    (a wizard sees every new level whole; the menu is gone after this).
  * `+` is upstream's create item (places it next to you), `_` max XP,
    `` ` `` debug mode.
* `--seed N` makes the run reproducible (`ULARN_SEED`).
* `--wild MASK` sets the feature mask (`ULARN_WILD`, default 4095 = all);
  `--wild 0` is the vanilla game.
* `--quiet` prints only changed messages, text pages and events.
* `--home DIR` reuses a HOME so you can save (`S`) in one run and restore in
  the next (`play.sh --home DIR ...`; add `-- -r` for the checkpoint).
* Steps: raw keys; `\n` enter, `\e` escape, `\s` space, `{N:keys}` repeats.
  Driver commands: `!map` (level overview; `!items` is the same without
  monsters and you, so what lies under them shows), `!inv` (inventory as the
  side panel sees it), `!tiles` (tile ids around the player).

Object and monster ids are the enum positions in `itm.h` / `monster.h`;
`tools/host/ids.py` prints them.

Each run uses a fresh temp HOME and work dir (kept with `--keep` or after a
crash; `ularn.log` there has the game's stdout/stderr). Exit code 1 if the
game crashed.
