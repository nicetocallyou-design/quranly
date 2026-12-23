package com.nuckdesign.quranly

import android.app.Notification
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import java.io.File

/** Foreground service that plays one adhan on the alarm audio stream and then stops. */
class AdhanService : Service() {
    private var player: MediaPlayer? = null
    private var focus: AudioFocusRequest? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val c = Config.load(this)
        val prayer = intent?.getStringExtra("prayer") ?: "dhuhr"
        Notifications.channels(this, c)
        val stop = PendingIntent.getService(this, 1, Intent(this, AdhanService::class.java).setAction("stop"), PendingIntent.FLAG_IMMUTABLE)
        val n = Notifications.builder(this, Notifications.PLAYBACK, c.tr("Azan ${c.name(prayer)}", "${c.name(prayer)} adhan"), c.place, "prayer")
            .addAction(Notification.Action.Builder(null, c.tr("Hentikan", "Stop"), stop).build())
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setDeleteIntent(stop)
            .build()
        if (Build.VERSION.SDK_INT >= 29) startForeground(1, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        else startForeground(1, n)
        if (intent?.action == "stop") {
            stopSelf()
            return START_NOT_STICKY
        }
        play(c, prayer)
        return START_NOT_STICKY
    }

    private fun play(c: Config, prayer: String) {
        release()
        val attrs = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build()
        val raw = when {
            c.sound(prayer) == "short" -> R.raw.adhan_short
            prayer == "fajr" -> R.raw.adhan_fajr
            else -> R.raw.adhan_full
        }
        val custom = c.customSound?.takeIf { c.sound(prayer) == "custom" && File(it).exists() }
        val source = if (custom != null) Uri.fromFile(File(custom)) else Uri.parse("android.resource://$packageName/$raw")
        focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT).setAudioAttributes(attrs).build()
            .also { getSystemService(AudioManager::class.java).requestAudioFocus(it) }
        try {
            player = MediaPlayer().apply {
                setAudioAttributes(attrs)
                setWakeMode(this@AdhanService, PowerManager.PARTIAL_WAKE_LOCK)
                setDataSource(this@AdhanService, source)
                setVolume(c.volume, c.volume)
                setOnCompletionListener { stopSelf() }
                setOnErrorListener { _, _, _ -> stopSelf(); true }
                prepare()
                start()
            }
            playing = true
        } catch (_: Exception) {
            stopSelf()
        }
    }

    private fun release() {
        player?.release()
        player = null
        focus?.let { getSystemService(AudioManager::class.java).abandonAudioFocusRequest(it) }
        focus = null
        playing = false
    }

    override fun onDestroy() {
        release()
        super.onDestroy()
    }

    companion object {
        @Volatile var playing = false

        fun start(context: Context, prayer: String) {
            try {
                context.startForegroundService(Intent(context, AdhanService::class.java).putExtra("prayer", prayer))
            } catch (_: Exception) {
                // Background start refused (no exact-alarm permission): still tell the user.
                val c = Config.load(context)
                Notifications.show(context, 100, Notifications.builder(context, Notifications.SHORT, c.name(prayer), c.place, "prayer").build())
            }
        }

        fun stop(context: Context) = context.stopService(Intent(context, AdhanService::class.java))
    }
}
