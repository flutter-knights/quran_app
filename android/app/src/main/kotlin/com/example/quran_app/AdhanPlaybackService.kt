package com.example.quran_app

import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.os.bundleOf
import java.util.Locale

/**
 * Foreground service that plays one adhan and shows an ongoing notification.
 *
 * Why a service (not a plain notification with sound)?
 * - flutter_local_notifications routes audio through the notification-sound
 *   system, which Android can interrupt when the user expands the shade.
 * - MediaPlayer on STREAM_ALARM is independent media playback. Audio continues
 *   even when the user interacts with the shade.
 *
 * Lifecycle:
 *   ACTION_PLAY → start foreground, post ongoing notification, start MediaPlayer.
 *   ACTION_STOP → stop player, cancel notification, stopSelf.
 *   onCompletion (audio finished) → release player, KEEP notification + service
 *                                    alive until user dismisses (per spec §6.3).
 */
class AdhanPlaybackService : Service() {

    private var mediaPlayer: MediaPlayer? = null
    private var currentLabel: String? = null
    private var currentLocale: String = "en"
    private var isTest = false
    private var focusRequest: AudioFocusRequest? = null
    private val audioManager by lazy { getSystemService(AudioManager::class.java) }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_PLAY -> handlePlay(intent)
            ACTION_STOP -> handleStop(reason = "user_stop")
            else -> {
                Log.w(TAG, "onStartCommand: unknown action ${intent?.action}")
                stopSelf()
            }
        }
        return START_NOT_STICKY
    }

    private fun handlePlay(intent: Intent) {
        val prayer = intent.getStringExtra(EXTRA_PRAYER) ?: "fajr"
        val label = intent.getStringExtra(EXTRA_LABEL) ?: prayer
        val clipName = intent.getStringExtra(EXTRA_CLIP) ?: "normal_adhan"
        val localeCode = intent.getStringExtra(EXTRA_LOCALE) ?: "en"
        val ringInSilent = intent.getBooleanExtra(EXTRA_RING_IN_SILENT, false)
        val isTestRequest = intent.getBooleanExtra(AdhanAlarmReceiver.EXTRA_TEST, false)
        currentLocale = localeCode

        runCatching { AlertChannels.ensureAll(this, localeCode) }
        if (isTest && !isTestRequest) endSound()

        // Re-entry guard: if an adhan is already playing, don't spin up a second
        // overlapping MediaPlayer (could otherwise happen if several alarms fire
        // back-to-back). We still call startForeground to honour the
        // startForegroundService contract for this delivery, re-posting the
        // notification for the prayer that's actually playing.
        if (mediaPlayer != null) {
            Log.w(TAG, "handlePlay: adhan already playing ($currentLabel); ignoring $prayer")
            if (!isTest) TestAdhan.drop()
            startForeground(NOTIFICATION_ID, buildNotification(currentLabel ?: label, localeCode, ongoing = false))
            return
        }

        currentLabel = label
        isTest = isTestRequest
        Log.i(TAG, "onStartCommand action=ACTION_PLAY prayer=$prayer clip=$clipName")

        val notif = buildNotification(label, localeCode, ongoing = false)
        try {
            startForeground(NOTIFICATION_ID, notif)
        } catch (e: Exception) {
            Log.e(TAG, "handlePlay: startForeground failed for $prayer, posting text", e)
            currentLabel = null
            runCatching { AdhanAlarmReceiver.postAdhanText(this, label, localeCode, "tone", isTest) }
            stopSelf()
            return
        }

        startMediaPlayer(clipName, ringInSilent)
        if (isTest) TestAdhan.report(if (mediaPlayer == null) TestAdhan.Event.SHOWN else TestAdhan.Event.PLAYING)
    }

    private fun startMediaPlayer(clipName: String, ringInSilent: Boolean) {
        val resId = resources.getIdentifier(clipName, "raw", packageName)
        if (resId == 0) {
            Log.e(TAG, "startMediaPlayer: R.raw.$clipName not found")
            return
        }

        val attrs = AudioAttributes.Builder()
            .setUsage(playbackUsage(ringInSilent))
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        mediaPlayer = MediaPlayer().apply {
            setAudioAttributes(attrs)
            try {
                val afd = resources.openRawResourceFd(resId)
                setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
                prepare()
                requestFocus(attrs, ringInSilent)
                start()
                Log.i(TAG, "MediaPlayer started clip=$clipName")
            } catch (e: Exception) {
                Log.e(TAG, "MediaPlayer setup failed", e)
                abandonFocus()
                release()
                mediaPlayer = null
                return
            }
            setOnCompletionListener {
                Log.i(TAG, "MediaPlayer onCompletion (released; notification kept, now dismissible)")
                it.release()
                mediaPlayer = null
                abandonFocus()
                if (isTest) TestAdhan.report(TestAdhan.Event.ENDED)
                // Detach from the foreground service so the notification can be
                // swiped on every Android version; the swipe fires the delete
                // intent → ACTION_STOP, which tears the service down.
                stopForeground(STOP_FOREGROUND_DETACH)
                NotificationManagerCompat.from(this@AdhanPlaybackService).notify(
                    NOTIFICATION_ID,
                    buildNotification(currentLabel ?: "fajr", currentLocale, ongoing = false),
                )
            }
            setOnErrorListener { _, what, extra ->
                Log.e(TAG, "MediaPlayer onError what=$what extra=$extra")
                false
            }
        }
    }

    private fun requestFocus(attrs: AudioAttributes, ringInSilent: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focusRequest = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                .setAudioAttributes(attrs)
                .build()
                .also { audioManager.requestAudioFocus(it) }
        } else {
            @Suppress("DEPRECATION")
            audioManager.requestAudioFocus(
                null,
                if (ringInSilent) AudioManager.STREAM_ALARM else AudioManager.STREAM_NOTIFICATION,
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT,
            )
        }
    }

    private fun abandonFocus() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focusRequest?.let { audioManager.abandonAudioFocusRequest(it) }
        } else {
            @Suppress("DEPRECATION")
            audioManager.abandonAudioFocus(null)
        }
        focusRequest = null
    }

    private fun endSound() {
        mediaPlayer?.let {
            try { it.stop() } catch (_: IllegalStateException) {}
            it.release()
        }
        mediaPlayer = null
        abandonFocus()
        if (isTest) TestAdhan.report(TestAdhan.Event.ENDED)
    }

    private fun handleStop(reason: String) {
        Log.i(TAG, "dismissed reason=$reason label=$currentLabel")
        endSound()
        stopForeground(STOP_FOREGROUND_REMOVE)
        NotificationManagerCompat.from(this).cancel(NOTIFICATION_ID)
        stopSelf()
    }

    override fun onDestroy() {
        Log.i(TAG, "onDestroy")
        endSound()
        super.onDestroy()
    }

    private fun buildNotification(label: String, localeCode: String, ongoing: Boolean): android.app.Notification {
        Locale.setDefault(Locale.forLanguageTag(localeCode))
        val ctx = localizedContext(this, localeCode)
        val (title, body) = adhanText(ctx, label)
        val stopLabel = ctx.getString(R.string.adhan_stop)

        val stopPI = PendingIntent.getService(
            this, 1, stopIntent(this),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_alfurqan)
            .setContentTitle(title)
            .setContentText(body)
            .setOngoing(ongoing)
            .setAutoCancel(false)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(OpenDestination.TIMES.intent(this))
            .setDeleteIntent(stopPI)
            .addAction(R.drawable.ic_adhan_stop, stopLabel, stopPI)
            .addExtras(bundleOf(AdhanAlarmReceiver.EXTRA_TEST to isTest))
            .build()
    }

    companion object {
        private const val TAG = "AdhanService"
        const val CHANNEL_ID = AlertPlanner.PLAYBACK_CHANNEL
        const val NOTIFICATION_ID = 200

        const val ACTION_PLAY = "com.example.quran_app.ACTION_ADHAN_PLAY"
        const val ACTION_STOP = "com.example.quran_app.ACTION_ADHAN_STOP"

        const val EXTRA_PRAYER = "prayer"
        const val EXTRA_LABEL = "label"
        const val EXTRA_CLIP = "clip"
        const val EXTRA_LOCALE = "locale"
        const val EXTRA_RING_IN_SILENT = "ringInSilent"

        fun stopIntent(context: Context): Intent = Intent(context, AdhanPlaybackService::class.java).setAction(ACTION_STOP)
    }
}

fun playbackUsage(ringInSilent: Boolean) =
    if (ringInSilent) AudioAttributes.USAGE_ALARM else AudioAttributes.USAGE_NOTIFICATION_EVENT
