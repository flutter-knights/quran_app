package com.example.quran_app

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.util.Log

object TestAdhan {

    enum class Event(val wire: String) { PLAYING("playing"), SHOWN("shown"), ENDED("ended"), BLOCKED("blocked") }

    private const val TAG = "TestAdhan"

    @Volatile
    private var isLive = false

    fun extras(prayer: String, localeCode: String, sound: String, ringInSilent: Boolean, triggerAt: Long): Map<String, Any> = mapOf(
        AdhanAlarmReceiver.EXTRA_PRAYER to prayer,
        AdhanAlarmReceiver.EXTRA_LOCALE to localeCode,
        AdhanAlarmReceiver.EXTRA_TRIGGER_AT to triggerAt,
        AdhanAlarmReceiver.EXTRA_SOUND to sound,
        AdhanAlarmReceiver.EXTRA_RING_IN_SILENT to ringInSilent,
        AdhanAlarmReceiver.EXTRA_TEST to true,
    )

    fun arm(context: Context, delaySeconds: Int, prayer: String, localeCode: String, sound: String, ringInSilent: Boolean) {
        val trigger = System.currentTimeMillis() + delaySeconds * 1000L
        val intent = Intent(context, AdhanAlarmReceiver::class.java)
        for ((k, v) in extras(prayer, localeCode, sound, ringInSilent, trigger)) {
            when (v) {
                is String -> intent.putExtra(k, v)
                is Boolean -> intent.putExtra(k, v)
                is Long -> intent.putExtra(k, v)
            }
        }
        AlarmSlots.schedule(context, trigger, alarm(context, intent), alarmClock = false)
        Log.i(TAG, "arm: $prayer in ${delaySeconds}s")
    }

    fun cancel(context: Context) {
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarms.cancel(alarm(context, Intent(context, AdhanAlarmReceiver::class.java)))
        val manager = context.getSystemService(NotificationManager::class.java)
        val shown = manager.activeNotifications.filter { it.notification.extras.getBoolean(AdhanAlarmReceiver.EXTRA_TEST) }.map { it.id }
        shown.forEach(manager::cancel)
        val wasLive = isLive
        isLive = false
        if (wasLive || AdhanPlaybackService.NOTIFICATION_ID in shown) {
            runCatching { context.startService(AdhanPlaybackService.stopIntent(context)) }
                .onFailure { Log.w(TAG, "cancel: the playback service did not take the stop", it) }
        }
    }

    fun begin() {
        isLive = true
    }

    fun drop() {
        isLive = false
    }

    fun report(event: Event) {
        if (!isLive) return
        if (event != Event.PLAYING) isLive = false
        PrayerStripPlugin.send("testAdhan", mapOf("event" to event.wire))
    }

    private fun alarm(context: Context, intent: Intent): PendingIntent =
        PendingIntent.getBroadcast(context, AlertPlanner.TEST_REQUEST_CODE, intent, AlarmSlots.FLAGS)
}
