package com.example.quran_app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import androidx.annotation.RequiresApi

object AlertChannels {

    const val ALERT_TONE = AlertPlanner.ALERT_TONE_CHANNEL
    const val ALERT_VIBRATE = AlertPlanner.ALERT_VIBRATE_CHANNEL
    const val ALERT_SILENT = AlertPlanner.ALERT_SILENT_CHANNEL
    const val REMINDER_TONE = AlertPlanner.REMINDER_TONE_CHANNEL
    const val REMINDER_VIBRATE = AlertPlanner.REMINDER_VIBRATE_CHANNEL
    const val REMINDER_SILENT = AlertPlanner.REMINDER_SILENT_CHANNEL
    const val PLAYBACK = AlertPlanner.PLAYBACK_CHANNEL
    const val STRIP = "prayer_strip_channel"

    fun ensureAll(context: Context, localeCode: String) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        val words = localizedContext(context, localeCode)
        val channels = listOf(
            channel(words, PLAYBACK, R.string.channel_playback, NotificationManager.IMPORTANCE_HIGH, sound = false, vibrate = false).apply {
                description = words.getString(R.string.channel_playback_description)
            },
            channel(words, ALERT_TONE, R.string.channel_alert_tone, NotificationManager.IMPORTANCE_HIGH, sound = true, vibrate = false),
            channel(words, ALERT_VIBRATE, R.string.channel_alert_vibrate, NotificationManager.IMPORTANCE_HIGH, sound = false, vibrate = true),
            channel(words, ALERT_SILENT, R.string.channel_alert_silent, NotificationManager.IMPORTANCE_DEFAULT, sound = false, vibrate = false),
            channel(words, REMINDER_TONE, R.string.channel_reminder_tone, NotificationManager.IMPORTANCE_DEFAULT, sound = true, vibrate = false),
            channel(words, REMINDER_VIBRATE, R.string.reminder_channel_name, NotificationManager.IMPORTANCE_DEFAULT, sound = false, vibrate = true).apply {
                description = words.getString(R.string.reminder_channel_description)
                vibrationPattern = longArrayOf(0L, 200L)
            },
            channel(words, REMINDER_SILENT, R.string.channel_reminder_silent, NotificationManager.IMPORTANCE_LOW, sound = false, vibrate = false),
        )
        manager.createNotificationChannels(channels)
        if (manager.getNotificationChannel(STRIP) != null) manager.createNotificationChannel(strip(words))
    }

    fun ensureStrip(context: Context, localeCode: String) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        context.getSystemService(NotificationManager::class.java)?.createNotificationChannel(strip(localizedContext(context, localeCode)))
    }

    fun isBlocked(context: Context, id: String) = id in blocked(context, setOf(id))

    fun blocked(context: Context, ids: Set<String>): Map<String, String> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return emptyMap()
        val manager = context.getSystemService(NotificationManager::class.java) ?: return emptyMap()
        return ids.mapNotNull { manager.getNotificationChannel(it) }
            .filter { it.importance == NotificationManager.IMPORTANCE_NONE }
            .associate { it.id to it.name.toString() }
    }

    @RequiresApi(Build.VERSION_CODES.O)
    private fun strip(words: Context) =
        channel(words, STRIP, R.string.channel_strip, NotificationManager.IMPORTANCE_LOW, sound = false, vibrate = false).apply {
            description = words.getString(R.string.channel_strip_description)
        }

    @RequiresApi(Build.VERSION_CODES.O)
    private fun channel(words: Context, id: String, nameRes: Int, importance: Int, sound: Boolean, vibrate: Boolean) =
        NotificationChannel(id, words.getString(nameRes), importance).apply {
            setShowBadge(false)
            enableVibration(vibrate)
            if (!sound) setSound(null, null)
        }
}
