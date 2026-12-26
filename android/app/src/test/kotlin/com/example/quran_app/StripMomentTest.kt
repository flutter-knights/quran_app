package com.example.quran_app

import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZonedDateTime
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class StripMomentTest {

    private val cairo = ZoneId.of("Africa/Cairo")
    private val names = listOf("fajr", "dhuhr", "asr", "maghrib", "isha")

    private fun day(key: String, minutes: List<Int> = listOf(315, 715, 863, 1023, 1105), sunrise: Int? = 405) = PrayerStripDay(
        dateKey = key,
        cells = minutes.mapIndexed { i, m -> PrayerCellNative(names[i], "$m", m) },
        hijriDateLabel = "",
        weekdayLabel = "",
        localeCode = "ar",
        sunriseMinutes = sunrise,
    )

    private val yesterday = day("24-12-2026")
    private val today = day("25-12-2026")
    private val tomorrow = day("26-12-2026", listOf(316, 716, 864, 1024, 1106))
    private val window = PrayerStripWindow(listOf(yesterday, today, tomorrow))

    private fun at(time: String, window: PrayerStripWindow = this.window, date: String = "2026-12-25") =
        StripMoment.at(window, LocalDateTime.parse("${date}T$time").atZone(cairo))

    private fun millis(text: String) = LocalDateTime.parse(text).atZone(cairo).toInstant().toEpochMilli()

    private fun current(moment: StripMoment?) = moment!!.current?.let { names[it] }

    @Test fun marksTheCurrentPrayerAndNamesTheNextThroughTheDay() {
        val expected = listOf(
            Triple("00:00", "isha", "fajr"),
            Triple("05:14", "isha", "fajr"),
            Triple("05:15", "fajr", "dhuhr"),
            Triple("06:44", "fajr", "dhuhr"),
            Triple("06:45", null, "dhuhr"),
            Triple("11:54", null, "dhuhr"),
            Triple("11:55", "dhuhr", "asr"),
            Triple("14:23", "asr", "maghrib"),
            Triple("17:03", "maghrib", "isha"),
            Triple("18:25", "isha", "fajr"),
            Triple("23:59", "isha", "fajr"),
        )
        for ((time, now, next) in expected) {
            val moment = at(time)
            assertEquals(time, now, current(moment))
            assertEquals(time, next, moment!!.next!!.cell.label)
            assertEquals(time, "25-12-2026", moment.day.dateKey)
        }
    }

    @Test fun theNightIshaMovesBackBeforeMidnightKeepsBothOfItsMoments() {
        val before = day("20-07-2026", listOf(150, 790, 1050, 1300, 15), sunrise = 280)
        val after = day("21-07-2026", listOf(151, 790, 1050, 1299, 1438), sunrise = 281)
        val moment = at("00:05", PrayerStripWindow(listOf(before, after)), date = "2026-07-21")!!
        assertEquals(millis("2026-07-21T00:15"), moment.changes[4])
    }

    @Test fun afterIshaTheDayStaysAndTheNextFajrIsTomorrows() {
        val next = at("20:00")!!.next!!
        assertTrue(next.isTomorrow)
        assertEquals("316", next.cell.time)
        assertEquals(millis("2026-12-26T05:16"), next.at)
    }

    @Test fun beforeFajrTheNextFajrIsTodays() {
        val next = at("02:00")!!.next!!
        assertFalse(next.isTomorrow)
        assertEquals(millis("2026-12-25T05:15"), next.at)
    }

    @Test fun withoutTomorrowIshaStaysAndNoTimeIsInvented() {
        val moment = at("20:00", PrayerStripWindow(listOf(today)))
        assertEquals("isha", current(moment))
        assertNull(moment!!.next)
        assertTrue(moment.changes.isEmpty())
        assertEquals("asr", at("12:00", PrayerStripWindow(listOf(today)))!!.next!!.cell.label)
    }

    @Test fun withoutYesterdayTheNightStillBelongsToIsha() {
        assertEquals("isha", current(at("03:00", PrayerStripWindow(listOf(today, tomorrow)))))
    }

    @Test fun withoutSunriseFajrStaysCurrentUntilDhuhr() {
        val old = PrayerStripWindow(listOf(day("25-12-2026", sunrise = null)))
        assertEquals("fajr", current(at("10:00", old)))
        assertEquals("dhuhr", current(at("11:55", old)))
    }

    @Test fun ishaAfterMidnightKeepsMaghribCurrentUntilIt() {
        val north = listOf(180, 780, 1080, 1320, 15)
        val nights = PrayerStripWindow(listOf(day("24-12-2026", north, 270), day("25-12-2026", north, 270), day("26-12-2026", north, 270)))
        assertEquals("maghrib", current(at("00:05", nights)))
        assertEquals("isha", at("00:05", nights)!!.next!!.cell.label)
        assertEquals("isha", current(at("00:15", nights)))
        val late = at("23:00", nights)!!
        assertEquals("maghrib", current(late))
        assertEquals(StripMoment.Next(late.day.cells[4], millis("2026-12-26T00:15"), isTomorrow = false), late.next)
    }

    @Test fun aNightWithoutSunriseKeepsMaghribAndIshaOnTheirDay() {
        val polar = listOf(444, 763, 790, 763, 1069)
        val nights = PrayerStripWindow(listOf(day("24-12-2026", polar, 763), day("25-12-2026", polar, 763), day("26-12-2026", polar, 763)))
        val expected = listOf(
            Triple("06:00", "isha", "2026-12-25T07:24"),
            Triple("12:50", "dhuhr", "2026-12-25T13:10"),
            Triple("14:00", "maghrib", "2026-12-25T17:49"),
            Triple("20:00", "isha", "2026-12-26T07:24"),
        )
        for ((time, now, next) in expected) {
            val moment = at(time, nights)!!
            assertEquals(time, now, current(moment))
            assertEquals(time, millis(next), moment.next!!.at)
            assertTrue(time, moment.changes.values.all { it > millis("2026-12-25T$time") })
        }
    }

    @Test fun aFajrBeforeMidnightBelongsToTheDayAfterIt() {
        val early = listOf(1430, 715, 863, 1023, 1105)
        val nights = PrayerStripWindow(listOf(day("24-12-2026", early), day("25-12-2026", early), day("26-12-2026", early)))
        assertEquals("dhuhr", current(at("12:00", nights)))
        assertEquals(millis("2026-12-25T23:50"), at("20:00", nights)!!.next!!.at)
        assertEquals("fajr", current(at("23:55", nights)))
    }

    @Test fun aWindowWithoutTodayShowsNothing() {
        assertNull(at("10:00", PrayerStripWindow(listOf(day("10-12-2026")))))
        assertNull(at("10:00", PrayerStripWindow(listOf(today.copy(cells = emptyList())))))
    }

    @Test fun refreshesAtEveryPrayerAtSunriseAndAfterMidnight() {
        val moment = at("04:00")!!
        assertEquals(
            mapOf(
                0 to millis("2026-12-25T05:15"),
                StripMoment.SUNRISE to millis("2026-12-25T06:45"),
                1 to millis("2026-12-25T11:55"),
                2 to millis("2026-12-25T14:23"),
                3 to millis("2026-12-25T17:03"),
                4 to millis("2026-12-25T18:25"),
            ),
            moment.changes,
        )
        assertEquals(millis("2026-12-26T00:01"), moment.midnight)
        assertEquals(setOf(1, 2, 3, 4), at("06:45")!!.changes.keys)
    }

    @Test fun timesFollowTheClockWhenItMovesForward() {
        val keys = listOf("22-04-2026", "23-04-2026", "24-04-2026", "25-04-2026")
        val spring = PrayerStripWindow(keys.map { day(it) })
        val moment = StripMoment.at(spring, ZonedDateTime.of(2026, 4, 23, 21, 0, 0, 0, cairo))!!
        assertEquals(millis("2026-04-24T05:15"), moment.next!!.at)
    }
}
