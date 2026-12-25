package com.example.quran_app

import android.app.AlarmManager
import android.content.Context
import android.os.Build
import android.os.PowerManager
import android.util.Log
import androidx.annotation.RequiresApi
import androidx.core.app.NotificationManagerCompat

object ReliabilityReader {

    private const val TAG = "ReliabilityReader"

    fun read(context: Context): Map<String, Any?> {
        val now = System.currentTimeMillis()
        val snapshot = snapshot(context, AlertStore.ADHAN_PREFS, AlertStore.ADHAN_SNAPSHOT, AlertPlanner::parseAdhanSnapshot)
        val reminders = snapshot(context, AlertStore.REMINDER_PREFS, AlertStore.REMINDER_SNAPSHOT, AlertPlanner::parseReminderSnapshot)
        val alerts = snapshot?.alerts.orEmpty()
        val needed = AlertPlanner.neededChannels(alerts, reminders?.reminders.orEmpty())
        val allBlocked = runCatching { AlertChannels.blocked(context, needed + AlertPlanner.ALERT_CHANNELS) }.getOrDefault(emptyMap())
        val blocked = allBlocked.filterKeys { it in needed }
        val os = AlertPlanner.OsState(
            notificationsEnabled = runCatching { NotificationManagerCompat.from(context).areNotificationsEnabled() }.getOrDefault(true),
            channelBlocked = AlertPlanner.statusChannels(alerts).any { it in blocked },
            exactAlarmsAllowed = AlertPlanner.exactAlarmsAllowed(Build.VERSION.SDK_INT) { canScheduleExact(context) },
            batteryUnrestricted = runCatching {
                (context.getSystemService(Context.POWER_SERVICE) as PowerManager).isIgnoringBatteryOptimizations(context.packageName)
            }.getOrDefault(true),
            isXiaomi = AlertPlanner.isXiaomi(Build.MANUFACTURER, Build.BRAND),
        )
        val records = AlertStore.readRecords(context)
        val lastCheckedAt = AlertStore.getLong(context, AlertStore.LAST_CHECKED_AT) ?: 0L
        val missed = AlertPlanner.detectMisses(
            AlertStore.readArmed(context), records, lastCheckedAt,
            AlertStore.getLong(context, AlertStore.LAST_BOOT_HANDLED_AT) ?: 0L,
            AlertStore.getLong(context, AlertStore.LAST_CLOCK_CHANGE_AT) ?: 0L,
            now,
        )
        return AlertPlanner.statusMap(
            os,
            usesAlarmClock = AdhanScheduler.USE_ALARM_CLOCK,
            scheduledUntil = AlertStore.getLong(context, AlertStore.SCHEDULED_UNTIL),
            snapshotUntil = snapshot?.let { AlertPlanner.snapshotUntil(it.days) },
            missed = missed,
            late = AlertPlanner.lateSince(records, lastCheckedAt),
            blockedChannels = blocked,
            blockedUnusedChannels = allBlocked - blocked.keys,
            stripChannel = AlertChannels.STRIP.takeIf { runCatching { AlertChannels.isBlocked(context, it) }.getOrDefault(false) },
        )
    }

    private fun <T> snapshot(context: Context, prefs: String, key: String, parse: (String) -> T): T? = try {
        AlertStore.readSnapshot(context, prefs, key)?.let(parse)
    } catch (e: Exception) {
        Log.w(TAG, "read: $key unreadable", e)
        null
    }

    fun ack(context: Context, upTo: Long) {
        val current = AlertStore.getLong(context, AlertStore.LAST_CHECKED_AT)
        AlertStore.setLong(context, AlertStore.LAST_CHECKED_AT, AlertPlanner.ackCheckpoint(current, upTo))
    }

    @RequiresApi(Build.VERSION_CODES.S)
    fun canScheduleExact(context: Context) =
        runCatching { (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).canScheduleExactAlarms() }.getOrDefault(true)
}
