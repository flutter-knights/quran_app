package com.example.quran_app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Test

class AdhanTestExtrasTest {

    private fun extras(prayer: String) =
        TestAdhan.extras(prayer, localeCode = "ar", sound = "tone", ringInSilent = false, triggerAt = 1_000L)

    @Test fun testAlarmExtrasAreV2AndMarkedTest() {
        val extras = extras("asr")
        assertEquals("tone", extras["sound"])
        assertEquals(false, extras["ringInSilent"])
        assertEquals(true, extras["test"])
        assertEquals(1_000L, extras["triggerAt"])
        assertFalse(extras.containsKey("key"))
    }

    @Test fun eachPrayerTestsItsOwnNameAndClip() {
        for (prayer in AlertPlanner.PRAYERS) assertEquals(prayer, extras(prayer)["prayer"])
        assertEquals("fajr_adhan", AlertPlanner.clipFor(extras("fajr")["prayer"] as String))
        assertEquals("normal_adhan", AlertPlanner.clipFor(extras("isha")["prayer"] as String))
    }

    @Test fun eventsCarryTheDartNames() {
        assertEquals(listOf("playing", "shown", "ended", "blocked"), TestAdhan.Event.entries.map { it.wire })
    }
}
