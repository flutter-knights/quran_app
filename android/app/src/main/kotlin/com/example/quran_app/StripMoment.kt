package com.example.quran_app

import java.time.ZonedDateTime
import java.time.format.DateTimeFormatter
import java.util.Locale

data class StripMoment(
    val day: PrayerStripDay,
    val current: Int?,
    val next: Next?,
    val changes: Map<Int, Long>,
    val midnight: Long,
) {

    data class Next(val cell: PrayerCellNative, val at: Long, val isTomorrow: Boolean)

    private data class Stop(val index: Int, val at: Int, val cell: PrayerCellNative?)

    companion object {
        const val SUNRISE = 5
        private const val DAY = 24 * 60
        private val KEY = DateTimeFormatter.ofPattern("dd-MM-yyyy", Locale.US)

        fun at(window: PrayerStripWindow, now: ZonedDateTime): StripMoment? {
            val date = now.toLocalDate()
            fun day(offset: Long): PrayerStripDay? {
                val key = date.plusDays(offset).format(KEY)
                return window.days.firstOrNull { it.dateKey == key && it.cells.isNotEmpty() }
            }
            fun millis(at: Int) = date.plusDays((at / DAY).toLong()).atTime(at % DAY / 60, at % 60).atZone(now.zone).toInstant().toEpochMilli()

            val today = day(0) ?: return null
            val tomorrow = day(1)?.let { stops(it, DAY) }.orEmpty()
            val minutes = now.hour * 60 + now.minute
            val (past, ahead) = (stops(day(-1) ?: today, -DAY) + stops(today, 0) + tomorrow).partition { it.at <= minutes }
            return StripMoment(
                day = today,
                current = past.last().index.takeIf { it != SUNRISE },
                next = ahead.firstNotNullOfOrNull { stop -> stop.cell?.let { Next(it, millis(stop.at), stop in tomorrow) } },
                changes = ahead.filter { it.at < DAY }.reversed().associate { it.index to millis(it.at) },
                midnight = millis(DAY + 1),
            )
        }

        private fun stops(day: PrayerStripDay, offset: Int): List<Stop> {
            val stops = day.cells.mapIndexed { i, cell -> Stop(i, cell.minutes, cell) }.toMutableList()
            day.sunriseMinutes?.let { stops.add(1, Stop(SUNRISE, it, null)) }
            var last = 0
            return stops.map { stop ->
                last = if (stop.at < last) stop.at + DAY else stop.at
                stop.copy(at = last + offset)
            }
        }
    }
}
