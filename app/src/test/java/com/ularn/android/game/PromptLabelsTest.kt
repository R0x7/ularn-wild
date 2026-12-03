package com.ularn.android.game

import org.junit.Assert.assertEquals
import org.junit.Test

class PromptLabelsTest {
    private val esc = '\u001b'

    @Test fun optionsInAPrompt() {
        assertEquals(mapOf('t' to "Take", 'o' to "Try to open", 'i' to "Ignore"),
            PromptLabels.parse("Do you (t) take it, (o) try to open it, or (i) ignore it? ", "oti$esc"))
        assertEquals(mapOf('p' to "Pray", 'd' to "Desecrate", 'i' to "Ignore"),
            PromptLabels.parse("Do you (p) pray  (d) desecrate, or (i) ignore it? ", "pdi$esc"))
        assertEquals(mapOf('m' to "Give money", 'j' to "Just pray"),
            PromptLabels.parse("Do you (m) give money or (j) just pray? ", "mj"))
        assertEquals(mapOf('c' to "Check it out", 'i' to "Ignore"),
            PromptLabels.parse("Do you (c) check it out, or (i) ignore it? ", "ci$esc"))
    }

    @Test fun letterInsideTheWord() {
        assertEquals(mapOf('y' to "Yes", 'n' to "No", 's' to "Save"),
            PromptLabels.parse("Do you really want to quit? (y)es, (n)o, (s)ave", "yns$esc"))
    }

    @Test fun onlyWhatThePromptOffers() {
        // Up stairs: (d) and (i) are accepted but not offered.
        assertEquals(mapOf('s' to "Stay here", 'u' to "Go up"),
            PromptLabels.parse("Do you (s) stay here  or  (u) go up?  ", "sudi$esc"))
    }

    @Test fun yesNoWithoutADescription() {
        assertEquals(mapOf('y' to "Yes", 'Y' to "Yes", 'n' to "No", 'N' to "No"),
            PromptLabels.parse("Do you want to pay? ", "yYnN$esc "))
    }

    @Test fun menuLines() {
        val page = listOf(
            "                    Course Name                Time Needed",
            "",
            "                a)  Fighter's Training I        10 mobuls",
            "",
            "                c)  Introduction to Wizardry    10 mobuls",
            "What is your choice [escape to leave] ? ").joinToString("\n") { it.padEnd(80) }
        assertEquals(mapOf('a' to "Fighter's Training I", 'c' to "Introduction to Wizardry"),
            PromptLabels.parse(page, "abcdefgh$esc"))
        assertEquals(mapOf('a' to "Ogre", 'b' to "Wizard"),
            PromptLabels.parse("a) Ogre\n   Exceptional strength, but thick as a brick\nb) Wizard\n", "ab"))
    }

    @Test fun wrappedPrompt() {
        val lines = listOf("Do you (a) attack it with all you have got, (b) back away slowly and quietly, (c",
            ") call for help, or (d) do nothing?").map { it.padEnd(80) }
        assertEquals(mapOf('a' to "Attack it with all you have got", 'b' to "Back away slowly and quietly",
            'c' to "Call for help", 'd' to "Do nothing"), PromptLabels.parseMessages(lines, "abcd$esc", 80))
    }

    @Test fun bankPage() {
        assertEquals(mapOf('d' to "Deposit", 'w' to "Withdraw", 's' to "Sell a stone"),
            PromptLabels.parse("Your wish? [(d) deposit, (w) withdraw, (s) sell a stone, or escape]  ", "dws$esc"))
    }

    @Test fun messagesUseTheLastLine() {
        val lines = listOf(
            "Do you (d) drink it, (t) take it, or (i) ignore it? ignore",
            "Do you (s) stay here  or  (u) go up?  ", "", "")
        // The older prompt's (d) and (i) must not come back as "Drink" / "Ignore".
        assertEquals(mapOf('s' to "Stay here", 'u' to "Go up"), PromptLabels.parseMessages(lines, "sudi$esc", 80))
    }

    @Test fun messagesMenuAboveThePrompt() {
        val lines = listOf("Choose:", "(a) Hardy: more hit points", "(b) Lucky: better finds", "Which one? ")
        assertEquals(mapOf('a' to "Hardy", 'b' to "Lucky"), PromptLabels.parseMessages(lines, "ab$esc", 80))
        // A stale line that explains only some of the letters is ignored.
        assertEquals(mapOf('s' to "s", 'p' to "p", 'm' to "m", 'o' to "o"),
            PromptLabels.parseMessages(listOf("Do you (s) stay here  or  (u) go up?  stay here", "Type of item : "), "spmo$esc", 80))
    }
}
