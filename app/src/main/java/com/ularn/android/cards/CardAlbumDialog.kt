package com.ularn.android.cards

import android.app.AlertDialog
import android.app.Dialog
import android.content.Context
import android.graphics.Color
import android.os.Bundle
import android.view.GestureDetector
import android.view.Gravity
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.AdapterView
import android.widget.ArrayAdapter
import android.widget.BaseAdapter
import android.widget.GridView
import android.widget.LinearLayout
import android.widget.Spinner
import android.widget.TextView
import java.text.DateFormat
import java.util.Date

/**
 * The card album: every card in monster order, owned ones in full and the
 * rest as "???" silhouettes, with a progress count and two filters: by
 * rarity, and by whether you have the card (all / found / holo / not yet).
 * The filters are remembered for the next time the album opens.
 * Tapping a card opens it full screen (holo cards shimmer); swipe there to
 * flip through the cards the filters show (or use the left/right arrow or
 * page up/down keys on a keyboard or gamepad).
 */
object CardAlbumDialog {

    fun show(context: Context, album: CardAlbum, renderer: CardRenderer, store: CardStore) {
        val d = context.resources.displayMetrics.density
        fun dp(v: Int) = (v * d).toInt()
        val thumbDp = 92
        val thumbScale = renderer.scaleFor(dp(thumbDp))

        val progress = TextView(context).apply { textSize = 15f; setPadding(0, 0, 0, dp(4)) }
        val filters = listOf<Pair<String, Rarity?>>("All rarities" to null) + Rarity.entries.map { it.label to it }
        val spinner = Spinner(context).apply {
            adapter = ArrayAdapter(context, android.R.layout.simple_spinner_dropdown_item, filters.map { it.first })
            contentDescription = "Filter by rarity"
        }
        val ownedSpinner = Spinner(context).apply {
            adapter = ArrayAdapter(context, android.R.layout.simple_spinner_dropdown_item, Owned.entries.map { it.label })
            contentDescription = "Filter by found or not found"
        }

        var ids = album.ids(null)
        val grid = GridView(context).apply {
            numColumns = GridView.AUTO_FIT
            columnWidth = dp(thumbDp)
            stretchMode = GridView.STRETCH_SPACING_UNIFORM
            verticalSpacing = dp(10)
            horizontalSpacing = dp(6)
            clipToPadding = false
            setPadding(0, dp(6), 0, dp(6))
        }
        val adapter = object : BaseAdapter() {
            override fun getCount() = ids.size
            override fun getItem(position: Int) = ids[position]
            override fun getItemId(position: Int) = ids[position].toLong()
            override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
                val cell = (convertView as? LinearLayout) ?: LinearLayout(context).apply {
                    orientation = LinearLayout.VERTICAL
                    gravity = Gravity.CENTER_HORIZONTAL
                    addView(CardView(context), LinearLayout.LayoutParams(dp(thumbDp), dp(thumbDp) * CardRenderer.H / CardRenderer.W))
                    addView(TextView(context).apply { textSize = 12f; gravity = Gravity.CENTER })
                }
                val id = ids[position]
                val e = album[id]
                (cell.getChildAt(0) as CardView).setCard(renderer.render(id, e, thumbScale), e?.holo == true)
                (cell.getChildAt(1) as TextView).text = caption(e)
                cell.contentDescription = describe(id, e)
                return cell
            }
        }
        grid.adapter = adapter
        grid.setOnItemClickListener { _, _, pos, _ -> showCard(context, album, renderer, ids, pos) }

        fun refresh() {
            val r = filters[spinner.selectedItemPosition.coerceAtLeast(0)].second
            val o = Owned.entries[ownedSpinner.selectedItemPosition.coerceAtLeast(0)]
            ids = album.ids(r, o)
            store.rarityFilter = r?.name ?: ""
            store.ownedFilter = o.name
            progress.text = album.summary(r, o)
            adapter.notifyDataSetChanged()
        }
        val onPick = object : AdapterView.OnItemSelectedListener {
            override fun onItemSelected(p: AdapterView<*>?, v: View?, pos: Int, id: Long) = refresh()
            override fun onNothingSelected(p: AdapterView<*>?) {}
        }
        // Unknown or stale names (no match) fall back to the first entry.
        spinner.setSelection(filters.indexOfFirst { (it.second?.name ?: "") == store.rarityFilter }.coerceAtLeast(0))
        ownedSpinner.setSelection(Owned.entries.indexOfFirst { it.name == store.ownedFilter }.coerceAtLeast(0))
        spinner.onItemSelectedListener = onPick
        ownedSpinner.onItemSelectedListener = onPick

