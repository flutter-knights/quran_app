package com.example.quran_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Re-posts the prayer strip after device boot if the user had it enabled. */
class PrayerStripBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action !in HANDLED) return
        val store = PrayerStripStateStore(context)
        if (!store.isEnabled()) return
        PrayerStripController.refresh(context)
    }

    private companion object {
        val HANDLED = setOf(
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON",
        )
    }
}
