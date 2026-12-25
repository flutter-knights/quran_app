package com.example.quran_app

import java.io.File
import javax.xml.parsers.DocumentBuilderFactory
import org.junit.Assert.assertEquals
import org.junit.Test

class PrayerStringsTest {

    private val labels = AlertPlanner.PRAYERS + AlertPlanner.JUMUAH

    @Test fun adhanTextMapsEveryLabelToItsOwnStrings() {
        assertEquals(
            listOf(
                R.string.adhan_title_fajr, R.string.adhan_title_dhuhr, R.string.adhan_title_asr,
                R.string.adhan_title_maghrib, R.string.adhan_title_isha, R.string.adhan_title_jumuah,
            ),
            labels.map(PrayerStrings::adhanTitle),
        )
        assertEquals(
            listOf(
                R.string.adhan_body_fajr, R.string.adhan_body_dhuhr, R.string.adhan_body_asr,
                R.string.adhan_body_maghrib, R.string.adhan_body_isha, R.string.adhan_body_jumuah,
            ),
            labels.map(PrayerStrings::adhanBody),
        )
    }

    @Test fun reminderTextMapsEveryLabelToItsOwnStrings() {
        assertEquals(
            listOf(
                R.string.reminder_title_fajr, R.string.reminder_title_dhuhr, R.string.reminder_title_asr,
                R.string.reminder_title_maghrib, R.string.reminder_title_isha, R.string.reminder_title_jumuah,
            ),
            labels.map(PrayerStrings::reminderTitle),
        )
        assertEquals(
            listOf(
                R.string.reminder_body_fajr, R.string.reminder_body_dhuhr, R.string.reminder_body_asr,
                R.string.reminder_body_maghrib, R.string.reminder_body_isha, R.string.reminder_body_jumuah,
            ),
            labels.map(PrayerStrings::reminderBody),
        )
    }

    @Test fun unknownLabelFallsBackToFajr() {
        assertEquals(R.string.adhan_title_fajr, PrayerStrings.adhanTitle("sunrise"))
        assertEquals(R.string.adhan_body_fajr, PrayerStrings.adhanBody("sunrise"))
        assertEquals(R.string.reminder_title_fajr, PrayerStrings.reminderTitle("sunrise"))
        assertEquals(R.string.reminder_body_fajr, PrayerStrings.reminderBody("sunrise"))
    }

    private fun words(dir: String): Map<String, String> {
        val nodes = DocumentBuilderFactory.newInstance().newDocumentBuilder()
            .parse(File("src/main/res/$dir/strings.xml")).getElementsByTagName("string")
        return (0 until nodes.length).associate { nodes.item(it).attributes.getNamedItem("name").nodeValue to nodes.item(it).textContent }
    }

    @Test fun everyLabelSaysItsPrayerInBothLanguages() {
        val arabic = words("values-ar")
        val english = words("values")
        for (label in labels) {
            val name = arabic.getValue("adhan_title_$label")
            assertEquals("حان وقت صلاة $name", arabic["adhan_body_$label"])
            assertEquals("تذكير $name", arabic["reminder_title_$label"])
            assertEquals("اقتربت صلاة $name", arabic["reminder_body_$label"])
            val title = english.getValue("adhan_title_$label")
            assertEquals("It is time for the ${title.replace("’", "")} prayer", english["adhan_body_$label"])
            assertEquals("$title reminder", english["reminder_title_$label"])
            assertEquals("$title is near", english["reminder_body_$label"])
        }
        assertEquals("حان وقت صلاة العصر منذ ٤٧ دقيقة", arabic.getValue("prayer_late_title").format("العصر", "٤٧ دقيقة"))
        assertEquals("Asr began 47 minutes ago", english.getValue("prayer_late_title").format("Asr", "47 minutes"))
        assertEquals(english.keys, arabic.keys)
    }
}
