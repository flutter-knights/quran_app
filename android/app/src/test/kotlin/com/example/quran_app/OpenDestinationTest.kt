package com.example.quran_app

import android.content.Intent
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class OpenDestinationTest {

    @Test fun eachDestinationHasItsOwnIntentAndTheDartName() {
        assertEquals(listOf("today", "times", "status"), OpenDestination.entries.map { it.wire })
        val codes = OpenDestination.entries.map { it.requestCode }
        assertEquals(codes.size, codes.toSet().size)
        assertTrue(0 !in codes)
    }

    @Test fun aTapIsReadOnceAndNotAgainFromRecentsOrARestore() {
        assertEquals(OpenDestination.TIMES, OpenDestination.of("times", Intent.FLAG_ACTIVITY_NEW_TASK, isRestored = false))
        assertNull(OpenDestination.of("times", Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY, isRestored = false))
        assertNull(OpenDestination.of("times", 0, isRestored = true))
        assertNull(OpenDestination.of(null, 0, isRestored = false))
        assertNull(OpenDestination.of("nowhere", 0, isRestored = false))
    }

    @Test fun theLaunchTapWaitsUntilDartAsksAndIsGivenOnce() {
        val taps = OpenedTaps(isListening = false)
        assertNull(taps.offer("status"))
        assertEquals("status", taps.take())
        assertNull(taps.take())
        assertEquals("today", taps.offer("today"))
        assertNull(taps.take())
    }

    @Test fun aTapOnARunningAppGoesStraightThrough() {
        assertEquals("times", OpenedTaps(isListening = true).offer("times"))
    }
}
