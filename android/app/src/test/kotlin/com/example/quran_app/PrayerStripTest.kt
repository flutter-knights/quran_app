package com.example.quran_app

import java.io.File
import java.time.LocalDateTime
import java.time.ZoneId
import javax.xml.parsers.DocumentBuilderFactory
import kotlin.math.pow
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.w3c.dom.Element

class PrayerStripTest {

    private fun cell(label: String, time: String, full: String, minutes: Int) =
        """{"label":"$label","time":"$time","timeFull":"$full","minutes":$minutes,"nextLabel":"$label بعد"}"""

    private fun v140Day(key: String, weekday: String, noon: String, fajr: String, fajrMinutes: Int) = """
        {"dateKey":"$key","hijriDateLabel":"١٦ رجب","weekdayLabel":"$weekday","localeCode":"ar","isFriday":true,"nextPrayerIndex":2,
         "cells":[${cell("الفجر", fajr, "$fajr ص", fajrMinutes)},${cell(noon, "١١:٥٥", "١١:٥٥ ص", 715)},
          ${cell("العصر", "٠٢:٤٣", "٠٢:٤٣ م", 883)},${cell("المغرب", "٠٥:٠٣", "٠٥:٠٣ م", 1023)},${cell("العشاء", "٠٦:٢٥", "٠٦:٢٥ م", 1105)}]}
    """

    private val v140 = """
        {"days":[${v140Day("25-12-2026", "الجمعة", "الجمعة", "٠٥:١٤", 314)},${v140Day("26-12-2026", "السبت", "الظهر", "٠٥:١٥", 315)}],
         "style":{"expanded":false,"countdown":true,"highlightDay":"#FF9A3B3B","highlightNight":"#FFE7A3A3",
          "highlightTextDay":"#FF8A3030","pillTextDay":"#FFFFFFFF","pillTextNight":"#FF121413","backgroundNight":"#FF2E2A20","shape":"pill"},
         "nextTag":"التالية"}
    """.trimIndent()

    private val v110 = """
        {"days":[{"dateKey":"15-11-2026","hijriDateLabel":"x","weekdayLabel":"y","localeCode":"ar",
          "isFriday":false,"accentColor":"#FF2E5244","nextTag":"Next",
          "cells":[{"label":"الفجر","time":"٤:٥٢","minutes":292}]}]}
    """.trimIndent()

    private fun momentAt(window: PrayerStripWindow, time: String) =
        StripMoment.at(window, LocalDateTime.parse("2026-12-25T$time").atZone(ZoneId.of("Africa/Cairo")))!!

    @Test fun theWindowOfV140StillReadsAndMarksTheCurrentPrayer() {
        val window = PrayerStripWindow.fromJsonString(v140)
        assertEquals(StripStyleNative(expanded = false, countdown = true, look = StripLook.SYSTEM), window.style)
        val noon = momentAt(window, "12:00")
        assertEquals(1, noon.current)
        assertEquals("الجمعة، ١٦ رجب", noon.day.dateLine)
        assertEquals("التالية: العصر ٠٢:٤٣ م", window.nextLine(noon.next))
        assertEquals("العصر بعد", noon.next!!.cell.nextLabel)
        assertEquals("ص", noon.day.cells[1].period)
        assertEquals("الجمعة، ١١:٥٥ ص", window.spoken(noon.day, 1, isCurrent = true))
        val night = momentAt(window, "21:00")
        assertEquals(4, night.current)
        assertEquals("25-12-2026", night.day.dateKey)
        assertEquals("التالية: الفجر ٠٥:١٥ ص", window.nextLine(night.next))
        assertEquals(0, momentAt(window, "09:00").current)
    }

    @Test fun theFirstWindowFormStillReads() {
        val window = PrayerStripWindow.fromJsonString(v110)
        assertEquals(StripStyleNative(), window.style)
        assertEquals("Next", window.nextTag)
        assertEquals("", window.days[0].cells[0].nextLabel)
        assertEquals("٤:٥٢", window.days[0].cells[0].timeFull)
        assertEquals("", window.days[0].cells[0].period)
        assertNull(window.days[0].sunriseMinutes)
        assertEquals("", PrayerStripWindow.fromJsonString(v110.replace("\"nextTag\":\"Next\",", "")).nextTag)
    }

