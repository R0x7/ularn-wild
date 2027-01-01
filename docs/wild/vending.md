# Vending machines, junk food, the rubber duck and the Roomba

Someone put vending machines in the dungeon: about 40% of levels 1–10 and V1–V3
have one, and there is always one next to the DnD store on the home level.
Step on it (or press the **Vending** context button) to **buy** junk food for
50 gold or **kick** it. A kick may shake something loose, or make the machine
wobble ominously. Kick a wobbling machine again and it falls on you (10–25
damage, "crushed by a vending machine").

You can also **check the coin return**, once per machine: about two in five
hold 6–25 gold of change someone forgot; the rest hold lint. An emptied coin
return stays empty if you leave and come back.

About one purchase in ten snags on the coil and hangs there, just out of
reach. Kick the machine and it shakes loose (that kick never wobbles or
topples it), or buy again: the new snack knocks the stuck one down with it,
two for the price of one. A stuck snack stays stuck if you leave and come back.

While reality is glitched (a scroll of segfault, see [glitch.md](glitch.md)),
a machine's price display reads NaN: the prompt offers to buy for NaN gold,
and that purchase is free, even with an empty purse. Then the machine
reboots and charges 50 gold again; each machine falls for it only once per
game.

Eat junk food with **e**, or when you find it on the floor. **Fizz** hastes you
for 30 turns. **Pizza** heals a quarter of your max HP and sometimes gives +1 CON.
An **energy drink** gives back 8 spell points but leaves you confused for a few
turns. The **rubber duck** is "read" with **r**, or rubbed when you find it. It
identifies every potion and scroll you carry, three times per game.

From level 3 down, a **Roomba** sometimes trundles around eating anything left
on the floor. Kill it and it coughs everything back up; if it blunders into a
pit, trap door, elevator or trap instead, what it ate is left lying next to it.

Turn it all off with Settings → Wild features → *Vending machines, junk food, the rubber duck and the
Roomba* (`WILDF_VENDING`).
