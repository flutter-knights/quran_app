package com.example.quran_app

import android.app.Notification
import android.content.Context
import android.content.res.ColorStateList
import android.content.res.Configuration
import android.graphics.Typeface
import android.os.Build
import android.text.TextPaint
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat

class PrayerStripRenderer(private val context: Context) {

    fun build(window: PrayerStripWindow, moment: StripMoment): Notification {
        val style = window.style
        val builder = NotificationCompat.Builder(context, AlertChannels.STRIP)
            .setSmallIcon(R.drawable.ic_stat_alfurqan)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setCustomContentView(strip(window, moment, expanded = false))
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setContentIntent(OpenDestination.TODAY.intent(context))
        if (style.expanded) builder.setCustomBigContentView(strip(window, moment, expanded = true))

        val next = moment.next
        if (style.countdown && next != null) {
            builder.setWhen(next.at)
                .setUsesChronometer(true)
                .setChronometerCountDown(true)
                .setShowWhen(true)
                .setSubText(next.cell.nextLabel.ifEmpty { null })
        } else {
            builder.setShowWhen(false)
        }
        return builder.build()
    }

    private class Ink(val page: Int, val strong: Int, val soft: Int, val line: Int)

    private fun inkOf(look: StripLook): Ink? {
        if (look == StripLook.SYSTEM) return null
        val night = if (look == StripLook.DARK) Configuration.UI_MODE_NIGHT_YES else Configuration.UI_MODE_NIGHT_NO
        val config = Configuration(context.resources.configuration).apply {
            uiMode = (uiMode and Configuration.UI_MODE_NIGHT_MASK.inv()) or night
        }
        val fixed = context.createConfigurationContext(config)
        return Ink(
            page = fixed.getColor(R.color.strip_page),
            strong = fixed.getColor(R.color.strip_ink),
            soft = fixed.getColor(R.color.strip_ink2),
            line = fixed.getColor(R.color.strip_line),
        )
    }

    private fun strip(window: PrayerStripWindow, moment: StripMoment, expanded: Boolean): RemoteViews {
        val day = moment.day
        val ink = inkOf(window.style.look)
        val strip = views(if (expanded) R.layout.prayer_strip_expanded else R.layout.prayer_strip_collapsed)
        strip.setInt(R.id.strip_root, "setLayoutDirection", if (day.isArabic) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR)
        paintArea(strip, ink, expanded)
        if (expanded) {
            strip.removeAllViews(R.id.strip_heading)
            strip.addView(R.id.strip_heading, heading(day.dateLine, window.nextLine(moment.next), ink))
        }
        strip.removeAllViews(R.id.strip_times)
        day.cells.forEachIndexed { index, cell ->
            val isCurrent = index == moment.current
            val column = column(cell, isCurrent, expanded, day.isArabic, ink)
            column.setContentDescription(R.id.strip_column, window.spoken(day, index, isCurrent))
            strip.addView(R.id.strip_times, column)
        }
        return strip
    }

    private fun paintArea(strip: RemoteViews, ink: Ink?, expanded: Boolean) {
        when {
            ink == null -> strip.setInt(R.id.strip_root, "setBackgroundResource", 0)
            Build.VERSION.SDK_INT < Build.VERSION_CODES.S -> strip.setInt(R.id.strip_root, "setBackgroundColor", ink.page)
            else -> {
                val area = if (expanded) R.drawable.strip_area_expanded else R.drawable.strip_area_compact
                strip.setInt(R.id.strip_root, "setBackgroundResource", area)
                strip.setColorStateList(R.id.strip_root, "setBackgroundTintList", ColorStateList.valueOf(ink.page))
            }
        }
    }

    private fun heading(date: String, next: String, ink: Ink?): RemoteViews {
        val heading = views(R.layout.prayer_strip_heading)
        heading.setTextViewText(R.id.strip_date, date)
        if (fitsOneLine(date + next)) {
            heading.setTextViewText(R.id.strip_next, next)
        } else {
            heading.setTextViewText(R.id.strip_next_below, next)
            heading.setViewVisibility(R.id.strip_next_below, View.VISIBLE)
        }
        if (ink != null) {
            heading.setViewPadding(R.id.strip_lines, px(12f), px(10f), px(12f), px(8f))
            heading.setTextColor(R.id.strip_date, ink.strong)
            heading.setTextColor(R.id.strip_next, ink.soft)
            heading.setTextColor(R.id.strip_next_below, ink.soft)
        }
        return heading
    }

    private fun fitsOneLine(text: String): Boolean {
        val paint = TextPaint().apply {
            textSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, 14f, context.resources.displayMetrics)
            typeface = Typeface.DEFAULT_BOLD
        }
        return paint.measureText(text) <= px(HEADING_DP)
    }

    private fun column(cell: PrayerCellNative, isCurrent: Boolean, expanded: Boolean, arabic: Boolean, ink: Ink?): RemoteViews {
        val column = views(
            when {
                expanded && isCurrent -> R.layout.prayer_strip_column_big_now
                expanded -> R.layout.prayer_strip_column_big
                isCurrent -> R.layout.prayer_strip_column_now
                else -> R.layout.prayer_strip_column
            },
        )
        column.setTextViewText(R.id.strip_name, cell.label)
        column.setTextViewText(R.id.strip_time, cell.time)
        if (expanded) {
            column.setTextViewText(R.id.strip_period, cell.period)
            if (cell.period.isEmpty()) column.setViewVisibility(R.id.strip_period, View.GONE)
        } else if (arabic && Build.VERSION.SDK_INT >= Build.VERSION_CODES.BAKLAVA) {
            column.setViewLayoutMargin(R.id.strip_time, RemoteViews.MARGIN_TOP, -5f, TypedValue.COMPLEX_UNIT_SP)
        }
        if (ink != null) {
            val text = if (isCurrent) ink.strong else ink.soft
            column.setTextColor(R.id.strip_name, text)
            column.setTextColor(R.id.strip_time, text)
            if (expanded) column.setTextColor(R.id.strip_period, text)
            column.setInt(R.id.strip_segment, "setBackgroundColor", if (isCurrent) ink.strong else ink.line)
        }
        return column
    }

    private fun views(layout: Int) = RemoteViews(context.packageName, layout)

    private fun px(dp: Float) = (dp * context.resources.displayMetrics.density).toInt()

    companion object {
        const val NOTIFICATION_ID = 100
        private const val HEADING_DP = 236f
    }
}
