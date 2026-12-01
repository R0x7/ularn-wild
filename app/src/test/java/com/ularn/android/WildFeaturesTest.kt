package com.ularn.android

import org.junit.Assert.assertEquals
import org.junit.Test

class WildFeaturesTest {
    private fun label(bit: Int) = Settings.WILD_FEATURES.first { it.first == bit }.second

    @Test fun everythingOnListsNothing() {
        assertEquals(emptyList<String>(), Settings.wildOffIn(Settings.WILDF_ALL))
    }

    @Test fun listsOffFeaturesButNotPhoto() {
        val mask = Settings.WILDF_ALL and (Settings.WILDF_HATS or Settings.WILDF_PETS or Settings.WILDF_PHOTO).inv()
        assertEquals(listOf(label(Settings.WILDF_HATS), label(Settings.WILDF_PETS)), Settings.wildOffIn(mask))
    }

    @Test fun ignoresPerkBitsInTheHighHalf() {
        assertEquals(emptyList<String>(), Settings.wildOffIn(Settings.WILDF_ALL or (0x5 shl 16)))
    }
}
