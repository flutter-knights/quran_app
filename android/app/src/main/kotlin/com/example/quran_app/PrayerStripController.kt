package com.example.quran_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.util.Log
import androidx.core.app.NotificationManagerCompat
import java.time.ZonedDateTime

object PrayerStripController {

    private const val MIDNIGHT_REQUEST_CODE = 99
    private const val TAG = "PrayerStripController"

    fun show(context: Context, windowJson: String) {
        PrayerStripStateStore(context).save(windowJson)
        refresh(context)
    }

    fun refresh(context: Context) {
        val ctx = context.applicationContext
        val store = PrayerStripStateStore(ctx)
        if (!store.isEnabled()) return
        val window = store.load() ?: return clearShown(ctx)
        val moment = StripMoment.at(window, ZonedDateTime.now()) ?: return clearShown(ctx)
        val notification = runCatching {
            AlertChannels.ensureStrip(ctx, moment.day.localeCode)
            PrayerStripRenderer(ctx).build(window, moment)
        }.getOrElse {
            Log.e(TAG, "refresh: build failed", it)
            return clearShown(ctx)
        }
        NotificationManagerCompat.from(ctx).notify(PrayerStripRenderer.NOTIFICATION_ID, notification)
        for ((index, at) in moment.changes) scheduleExact(ctx, at, alarm(ctx, index, PrayerAlarmReceiver.REASON_PRAYER))
        scheduleExact(ctx, moment.midnight, alarm(ctx, MIDNIGHT_REQUEST_CODE, PrayerAlarmReceiver.REASON_MIDNIGHT))
    }

    fun hide(context: Context) {
        val ctx = context.applicationContext
        PrayerStripStateStore(ctx).clear()
        clearShown(ctx)
    }

    private fun clearShown(ctx: Context) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (index in 0..StripMoment.SUNRISE) am.cancel(alarm(ctx, index, PrayerAlarmReceiver.REASON_PRAYER))
        am.cancel(alarm(ctx, MIDNIGHT_REQUEST_CODE, PrayerAlarmReceiver.REASON_MIDNIGHT))
        NotificationManagerCompat.from(ctx).cancel(PrayerStripRenderer.NOTIFICATION_ID)
    }

    private fun alarm(ctx: Context, requestCode: Int, reason: String): PendingIntent = PendingIntent.getBroadcast(
        ctx,
        requestCode,
        Intent(ctx, PrayerAlarmReceiver::class.java).putExtra(PrayerAlarmReceiver.EXTRA_REASON, reason),
        AlarmSlots.FLAGS,
    )

    private fun scheduleExact(ctx: Context, triggerAt: Long, pi: PendingIntent) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        try {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
        } catch (_: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
        }
    }
}