        val box = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(8), dp(16), 0)
            addView(progress)
            addView(LinearLayout(context).apply {
                orientation = LinearLayout.HORIZONTAL
                addView(spinner, LinearLayout.LayoutParams(0, -2, 1f))
                addView(ownedSpinner, LinearLayout.LayoutParams(0, -2, 1f))
            })
            if (album.complete) addView(TextView(context).apply {
                text = "Complete set! Gotta kill 'em all - and you did."
                setTextColor(Color.rgb(255, 200, 80))
            })
            val h = (context.resources.displayMetrics.heightPixels * 0.62f).toInt()
            addView(grid, LinearLayout.LayoutParams(-1, h))
        }
        refresh()
        AlertDialog.Builder(context)
            .setTitle("Card album")
            .setView(box)
            .setPositiveButton("Close", null)
            .show()
    }

    /** Full-screen view of `ids[start]`; swipe left/right (or arrow keys) for the next or previous card in [ids], tap to close. */
    fun showCard(context: Context, album: CardAlbum, renderer: CardRenderer, ids: List<Int>, start: Int) {
        val d = context.resources.displayMetrics.density
        val dm = context.resources.displayMetrics
        val dialog = Dialog(context, android.R.style.Theme_Black_NoTitleBar_Fullscreen)
        val maxW = minOf((dm.widthPixels * 0.86f).toInt(), (dm.heightPixels * 0.72f * CardRenderer.W / CardRenderer.H).toInt())
        val scale = renderer.scaleFor(maxW)
        val card = CardView(context)
        val info = TextView(context).apply {
            setTextColor(Color.LTGRAY)
            gravity = Gravity.CENTER
            textSize = 14f
            setPadding(0, (14 * d).toInt(), 0, 0)
        }
        var pos = start
        fun show() {
            val id = ids[pos]
            val e = album[id]
            card.setCard(renderer.render(id, e, scale), e?.holo == true)
            card.contentDescription = describe(id, e)
            info.text = buildString {
                if (e == null) append("Not found yet")
                else {
                    append("Owned: ${e.count}")
                    if (e.holoCount > 0) append(" (${e.holoCount} holo)")
                    if (e.firstSeenAt > 0) append("\nFirst found ").append(DateFormat.getDateInstance().format(Date(e.firstSeenAt)))
                }
                if (ids.size > 1) append("\n\nCard ${pos + 1} of ${ids.size} - swipe for more")
                append("\n\nTap to close")
            }
        }
        /** Moves by [step] cards; false at either end of the list. */
        fun flip(step: Int): Boolean {
            if (pos + step !in ids.indices) return false
            pos += step
            show()
            card.announceForAccessibility(card.contentDescription)
            return true
        }
        var tapped = false
        val gestures = GestureDetector(context, object : GestureDetector.SimpleOnGestureListener() {
            override fun onDown(e: MotionEvent) = true
            override fun onSingleTapUp(e: MotionEvent): Boolean { tapped = true; return true }
            override fun onFling(e1: MotionEvent?, e2: MotionEvent, vx: Float, vy: Float): Boolean =
                Math.abs(vx) > Math.abs(vy) && flip(if (vx < 0) 1 else -1)
        })
        val root = object : LinearLayout(context) {
            override fun onTouchEvent(event: MotionEvent): Boolean {
                val handled = gestures.onTouchEvent(event)
                if (tapped) { tapped = false; performClick() }
                return handled
            }
            override fun performClick(): Boolean { super.performClick(); dialog.dismiss(); return true }
            override fun performAccessibilityAction(action: Int, args: Bundle?): Boolean = when (action) {
                R_NEXT -> flip(1)
                R_PREV -> flip(-1)
                else -> super.performAccessibilityAction(action, args)
            }
            override fun onInitializeAccessibilityNodeInfo(node: AccessibilityNodeInfo) {
                super.onInitializeAccessibilityNodeInfo(node)
                // TalkBack can't swipe the card, so offer the same moves as actions.
                if (pos + 1 in ids.indices) node.addAction(AccessibilityNodeInfo.AccessibilityAction(R_NEXT, "Next card"))
                if (pos - 1 in ids.indices) node.addAction(AccessibilityNodeInfo.AccessibilityAction(R_PREV, "Previous card"))
            }
        }.apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            isClickable = true
            setBackgroundColor(Color.argb(240, 8, 8, 10))
            addView(card, LinearLayout.LayoutParams(maxW, maxW * CardRenderer.H / CardRenderer.W))
            addView(info)
        }
        dialog.setOnKeyListener { _, code, ev ->
            val step = when (code) {
                KeyEvent.KEYCODE_DPAD_RIGHT, KeyEvent.KEYCODE_PAGE_DOWN -> 1
                KeyEvent.KEYCODE_DPAD_LEFT, KeyEvent.KEYCODE_PAGE_UP -> -1
                else -> 0
            }
            if (step != 0 && ev.action == KeyEvent.ACTION_DOWN) flip(step)
            step != 0 // swallow both key down and up so focus doesn't wander
        }
        show()
        dialog.setContentView(root)
        dialog.show()
    }

    // Custom accessibility action ids; any value outside the framework's range works.
    private const val R_NEXT = 0x7f0c0001
    private const val R_PREV = 0x7f0c0002

    private fun caption(e: CardEntry?): String = when {
        e == null -> "???"
        e.holoCount > 0 -> "★ x${e.count}"
        else -> "x${e.count}"
    }

    private fun describe(id: Int, e: CardEntry?): String {
        val f = MonsterFacts.get(id) ?: return "Unknown card"
        if (e == null) return "Card ${id}: not found yet"
        return "${f.title}, ${f.rarity.label}${if (e.holo) ", holo" else ""}, owned ${e.count}. " +
            "Level ${f.level}, armour ${f.ac}, damage ${f.dam}, hit points ${f.hp}, experience ${f.exp}. ${f.lore}"
    }
}