    private fun args(locale: String, look: String) = mapOf(
        "days" to listOf(
            mapOf(
                "dateKey" to "25-12-2026",
                "hijriDateLabel" to "16 Rajab",
                "weekdayLabel" to "Friday",
                "localeCode" to locale,
                "sunriseMinutes" to 405,
                "cells" to listOf(
                    mapOf("label" to "Fajr", "time" to "5:15", "timeFull" to "5:15 AM", "minutes" to 315, "nextLabel" to "Fajr in"),
                    mapOf("label" to "Jumu’ah", "time" to "11:55", "timeFull" to "11:55 AM", "minutes" to 715, "nextLabel" to "Jumu’ah in"),
                ),
            ),
        ),
        "style" to mapOf("expanded" to true, "countdown" to false, "look" to look),
        "nextTag" to "Next",
        "tomorrowTag" to "tomorrow",
        "currentTag" to "current prayer",
    )

    @Test fun channelArgsKeepEveryWord() {
        val window = PrayerStripWindow.fromJsonString(PrayerStripWindow.channelArgsToJson(args("en", "dark"))!!)
        val day = window.days[0]
        assertEquals(StripStyleNative(expanded = true, countdown = false, look = StripLook.DARK), window.style)
        assertEquals(405, day.sunriseMinutes)
        assertEquals("Friday, 16 Rajab", day.dateLine)
        assertEquals("AM", day.cells[1].period)
        assertEquals("Jumu’ah, 11:55 AM, current prayer", window.spoken(day, 1, isCurrent = true))
        assertEquals("Fajr, 5:15 AM", window.spoken(day, 0, isCurrent = false))
        assertEquals("Next: Jumu’ah 11:55 AM", window.nextLine(StripMoment.Next(day.cells[1], 0, isTomorrow = false)))
        assertEquals("Next: Fajr tomorrow 5:15 AM", window.nextLine(StripMoment.Next(day.cells[0], 0, isTomorrow = true)))
        assertEquals("", window.nextLine(null))
    }

    @Test fun looksParseWithSystemAsTheDefault() {
        assertEquals(StripLook.LIGHT, StripLook.parse("light"))
        assertEquals(StripLook.SYSTEM, StripLook.parse("system"))
        assertEquals(StripLook.SYSTEM, StripLook.parse("sepia"))
        assertEquals(StripLook.SYSTEM, StripLook.parse(null))
    }

    @Test fun brokenPayloadsAreRejected() {
        assertNull(PrayerStripWindow.parseOrNull(null))
        assertNull(PrayerStripWindow.parseOrNull("{\"days\":[{\"dateKey\":1}]}"))
        assertNull(PrayerStripWindow.parseOrNull("not json"))
        assertNull(PrayerStripWindow.channelArgsToJson(mapOf("style" to mapOf<String, Any>())))
        assertNull(PrayerStripWindow.channelArgsToJson("nope"))
    }

    private fun xml(path: String) =
        DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(File("src/main/res/$path.xml")).documentElement

    private fun colours(dir: String): Map<String, Int> {
        val nodes = xml("$dir/colors").getElementsByTagName("color")
        return (0 until nodes.length).map { nodes.item(it) as Element }
            .associate { it.getAttribute("name") to it.textContent.trim().removePrefix("#FF").toInt(16) }
    }

    private fun luminance(rgb: Int): Double {
        fun channel(shift: Int) = ((rgb shr shift and 0xFF) / 255.0).let { if (it <= 0.04045) it / 12.92 else ((it + 0.055) / 1.055).pow(2.4) }
        return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
    }

    private fun contrast(a: Int, b: Int): Double {
        val (low, high) = listOf(luminance(a), luminance(b)).sorted()
        return (high + 0.05) / (low + 0.05)
    }

