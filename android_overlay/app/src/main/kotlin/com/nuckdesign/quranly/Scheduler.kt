package com.nuckdesign.quranly

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import java.util.Calendar

/**
 * Keeps a rolling 7-day window of alarms. Every alarm that fires, every boot, clock, zone or
 * settings change rebuilds the window; request codes are stored so nothing is ever duplicated.
 */
object Scheduler {
    const val DAYS = 7
    private const val TEST_CODE = 999_999

    data class Alarm(val code: Int, val at: Long, val kind: String, val prayer: String)

    /** Pure planning step, unit tested. */
    fun plan(c: Config, now: Long, ramadan: (Long) -> Boolean = { c.hijri(it)["m"] == 9 }): List<Alarm> {
        val out = mutableListOf<Alarm>()
        for (offset in 0 until DAYS) {
            val cal = Calendar.getInstance().apply { timeInMillis = now; add(Calendar.DATE, offset) }
            val base = cal.get(Calendar.DAY_OF_YEAR) * 100
            val day = (cal.clone() as Calendar).apply {
                set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
            }
            fun add(slot: Int, at: Long, kind: String, prayer: String) {
                if (at > now) out.add(Alarm(base + slot, at, kind, prayer))
            }
            c.quranReminder?.let { add(30, day.timeInMillis + it * 60_000L, "quran", "") }
            val t = c.times(offset, now) ?: continue
            PrayerEngine.PRAYERS.forEachIndexed { i, p ->
                val at = t.getValue(p)
                val adhan = c.adhanOn && c.prayerOn(p)
                if (adhan || c.prayerNotif) add(i, at, "prayer", p)
                if (c.preMinutes > 0 && (adhan || c.prayerNotif)) add(10 + i, at - c.preMinutes * 60_000L, "pre", p)
            }
            // Tarawih only exists in Ramadan; the rest of the year that portion follows Isha.
            if (c.sessionReminder) c.sessions
                .map { if (it == "tarawih" && !ramadan(t.getValue("isha"))) "isha" else it }
                .distinct()
                .forEachIndexed { i, s ->
                    val prayer = if (s == "tarawih") "isha" else s
                    val delay = if (s == "tarawih") 75 else 20
                t[prayer]?.let { add(20 + i, it + delay * 60_000L, "session", s) }
            }
            if (c.imsakReminder && ramadan(t.getValue("imsak"))) add(31, t.getValue("imsak") - 30 * 60_000L, "imsak", "imsak")
        }
        return out
    }

    fun canExact(context: Context): Boolean =
        Build.VERSION.SDK_INT < 31 || context.getSystemService(AlarmManager::class.java).canScheduleExactAlarms()

    private fun pending(context: Context, code: Int, kind: String = "", prayer: String = "", at: Long = 0): PendingIntent =
        PendingIntent.getBroadcast(
            context, code,
            Intent(context, AlarmReceiver::class.java).setAction("com.nuckdesign.quranly.ALARM")
                .putExtra("kind", kind).putExtra("prayer", prayer).putExtra("at", at),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    private fun set(context: Context, a: Alarm) {
        val am = context.getSystemService(AlarmManager::class.java)
        val pi = pending(context, a.code, a.kind, a.prayer, a.at)
        try {
            if (canExact(context)) {
                if (a.kind == "prayer" || a.kind == "test") {
                    // setAlarmClock is the delivery mode Doze never defers.
                    val show = PendingIntent.getActivity(context, 0, Intent(context, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
                    am.setAlarmClock(AlarmManager.AlarmClockInfo(a.at, show), pi)
                } else am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, a.at, pi)
                return
            }
        } catch (_: SecurityException) {
            // permission revoked between the check and the call
        }
        am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, a.at, pi)
    }

    @Synchronized
    fun reschedule(context: Context, now: Long = System.currentTimeMillis()) {
        val am = context.getSystemService(AlarmManager::class.java)
        val prefs = Config.prefs(context)
        prefs.getStringSet("codes", emptySet())!!.forEach { am.cancel(pending(context, it.toInt())) }
        val alarms = plan(Config.load(context), now)
        alarms.forEach { set(context, it) }
        prefs.edit().putStringSet("codes", alarms.map { it.code.toString() }.toSet()).apply()
        Widgets.updateAll(context)
    }

    fun count(context: Context) = Config.prefs(context).getStringSet("codes", emptySet())!!.size

    fun test(context: Context, seconds: Int) =
        set(context, Alarm(TEST_CODE, System.currentTimeMillis() + seconds * 1000L, "test", "dhuhr"))
}
