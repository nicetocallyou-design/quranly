package com.nuckdesign.quranly

import com.batoulapps.adhan.CalculationMethod
import com.batoulapps.adhan.Coordinates
import com.batoulapps.adhan.Madhab
import com.batoulapps.adhan.PrayerAdjustments
import com.batoulapps.adhan.PrayerTimes
import com.batoulapps.adhan.data.DateComponents

/** The only prayer-time calculation in the app: screens, alarms and widgets all come here. */
object PrayerEngine {
    val PRAYERS = listOf("fajr", "dhuhr", "asr", "maghrib", "isha")

    data class Params(val lat: Double, val lng: Double, val method: String, val hanafi: Boolean, val adjust: Map<String, Int>)

    /** Epoch milliseconds for the given civil date. Month is 1-based. */
    fun times(p: Params, year: Int, month: Int, day: Int): Map<String, Long> {
        val kemenag = p.method == "KEMENAG"
        val method = if (kemenag) CalculationMethod.OTHER
        else runCatching { CalculationMethod.valueOf(p.method) }.getOrDefault(CalculationMethod.MUSLIM_WORLD_LEAGUE)
        val params = method.parameters
        if (kemenag) {
            params.fajrAngle = 20.0
            params.ishaAngle = 18.0
        }
        params.madhab = if (p.hanafi) Madhab.HANAFI else Madhab.SHAFI
        // Kemenag adds a 2 minute precaution (ihtiyat); sunrise moves the other way.
        val base = if (kemenag) 2 else 0
        fun adj(k: String, sign: Int = 1) = sign * base + (p.adjust[k] ?: 0)
        params.adjustments = PrayerAdjustments(adj("fajr"), adj("sunrise", -1), adj("dhuhr"), adj("asr"), adj("maghrib"), adj("isha"))
        val t = PrayerTimes(Coordinates(p.lat, p.lng), DateComponents(year, month, day), params)
        // adhan 1.2.1 leaves the current clock's milliseconds in its results; times are whole minutes.
        fun minute(d: java.util.Date) = d.time / 60_000L * 60_000L
        return linkedMapOf(
            "imsak" to minute(t.fajr) - 10 * 60_000L,
            "fajr" to minute(t.fajr),
            "sunrise" to minute(t.sunrise),
            "dhuhr" to minute(t.dhuhr),
            "asr" to minute(t.asr),
            "maghrib" to minute(t.maghrib),
            "isha" to minute(t.isha),
        )
    }
}
