package com.ularn.android.a11y

import com.ularn.android.a11y.MessageAnnouncer.Companion.addToHistory
import com.ularn.android.a11y.MessageAnnouncer.Companion.newLines
import org.junit.Assert.assertEquals
import org.junit.Test

class MessageHistoryTest {

    private fun log(vararg steps: List<String>): List<String> {
        val log = ArrayDeque<String>()
        var prev = emptyList<String>()
        for (cur in steps) { addToHistory(log, prev, cur); prev = cur }
        return log.toList()
    }

    @Test fun scrollingAddsOnlyNewLines() {
        assertEquals(listOf("a", "b", "c", "d"), log(listOf("a", "b"), listOf("b", "c", "d"), listOf("c", "d")))
    }

    @Test fun grownLineReplacesItself() {
        assertEquals(
            listOf("You hit the bat.  The bat dies.", "x"),
            log(listOf("You hit the bat."), listOf("You hit the bat.  The bat dies."), listOf("You hit the bat.  The bat dies.", "x")),
        )
    }

    @Test fun redrawAfterClearIsNotRepeated() {
        assertEquals(listOf("a", "b"), log(listOf("a", "b"), emptyList(), listOf("a", "b")))
        assertEquals(listOf("a", "b", "c"), log(listOf("a", "b"), emptyList(), listOf("c")))
    }

    @Test fun keepsOnlyTheNewest() {
        val steps = (1..MessageAnnouncer.HISTORY_MAX + 5).map { listOf("m$it") }.toTypedArray()
        val l = log(*steps)
        assertEquals(MessageAnnouncer.HISTORY_MAX, l.size)
        assertEquals("m6", l.first())
        assertEquals("m${MessageAnnouncer.HISTORY_MAX + 5}", l.last())
    }

    @Test fun spokenLinesUnchanged() {
        assertEquals(listOf("The bat dies.", "x"), newLines(listOf("a", "You hit the bat."), listOf("You hit the bat.  The bat dies.", "x")))
        assertEquals(listOf("a"), newLines(emptyList(), listOf("a")))
    }
}
