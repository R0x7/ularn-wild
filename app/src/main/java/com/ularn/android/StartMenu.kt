package com.ularn.android

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.view.Gravity
import android.view.View
import android.widget.Button
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/**
 * Wild Edition title screen. It fills the window, so the idle map and the
 * on-screen controls behind it can be neither seen nor tapped, and shows the
 * title page ([showTitle]) or a sub-page such as the save slots ([showPage]).
 * [tile] is one 32x32 tile of the game's sheet; [pill] is MainActivity's
 * standard button.
 */
class StartMenu(
    context: Context,
    private val tile: (Int) -> Bitmap?,
    private val pill: (String, Boolean, () -> Unit) -> Button,
) : ScrollView(context) {

    /** [tile] is the sprite on the item's grid button: an id in assets/ularn_tiles.png. */
    class Item(val label: String, val tile: Int, val accent: Boolean = false, val action: () -> Unit)

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()

    private val panel = LinearLayout(context).apply {
        orientation = LinearLayout.VERTICAL
        setPadding(dp(17), dp(20), dp(17), dp(17))
        background = GradientDrawable().apply {
            cornerRadius = dp(18).toFloat()
            setColor(Color.rgb(22, 22, 26))
            setStroke(dp(1), Color.argb(90, 255, 255, 255))
        }
    }

    init {
        setBackgroundColor(Color.BLACK)
        isFillViewport = true   // a short panel sits in the middle, a tall one scrolls
        isVerticalScrollBarEnabled = false
        visibility = View.GONE
        addView(FrameLayout(context).apply {
            setPadding(0, dp(12), 0, dp(12))
            addView(panel, FrameLayout.LayoutParams(-2, -2, Gravity.CENTER))
        })
    }

    /** Title page: the art and name, accent items as wide buttons, the rest in a grid. */
    fun showTitle(items: List<Item>) {
        val columns = begin()
        val sideBySide = columns == 4   // keeps the page short enough for a phone on its side
        panel.addView(LinearLayout(context).apply {
            orientation = if (sideBySide) LinearLayout.HORIZONTAL else LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(12))
            addView(art())
            addView(LinearLayout(context).apply {
                orientation = LinearLayout.VERTICAL
                if (sideBySide) setPadding(dp(24), 0, 0, 0) else setPadding(0, dp(8), 0, 0)
                addView(TextView(context).apply {
                    text = "ULARN"
                    contentDescription = "Ularn, Wild Edition"
                    if (Build.VERSION.SDK_INT >= 28) isAccessibilityHeading = true
                    textSize = 36f
                    letterSpacing = 0.25f
                    typeface = Typeface.create(Typeface.MONOSPACE, Typeface.BOLD)
                    setTextColor(Color.rgb(255, 190, 60))
                    gravity = Gravity.CENTER
                })
                addView(TextView(context).apply {
                    text = "WILD EDITION"
                    importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO   // read with the title
                    textSize = 12f
                    letterSpacing = 0.5f
                    setTextColor(Color.rgb(130, 205, 205))
                    gravity = Gravity.CENTER
                })
            })
        })
        val (wide, grid) = items.partition { it.accent }
        for (i in wide) panel.addView(button(i.label, true, i.action, minDp = 54).apply {
            textSize = 17f
            setTypeface(typeface, Typeface.BOLD)
        }, cell(-1, -2))
        // Cells match their row's height, so a label that wraps (large fonts) grows the whole row.
        for (row in grid.chunked(columns)) panel.addView(LinearLayout(context).apply {
            for (i in row) addView(tileButton(i), cell(0, -1).apply { weight = 1f })
        })
    }

    /**
     * A sub-page (the save slots). [fill] gets the panel to add its own rows
     * to, and a function that adds one full-width button.
     */
    fun showPage(fill: (LinearLayout, (String, Boolean, () -> Unit) -> Unit) -> Unit) {
        begin()
        fill(panel) { label, accent, action ->
            // Spaced like the slot cards SlotsController adds between them.
            panel.addView(button(label, accent, action), LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(6) })
        }
    }

    /** Empties the panel, sizes it for the window and shows it. Returns the grid's column count. */
    private fun begin(): Int {
        val widthDp = resources.configuration.screenWidthDp
        // Landscape phones and tablets get a short, wide panel. Large fonts need
        // wider buttons, so they count as a narrower window.
        val roomDp = widthDp / resources.configuration.fontScale
        val columns = if (roomDp >= 600) 4 else if (roomDp >= 260) 2 else 1
        panel.removeAllViews()
        // Never wider than the window (small phones, split screen).
        panel.layoutParams.width = dp(minOf(if (columns == 4) 520 else 320, widthDp - 24))
        visibility = View.VISIBLE
        scrollTo(0, 0)
        return columns
    }

    /** A [pill] at least [minDp] tall; taller if its label wraps. */
    private fun button(label: String, accent: Boolean, action: () -> Unit, minDp: Int = 46) =
        pill(label, accent, action).apply { minHeight = dp(minDp); minimumHeight = dp(minDp) }

    /**
     * A grid button in the game's own style: a square of dungeon floor with
     * one of its sprites on it. The sheet's sprites are drawn on that floor
     * colour, so they blend into the button.
     */
    private fun tileButton(i: Item) = button(i.label, false, i.action, minDp = 0).apply {
        (background as? GradientDrawable)?.setColor(Color.rgb(66, 107, 107))
        setPadding(dp(4), dp(8), dp(4), dp(6))
        compoundDrawablePadding = dp(2)
        setCompoundDrawables(null, sprite(i.tile)?.apply { setBounds(0, 0, dp(40), dp(40)) }, null, null)
    }

    private fun sprite(id: Int) = tile(id)?.let { BitmapDrawable(resources, it).apply { isFilterBitmap = false } }   // keep the pixels crisp

    private fun cell(width: Int, height: Int) = LinearLayout.LayoutParams(width, height).apply { setMargins(dp(3), dp(3), dp(3), dp(3)) }

    /** A strip of dungeon floor: an adventurer between four monsters, different every time. */
    private fun art() = LinearLayout(context).apply {
        gravity = Gravity.CENTER
        importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
        val foes = MONSTERS.shuffled()
        for (id in foes.take(2) + HEROES.random() + foes.subList(2, 4)) sprite(id)?.let {
            addView(ImageView(context).apply { setImageDrawable(it) }, LinearLayout.LayoutParams(dp(48), dp(48)))
        }
    }

    private companion object {
        // Tile ids in assets/ularn_tiles.png: monsters and demons, then the Wild Edition's own four.
        val MONSTERS = (0..63) + (384..387)
        // The eight classes, female and male.
        val HEROES = (165..172) + (181..188)
    }
}
