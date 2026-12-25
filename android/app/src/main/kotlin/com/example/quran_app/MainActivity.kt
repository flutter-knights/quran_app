package com.example.quran_app

import android.content.Context
import android.content.Intent
import android.os.Bundle
import com.ryanheise.audioservice.AudioServiceActivity
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache

class MainActivity : AudioServiceActivity() {

    private var wasRunning = false

    override fun provideFlutterEngine(context: Context): FlutterEngine? {
        wasRunning = FlutterEngineCache.getInstance().contains(AudioServicePlugin.getFlutterEngineId())
        return super.provideFlutterEngine(context)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(PrayerStripPlugin(OpenedTaps(isListening = wasRunning)))
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        open(intent, isRestored = savedInstanceState != null)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        open(intent, isRestored = false)
    }

    private fun open(intent: Intent, isRestored: Boolean) {
        val destination = OpenDestination.of(intent.getStringExtra(OpenDestination.EXTRA), intent.flags, isRestored)
        if (destination != null) PrayerStripPlugin.open(destination.wire)
    }
}
