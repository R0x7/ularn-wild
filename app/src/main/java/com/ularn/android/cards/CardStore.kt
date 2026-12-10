package com.ularn.android.cards

import android.content.Context

/** Keeps the [CardAlbum] in SharedPreferences ("cards"), shared by every run and save slot. */
class CardStore(context: Context) {
    private val p = context.getSharedPreferences("cards", Context.MODE_PRIVATE)

    fun load(): CardAlbum = CardAlbum.fromJson(p.getString(KEY, null))

    fun save(album: CardAlbum) = p.edit().putString(KEY, album.toJson()).apply()

    /** The album's last rarity filter (enum name; "" = all rarities). */
    var rarityFilter: String
        get() = p.getString(RARITY, "") ?: ""
        set(v) = p.edit().putString(RARITY, v).apply()

    /** The album's last found/holo filter ([Owned] name). */
    var ownedFilter: String
        get() = p.getString(OWNED, "") ?: ""
        set(v) = p.edit().putString(OWNED, v).apply()

    private companion object {
        const val KEY = "album"
        const val RARITY = "albumRarity"
        const val OWNED = "albumOwned"
    }
}
