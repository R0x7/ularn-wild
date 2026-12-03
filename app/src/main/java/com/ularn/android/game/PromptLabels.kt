package com.ularn.android.game

/**
 * What the answers of a prompt mean, read from the prompt the game printed:
 * "(t) take it", "(y)es", or a menu line "a)  Fighter's Training I".
 *
 * The result has an entry for every letter worth a button. A letter the
 * prompt accepts but doesn't offer (the other way on the stairs, a course
 * already taken) has none.
 */
object PromptLabels {
    // The phrase after "(x)" runs to the next option or punctuation.
    private val INLINE = Regex("""\(([a-zA-Z])\)( *)([^,(?\[\]:\n]*)""")
    // A menu line: the name runs to the column gap before the price.
    private val MENU = Regex("""(?m)^\s*([a-zA-Z])\)\s+(.*?)(?=\s{2,}|$)""")
    private val OR = Regex("""\s+or(\s|$)""")

    /** For a text page: all of it is the current prompt. */
    fun parse(text: String, answers: String): Map<Char, String> = orKeys(described(text, answers), answers)

    /**
     * For the map's message lines ([width] columns): the prompt is the last
     * one, older lines may hold earlier prompts. A menu printed above it (one
     * line per answer) counts only if it covers every letter, so a stale line
     * can't hide one.
     */
    fun parseMessages(lines: List<String>, answers: String, width: Int): Map<Char, String> {
        var i = lines.indexOfLast { it.isNotBlank() }
        var prompt = lines.getOrElse(i) { "" }
        // A prompt longer than a line wraps: the line above it is then full to the last column.
        while (i > 0 && lines[i - 1].length >= width && !lines[i - 1].last().isWhitespace()) prompt = lines[--i] + prompt
        val last = described(prompt, answers)
        if (last.isNotEmpty()) return last
        val all = described(lines.joinToString("\n"), answers)
        return orKeys(if (answers.all { !it.isLetter() || it in all }) all else emptyMap(), answers)
    }

    private fun described(text: String, answers: String): Map<Char, String> {
        val out = HashMap<Char, String>()
        fun put(key: String, phrase: String) {
            val label = phrase.split(OR)[0].trim().removeSuffix(" it").replaceFirstChar { it.uppercaseChar() }
            if (key[0] in answers && label.isNotEmpty()) out[key[0]] = label   // the last one printed wins
        }
        for (m in MENU.findAll(text)) put(m.groupValues[1], m.groupValues[2])
        for (m in INLINE.findAll(text)) {
            val (key, gap, rest) = m.destructured
            put(key, if (gap.isEmpty()) key + rest else rest)                  // "(y)es" / "(t) take it"
        }
        return out
    }

    /** Nothing described: every letter stays, as itself ("y" / "n" as Yes / No). */
    private fun orKeys(found: Map<Char, String>, answers: String): Map<Char, String> = found.ifEmpty {
        answers.filter { it.isLetter() }.associateWith {
            when (it) { 'y', 'Y' -> "Yes"; 'n', 'N' -> "No"; else -> it.toString() }
        }
    }
}
