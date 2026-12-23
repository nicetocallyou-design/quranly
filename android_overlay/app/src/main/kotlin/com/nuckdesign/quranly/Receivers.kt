package com.nuckdesign.quranly

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

object Notifications {
    const val PLAYBACK = "adhan_playback"
    const val SHORT = "prayer_sound"
    const val SILENT = "prayer_silent"
    const val REMINDER = "reminders"

    fun channels(context: Context, c: Config) {
        val nm = context.getSystemService(NotificationManager::class.java)
        fun channel(id: String, name: String, importance: Int, sound: Boolean) =
            NotificationChannel(id, name, importance).apply { if (!sound) setSound(null, null) }
        nm.createNotificationChannels(
            listOf(
                channel(PLAYBACK, c.tr("Azan", "Adhan"), NotificationManager.IMPORTANCE_HIGH, false),
                channel(SHORT, c.tr("Notifikasi shalat", "Prayer notifications"), NotificationManager.IMPORTANCE_HIGH, true),
                channel(SILENT, c.tr("Notifikasi senyap", "Silent notifications"), NotificationManager.IMPORTANCE_LOW, false),
                channel(REMINDER, c.tr("Pengingat", "Reminders"), NotificationManager.IMPORTANCE_DEFAULT, true),
            ),
        )
    }

    fun open(context: Context, route: String): PendingIntent = PendingIntent.getActivity(
        context, route.hashCode(),
        Intent(context, MainActivity::class.java).putExtra("route", route).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_NEW_TASK),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    fun builder(context: Context, channel: String, title: String, text: String, route: String): Notification.Builder =
        Notification.Builder(context, channel)
            .setSmallIcon(R.drawable.ic_stat_quranly)
            .setColor(0xFF174B3B.toInt())
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(open(context, route))
            .setAutoCancel(true)

    fun show(context: Context, id: Int, n: Notification) =
        context.getSystemService(NotificationManager::class.java).notify(id, n)
}

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val c = Config.load(context)
        Notifications.channels(context, c)
        val kind = intent.getStringExtra("kind") ?: return
        val prayer = intent.getStringExtra("prayer") ?: ""
        val at = intent.getLongExtra("at", System.currentTimeMillis())
        val time = SimpleDateFormat("HH:mm", Locale.US).format(Date(at))
        val name = if (prayer.isEmpty()) "" else c.name(prayer)
        // A badly delayed alarm (phone was off) must not start the adhan at the wrong moment.
        val stale = System.currentTimeMillis() - at > 10 * 60_000L
        when (kind) {
            "test" -> AdhanService.start(context, prayer)
            "prayer" -> {
                val sound = c.sound(prayer)
                val adhan = c.adhanOn && c.prayerOn(prayer)
                if (adhan && !stale && sound in listOf("full", "short", "custom")) {
                    AdhanService.start(context, prayer)
                } else if (!stale && (adhan || c.prayerNotif)) {
                    val channel = if (adhan && sound == "notify") Notifications.SHORT else Notifications.SILENT
                    Notifications.show(context, 100 + PrayerEngine.PRAYERS.indexOf(prayer),
                        Notifications.builder(context, channel, c.tr("Waktu $name", "$name time"), "$time ${c.place}", "prayer").build())
                }
            }
            "pre" -> if (!stale) Notifications.show(context, 200, Notifications.builder(context, Notifications.REMINDER,
                c.tr("${c.preMinutes} menit menuju $name", "$name in ${c.preMinutes} minutes"), c.place, "prayer").build())
            "session" -> Notifications.show(context, 201, Notifications.builder(context, Notifications.REMINDER,
                c.tr("Waktunya tilawah setelah $name", "Quran reading after $name"), c.tr("Lanjutkan target hari ini.", "Continue today's target."), "journey").build())
            "quran" -> Notifications.show(context, 202, Notifications.builder(context, Notifications.REMINDER,
                c.tr("Waktunya membaca Al-Qur'an", "Time to read the Quran"), c.tr("Beberapa ayat pun berarti.", "Even a few verses count."), "continue").build())
            "imsak" -> Notifications.show(context, 203, Notifications.builder(context, Notifications.REMINDER,
                c.tr("30 menit menuju imsak", "30 minutes to imsak"), c.place, "prayer").build())
        }
        Scheduler.reschedule(context, System.currentTimeMillis() + 1000)
    }
}

/** Boot, app update, clock or time-zone change, and exact-alarm permission changes. */
class SystemReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED, Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED, "android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED",
            -> Scheduler.reschedule(context)
        }
    }
}
