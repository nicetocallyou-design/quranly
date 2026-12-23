package com.nuckdesign.quranly

import android.content.Context
import android.icu.util.IslamicCalendar
import org.json.JSONObject
import java.util.Calendar

/** Configuration pushed by the app, readable without Flutter (after reboot, from alarms, from widgets). */
class Config(private val json: JSONObject) {
    val english get() = json.optString("lang") == "en"
    fun tr(id: String, en: String) = if (english) en else id

    val params: PrayerEngine.Params?
        get() {
            if (json.isNull("lat") || json.isNull("lng")) return null
            val a = json.optJSONObject("adjust") ?: JSONObject()
            return PrayerEngine.Params(
                json.getDouble("lat"), json.getDouble("lng"), json.optString("method", "KEMENAG"),
                json.optBoolean("hanafi"), a.keys().asSequence().associateWith { a.optInt(it) },
            )
        }

    val adhanOn get() = json.optBoolean("adhanOn")
    fun prayerOn(p: String) = json.optJSONObject("adhanPrayers")?.optBoolean(p, true) ?: true
    fun sound(p: String) = json.optJSONObject("sounds")?.optString(p, "full") ?: "full"
    val customSound: String? get() = if (json.isNull("customSound")) null else json.optString("customSound")
    val volume get() = json.optDouble("volume", 1.0).toFloat()
    val preMinutes get() = json.optInt("preMinutes")
    val prayerNotif get() = json.optBoolean("prayerNotif", true)
    val quranReminder: Int? get() = if (json.isNull("quranReminder")) null else json.optInt("quranReminder")
    val sessionReminder get() = json.optBoolean("sessionReminder")
    val imsakReminder get() = json.optBoolean("imsakReminder")
    val sessions: List<String>
        get() = json.optJSONArray("sessions")?.let { a -> (0 until a.length()).map { a.getString(it) } } ?: emptyList()
    val hijriAdjust get() = json.optInt("hijriAdjust")
    val place: String get() = if (json.isNull("place")) "" else json.optString("place")

    fun name(p: String) = when (p) {
        "fajr" -> tr("Subuh", "Fajr"); "dhuhr" -> tr("Zuhur", "Dhuhr"); "asr" -> tr("Asar", "Asr")
        "maghrib" -> tr("Magrib", "Maghrib"); "isha" -> tr("Isya", "Isha"); "tarawih" -> "Tarawih"
        "sunrise" -> tr("Terbit", "Sunrise"); else -> "Imsak"
    }

    fun times(dayOffset: Int, now: Long = System.currentTimeMillis()): Map<String, Long>? {
        val p = params ?: return null
        val c = Calendar.getInstance().apply { timeInMillis = now; add(Calendar.DATE, dayOffset) }
        return PrayerEngine.times(p, c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DATE))
    }

    fun next(now: Long = System.currentTimeMillis()): Pair<String, Long>? {
        for (offset in 0..1) {
            val t = times(offset, now) ?: return null
            for (p in PrayerEngine.PRAYERS) if (t.getValue(p) > now) return p to t.getValue(p)
        }
        return null
    }

    fun hijri(millis: Long): Map<String, Int> {
        val c = IslamicCalendar().apply {
            calculationType = IslamicCalendar.CalculationType.ISLAMIC_UMALQURA
            timeInMillis = millis
            add(Calendar.DATE, hijriAdjust)
        }
        return mapOf("d" to c.get(Calendar.DATE), "m" to c.get(Calendar.MONTH) + 1, "y" to c.get(Calendar.YEAR))
    }

    companion object {
        fun prefs(context: Context) = context.getSharedPreferences("quranly_native", Context.MODE_PRIVATE)
        fun load(context: Context) = Config(JSONObject(prefs(context).getString("config", "{}")!!))
        fun save(context: Context, json: String) = prefs(context).edit().putString("config", json).apply()
    }
}
