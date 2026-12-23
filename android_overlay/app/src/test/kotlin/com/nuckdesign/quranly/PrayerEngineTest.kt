package com.nuckdesign.quranly

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Calendar
import java.util.TimeZone

class PrayerEngineTest {
    private val jakarta = PrayerEngine.Params(-6.2088, 106.8456, "KEMENAG", false, emptyMap())

    private fun minutes(millis: Long): Int {
        val c = Calendar.getInstance(TimeZone.getTimeZone("Asia/Jakarta")).apply { timeInMillis = millis }
        return c.get(Calendar.HOUR_OF_DAY) * 60 + c.get(Calendar.MINUTE)
    }

    private fun assertBetween(from: String, to: String, millis: Long) {
        fun m(s: String) = s.substringBefore(':').toInt() * 60 + s.substringAfter(':').toInt()
        assertTrue("${minutes(millis)} not in $from..$to", minutes(millis) in m(from)..m(to))
    }

    @Test
    fun jakartaTimesFallInKnownWindows() {
        val t = PrayerEngine.times(jakarta, 2026, 3, 1)
        assertBetween("04:30", "04:55", t.getValue("fajr"))
        assertBetween("11:55", "12:20", t.getValue("dhuhr"))
        assertBetween("18:05", "18:25", t.getValue("maghrib"))
        assertEquals(10 * 60_000L, t.getValue("fajr") - t.getValue("imsak"))
    }

    @Test
    fun timesAreOrderedAndAsrMethodMatters() {
        val t = PrayerEngine.times(jakarta, 2026, 12, 23)
        val order = listOf("imsak", "fajr", "sunrise", "dhuhr", "asr", "maghrib", "isha").map { t.getValue(it) }
        assertEquals(order.sorted(), order)
        val hanafi = PrayerEngine.times(jakarta.copy(hanafi = true), 2026, 12, 23)
        assertTrue(hanafi.getValue("asr") > t.getValue("asr"))
    }

    @Test
    fun manualAdjustmentShiftsOnePrayer() {
        val a = PrayerEngine.times(jakarta, 2026, 3, 1)
        val b = PrayerEngine.times(jakarta.copy(adjust = mapOf("dhuhr" to 5)), 2026, 3, 1)
        assertEquals(5 * 60_000L, b.getValue("dhuhr") - a.getValue("dhuhr"))
        assertEquals(a.getValue("asr"), b.getValue("asr"))
    }
}
