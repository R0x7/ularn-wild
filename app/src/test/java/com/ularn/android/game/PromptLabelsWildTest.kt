package com.ularn.android.game

import org.junit.Assert.assertEquals
import org.junit.Test

/** The Wild Edition's own prompts, as the game prints them (lines captured with tools/host/play.sh). */
class PromptLabelsWildTest {
    private val esc = '\u001b'
    private fun screen(vararg lines: String) = lines.map { it.padEnd(80) }

    @Test fun perkMenuAboveThePrompt() {
        val lines = screen("LEVEL UP! Choose a perk:", "(a) Bookworm: 1 cast in 4 costs no spell point",
            "(b) Bounty Hunter: town crier bounties pay 50% more", "(c) Night Owl: +2 to all stats at night in town",
            "Which perk? (Esc: decide later)")
        assertEquals(mapOf('a' to "Bookworm", 'b' to "Bounty Hunter", 'c' to "Night Owl"),
            PromptLabels.parseMessages(lines, "abc$esc", 80))
    }

    @Test fun debugMenuWrapsOverTwoLines() {
        val lines = screen("You are now a wizard.",
            "Wild debug: (o)bject here, (m)onster next to you, (g)old, (x)p level, (t)urns, (",
            "h)eal, (d)amage, (f)lags, (w)izard off?")
        assertEquals(mapOf('o' to "Object here", 'm' to "Monster next to you", 'g' to "Gold", 'x' to "Xp level",
            't' to "Turns", 'h' to "Heal", 'd' to "Damage", 'f' to "Flags", 'w' to "Wizard off"),
            PromptLabels.parseMessages(lines, "omgxthdfw", 80))
    }

    @Test fun machines() {
        for (price in listOf("50", "NaN"))
            assertEquals(mapOf('b' to "Buy for $price gold", 'k' to "Kick", 'c' to "Check the coin return", 'i' to "Ignore"),
                PromptLabels.parseMessages(screen("There is a humming vending machine here.",  // wraps at 80 columns
                    *"The machine hums. (b)uy for $price gold, (k)ick it, (c)heck the coin return, or (i)gnore?".chunked(80).toTypedArray()),
                    "bkci$esc", 80))
        assertEquals(mapOf('b' to "Buy", 's' to "Sell", 'i' to "Ignore"),
            PromptLabels.parseMessages(screen("The ATM blinks (5% fee). (b)uy, (s)ell, or (i)gnore?"), "bsi$esc", 80))
        assertEquals(mapOf('h' to "Hat", 'a' to "Armor"),
            PromptLabels.parseMessages(screen("Take off your (h)at or your (a)rmor?"), "ha$esc", 80))
    }

    @Test fun bankWithLarnCoin() {
        val page = screen("LarnCoin @ 100 gp. You hold 0 (0 gp): (b)uy, (c)ash out",
            "Your wish? [(d) deposit, (w) withdraw, (s) sell a stone, or escape]").joinToString("\n")
        assertEquals(mapOf('d' to "Deposit", 'w' to "Withdraw", 's' to "Sell a stone", 'b' to "Buy", 'c' to "Cash out"),
            PromptLabels.parse(page, "dwsbc$esc"))
    }
}
