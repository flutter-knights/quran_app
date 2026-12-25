package com.example.quran_app

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import java.util.Locale

enum class OpenDestination(val requestCode: Int) {
    TODAY(401),
    TIMES(402),
    STATUS(403);

    val wire = name.lowercase(Locale.ROOT)

    fun intent(context: Context): PendingIntent = PendingIntent.getActivity(
        context,
        requestCode,
        Intent(context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtra(EXTRA, wire),
        AlarmSlots.FLAGS,
    )

    companion object {
        const val EXTRA = "destination"

        fun of(extra: String?, intentFlags: Int, isRestored: Boolean): OpenDestination? {
            if (isRestored || intentFlags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return null
            return entries.firstOrNull { it.wire == extra }
        }
    }
}

class OpenedTaps(private var isListening: Boolean) {

    private var waiting: String? = null

    fun offer(destination: String): String? {
        if (isListening) return destination
        waiting = destination
        return null
    }

    fun take(): String? {
        isListening = true
        return waiting.also { waiting = null }
    }
}
