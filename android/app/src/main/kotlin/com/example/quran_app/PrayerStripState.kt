package com.example.quran_app

import java.util.Locale
import org.json.JSONObject

data class PrayerCellNative(
    val label: String,
    val time: String,
    val minutes: Int,
    val nextLabel: String = "",
    val timeFull: String = time,
) {
    val period get() = timeFull.removePrefix(time).trim()
}

data class PrayerStripDay(
    val dateKey: String,
    val cells: List<PrayerCellNative>,
    val hijriDateLabel: String,
    val weekdayLabel: String,
    val localeCode: String,
    val sunriseMinutes: Int? = null,
) {
    val isArabic get() = localeCode == "ar"
    val dateLine get() = joined(weekdayLabel, hijriDateLabel)

    fun joined(vararg parts: String) = parts.filter { it.isNotEmpty() }.joinToString(if (isArabic) "، " else ", ")
}

enum class StripLook {
    SYSTEM, LIGHT, DARK;

    companion object {
        fun parse(wire: String?) = entries.firstOrNull { it.name.lowercase(Locale.ROOT) == wire } ?: SYSTEM
    }
}

data class StripStyleNative(
    val expanded: Boolean = true,
    val countdown: Boolean = true,
    val look: StripLook = StripLook.SYSTEM,
)

data class PrayerStripWindow(
    val days: List<PrayerStripDay>,
    val style: StripStyleNative = StripStyleNative(),
    val nextTag: String = "",
    val tomorrowTag: String = "",
    val currentTag: String = "",
) {

    fun nextLine(next: StripMoment.Next?): String {
        if (next == null || nextTag.isEmpty()) return ""
        val tomorrow = if (next.isTomorrow) tomorrowTag else ""
        return listOf("$nextTag:", next.cell.label, tomorrow, next.cell.timeFull).filter { it.isNotEmpty() }.joinToString(" ")
    }

    fun spoken(day: PrayerStripDay, index: Int, isCurrent: Boolean): String {
        val cell = day.cells[index]
        return day.joined(cell.label, cell.timeFull, if (isCurrent) currentTag else "")
    }

    companion object {
        fun fromJsonString(raw: String): PrayerStripWindow {
            val obj = JSONObject(raw)
            val daysArr = obj.getJSONArray("days")
            val legacyTag = daysArr.optJSONObject(0)?.optString("nextTag", "") ?: ""
            return PrayerStripWindow(
                days = (0 until daysArr.length()).map { dayFromJson(daysArr.getJSONObject(it)) },
                style = styleFromJson(obj.optJSONObject("style")),
                nextTag = obj.optString("nextTag", legacyTag),
                tomorrowTag = obj.optString("tomorrowTag", ""),
                currentTag = obj.optString("currentTag", ""),
            )
        }

        fun parseOrNull(raw: String?): PrayerStripWindow? =
            raw?.let { runCatching { fromJsonString(it) }.getOrNull() }

        fun channelArgsToJson(args: Any?): String? {
            if (args !is Map<*, *>) return null
            val json = runCatching { JSONObject(args).toString() }.getOrNull() ?: return null
            return json.takeIf { parseOrNull(it) != null }
        }

        private fun dayFromJson(obj: JSONObject): PrayerStripDay {
            val rawCells = obj.getJSONArray("cells")
            val cells = (0 until rawCells.length()).map {
                val c = rawCells.getJSONObject(it)
                val time = c.getString("time")
                PrayerCellNative(
                    label = c.getString("label"),
                    time = time,
                    minutes = c.getInt("minutes"),
                    nextLabel = c.optString("nextLabel", ""),
                    timeFull = c.optString("timeFull", time),
                )
            }
            return PrayerStripDay(
                dateKey = obj.getString("dateKey"),
                cells = cells,
                hijriDateLabel = obj.getString("hijriDateLabel"),
                weekdayLabel = obj.optString("weekdayLabel", ""),
                localeCode = obj.getString("localeCode"),
                sunriseMinutes = if (obj.has("sunriseMinutes")) obj.getInt("sunriseMinutes") else null,
            )
        }

        private fun styleFromJson(obj: JSONObject?): StripStyleNative {
            val d = StripStyleNative()
            if (obj == null) return d
            return StripStyleNative(
                expanded = obj.optBoolean("expanded", d.expanded),
                countdown = obj.optBoolean("countdown", d.countdown),
                look = StripLook.parse(obj.optString("look")),
            )
        }
    }
}