    @Test fun textIsReadableOnTheTwoLooksAndOnMaterialYouShades() {
        val shades = mapOf(
            "values" to listOf(0xFFFFFF, 0xFFFBFE, 0xE8DEF8, 0xDAE2F9, 0xD7E8CD, 0xF9DEDC, 0xE1E3DF),
            "values-night" to listOf(0x000000, 0x1C1B1F, 0x2B2930, 0x211F26, 0x1F2A1D, 0x3B2E2B, 0x36343B),
        )
        for ((dir, backgrounds) in shades) {
            val c = colours(dir)
            for (background in backgrounds + c.getValue("strip_page")) {
                for (text in listOf("strip_ink", "strip_ink2")) {
                    val ratio = contrast(c.getValue(text), background)
                    assertTrue("$dir $text on %06X is %.2f".format(background, ratio), ratio >= 4.5)
                }
                val line = contrast(c.getValue("strip_line"), background)
                assertTrue("$dir line on %06X is %.2f".format(background, line), line >= 2.0)
            }
        }
    }

    private fun dim(e: Element, attr: String, scale: Double): Double {
        val v = e.getAttribute("android:$attr")
        return when {
            v.endsWith("sp") -> v.removeSuffix("sp").toDouble() * scale
            v.endsWith("dp") -> v.removeSuffix("dp").toDouble()
            else -> 0.0
        }
    }

    private fun texts(layout: String): List<Element> {
        val nodes = xml("layout/$layout").getElementsByTagName("TextView")
        return (0 until nodes.length).map { nodes.item(it) as Element }
    }

    private fun columnHeight(layout: String, scale: Double, lineEm: Double, overlap: Double): Double {
        val segment = xml("layout/$layout").getElementsByTagName("ImageView").item(0) as Element
        val box = texts(layout)[0].parentNode as Element
        return texts(layout).sumOf { dim(it, "textSize", scale) * lineEm } - overlap * scale + dim(box, "paddingBottom", scale) +
            dim(segment, "layout_height", scale) + dim(segment, "layout_marginTop", scale)
    }

    @Test fun compactColumnsFitThe48DpTheSystemGives() {
        for (layout in listOf("prayer_strip_column", "prayer_strip_column_now")) {
            assertTrue(columnHeight(layout, 1.0, lineEm = 1.362, overlap = 0.0) <= 48.0)
            assertTrue(columnHeight(layout, 1.0, lineEm = 1.703, overlap = 5.0) <= 49.0)
        }
    }

    @Test fun expandedStripFitsAtLargeText() {
        val heading = texts("prayer_strip_heading").size - 1
        for (layout in listOf("prayer_strip_column_big", "prayer_strip_column_big_now")) {
            val height = columnHeight(layout, 1.5, lineEm = 1.703, overlap = 0.0) + heading * 14 * 1.5 * 1.703 + 18
            assertTrue("$layout is ${"%.1f".format(height)}dp", height <= 252.0)
        }
    }

    @Test fun theSegmentsLineUpAndTheTextStaysAboveTheSmallestSizes() {
        val columns = listOf("prayer_strip_column", "prayer_strip_column_now", "prayer_strip_column_big", "prayer_strip_column_big_now")
        for (layout in columns) {
            val segment = xml("layout/$layout").getElementsByTagName("ImageView").item(0) as Element
            val isNow = layout.endsWith("_now")
            assertEquals(if (isNow) "6dp" else "2dp", segment.getAttribute("android:layout_height"))
            assertEquals(6.0, dim(segment, "layout_height", 1.0) + dim(segment, "layout_marginTop", 1.0), 0.0)
            for (text in texts(layout)) {
                val smallest = if (text.getAttribute("android:id") == "@+id/strip_period") 13.0 else 14.0
                assertTrue(dim(text, "textSize", 1.0) >= smallest)
                assertEquals(text.getAttribute("android:textSize"), text.getAttribute("android:autoSizeMaxTextSize"))
                assertEquals(if (isNow) "@color/strip_ink" else "@color/strip_ink2", text.getAttribute("android:textColor"))
            }
        }
    }

    @Test fun stripLayoutsUseOnlyViewsANotificationMayHold() {
        val layouts = File("src/main/res/layout").listFiles()!!.filter { it.name.startsWith("prayer_strip") }.map { it.nameWithoutExtension }
        assertEquals(7, layouts.size)
        for (layout in layouts) {
            val nodes = xml("layout/$layout").getElementsByTagName("*")
            val tags = (0 until nodes.length).map { nodes.item(it).nodeName }.toSet() + xml("layout/$layout").tagName
            assertTrue("$layout uses $tags", setOf("LinearLayout", "TextView", "ImageView").containsAll(tags))
        }
    }
}
